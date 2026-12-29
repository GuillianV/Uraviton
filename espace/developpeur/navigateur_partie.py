# Plays a whole game in a phone browser with real touches, at two sizes: falls, reaches the finish, starts again from the result, then while playing.
# On a copy of the game whose first level is short and straight, so that slides are enough; with "vrai", only opens the real first level.
# Side effects: disk (DOSSIER), processes. From the root: python -m espace.developpeur.navigateur_partie DOSSIER [vrai]
import functools
import http.server
import json
import shutil
import sys
import tempfile
import threading
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from playwright.sync_api import sync_playwright

from outils import jeu as tool

SIZES = [(390, 665), (390, 844)]
WAIT_MS = 15_000
PLAY_S = 40
LEVEL = {"nom": "essai droit", "numero": 1, "chemins": [{"nom": "principal", "points": [
    {"en": [0, 0, 6], "largeur": 5, "matiere": "herbe"},
    {"nom": "depart", "en": [0, 0, 0], "role": "depart"},
    {"nom": "relais", "en": [0, 0, -5], "role": "relais"},
    {"nom": "arrivee", "en": [0, 0, -12], "role": "arrivee"},
    {"en": [0, 0, -20]},
]}]}


def play(url: str, folder: Path, size: tuple[int, int], *, is_real: bool) -> list[str]:
    width, height = size
    title, problems = f"{width}x{height}", []
    begun_s = time.monotonic()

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
        page.goto(url)
        cdp = page.context.new_cdp_session(page)

        def touch(kind: str, x: float = 0, y: float = 0) -> None:
            cdp.send("Input.dispatchTouchEvent", {"type": f"touch{kind}", "touchPoints": [] if kind == "End" else [{"x": x, "y": y}]})

        def slide(start: tuple[float, float], end: tuple[float, float]) -> None:
            touch("Start", *start)
            for step in range(1, 3):
                touch("Move", *(a + (b - a) * step / 2 for a, b in zip(start, end)))
                page.wait_for_timeout(30)
            touch("End")

        def tap(x: float, y: float) -> None:
            touch("Start", x, y)
            page.wait_for_timeout(80)
            touch("End")

        def count(kind: str) -> int:
            return page.evaluate(f"recus.filter(e => e.kind === '{kind}').length")

        def wait(kind: str, number: int) -> None:
            page.wait_for_function(f"recus.filter(e => e.kind === '{kind}').length >= {number}", timeout=WAIT_MS)

        def picture(name: str) -> None:
            frames = page.evaluate("new Promise(done => { const from = performance.now(); let n = 0; const tick = () => performance.now() - from > 1000 ? done(n) : (n++, requestAnimationFrame(tick)); tick() })")
            print(f"{title} | {time.monotonic() - begun_s:.0f} s : {name}, {frames} images par seconde", flush=True)
            page.screenshot(path=folder / f"{title}_{name}.png")

        try:
            page.wait_for_function("recus.some(e => e.kind === 'debut')", timeout=tool.READY_TIMEOUT_MS)
            page.wait_for_timeout(1500)
            picture("1_depart")
            check(page.evaluate("recus.find(e => e.kind === 'debut').niveau") == 1, "le lien s'ouvre sur le niveau 1")
            if is_real:
                return [f"{title} : {problem}" for problem in problems]
            while count("chute") < 1:
                slide((120, height * 0.6), (300, height * 0.6))
                page.wait_for_timeout(100)
            page.wait_for_timeout(700)
            picture("2_apres_chute")
            limit_s = time.monotonic() + PLAY_S
            while count("reussite") < 1 and time.monotonic() < limit_s:
                slide((195, height * 0.75), (195, height * 0.45))
                page.wait_for_timeout(100)
            wait("reussite", 1)
            page.wait_for_timeout(500)
            picture("3_arrivee")
            page.wait_for_timeout(1500)
            picture("4_resultat")
            print(f"{title} | place : {page.evaluate('recus.filter(e => e.kind === `trace` && e.poses.length).at(-1)?.poses.slice(-11)')}", flush=True)
            print(f"{title} | journal : {json.dumps(page.evaluate('recus.filter(e => [`debut`, `chute`, `reussite`, `abandon`].includes(e.kind))'))}", flush=True)
            falls = count("chute")
            tap(195, height - 60)
            wait("debut", 2)
            page.wait_for_timeout(800)
            picture("5_recommence")
            check(count("abandon") == 0 and count("chute") == falls and count("reussite") == 1, "un appui sur le résultat recommence, sans « abandon », et rien n'est tombé")
            slide((195, height * 0.75), (195, height * 0.45))
            page.wait_for_timeout(800)
            picture("6_en_jeu")
            tap(352, 38)
            wait("debut", 3)
            page.wait_for_timeout(500)
            picture("7_recommence_en_jeu")
            check(count("abandon") == 1, "un appui en jeu recommence, avec un « abandon »")
        except Exception as error:  # the pictures tell the rest
            picture("echec")
            problems.append(f"{type(error).__name__} : {error}")
        finally:
            browser.close()
    return [f"{title} : {problem}" for problem in problems]


def main() -> None:
    folder, is_real = Path(sys.argv[1]).resolve(), "vrai" in sys.argv[2:]
    folder.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as temporary:
        copy, web = Path(temporary) / "jeu", Path(temporary) / "web"
        web.mkdir()
        shutil.copytree(tool.GAME_DIR, copy)
        if not is_real:
            (copy / "niveaux" / "tutoriel.json").write_text(json.dumps(LEVEL))
        # Without a graphics card the game runs in slow motion: a coarser 3D picture, the same screens.
        settings = copy / "project.godot"
        settings.write_text(settings.read_text().replace("[rendering]\n", "[rendering]\nscaling_3d/scale=0.4\n"))
        code, output = tool.run_godot("--export-release", "Web", str(web / "index.html"), game_dir=copy)
        if code or tool.find_error_lines(output):
            raise SystemExit("l'export a échoué :\n" + output[-3000:])
        server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(tool.QuietHandler, directory=web))
        threading.Thread(target=server.serve_forever, daemon=True).start()
        url = f"http://127.0.0.1:{server.server_port}/index.html"
        with ThreadPoolExecutor() as pool:
            problems = [problem for found in pool.map(lambda size: play(url, folder, size, is_real=is_real), SIZES) for problem in found]
    if problems:
        raise SystemExit("\n".join(problems))


if __name__ == "__main__":
    main()
