# Plays the home island in a phone browser with real touches, at three sizes and both stages. lieux: each place and back, a slide, « Jouer » skipped then whole, the level. envoi: the ball sent to the islet by the finger, more or less well aimed, and by a tap.
# On a copy of the game that the page can watch (copie_page.py). Side effects: disk (DOSSIER, temporary), processes. From the root: python -m espace.developpeur.navigateur_accueil DOSSIER [390x844:0:envoi ...]
import math
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image
from playwright.sync_api import sync_playwright

from espace.developpeur.copie_page import serve_copy
from outils import jeu as tool

CASES = [f"{size}:{stage}:{part}" for part in ("envoi", "lieux") for size in ("390x844", "390x665", "360x640") for stage in (0, 1)]
WAIT_MS = 120_000
AT_ONCE = 1
PICTURE_MS = 1200  # the 3D is drawn for the pictures only
GOOD_FLICKS = [(200, 0), (250, -15), (250, 15), (350, 6)]  # px of a screen 390 wide, degrees from straight up: his own are 150 to 350 px, almost straight


def play(url: str, folder: Path, case: str) -> list[str]:
    size, stage, part = case.split(":")
    width, height = map(int, size.split("x"))
    title, problems, pictures = f"{size}_etape{stage}_{part}", [], []

    def check(is_true: bool, rule: str) -> None:
        print(f"{title} | {'oui' if is_true else 'NON'} : {rule}", flush=True)
        if not is_true:
            problems.append(rule)

    def finish() -> list[str]:
        images = [Image.open(path).convert("RGB") for path in pictures]
        sheet = Image.new("RGB", (sum(image.width + 8 for image in images), height), "white")
        left = 0
        for image in images:
            sheet.paste(image, (left, 0))
            left += image.width + 8
        sheet.save(folder / f"{title}.png")
        return [f"{title} : {problem}" for problem in problems]

    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(executable_path="/usr/bin/chromium", args=tool.BROWSER_ARGUMENTS)
        page = browser.new_context(viewport={"width": width, "height": height}, has_touch=True, is_mobile=True).new_page()
        page.on("pageerror", lambda error: problems.append(f"page : {error}"))
        page.on("console", lambda line: problems.append(f"console : {line.text[:200]}") if line.type == "error" else None)
        page.add_init_script("window.sans_3d = false; window.recus = []; addEventListener('message', e => e.data.uraviton && recus.push(e.data.uraviton))")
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
            page.evaluate("window.sans_3d = false")
            page.wait_for_timeout(PICTURE_MS)
            page.screenshot(path=path)
            page.evaluate("window.sans_3d = false")
            pictures.append(path)

        def flick(length: float, angle_deg: float) -> None:
            length *= width / 390
            x, y, angle = width * 0.5, height * 0.72, math.radians(angle_deg)
            touch("Start", x, y)
            for step in range(1, 7):
                page.wait_for_timeout(20)
                touch("Move", x + math.sin(angle) * length * step / 6, y - math.cos(angle) * length * step / 6)
            touch("End")
            page.wait_for_timeout(600)
            wait("accueil.is_still && (accueil.place === '' || accueil.has_sheet)")

        def go_back() -> None:
            tap("ilot_retour")
            wait("accueil.place === '' && accueil.is_still")
            page.wait_for_timeout(1000)

        def send() -> None:
            ring = page.evaluate("accueil.ball")
            for length, angle_deg in GOOD_FLICKS:
                flick(length, angle_deg)
                is_there = page.evaluate("accueil.place") == "ilot" and page.evaluate("accueil.has_sheet")
                check(is_there, f"{length} px à {angle_deg}° : la boule arrive et la feuille s'ouvre {page.evaluate('accueil.ball')}")
                if not is_there:
                    return
                if length == 200:
                    page.wait_for_timeout(500)
                    picture("envoyee")
                go_back()
                check(page.evaluate("accueil.place === '' && !accueil.has_sheet") and math.dist(page.evaluate("accueil.ball"), ring) < 0.05, "« Retour » : sur le rond, la feuille reste fermée")
            check(page.evaluate("accueil.is_home && !recus.some(e => e.kind === 'debut')"), "le niveau ne s'est pas lancé seul")
            tap("ilot")
            wait("accueil.place === 'ilot'")
            check(page.evaluate("accueil.way_s") >= 1 and not page.evaluate("accueil.has_sheet"), "toucher l'îlot : la boule roule, pas encore de feuille")
            tap("")
            wait("accueil.has_sheet && accueil.is_still")
            check(page.evaluate("accueil.way_s") < 0.5, "un appui passe")
            go_back()
            flick(250, 75)
            check(page.evaluate("accueil.place") == "", f"250 px à 75° : la boule reste sur l'île {page.evaluate('accueil.ball')}")
            picture("a_cote")
            tap("jouer")
            wait("accueil.has_sheet && accueil.is_still")
            go_back()
            page.reload()
            page.wait_for_function("window.accueil && accueil.is_home", timeout=tool.READY_TIMEOUT_MS)
            wait("accueil.is_ready")
            flick(100 if stage == "0" else 150, 0)
            check(page.evaluate("accueil.place") == "", f"un geste trop court : la boule s'arrête avant {page.evaluate('accueil.ball')}")
            picture("en_route")
            flick(150, 0)
            check(page.evaluate("accueil.place") == "ilot", "un second geste la fait arriver")

        try:
            begun_s = time.monotonic()
            page.wait_for_function("window.accueil && accueil.is_home", timeout=tool.READY_TIMEOUT_MS)
            wait("accueil.is_ready")
            print(f"{title} | niveau prêt derrière l'accueil après {time.monotonic() - begun_s:.0f} s", flush=True)
            picture("ile")
            if part == "envoi":
                send()
                return finish()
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
            page.evaluate("window.sans_3d = false")
            wait("accueil.ball[1] < -1 || accueil.has_sheet")
            page.screenshot(path=folder / f"{title}_roule.png")
            page.evaluate("window.sans_3d = false")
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
            print(f"{title} | ECHEC {problems[-1]}", flush=True)
        finally:
            browser.close()
    return finish()


def main() -> None:
    folder, cases = Path(sys.argv[1]).resolve(), sys.argv[2:] or CASES
    folder.mkdir(parents=True, exist_ok=True)
    with serve_copy(scale=0.6) as url, ThreadPoolExecutor(AT_ONCE) as pool:
        problems = [problem for found in pool.map(lambda case: play(url, folder, case), cases) for problem in found]
    if problems:
        raise SystemExit("\n".join(problems))


if __name__ == "__main__":
    main()
