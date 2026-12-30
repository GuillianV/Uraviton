# Runs, looks at and publishes the Godot game. Side effects: processes (godot, chromium), disk, network on this machine only.
# Command line: python -m outils.jeu verifier | photo SORTIE.png [--scene res://...] [--instants 1,3,6] [--taille 390x844] [-- arguments du jeu] | navigateur SORTIE.png | publier "note"
import argparse
import fcntl
import functools
import gzip
import hashlib
import http.server
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import threading
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from outils import config, pc

GAME_DIR = Path("jeu")
CHECK_FRAME_COUNT = 180
PHOTO_FPS = 30
GODOT_TIMEOUT_S = 600
TEST_WORKER_COUNT = 4  # programs at once: the team shares eight cores
READY_TIMEOUT_MS = 180_000
ERROR_PATTERN = re.compile(r"^\s*(?:SCRIPT ERROR|USER ERROR|USER SCRIPT ERROR|ERROR|Parse Error)\b.*", re.M)
IGNORED_PATTERN = re.compile(r"at exit")  # what a program leaves in memory when it stops
COMPRESSED_SUFFIXES = (".wasm", ".js", ".pck", ".html")
BROWSER_ARGUMENTS = ["--no-sandbox", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--autoplay-policy=no-user-gesture-required"]


def run_godot(*arguments: str, game_dir: Path = GAME_DIR, has_screen: bool = False, saves_dir: Path | None = None) -> tuple[int, str]:
    screen = ["xvfb-run", "-a", "-s", "-screen 0 1600x1600x24"] if has_screen else []
    mode = [] if has_screen else ["--headless"]
    environment = os.environ | ({"XDG_DATA_HOME": str(saves_dir)} if saves_dir else {})
    try:
        done = subprocess.run([*screen, "godot", *mode, "--path", str(game_dir), *arguments], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, check=False, timeout=GODOT_TIMEOUT_S, env=environment)
    except subprocess.TimeoutExpired:
        return 1, f"ERROR: plus de {GODOT_TIMEOUT_S} s"
    return done.returncode, done.stdout


def find_error_lines(output: str) -> list[str]:
    return [line.strip() for line in ERROR_PATTERN.findall(output) if not IGNORED_PATTERN.search(line)]


def find_step_problem(name: str, arguments: list[str], *, game_dir: Path) -> str | None:
    """One start of the game. Its own folder for « user:// »: the saves of two programs running at once would mix."""
    with tempfile.TemporaryDirectory() as saves:
        code, output = run_godot(*arguments, game_dir=game_dir, saves_dir=Path(saves))
    if not (lines := find_error_lines(output)) and not code:
        return None
    return f"{name} (code {code}) :\n  " + "\n  ".join(lines[:10] or output.splitlines()[-10:])


def compute_game_mark(game_dir: Path) -> str:
    """Changes with any file of the game or with this program, never with what Godot prepares in .godot."""
    paths = sorted(path for path in game_dir.rglob("*") if path.is_file() and path.relative_to(game_dir).parts[0] != ".godot")
    digest = hashlib.sha256(Path(__file__).read_bytes())
    for path in paths:
        content = hashlib.sha256(path.read_bytes()).hexdigest()
        digest.update(f"{path.relative_to(game_dir)}\0{content}\n".encode())
    return digest.hexdigest()


def find_game_problems(game_dir: Path) -> list[str]:
    """Imports the files, runs the main scene for three seconds, and each scene of jeu/tests, which must quit with 0.
    A game which passed all of it once, in any copy, is only imported."""
    if problem := find_step_problem("import", ["--import"], game_dir=game_dir):
        return [problem]
    mark_path = config.STATE_DIR / "verifies" / (mark := compute_game_mark(game_dir))
    if mark_path.exists():
        print("déjà vérifié : ce jeu, au fichier près, a passé tous ses tests")
        return []
    tests = [f"res://tests/{path.name}" for path in sorted((game_dir / "tests").glob("*.tscn"))]
    steps = {"scène principale": ["--quit-after", str(CHECK_FRAME_COUNT)]} | {test: ["--fixed-fps", "60", test] for test in tests}
    with ThreadPoolExecutor(TEST_WORKER_COUNT) as pool:
        found = list(pool.map(lambda step: find_step_problem(*step, game_dir=game_dir), steps.items()))
    problems = [problem for problem in found if problem]
    if not problems and compute_game_mark(game_dir) == mark:  # nobody changed a file meanwhile
        mark_path.parent.mkdir(parents=True, exist_ok=True)
        mark_path.touch()
    return problems


def take_photo(*, target: Path, scene: str | None, instants_s: list[float], size: str, game_arguments: list[str]) -> None:
    from PIL import Image

    run_godot("--import")
    with tempfile.TemporaryDirectory() as folder:
        frame_count = round(max(instants_s) * PHOTO_FPS) + 1
        _, output = run_godot(*([scene] if scene else []), "--rendering-method", "gl_compatibility", "--resolution", size, "--fixed-fps", str(PHOTO_FPS),
                              "--write-movie", f"{folder}/i.png", "--quit-after", str(frame_count + 1), "--", *game_arguments, has_screen=True)
        frames = sorted(Path(folder).glob("i*.png"))
        if not frames:
            raise SystemExit("aucune image :\n" + output[-2000:])
        images = [Image.open(frames[min(round(instant * PHOTO_FPS), len(frames) - 1)]) for instant in instants_s]
        sheet = Image.new("RGB", (sum(i.width for i in images) + 8 * (len(images) - 1), max(i.height for i in images)), "white")
        left = 0
        for image in images:
            sheet.paste(image, (left, 0))
            left += image.width + 8
        sheet.save(target)
    print("\n".join([f"{target} : images à {', '.join(map(str, instants_s))} s", *find_error_lines(output)]))


def export_web(folder: Path) -> None:
    code, output = run_godot("--export-release", "Web", str((folder / "index.html").resolve()))
    if code or not (folder / "index.wasm").exists() or find_error_lines(output):
        raise SystemExit("l'export a échoué :\n" + output[-3000:])


class QuietHandler(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *_: object) -> None:
        pass


def try_in_browser(folder: Path, *, picture: Path) -> list[str]:
    """Opens the exported game as a phone would, swipes, takes a picture. Gives back what went wrong."""
    from playwright.sync_api import sync_playwright

    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(QuietHandler, directory=str(folder)))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    problems: list[str] = []
    try:
        with sync_playwright() as playwright:
            browser = playwright.chromium.launch(executable_path="/usr/bin/chromium", args=BROWSER_ARGUMENTS)
            page = browser.new_context(viewport={"width": 390, "height": 844}, has_touch=True, is_mobile=True).new_page()
            page.on("pageerror", lambda error: problems.append(f"page : {error}"))
            page.on("console", lambda line: problems.append(f"console : {line.text[:300]}") if line.type == "error" and "favicon" not in line.location.get("url", "") else None)
            page.add_init_script("window.recus = []; addEventListener('message', e => e.data.uraviton && recus.push(e.data.uraviton.kind))")
            page.goto(f"http://127.0.0.1:{server.server_port}/index.html")
            try:
                page.wait_for_function("window.recus.includes('pret')", timeout=READY_TIMEOUT_MS)
            except Exception:
                problems.append("le jeu n'a pas démarré (aucun « pret »)")
            touch = page.context.new_cdp_session(page)
            touch.send("Input.dispatchTouchEvent", {"type": "touchStart", "touchPoints": [{"x": 195, "y": 700}]})
            for step in range(1, 16):
                touch.send("Input.dispatchTouchEvent", {"type": "touchMove", "touchPoints": [{"x": 195, "y": 700 - 15 * step}]})
                page.wait_for_timeout(30)
            touch.send("Input.dispatchTouchEvent", {"type": "touchEnd", "touchPoints": []})
            page.wait_for_timeout(1500)
            page.screenshot(path=str(picture))
            browser.close()
    finally:
        server.shutdown()
    return problems


