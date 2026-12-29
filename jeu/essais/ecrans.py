# The same gesture on several widths of screen and rates of images: the gaps in %, through real touches. From the root, about 1 minute each:
#   python jeu/essais/ecrans.py /tmp/dossier
#   xvfb-run -a -s "-screen 0 1600x1600x24" python jeu/essais/ecrans.py /tmp/dossier navigateur
# The second one makes the same gesture in several browsers, then computes the speed again from the times of the images alone.
import functools
import http.server
import json
import math
import random
import shutil
import subprocess
import sys
import threading
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from statistics import mean

GAME = Path(__file__).resolve().parents[1]
PROGRAMS = 6
CASES = ["un petit geste", "un geste", "dix gestes", "virage", "demi-tour"]
MEASURES = ["vmax", "trajet", "chrono"]
LIMIT_PERCENT = 3.0
# Lengths of the images in ms, in real time. The first one checks that real time gives the same as a fixed rate.
# Under 15 images per second, real time only: --fixed-fps does not limit the game to 8 physics steps per image, so it hides the slow motion.
RHYTHMS = {
    "régulier 16,7 ms": [16.67],
    "une image de 50 ms sur 6": [16.67] * 5 + [50],
    "au hasard, 8 à 50 ms": [random.Random(1).choice([8, 16, 25, 33, 50]) for _ in range(97)],
    "un arrêt de 200 ms toutes les 0,7 s": [16.67] * 30 + [200],
    "10 images par seconde": [100],
}


def play(job: tuple[str, list[str], list[str]], game: Path, folder: Path) -> list[dict]:
    name, options, arguments = job
    out = folder / f"{name}.jsonl"
    done = subprocess.run(["timeout", "300", "godot", "--headless", "--path", str(game), *options, "res://essais/ecrans.tscn", "--", f"sortie={out}", *arguments], capture_output=True, text=True)
    if done.returncode or "SCRIPT ERROR" in done.stderr:
        sys.exit(f"{name} : {done.stdout}{done.stderr}")
    return [json.loads(line) for line in out.read_text().splitlines()]


def gaps(rows: list[dict], reference: list[dict]) -> dict[str, float]:
    """The widest gap in % for each measure, over the cases that have it."""
    found = {}
    for measure in MEASURES:
        by_case = []
        for case in CASES:
            now = [r[measure] for r in rows if r["cas"] == case and r[measure]]
            then = [r[measure] for r in reference if r["cas"] == case and r[measure]]
            if now and then:
                by_case.append(100 * (mean(now) / mean(then) - 1))
        found[measure] = max(by_case, key=abs)
    return found


def show(name: str, rows: list[dict], reference: list[dict]) -> None:
    found = gaps(rows, reference)
    mark = " <- plus de 3 %" if max(map(abs, found.values())) > LIMIT_PERCENT else ""
    print(f"| {name} | " + " | ".join(f"{found[m]:+.1f} %".replace(".", ",") for m in MEASURES) + f" |{mark}", flush=True)


def measure(folder: Path) -> None:
    game = folder / "jeu"
    shutil.rmtree(game, ignore_errors=True)
    shutil.copytree(GAME, game)
    (game / "override.cfg").write_text("[threading]\nworker_pool/max_threads=1\n")
    jobs = {}
    for rhythm, lengths in RHYTHMS.items():
        for case in reversed(CASES):
            jobs[rhythm, case] = (f"{rhythm}_{case}", [], ["rythme=" + ",".join(map(str, lengths)), "largeurs=390", "unites=part", "phases=2", f"cas={case}"])
    for rate in (15, 30, 60, 120):
        for width in (360, 390, 430):
            jobs[rate, width] = (f"{rate}_{width}", ["--fixed-fps", str(rate)], [f"images={rate}", f"largeurs={width}"])
    with ThreadPoolExecutor(PROGRAMS) as pool:
        results = dict(zip(jobs, pool.map(lambda job: play(job, game, folder), jobs.values())))
    reference = [r for r in results[60, 390] if r["unite"] == "part"]
    print("Le plus grand écart des cinq cas, contre 390 de large à 60 images par seconde\n| Écran, images | Vitesse max | Distance | Chrono sur 30 m |\n|---|---|---|---|")
    for unit in ("part", "pixels"):
        for rate in (15, 30, 60, 120):
            for width in (360, 390, 430):
                show(f"{unit}, {width}, {rate}/s", [r for r in results[rate, width] if r["unite"] == unit], reference)
    for rhythm in RHYTHMS:
        show(rhythm, [r for case in CASES for r in results[rhythm, case]], reference)
    wall = {k: [r["chrono_mur"] for r in rows if r["cas"] == "dix gestes" and r["unite"] == "part"] for k, rows in results.items()}
    game_s = {k: [r["chrono"] for r in rows if r["cas"] == "dix gestes" and r["unite"] == "part"] for k, rows in results.items()}
    print("\nDix gestes, 30 m : chrono du jeu, puis temps réel")
    for key in [(60, 390), (15, 390)] + [(rhythm, "dix gestes") for rhythm in RHYTHMS]:
        print(f"{key[0]} : {mean(game_s[key]):.2f} s, {mean(wall[key]):.2f} s")


