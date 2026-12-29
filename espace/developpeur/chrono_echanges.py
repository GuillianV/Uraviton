# Times what the player waits for, on the real first level, in a phone browser with real touches: the opening, « Jouer » when the level is ready behind the island,
# « Jouer » tapped as soon as the sheet hears it, the return to the island, « Jouer » again. Each version of the game is exported with the probe (sondes/page.gd).
# Without a graphics card, each picture is slow: compare two versions, do not read the numbers as those of a phone. frein: slows the processor down that many times. sans_3d: only the interface is drawn, what is left is the work of the processor.
# Side effects: disk (temporary), processes. From the root: python -m espace.developpeur.chrono_echanges [essais=3] [frein=1] [sans_3d=1] DOSSIER_DU_JEU...
import statistics
import sys
from pathlib import Path

from playwright.sync_api import Page, sync_playwright

from espace.developpeur.copie_page import serve_copy
from outils import jeu as tool

SIZE = (390, 844)
WAIT_MS = 60_000
AFTER_MS = 4000  # watched after each tap
FROZEN_MS = 250.0


def read_wait(page: Page, tapped_ms: float, is_home: bool) -> dict[str, float]:
    """In ms after the finger left. Each line of images is written just after its picture is drawn."""
    images = [image for image in page.evaluate("images") if image[0] > tapped_ms - 2000]
    shown = {}
    for image in images:
        if image[0] < tapped_ms:
            continue
        if image[3] or image[1] == is_home:
            shown.setdefault("réponse", image[0] - tapped_ms)
        if image[1] == is_home:
            shown.setdefault("scène", image[0] - tapped_ms)
            if not image[3]:
                shown.setdefault("sans écran", image[0] - tapped_ms)
            if image[2]:
                shown.setdefault("niveau prêt", image[0] - tapped_ms)
    gaps = [(b[0] - a[0], b[0] - tapped_ms) for a, b in zip(images, images[1:]) if b[0] > tapped_ms]
    shown["plus longue image"] = max(gap for gap, _ in gaps)
    shown["fin du dernier gel"] = max((end for gap, end in gaps if gap > FROZEN_MS), default=0.0)
    return shown


def time_once(page: Page, url: str) -> dict[str, dict[str, float]]:
    cdp = page.context.new_cdp_session(page)

    def wait(what: str) -> None:
        page.wait_for_function(what, timeout=WAIT_MS)

    def tap(name: str) -> float:
        x, y = page.evaluate(f"accueil.zones.{name}")
        cdp.send("Input.dispatchTouchEvent", {"type": "touchStart", "touchPoints": [{"x": x * SIZE[0], "y": y * SIZE[1]}]})
        page.wait_for_timeout(60)
        cdp.send("Input.dispatchTouchEvent", {"type": "touchEnd", "touchPoints": []})
        return page.evaluate("leve")

    def play(is_hurried: bool) -> dict[str, float]:
        tap("jouer")
        if is_hurried:
            page.wait_for_timeout(200)
            tap("son")  # anywhere: goes past the ball that rolls
        wait("accueil.has_sheet")
        if not is_hurried:
            wait("accueil.is_still && accueil.is_ready")
            page.wait_for_timeout(500)
        before = page.evaluate("images.length")
        tapped_ms = tap("ilot_jouer")
        while is_hurried:  # the sheet is deaf while it rises
            page.wait_for_timeout(150)
            if page.evaluate(f"images.slice({before}).some(image => !image[1] || image[3]) || performance.now() - images.at(-1)[0] > 300"):
                break
            tapped_ms = tap("ilot_jouer")
        wait("!accueil.is_home && !accueil.is_loading")
        page.wait_for_timeout(AFTER_MS)
        return read_wait(page, tapped_ms, False)

    def open_page() -> dict[str, float]:
        page.goto(url)
        wait("window.accueil && accueil.is_home")
        return {}

    waits = {}
    open_page()
    wait("accueil.is_ready")
    page.wait_for_timeout(500)
    images = page.evaluate("images")
    waits["ouverture"] = {"île": images[0][0], "niveau prêt": next(image[0] for image in images if image[2]), "plus longue image": max(b[0] - a[0] for a, b in zip(images, images[1:]))}
    waits["jouer, prêt"] = play(False)
    page.evaluate("window.au_mat = true")
    wait("accueil.has_sheet")
    page.evaluate("window.au_mat = false")
    page.wait_for_timeout(2500)  # the sheet hears nothing at first
    tapped_ms = tap("fin_retour")
    wait("accueil.is_home && accueil.is_ready && !accueil.is_loading")
    page.wait_for_timeout(AFTER_MS)
    waits["retour"] = read_wait(page, tapped_ms, True)
    waits["jouer encore"] = play(False)
    open_page()
    waits["jouer, pressé"] = play(True)
    return waits


def main() -> None:
    options = dict(argument.split("=") for argument in sys.argv[1:] if "=" in argument)
    for folder in [argument for argument in sys.argv[1:] if "=" not in argument]:
        tries = []
        with serve_copy(scale=0.2, game_dir=Path(folder)) as url, sync_playwright() as playwright:
            for _ in range(int(options.get("essais", 3))):
                browser = playwright.chromium.launch(executable_path="/usr/bin/chromium", args=tool.BROWSER_ARGUMENTS)
                page = browser.new_context(viewport={"width": SIZE[0], "height": SIZE[1]}, has_touch=True, is_mobile=True).new_page()
                page.add_init_script("addEventListener('touchend', () => { window.leve = performance.now() }, true)")
                page.add_init_script(f"window.sans_3d = {'true' if 'sans_3d' in options else 'false'}")
                page.context.new_cdp_session(page).send("Emulation.setCPUThrottlingRate", {"rate": float(options.get("frein", 1))})
                tries.append(time_once(page, url))
                browser.close()
        print(f"\n{folder}, {len(tries)} essais, médiane (la plus haute), en ms")
        for moment in tries[0]:
            values = {name: [one[moment][name] for one in tries if name in one[moment]] for name in tries[0][moment]}
            print(f"  {moment} : " + " ; ".join(f"{name} {statistics.median(found):.0f} ({max(found):.0f})" for name, found in values.items()), flush=True)


if __name__ == "__main__":
    main()