def build_checked_web(folder: Path, *, picture: Path) -> None:
    if problems := find_game_problems(GAME_DIR):
        raise SystemExit("le jeu a des erreurs :\n" + "\n".join(problems))
    export_web(folder)
    if problems := try_in_browser(folder, picture=picture):
        raise SystemExit("le jeu a des erreurs dans le navigateur :\n" + "\n".join(problems[:15]))


def publish(note: str) -> None:
    from outils.base import find_unshared_work
    from outils.journal import build_log, may_publish
    from outils.missions import load_entries, save_entries

    if not may_publish(build_log(load_entries()), post=config.get_post()):
        raise SystemExit("seul le chef publie, ou le poste qui a une mission « Retouche »")
    lock = open(config.RELEASES_DIR / ".verrou", "w")  # two posts never publish at once; released when this program ends
    fcntl.flock(lock, fcntl.LOCK_EX)
    if find_unshared_work() or subprocess.run(["git", "diff", "--quiet", "HEAD", "origin/main"], check=False).returncode:
        raise SystemExit("publie seulement la base commune : « python -m outils.base recevoir » d'abord")
    commit = subprocess.run(["git", "rev-parse", "HEAD"], capture_output=True, text=True, check=True).stdout.strip()  # to show a play of this version again
    latest = config.RELEASES_DIR / "derniere.json"
    online = int(json.loads(latest.read_text())["version"]) if latest.exists() else 0  # a publication cut before its line in the journal: phones already keep its files
    version = max((int(entry["version"]) for entry in load_entries() if entry["kind"] == "publication"), default=0)
    version = max(version, online) + 1
    with tempfile.TemporaryDirectory() as folder:
        built = Path(folder) / f"v{version:03d}"
        built.mkdir()
        build_checked_web(built, picture=Path(f"/tmp/publication_v{version:03d}.png"))
        for path in [path for path in built.iterdir() if path.suffix in COMPRESSED_SUFFIXES]:
            path.with_name(path.name + ".gz").write_bytes(gzip.compress(path.read_bytes(), 9))
        shutil.rmtree(config.RELEASES_DIR / built.name, ignore_errors=True)  # of a publication cut in the middle
        shutil.copytree(built, config.RELEASES_DIR / built.name)
    temporary = config.RELEASES_DIR / "derniere.tmp"
    temporary.write_text(json.dumps({"version": version}))
    temporary.replace(latest)
    save_entries(lambda _: [{"kind": "publication", "version": version, "text": note, "commit": commit}])
    print(f"v{version:03d} publiée, l'utilisateur peut y jouer. Image : /tmp/publication_v{version:03d}.png")


