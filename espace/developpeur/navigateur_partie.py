# Plays a whole first visit in a phone browser with real touches, at three sizes: the island, the level, a fall, the mast, once more in one tap, back to the island,
# another ball, the level with it; then the page is closed and opened again, and everything must still be there.
# On a copy of the game that the page can watch (copie_page.py), whose first level is the first straight line of the real one, on its island, so that slides are enough; with "vrai", only opens the real first level from the island.
# Side effects: disk (DOSSIER, temporary), processes. From the root: python -m espace.developpeur.navigateur_partie DOSSIER [vrai] [932x516]
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image
from playwright.sync_api import Page, sync_playwright

from espace.developpeur.copie_page import serve_copy
from outils import jeu as tool

SIZES = [(390, 844), (360, 614), (932, 516)]
WAIT_MS = 30_000
PLAY_S = 90
KEEP_MS = 5000  # the browser writes its files a little after the game: navigateur_memoire.py looks at a page closed at once
LEVEL = {"nom": "essai droit", "numero": 1, "decor": "res://art/ile_vivante.tscn", "chemins": [{"nom": "principal", "points": [
    {"en": [0, 0, 16], "largeur": 10, "matiere": "herbe"},
    {"nom": "depart", "en": [0, 0, 10], "role": "depart"},
    {"nom": "relais", "en": [0, 0, 4], "role": "relais"},
    {"nom": "arrivee", "en": [0, 0, -6], "role": "arrivee"},
    {"en": [0, 0, -14], "matiere": "bois"},  # the island draws a path of four matters
    {"en": [0, 0, -17], "matiere": "quartz"},
    {"en": [0, 0, -20], "matiere": "plastique"},
    {"en": [0, 0, -23]},
]}]}


