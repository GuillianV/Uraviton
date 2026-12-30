# The back gesture of the phone on the home island (jeu/accueil/retour.gd), in a phone browser: the game alone, then in a page that holds it, as on the site.
# On a copy of the game that the page can watch (espace/developpeur/copie_page.py). Side effects: disk (DOSSIER, temporary), processes. From the root: python -m espace.developpeur2.navigateur_retour DOSSIER [seul|page]
import sys
import time
from pathlib import Path

from playwright.sync_api import Frame, sync_playwright

from espace.developpeur.copie_page import serve_copy
from outils import jeu as tool

WIDTH, HEIGHT = 390, 844
WAIT_MS = 60_000
FIRST_ROW = (150, HEIGHT - 101 - 8 - 26)  # of a list with one feat: above the buttons and the gap (jeu/interface/style.gd)
SETTLED_MS = 600  # the browser goes back a little later than it is asked to
HOLDER = '<!doctype html><meta name="viewport" content="width=device-width"><style>body{margin:0}iframe{border:0;width:100vw;height:100vh;display:block}</style><iframe src="index.html?1"></iframe>'
BEFORE = "<!doctype html><title>avant</title>la page d'avant"


def play(url: str, folder: Path, case: str) -> list[str]:
    problems: list[str] = []
    root = url.rsplit("/", 1)[0]
    address = f"{url}?1" if case == "seul" else f"{root}/site.html"

    def check(is_true: bool, rule: str) -> None:
        print(f"{case} | {'oui' if is_true else 'NON'} : {rule}", flush=True)
        if not is_true:
            problems.append(f"{case} : {rule}")

    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(executable_path="/usr/bin/chromium", args=tool.BROWSER_ARGUMENTS)
        page = browser.new_context(viewport={"width": WIDTH, "height": HEIGHT}, has_touch=True, is_mobile=True).new_page()
        page.on("pageerror", lambda error: problems.append(f"{case}, page : {error}"))
        page.on("console", lambda line: problems.append(f"{case}, console : {line.text[:200]}") if line.type == "error" else None)
        page.add_init_script("window.sans_3d = true")
        page.route("**/site.html", lambda route: route.fulfill(body=HOLDER, content_type="text/html"))
        page.route("**/avant.html", lambda route: route.fulfill(body=BEFORE, content_type="text/html"))
        cdp = page.context.new_cdp_session(page)

        def get_frame() -> Frame:
            return page.main_frame if case == "seul" else page.main_frame.child_frames[0]

        def wait(what: str) -> None:
            get_frame().wait_for_function(what, timeout=WAIT_MS)

        def open_game(how) -> None:
            how()
            if case != "seul":
                page.wait_for_selector("iframe")
            get_frame().wait_for_function("window.accueil && accueil.is_home && accueil.is_ready && accueil.is_still", timeout=tool.READY_TIMEOUT_MS)

        def get_entry() -> int:
            return cdp.send("Page.getNavigationHistory")["currentIndex"]

        def get_kept() -> int:
            """The levels written in the history of the page, not of the frame."""
            return page.evaluate("history.state?.uraviton_depth ?? 0")

        def travel(steps: int) -> None:
            """What the browser does for the gesture. Not page.go_back(): it waits for a new page."""
            entries = cdp.send("Page.getNavigationHistory")
            cdp.send("Page.navigateToHistoryEntry", {"entryId": entries["entries"][entries["currentIndex"] + steps]["id"]})

        def touch(at: tuple[float, float]) -> None:
            cdp.send("Input.dispatchTouchEvent", {"type": "touchStart", "touchPoints": [{"x": at[0], "y": at[1]}]})
            page.wait_for_timeout(60)
            cdp.send("Input.dispatchTouchEvent", {"type": "touchEnd", "touchPoints": []})

        def tap(name: str) -> None:
            x, y = get_frame().evaluate(f"accueil.zones.{name}")
            touch((x * WIDTH, y * HEIGHT))

        def open_sheet(place: str) -> None:
            tap(place)
            wait(f"accueil.place === '{place}' && accueil.has_sheet && accueil.is_still")
            page.wait_for_timeout(SETTLED_MS)

        def is_island(first: int) -> bool:
            wait("accueil.place === '' && !accueil.has_sheet && accueil.is_still")
            page.wait_for_timeout(SETTLED_MS)
            return get_entry() == first and get_frame().evaluate("accueil.is_home && accueil.is_play_shown") and get_kept() == 0

        def picture(name: str) -> None:
            get_frame().evaluate("window.sans_3d = false")
            page.wait_for_timeout(1500)
            page.screenshot(path=folder / f"{case}_{name}.png", timeout=120_000)
            get_frame().evaluate("window.sans_3d = true")

        def is_gone() -> bool:
            travel(-1)
            page.wait_for_url("**/avant.html", timeout=WAIT_MS)
            return page.title() == "avant"

        page.goto(f"{root}/avant.html")
        open_game(lambda: page.goto(address))
        first = get_entry()
        for place in ("arbre", "atelier"):
            open_sheet(place)
            check(get_entry() == first + 1, f"{place} ouvert : le geste a une chose à fermer")
            if place == "arbre":
                picture("1_livre")
            travel(-1)
            check(is_island(first), f"{place} : le geste ferme la feuille, l'île reste")
            if place == "arbre":
                picture("2_apres_le_geste")
            open_sheet(place)
            check(get_entry() == first + 1, f"{place} rouvert : de nouveau une chose à fermer")
            tap(f"{place}_retour")
            check(is_island(first), f"{place} : fermé par « Retour », plus rien pour le geste")
            open_sheet(place)
            travel(-1)
            check(is_island(first), f"{place} : rouvert après le bouton, le geste ferme")
            tap(place)
            wait("uraviton_back.depth === 1")
            page.wait_for_function("history.state?.uraviton_depth === 1", timeout=WAIT_MS)
            travel(-1)
            check(is_island(first), f"{place} : geste pendant que la feuille monte")

        open_sheet("arbre")
        tap("arbre_retour")
        wait("accueil.place === '' && accueil.zones.atelier.every(share => share > 0.05 && share < 0.95)")  # the camera is close to the book first
        tap("atelier")
        wait("accueil.place === 'atelier' && accueil.has_sheet && accueil.is_still")
        page.wait_for_timeout(SETTLED_MS)
        check(get_entry() == first + 1, "« Retour » puis l'atelier aussitôt : une seule chose à fermer")
        travel(-1)
        check(is_island(first), "et le geste la ferme")
        travel(1)
        page.wait_for_timeout(SETTLED_MS)
        check(is_island(first), "geste vers l'avant : rien ne s'ouvre, rien ne reste")

        # The list, then the detail of its only row.
        def open_detail() -> None:
            open_sheet("arbre")
            touch(FIRST_ROW)
            wait("uraviton_back.depth === 2")
            page.wait_for_timeout(SETTLED_MS)

        open_detail()
        check(get_entry() == first + 2, "détail ouvert : deux choses à fermer")
        picture("3_detail")
        travel(-1)
        page.wait_for_timeout(SETTLED_MS)
        check(get_entry() == first + 1 and get_frame().evaluate("uraviton_back.depth === 1 && accueil.place === 'arbre' && accueil.has_sheet"), "le geste rend la liste")
        picture("4_liste")
        travel(-1)
        check(is_island(first), "un deuxième geste rend l'île")
        open_detail()
        tap("arbre_retour")
        wait("uraviton_back.depth === 1")
        page.wait_for_timeout(SETTLED_MS)
        check(get_entry() == first + 1 and get_frame().evaluate("accueil.place === 'arbre'"), "« Retour » du détail : la liste, une seule chose à fermer")
        tap("arbre_retour")
        check(is_island(first), "« Retour » de la liste : l'île, plus rien pour le geste")

        open_sheet("atelier")
        open_game(page.reload)
        check(is_island(first), "page rechargée feuille ouverte : l'île, et rien pour le geste")

        tap("ilot")
        wait("accueil.place === 'ilot' && accueil.has_sheet && accueil.is_still")
        page.wait_for_timeout(SETTLED_MS)
        check(get_entry() == first, "carte de l'îlot : rien pour le geste")
        tap("ilot_jouer")
        wait("!accueil.is_home && !accueil.is_loading")
        page.wait_for_timeout(SETTLED_MS)
        check(get_entry() == first, "en partie : rien pour le geste")
        check(is_gone(), "en partie, le geste quitte le jeu, comme avant")
        open_game(lambda: page.goto(address))
        first = get_entry()
        open_sheet("arbre")
        tap("arbre_retour")
        check(is_island(first), "revenu au jeu, ouvert puis fermé")
        check(is_gone(), "rien d'ouvert, le geste quitte le jeu du premier coup, comme avant")
        browser.close()
    return problems


def main() -> None:
    folder, cases = Path(sys.argv[1]), sys.argv[2:] or ["seul", "page"]
    folder.mkdir(parents=True, exist_ok=True)
    start_s = time.monotonic()
    with serve_copy(scale=0.25) as url:
        print(f"copie prête en {time.monotonic() - start_s:.0f} s", flush=True)
        problems = [problem for case in cases for problem in play(url, folder, case)]
    print(f"{time.monotonic() - start_s:.0f} s, problèmes : {problems or 'aucun'}")
    raise SystemExit(1 if problems else 0)


if __name__ == "__main__":
    main()