def main() -> None:
    parser = argparse.ArgumentParser(prog="python -m outils.jeu")
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("verifier")
    command = commands.add_parser("photo")
    command.add_argument("sortie", type=Path)
    command.add_argument("--scene")
    command.add_argument("--instants", default="1,3")
    command.add_argument("--taille", default="390x844")
    commands.add_parser("navigateur").add_argument("sortie", type=Path)
    commands.add_parser("publier").add_argument("note")
    cut = sys.argv.index("--") if "--" in sys.argv else len(sys.argv)
    args, game_arguments = parser.parse_args(sys.argv[1:cut]), sys.argv[cut + 1:]
    if args.command != "publier" and not os.environ.get(pc.IN_BOX):
        pc.run_command(["python", "-m", "outils.jeu", *sys.argv[1:]])  # on the PC of the user when it is on
    match args.command:
        case "verifier":
            if problems := find_game_problems(GAME_DIR):
                raise SystemExit("\n".join(problems))
            print("le jeu démarre, ses tests passent")
        case "photo":
            take_photo(target=args.sortie, scene=args.scene, instants_s=[float(part) for part in args.instants.split(",")], size=args.taille, game_arguments=game_arguments)
        case "navigateur":
            with tempfile.TemporaryDirectory() as folder:
                build_checked_web(Path(folder), picture=args.sortie)
            print(f"le jeu marche dans un navigateur de téléphone : {args.sortie}")
        case "publier":
            publish(args.note)


if __name__ == "__main__":
    main()