def play(url: str, folder: Path, size: tuple[int, int], *, is_real: bool) -> list[str]:
    width, height = size
    title, problems, pictures = f"{width}x{height}", [], []

    def check(is_true: bool, rule: str) -> None:
        print(f"{title} | {'oui' if is_true else 'NON'} : {rule}", flush=True)
        if not is_true:
            problems.append(rule)

    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(executable_path="/usr/bin/chromium", args=tool.BROWSER_ARGUMENTS)
        context = browser.new_context(viewport={"width": width, "height": height}, has_touch=True, is_mobile=True)
        context.add_init_script("window.recus = []; addEventListener('message', e => e.data.uraviton && recus.push(e.data.uraviton))")

        def open_page() -> Page:
            opened = context.new_page()
            opened.on("pageerror", lambda error: problems.append(f"page : {error}"))
            opened.on("console", lambda line: problems.append(f"console : {line.text[:200]}") if line.type == "error" else None)
            opened.goto(url)
            opened.wait_for_function("window.accueil && accueil.is_home && accueil.is_ready", timeout=tool.READY_TIMEOUT_MS)
            return opened

        def read(what: str):
            return page.evaluate(f"accueil.{what}")

        def touch(kind: str, *place: float) -> None:
            cdp.send("Input.dispatchTouchEvent", {"type": f"touch{kind}", "touchPoints": [{"x": place[0], "y": place[1]}] if place else []})

        def slide(start: tuple[float, float], end: tuple[float, float]) -> None:
            touch("Start", *start)
            for step in range(1, 3):
                touch("Move", *(a + (b - a) * step / 2 for a, b in zip(start, end)))
                page.wait_for_timeout(30)
            touch("End")

        def tap(name: str) -> None:
            x, y = read(f"zones.{name}")
            touch("Start", x * width, y * height)
            page.wait_for_timeout(60)
            touch("End")

        def wait(what: str) -> None:
            page.wait_for_function(what, timeout=WAIT_MS)

        def count(kind: str) -> int:
            return page.evaluate(f"recus.filter(e => e.kind === '{kind}').length")

        def wait_count(kind: str, number: int) -> None:
            wait(f"recus.filter(e => e.kind === '{kind}').length >= {number}")

        def picture(name: str) -> None:
            page.wait_for_timeout(700)
            path = folder / f"{title}_{len(pictures) + 1:02}_{name}.png"
            page.screenshot(path=path)
            pictures.append(path)

        def start_level(begun: int) -> None:
            tap("jouer")
            wait("accueil.has_sheet && accueil.is_still")
            page.wait_for_timeout(300)
            tap("ilot_jouer")
            if begun == 1:
                wait("images.some(image => image[3])")  # the screen may leave between two looks
                page.screenshot(path=folder / f"{title}_chargement.png")
            wait_count("debut", begun)
            wait("!accueil.is_home && !accueil.is_loading")

        def draw_3d(is_drawn: bool) -> None:
            page.evaluate(f"window.sans_3d = {'false' if is_drawn else 'true'}")

        def reach_mast(number: int) -> None:
            draw_3d(False)  # without a graphics card, too few pictures to push
            limit_s = time.monotonic() + PLAY_S
            while count("reussite") < number and time.monotonic() < limit_s:
                slide((width / 2, height * 0.75), (width / 2, height * 0.45))
                page.wait_for_timeout(100)
            wait_count("reussite", number)
            wait("accueil.has_sheet")
            draw_3d(True)
            page.wait_for_timeout(1500)  # the sheet hears nothing at first

        try:
            page = open_page()
            cdp = context.new_cdp_session(page)
            check(count("debut") == 0 and read("stage") == 0 and read("look") == "rouge", "le lien s'ouvre sur l'île du premier jour, boule rouge")
            picture("ile")
            tap("roue")
            page.wait_for_timeout(500)
            tap("son")
            wait("accueil.is_mute")
            picture("son_coupe")
            start_level(1)
            check(read("sound_off") and read("is_mute"), "le son coupé sur l'île l'est dans le niveau, icône comprise")
            picture("niveau")
            if is_real:
                return [f"{title} : {problem}" for problem in problems]
            tap("son")
            wait("!accueil.is_mute")
            check(not read("sound_off"), "l'icône du niveau suit")
            draw_3d(False)
            limit_s = time.monotonic() + PLAY_S
            while count("chute") < 1 and time.monotonic() < limit_s:
                slide((width * 0.1, height * 0.6), (width * 0.9, height * 0.6))
                page.wait_for_timeout(50)
            check(count("chute") >= 1, "une chute sur la pelouse")
            reach_mast(1)
            check(read("note") == [], "fin : pas de note au premier temps")
            first_s = read("time_s")
            picture("fin")
            falls = count("chute")
            tap("fin_recommencer")
            wait_count("debut", 2)
            check(not read("is_home") and not read("has_sheet") and count("abandon") == 0 and count("chute") == falls, "un appui recommence, sans repasser par l'île")
            picture("recommence")
            reach_mast(2)
            second_s = read("time_s")
            check(read("note")[0] == ("Nouveau record" if round(second_s, 2) < round(first_s, 2) else "Ton record"), f"fin : comparé au temps d'avant ({first_s:.2f} puis {second_s:.2f} s : {read('note')})")
            picture("fin_2")
            tap("fin_retour")
            begun_s = time.monotonic()
            wait("accueil.is_home")
            wait("accueil.is_ready")
            print(f"{title} | l'île est revenue et le niveau prêt derrière elle en {time.monotonic() - begun_s:.1f} s", flush=True)
            check(read("place") == "" and read("stage") == 1 and not read("sound_off") and not read("is_mute"), "Retour : l'île a grandi, le son est remis")
            picture("retour")
            tap("atelier")
            wait("accueil.has_sheet && accueil.is_still")
            page.wait_for_timeout(500)
            tap("boule_jaune")
            wait("accueil.look === 'jaune'")
            picture("atelier")
            tap("atelier_choisir")
            wait("accueil.ball_id === 'jaune'")
            tap("atelier_retour")
            wait("accueil.place === '' && accueil.is_still")
            picture("ile_jaune")
            start_level(3)
            check(read("look") == "jaune", "la boule choisie est celle du niveau")
            picture("niveau_jaune")
            tap("recommencer")
            wait_count("debut", 4)
            check(count("abandon") == 1, "recommencer en jouant : un « abandon »")
            kept = sorted(round(time_s, 2) for time_s in (first_s, second_s))
            page.wait_for_timeout(KEEP_MS)
            page.close()
            page = open_page()
            cdp = context.new_cdp_session(page)
            check(read("stage") == 1 and read("ball_id") == "jaune" and read("look") == "jaune" and "jaune" in read("balls"), f"page rouverte : l'île, les boules et la boule choisie sont gardées ({read('balls')})")
            check([round(time_s, 2) for time_s in read("times")] == kept, f"page rouverte : les temps sont gardés ({read('times')}, attendus {kept})")
            tap("jouer")
            wait("accueil.has_sheet && accueil.is_still")
            picture("rouverte")
        except Exception as error:  # the pictures tell the rest
            picture("echec")
            problems.append(f"{type(error).__name__} : {error} ; {page.evaluate('JSON.stringify(window.accueil)')}")
            print(f"{title} | {problems[-1]}", flush=True)
        finally:
            browser.close()
            images = [Image.open(path).convert("RGB") for path in pictures]
            sheet = Image.new("RGB", (len(images) * (width + 8), height), "white")
            for i, image in enumerate(images):
                sheet.paste(image, (i * (width + 8), 0))
            sheet.save(folder / f"{title}.png")
    return [f"{title} : {problem}" for problem in problems]


def main() -> None:
    folder, is_real = Path(sys.argv[1]).resolve(), "vrai" in sys.argv[2:]
    folder.mkdir(parents=True, exist_ok=True)
    sizes = [size for size in SIZES if f"{size[0]}x{size[1]}" in sys.argv[2:]] or SIZES
    with serve_copy(scale=0.4, level=None if is_real else LEVEL) as url, ThreadPoolExecutor() as pool:
        problems = [problem for found in pool.map(lambda size: play(url, folder, size, is_real=is_real), sizes) for problem in found]
    if problems:
        raise SystemExit("\n".join(problems))


if __name__ == "__main__":
    main()
