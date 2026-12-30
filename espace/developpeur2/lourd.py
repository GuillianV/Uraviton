# The longest picture at each moment of the game, the first time, in a browser, and the time to load. Two new pages: « neuf », an empty memory from the first « Jouer » to the second; « habitué », who has balls and opens the sheets at once.
# Times are those of a processor that draws, not of a phone; the programs built do not depend on the machine.
# Side effects: disk (temporary folder, DOSSIER for the pictures), processes. From the root: python -m outils.pc python -m espace.developpeur2.lourd DOSSIER [sans=STEP,STEP] [images=NAME] JEU...   (a folder « jeu » in a folder with its name; about 1 min each)
import shutil
import statistics
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from playwright.sync_api import sync_playwright

from espace.developpeur import copie_page
from outils import jeu as tool

HOOK = "window.programs = []; const link = WebGL2RenderingContext.prototype.linkProgram; WebGL2RenderingContext.prototype.linkProgram = function (...a) { programs.push(performance.now()); return link.apply(this, a) }"
SIZE = (360, 614)
AFTER_MS = 1200
WAYS = {
    "neuf": ("", ["rien", "carte", "jouer", "choc", "relais", "chute", "recommencer", "au_pied", "mat", "rejouer", "au_pied", "mat", "retour", "atelier", "boule", "ferme", "arbre", "detail", "ferme", "carte", "jouer", "recommencer"]),
    "habitué": ("?1", ["rien", "atelier", "boule", "ferme", "arbre", "detail", "ferme", "carte", "jouer"]),
}


SKIPPED = next((word[5:].split(",") for word in sys.argv if word.startswith("sans=")), [])

PICTURED = next((word[7:].split(",") for word in sys.argv if word.startswith("images=")), [])


def play(url: str, name: str, way: str, folder: Path) -> None:
    query, steps = WAYS[way]
    steps = [step for step in steps if step not in SKIPPED]
    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(executable_path="/usr/bin/chromium", args=tool.BROWSER_ARGUMENTS)
        page = browser.new_context(viewport={"width": SIZE[0], "height": SIZE[1]}, has_touch=True, is_mobile=True).new_page()
        page.add_init_script(HOOK)
        page.on("console", lambda line: print("    console :", line.text[:300]) if line.type == "error" else None)
        page.goto(url + query)
        # Playable: the island is seen, without the loading screen
        page.wait_for_function("window.accueil && accueil.is_home && images.some(i => i[1] && !i[3])", timeout=25_000)
        shown = page.evaluate("images.find(i => i[1] && !i[3])[0]")
        page.wait_for_function("accueil.is_ready && !accueil.is_loading", timeout=25_000)
        print(f"{name}, {way} : île montrée à {shown / 1000:.1f} s, niveau prêt à {page.evaluate('images.find(i => i[2])[0]') / 1000:.1f} s", flush=True)
        times = page.evaluate("images.filter(i => i[1] && !i[3]).map(i => i[0])")
        print(f"    {way:8} pire image de l'île jusque-là : {max([b - a for a, b in zip(times, times[1:])] or [0]):.0f} ms", flush=True)
        page.wait_for_timeout(1000)
        for number, step in enumerate(steps):
            page.evaluate(f"window.fait = 0; window.fais = '{step}'")
            page.wait_for_function("window.fait > 0", timeout=15_000)
            page.wait_for_function("images.filter(i => i[0] > fait).length > 10", timeout=25_000)  # a long stop is over
            page.wait_for_function("!accueil.is_loading && performance.now() - images.at(-1)[0] < 500", timeout=25_000)
            page.wait_for_timeout(AFTER_MS)
            began, images, built = page.evaluate("[fait, images.filter(i => i[0] > fait - 500), programs.filter(at => at >= fait).length]")
            hidden = [i[0] for i in images if i[0] >= began and i[3]]
            # Under the loading screen a stop is allowed: only what comes before it and after it counts
            gaps = sorted(((b[0] - a[0], a[0] - began) for a, b in zip(images, images[1:]) if b[0] > began and a[0] < began + AFTER_MS + sum(hidden[-1:]) - (began if hidden else 0) and not (a[3] and b[3])), reverse=True) + [(0, 0)]
            screen = f" ; écran de chargement {(hidden[-1] - began) / 1000:.1f} s" if hidden else ""
            print(f"    {way:8} {step:12} pire {gaps[0][0]:5.0f} ms (à {gaps[0][1]:.0f}), puis {gaps[1][0]:.0f}, médiane {statistics.median(g for g, _ in gaps):.0f} ; programmes {built}{screen}", flush=True)
            if name in PICTURED:
                page.screenshot(path=folder / f"{name}_{way}_{number:02}_{step}.png")
        browser.close()


def main() -> None:
    folder = Path(sys.argv[1]).resolve()
    folder.mkdir(parents=True, exist_ok=True)
    for game in [word for word in sys.argv[2:] if "=" not in word]:
        name = Path(game).resolve().parent.name
        with tempfile.TemporaryDirectory() as temporary:
            copy = Path(temporary) / "jeu"
            shutil.copytree(game, copy)
            shutil.copy("espace/developpeur2/lourd_page.gd", copy)
            settings = copy / "project.godot"
            settings.write_text(settings.read_text().replace("[autoload]\n", '[autoload]\nHeavyWatch="*res://lourd_page.gd"\n'))
            with copie_page.serve_copy(scale=0.1, game_dir=copy) as url:
                print(f"{name} : exporté", flush=True)
                with ThreadPoolExecutor() as pool:  # both at once: the same load for each version
                    for done in [pool.submit(play, url, name, way, folder) for way in WAYS if way not in SKIPPED]:
                        done.result()


if __name__ == "__main__":
    main()
