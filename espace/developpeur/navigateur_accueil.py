# Plays the home island in a phone browser with real touches, at two sizes and both stages. envoi: the ball sent to the islet by the finger, its card, the way back. lieux: each place touched, « Jouer » on the island, the level. deux: an island with two islets (deux_ilots.py).
# On a copy of the game that the page can watch (copie_page.py). Side effects: disk (DOSSIER, temporary), processes. From the root: python -m espace.developpeur.navigateur_accueil DOSSIER [390x844:0:envoi ...]
import math
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image
from playwright.sync_api import sync_playwright

from espace.developpeur.copie_page import serve_copy
from espace.developpeur.deux_ilots import make_two_islets
from outils import jeu as tool

CASES = [f"{size}:{stage}:{part}" for part in ("envoi", "lieux", "deux") for size in ("390x844", "360x614") for stage in (0, 1)]
WAIT_MS = 60_000
PICTURE_WAIT_MS = 120_000  # the level is slow to draw on a busy server
AT_ONCE = 3
PICTURE_MS = 1200  # the 3D is drawn for the pictures only
GOOD_FLICKS = [(185, 0), (230, -15), (230, 15), (325, 6)]  # px of the phone, degrees from straight up: his own are 150 to 350 px, almost straight
MOST_GESTURES = 4  # to leave the islet
TWO_WAYS = [("ilot", -9), ("ilot2", 12)]
TWO_LENGTHS = [230, 325]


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
        page.add_init_script("window.sans_3d = true; window.recus = []; addEventListener('message', e => e.data.uraviton && recus.push(e.data.uraviton))")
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
            page.screenshot(path=path, timeout=PICTURE_WAIT_MS)
            page.evaluate("window.sans_3d = true")
            pictures.append(path)

        def get(what: str) -> object:
            return page.evaluate(f"accueil.{what}")

        def slide(length: float, angle_deg: float) -> None:
            """The finger stays down. 0 degrees: to the top of the screen."""
            x, y, angle = width * 0.5, height * (0.72 if math.cos(math.radians(angle_deg)) > 0 else 0.4), math.radians(angle_deg)
            touch("Start", x, y)
            for step in range(1, 7):
                page.wait_for_timeout(20)
                touch("Move", x + math.sin(angle) * length * step / 6, y - math.cos(angle) * length * step / 6)

        def flick(length: float, angle_deg: float) -> None:
            slide(length, angle_deg)
            touch("End")
            page.wait_for_timeout(300)
            wait("accueil.is_still && (!accueil.islet || accueil.has_sheet)")

        def is_card_open(islet: str) -> bool:
            return get("place") == islet == get("islet") and get("has_sheet") and not get("is_play_shown")

        def leave() -> None:
            """To the land by the bridge, each gesture towards it, like a player who sees it."""
            count = 0
            while get("islet") and count < MOST_GESTURES:
                (x, _), islet = get("ball"), get("islet")
                flick(150, 180 - max(-60, min(60, (get(f"doors.{islet}") - x) * 40)))
                count += 1
            check(not get("islet") and not get("has_sheet") and get("is_play_shown"), f"{count} gestes ramènent la boule sur l'île, la carte est partie {get('ball')}")

        def play_card() -> None:
            tap("ilot_jouer")
            wait("!accueil.is_home && recus.some(e => e.kind === 'debut')")
            page.wait_for_timeout(1200)
            picture("niveau")
            check(page.evaluate("recus.filter(e => e.kind === 'debut').length") == 1, "« Jouer » de la carte : le niveau a commencé, une seule fois")

        def send() -> None:
            for length, angle_deg in GOOD_FLICKS:
                flick(length, angle_deg)
                check(is_card_open("ilot"), f"{length} px à {angle_deg}° : la boule arrive et la carte s'ouvre {get('ball')}")
                if get("place") != "ilot":
                    return
                if length == GOOD_FLICKS[0][0]:
                    picture("carte")
                    before = get("ball")
                    slide(60, 90)
                    page.wait_for_timeout(300)
                    wait("!accueil.has_sheet")
                    check(get("place") == "" and get("is_play_shown") and math.dist(before, get("ball")) > 0.05, f"pousser referme la carte et la boule bouge ({before} puis {get('ball')})")
                    page.wait_for_timeout(1500)
                    check(get("place") == "", "doigt posé : la carte attend")
                    picture("repousse")
                    touch("End")
                    wait("accueil.has_sheet")
                    check(is_card_open("ilot"), "doigt levé : la carte revient")
                leave()
            check(get("is_home") and not page.evaluate("recus.some(e => e.kind === 'debut')"), "le niveau ne s'est pas lancé seul")
            picture("revenue")
            page.reload()
            page.wait_for_function("window.accueil && accueil.is_home", timeout=tool.READY_TIMEOUT_MS)
            wait("accueil.is_ready")
            flick(90 if stage == "0" else 140, 0)
            check(get("place") == "", f"un geste trop court : la boule s'arrête avant, sans carte {get('ball')}")
            picture("en_route")
            flick(150, 0)
            check(is_card_open("ilot"), "un second geste la fait arriver")

        def visit() -> None:
            picture("ile")
            for name in ("atelier", "arbre"):
                tap(name)
                if stage == "0":
                    page.wait_for_timeout(1000)
                    check(get("place") == "" and get("is_play_shown"), f"{name} vide : rien ne s'ouvre")
                    continue
                wait(f"accueil.place === '{name}' && accueil.has_sheet && accueil.is_still")
                tap(f"{name}_retour")
                wait("accueil.place === '' && accueil.is_still")
                page.wait_for_timeout(300)
            tap("ilot")
            wait("accueil.place === 'ilot'")
            check(get("way_s") >= 1 and not get("has_sheet"), "toucher l'îlot : la boule roule, pas encore de carte")
            wait("accueil.ball[1] < -1")
            slide(60, 90)
            wait("accueil.place === ''")
            check(get("is_play_shown"), f"un glissé pendant l'envoi : le doigt reprend la boule {get('ball')}")
            touch("End")
            wait("accueil.is_still && (!accueil.islet || accueil.has_sheet)")
            if get("islet"):
                leave()
            page.reload()  # from the ring: near the bridge, the card is there before the tap
            page.wait_for_function("window.accueil && accueil.is_home", timeout=tool.READY_TIMEOUT_MS)
            wait("accueil.is_ready")
            tap("jouer")
            wait("accueil.place === 'ilot'")
            asked_s = get("way_s")
            tap("")
            wait("accueil.has_sheet && accueil.is_still")
            check(get("way_s") < 0.5 and is_card_open("ilot"), f"« Jouer », puis un appui : la boule est arrivée, la carte ouverte ({asked_s:.1f} s, puis {get('way_s'):.1f} s)")
            if stage == "1":
                tap("atelier")
                wait("accueil.place === 'atelier' && accueil.has_sheet && accueil.is_still")
                picture("atelier")
                tap("atelier_retour")
                wait("accueil.place === 'ilot' && accueil.has_sheet && accueil.is_still")
                check(True, "atelier touché depuis la carte, puis « Retour » : la carte revient")
            leave()
            tap("jouer")
            wait("accueil.place === 'ilot'")
            page.evaluate("window.sans_3d = false")
            wait("accueil.ball[1] < -3 || accueil.has_sheet")
            pictures.append(folder / f"{title}_roule.png")
            page.screenshot(path=pictures[-1], timeout=PICTURE_WAIT_MS)
            page.evaluate("window.sans_3d = true")
            wait("accueil.has_sheet && accueil.is_still")
            picture("carte")
            play_card()

        def visit_two() -> None:
            tap("ilot2")
            wait("accueil.place === 'ilot2' && accueil.has_sheet && accueil.is_still")
            check(is_card_open("ilot2") and get("card") == "La falaise", f"toucher le second îlot : sa carte {get('ball')}")
            picture("second")
            leave()
            picture("ile")
            tap("ilot")
            wait("accueil.place === 'ilot' && accueil.has_sheet && accueil.is_still")
            check(is_card_open("ilot") and get("card") == "Le jardin", f"toucher le premier : la sienne {get('ball')}")
            picture("premier")
            tap("ilot2")
            wait("accueil.place === 'ilot2' && accueil.has_sheet && accueil.is_still")
            check(is_card_open("ilot2") and get("card") == "La falaise", f"d'un îlot à l'autre {get('ball')}")
            leave()
            for islet, angle_deg in TWO_WAYS:
                for length in TWO_LENGTHS:
                    page.reload()  # each gesture leaves from the ring
                    page.wait_for_function("window.accueil && accueil.is_home", timeout=tool.READY_TIMEOUT_MS)
                    wait("accueil.is_ready")
                    flick(length, angle_deg)
                    check(is_card_open(islet), f"{length} px à {angle_deg}° depuis le rond : la carte de {islet} {get('place')} {get('ball')}")
            tap("ilot2")
            wait("accueil.place === 'ilot2' && accueil.has_sheet && accueil.is_still")
            play_card()

        try:
            begun_s = time.monotonic()
            page.wait_for_function("window.accueil && accueil.is_home", timeout=tool.READY_TIMEOUT_MS)
            wait("accueil.is_ready")
            print(f"{title} | niveau prêt derrière l'accueil après {time.monotonic() - begun_s:.0f} s", flush=True)
            picture("ile")
            {"envoi": send, "lieux": visit, "deux": visit_two}[part]()
        except Exception as error:  # the pictures tell the rest
            picture("echec")
            problems.append(f"{type(error).__name__} : {error} ; {page.evaluate('JSON.stringify(window.accueil)')}")
            print(f"{title} | ECHEC {problems[-1]}", flush=True)
        finally:
            browser.close()
    return finish()


def play_all(folder: Path, cases: list[str], game_dir: Path) -> list[str]:
    if not cases:
        return []
    with serve_copy(scale=0.6, game_dir=game_dir) as url, ThreadPoolExecutor(AT_ONCE) as pool:
        return [problem for found in pool.map(lambda case: play(url, folder, case), cases) for problem in found]


def main() -> None:
    folder, cases = Path(sys.argv[1]).resolve(), sys.argv[2:] or CASES
    folder.mkdir(parents=True, exist_ok=True)
    problems = play_all(folder, [case for case in cases if not case.endswith("deux")], tool.GAME_DIR)
    with tempfile.TemporaryDirectory() as temporary:
        problems += play_all(folder, [case for case in cases if case.endswith("deux")], make_two_islets(Path(temporary) / "jeu"))
    if problems:
        raise SystemExit("\n".join(problems))


if __name__ == "__main__":
    main()
