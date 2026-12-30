# Turns, folds and unfolds the phone in the middle of a game, then with a sheet open, on the level and on the island: the game goes on, its clock too, and fills the page.
# Also looks at what is told to the site: the rate of the screen, and the smooth edges that are cut when the game is too slow, which it is made to be for a moment.
# Side effects: disk (DOSSIER, temporary), processes. From the root: python -m espace.developpeur.navigateur_tourner DOSSIER
import sys
import time
from pathlib import Path

from playwright.sync_api import sync_playwright

from espace.developpeur.copie_page import serve_copy
from espace.developpeur.navigateur_partie import LEVEL
from outils import jeu as tool

UPRIGHT, TURNED, UNFOLDED, FOLDED = (390, 844), (844, 390), (932, 516), (344, 882)
WAIT_MS = 120_000


def main() -> None:
    folder = Path(sys.argv[1]).resolve()
    folder.mkdir(parents=True, exist_ok=True)
    problems = []

    def check(is_true: bool, rule: str) -> None:
        print(f"{'oui' if is_true else 'NON'} : {rule}", flush=True)
        if not is_true:
            problems.append(rule)

    with serve_copy(scale=0.4, level=LEVEL) as url, sync_playwright() as playwright:
        browser = playwright.chromium.launch(executable_path="/usr/bin/chromium", args=tool.BROWSER_ARGUMENTS)
        context = browser.new_context(viewport={"width": UPRIGHT[0], "height": UPRIGHT[1]}, has_touch=True, is_mobile=True)
        context.add_init_script("window.recus = []; addEventListener('message', e => e.data.uraviton && recus.push(e.data.uraviton))")
        page = context.new_page()
        page.on("pageerror", lambda error: problems.append(f"page : {error}"))
        page.on("console", lambda line: problems.append(f"console : {line.text[:200]}") if line.type == "error" else None)
        page.goto(url + "?1")  # the first day, the workshop is closed
        cdp = context.new_cdp_session(page)
        page.wait_for_function("window.accueil && accueil.is_home && accueil.is_ready", timeout=tool.READY_TIMEOUT_MS)

        def read(what: str):
            return page.evaluate(f"accueil.{what}")

        def touch(kind: str, *place: float) -> None:
            cdp.send("Input.dispatchTouchEvent", {"type": f"touch{kind}", "touchPoints": [{"x": place[0], "y": place[1]}] if place else []})

        def tap(name: str) -> None:
            x, y = read(f"zones.{name}")
            size = page.viewport_size
            touch("Start", x * size["width"], y * size["height"])
            page.wait_for_timeout(60)
            touch("End")

        def wait(what: str) -> None:
            page.wait_for_function(what, timeout=WAIT_MS)

        def count(kind: str) -> int:
            return page.evaluate(f"recus.filter(e => e.kind === '{kind}').length")

        def turn(size: tuple[int, int], name: str) -> None:
            page.set_viewport_size({"width": size[0], "height": size[1]})
            page.wait_for_timeout(2500)
            page.screenshot(path=folder / f"{name}_{size[0]}x{size[1]}.png")
            canvas = page.evaluate("(() => { const box = document.querySelector('canvas').getBoundingClientRect(); return [box.width, box.height] })()")
            check(max(abs(a - b) for a, b in zip(canvas, size)) <= 1, f"{name} : le jeu remplit {size} ({canvas})")

        def push(way: float) -> None:
            size = page.viewport_size
            x, y = size["width"] / 2, size["height"] / 2
            touch("Start", x, y)
            for step in (1, 2):
                touch("Move", x, y - way * step / 2)
                page.wait_for_timeout(30)
            touch("End")

        try:
            wait("recus.filter(e => e.kind === 'pret').length >= 2")
            print("second « pret » :", page.evaluate("recus.filter(e => e.kind === 'pret')[1]"))
            print("lissage :", read("smoothing"), "; msaa_3d :", read("msaa"))
            tap("atelier")
            wait("accueil.has_sheet && accueil.is_still")
            for size in (UNFOLDED, FOLDED, UPRIGHT):
                turn(size, "atelier")
                check(read("place") == "atelier" and read("has_sheet"), "la feuille reste ouverte")
            tap("atelier_retour")
            wait("accueil.place === '' && accueil.is_still")
            turn(UNFOLDED, "ile")
            tap("jouer")
            wait("accueil.has_sheet && accueil.is_still")
            page.wait_for_timeout(500)
            tap("ilot_jouer")
            wait("!accueil.is_home && !accueil.is_loading")
            push(20)
            wait("accueil.time_s > 0")
            before = 0.0
            for size in (UPRIGHT, TURNED, FOLDED, UNFOLDED):
                turn(size, "niveau")
                time_s = read("time_s")
                check(count("debut") == 1 and count("abandon") == 0 and time_s > before, f"la partie et le chrono continuent ({before:.2f} puis {time_s:.2f} s)")
                before = time_s
            page.evaluate("window.lent = true")
            limit_s = time.monotonic() + 60
            while read("smoothing") != "NONE" and time.monotonic() < limit_s:
                page.wait_for_timeout(500)
            gaps = page.evaluate("images.slice(-40).map((image, i, all) => i ? Math.round(image[0] - all[i - 1][0]) : 0)")
            print("ms entre les dernières images :", gaps[1:])
            check(read("smoothing") == "NONE" and read("msaa") == 0, "trop lent : les bords ne sont plus lissés")
            page.evaluate("window.lent = false")
            print("dit au site :", page.evaluate("recus.filter(e => e.kind === 'images' && 'x' in e)"))
            page.evaluate("window.sans_3d = true")
            push(40)
            limit_s = time.monotonic() + 90
            while count("reussite") < 1 and time.monotonic() < limit_s:
                push(120)
                page.wait_for_timeout(100)
            wait("accueil.has_sheet")
            page.evaluate("window.sans_3d = false")
            for size in (UPRIGHT, UNFOLDED):
                turn(size, "fin")
                check(read("has_sheet"), "la feuille de fin reste")
            tap("fin_recommencer")
            wait("recus.filter(e => e.kind === 'debut').length >= 2")
            check(page.evaluate("recus.filter(e => e.kind === 'images' && 'x' in e).length") == 1 and read("smoothing") == "NONE", "coupé une seule fois, jamais rallumé")
        except Exception as error:  # the pictures tell the rest
            problems.append(f"{type(error).__name__} : {error} ; {page.evaluate('JSON.stringify(window.accueil)')}")
            print(problems[-1], flush=True)  # the picture may fail too, and hide this
            page.screenshot(path=folder / "echec.png", timeout=WAIT_MS)
        finally:
            browser.close()
    if problems:
        raise SystemExit("\n".join(problems))


if __name__ == "__main__":
    main()