def compute(images: list[tuple[float, int]]) -> list[float]:
    """The rolling of bille.gd with the values of conduite.tres, straight on: (pixels received, physics steps) of each image -> speed after each step."""
    settings = dict(line.split(" = ") for line in (GAME / "bille/conduite.tres").read_text().splitlines() if " = " in line)
    push, direct, spread, drag, brake = (float(settings[k]) for k in ("push_mps_per_pixel", "push_direct_part", "push_spread_s", "drag_per_s", "rolling_brake_mps2"))
    step, speed, coming, waiting, speeds = 1 / 120, 0.0, 0.0, 0.0, []
    for pixels, steps in images:
        waiting += pixels
        for _ in range(steps):
            given, waiting = waiting * push, 0.0
            coming += given * (1 - direct)
            taken = coming * (1 - math.exp(-step / spread))
            coming -= taken
            speed = max(0.0, (speed + taken + given * direct) * math.exp(-drag * step) - brake * step)
            speeds.append(speed)
    return speeds


def browse(name: str, address: str, folder: Path) -> str:
    """The gesture of the developer's script: 200 px in 8 moves of 40 ms, each one waiting for the page, speed read 600 ms later."""
    from navigateur import Phone, sync_playwright
    with sync_playwright() as playwright:
        phone = Phone(playwright, address, folder, name)
        phone.wait(1500)
        first = phone.page.evaluate("etats.length")
        begun_ms = phone.page.evaluate("performance.now()")
        phone.touch("Start", (0, 195, 450))
        for step in range(1, 9):
            phone.touch("Move", (0, 195, 450 - 25 * step))
            phone.wait(40)
        phone.touch("End")
        ended_ms = phone.page.evaluate("performance.now()")
        phone.wait(600)
        states = phone.page.evaluate("etats").__getitem__(slice(first - 1, None))
        phone.browser.close()
    read = math.hypot(states[-1][4], states[-1][5])
    images = [(before[9] - after[9], len(after[10])) for before, after in zip(states, states[1:])]
    real_s = (states[-1][0] - states[0][0]) / 1000
    steps = sum(n for _, n in images)
    computed = compute(images)[-1]
    return (f"| {name} | {len(images) / real_s:.0f} | {(ended_ms - begun_ms) / 1000:.1f} s | {sum(p for p, _ in images):.0f} px | {100 * steps / 120 / real_s:.0f} % "
            f"| {read:.2f} m/s | {computed:.2f} m/s |")


def browsers(folder: Path) -> None:
    import navigateur
    web = navigateur.export(folder)
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(navigateur.QuietHandler, directory=str(web)))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    page = f"http://127.0.0.1:{server.server_port}/index.html"
    print("| Navigateur | Images par seconde | Durée du geste | Reçu | Vitesse du jeu | Vitesse lue | Recalculée |\n|---|---|---|---|---|---|---|")
    with ThreadPoolExecutor(3) as pool:
        for line in pool.map(lambda i: browse(f"{'dessin 3D' if i < 3 else 'sans dessin'} {i % 3 + 1}", page + ("?dessin" if i < 3 else ""), folder), range(6)):
            print(line, flush=True)


if __name__ == "__main__":
    target = Path(sys.argv[1]).resolve()
    target.mkdir(parents=True, exist_ok=True)
    browsers(target) if "navigateur" in sys.argv[2:] else measure(target)
