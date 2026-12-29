# Plays the home island in a phone browser with real touches, at three sizes and both stages: each place and back, a slide, « Jouer » skipped then whole, the level.
# On a copy of the game that opens on the island. Side effects: disk (DOSSIER, temporary), processes. From the root: python -m espace.developpeur.navigateur_accueil DOSSIER [390x844:0 ...]
import functools
import http.server
import shutil
import sys
import tempfile
import threading
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image
from playwright.sync_api import sync_playwright

from outils import jeu as tool

CASES = [f"{size}:{stage}" for size in ("390x844", "390x665", "360x640") for stage in (0, 1)]
PROBE = Path("espace/developpeur/sondes/accueil_page.gd")
SCENE = '[gd_scene format=3]\n[ext_resource type="Script" path="res://accueil_page.gd" id="t"]\n[node name="Essai" type="Node"]\nscript = ExtResource("t")\n'
WAIT_MS = 30_000
AT_ONCE = 3


def play(url: str, folder: Path, case: str) -> list[str]:
    size, stage = case.split(":")
    width, height = map(int, size.split("x"))
    title, problems, pictures = f"{size}_etape{stage}", [], []

    def check(is_true: bool, rule: str) -> None:
        print(f"{title} | {'oui' if is_true else 'NON'} : {rule}", flush=True)
        if not is_true:
            problems.append(rule)

    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(executable_path="/usr/bin/chromium", args=tool.BROWSER_ARGUMENTS)
        page = browser.new_context(viewport={"width": width, "height": height}, has_touch=True, is_mobile=True).new_page()
        page.on("pageerror", lambda error: problems.append(f"page : {error}"))
        page.on("console", lambda line: problems.append(f"console : {line.text[:200]}") if line.type == "error" else None)
        page.add_init_script("window.recus = []; addEventListener('message', e => e.data.uraviton && recus.push(e.data.uraviton))")
        page.goto(f"{url}?{stage}")
        cdp = page.context.new_cdp_session(page)

        def touch(kind: str, *place: float) -> None:
            cdp.send("Input.dispatchTouchEvent", {"type": f"touch{kind}", "touchPoints": [{"x": place[0], "y": place[1]}] if place else []})

        def tap(name: str) -> None:
            x, y = page.evaluate(f"accueil.zones.{name}") if name else (0.5, 0.5)
            touch("Start", x * width, y * height)
            page.wait_for_timeout(60)
            touch("End")

        def wait(what: str) -> None:
            page.wait_for_function(what, timeout=WAIT_MS)

        def picture(name: str) -> None:
            path = folder / f"{title}_{len(pictures) + 1}_{name}.png"
            page.screenshot(path=path)
            pictures.append(path)

        try:
            begun_s = time.monotonic()
            page.wait_for_function("window.accueil && accueil.is_home", timeout=tool.READY_TIMEOUT_MS)
            wait("accueil.is_ready")
            print(f"{title} | niveau prêt derrière l'accueil après {time.monotonic() - begun_s:.0f} s", flush=True)
            picture("ile")
            for name in ("atelier", "arbre", "ilot"):
                tap(name)
                wait(f"accueil.place === '{name}' && accueil.has_sheet && accueil.is_still")
                page.wait_for_timeout(500)
                picture(name)
                tap(f"{name}_retour")
                wait("accueil.place === '' && accueil.is_still")
                page.wait_for_timeout(300)
            before = page.evaluate("accueil.ball")
            touch("Start", width * 0.5, height * 0.65)
            for step in range(1, 7):
                touch("Move", width * 0.5 + 15 * step, height * 0.65 + 8 * step)
                page.wait_for_timeout(30)
            touch("End")
            page.wait_for_timeout(300)
            wait("accueil.is_still")
            after = page.evaluate("accueil.ball")
            check(abs(after[0] - before[0]) + abs(after[1] - before[1]) > 0.3 and page.evaluate("accueil.place") == "", f"un doigt qui glisse promène la boule ({before} puis {after})")
            picture("glisse")
            tap("jouer")
            wait("accueil.place === 'ilot'")
            check(1 <= page.evaluate("accueil.way_s") <= 2 and not page.evaluate("accueil.has_sheet"), "« Jouer » : la boule roule, pas encore de feuille")
            tap("")
            wait("accueil.has_sheet && accueil.is_still")
            check(page.evaluate("accueil.way_s") < 0.5, "un appui passe")
            tap("ilot_retour")
            wait("accueil.place === '' && accueil.is_still")
            tap("jouer")
            wait("accueil.place === 'ilot'")
            page.wait_for_timeout(500)
            picture("roule")
            wait("accueil.has_sheet && accueil.is_still")
            page.wait_for_timeout(500)
            picture("feuille")
            tap("ilot_jouer")
            wait("!accueil.is_home && recus.some(e => e.kind === 'debut')")
            for _ in range(3):
                touch("Start", width / 2, height * 0.75)
                for step in range(1, 4):
                    touch("Move", width / 2, height * (0.75 - 0.1 * step))
                    page.wait_for_timeout(30)
                touch("End")
            page.wait_for_timeout(1200)
            picture("niveau")
            check(page.evaluate("recus.filter(e => e.kind === 'debut').length") == 1, "le niveau a commencé, une seule fois")
        except Exception as error:  # the pictures tell the rest
            picture("echec")
            problems.append(f"{type(error).__name__} : {error} ; {page.evaluate('JSON.stringify(window.accueil)')}")
        finally:
            browser.close()
    images = [Image.open(path).convert("RGB") for path in pictures]
    sheet = Image.new("RGB", (sum(image.width + 8 for image in images), height), "white")
    left = 0
    for image in images:
        sheet.paste(image, (left, 0))
        left += image.width + 8
    sheet.save(folder / f"{title}.png")
    return [f"{title} : {problem}" for problem in problems]


def main() -> None:
    folder, cases = Path(sys.argv[1]).resolve(), sys.argv[2:] or CASES
    folder.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as temporary:
        copy, web = Path(temporary) / "jeu", Path(temporary) / "web"
        web.mkdir()
        shutil.copytree(tool.GAME_DIR, copy)
        shutil.copy(PROBE, copy)
        (copy / "accueil_page.tscn").write_text(SCENE)
        settings = copy / "project.godot"  # without a graphics card, a coarser 3D picture
        settings.write_text(settings.read_text().replace("[rendering]\n", "[rendering]\nscaling_3d/scale=0.6\n").replace('"res://principal.tscn"', '"res://accueil_page.tscn"'))
        code, output = tool.run_godot("--export-release", "Web", str(web / "index.html"), game_dir=copy)
        if code or tool.find_error_lines(output):
            raise SystemExit("l'export a échoué :\n" + output[-3000:])
        server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(tool.QuietHandler, directory=web))
        threading.Thread(target=server.serve_forever, daemon=True).start()
        with ThreadPoolExecutor(AT_ONCE) as pool:
            problems = [problem for found in pool.map(lambda case: play(f"http://127.0.0.1:{server.server_port}/index.html", folder, case), cases) for problem in found]
    if problems:
        raise SystemExit("\n".join(problems))


if __name__ == "__main__":
    main()
