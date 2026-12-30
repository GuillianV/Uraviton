# The account between the game and the page around it, with real messages: a false page of the same site, then one of another site whose messages must be ignored and that must hear nothing.
# Side effects: disk (temporary), processes. From the root: python -m outils.pc python -m espace.developpeur.navigateur_compte /tmp/compte.png
import json
import sys
import threading
from concurrent.futures import ThreadPoolExecutor
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

from playwright.sync_api import TimeoutError, sync_playwright

from espace.developpeur.copie_page import serve_copy
from outils import jeu as tool

READY_MS = 35000
SETTLE_MS = 3000  # at rest on the island: enough for a message to be read, and for a second loading screen to show if there was one
KEPT_FILES = """() => new Promise(tell => { setTimeout(() => tell(['pas de réponse']), 5000); indexedDB.open('/userfs').onsuccess = opened => {
    const base = opened.target.result;
    const keys = base.transaction('FILE_DATA').objectStore('FILE_DATA').getAllKeys();
    keys.onsuccess = () => { base.close(); tell(keys.result); };
} })"""
# The page answers « pret » and « progression »; one of another site cannot hear them, so it also speaks by itself, all the time.
PAGE = """<!doctype html><style>body,iframe{margin:0;border:0;width:100vw;height:100vh;display:block}</style><iframe src="GAME"></iframe><script>
const game = document.querySelector('iframe').contentWindow;
const say = message => game.postMessage({compte: message}, '*');
const state = {type: 'etat', joueur: {pseudo: 'Lou'}, memoire: '_essai1', apres: null};
const progress = {type: 'progression', memoire: '_essai1', boule: 'jaune', temps: [{niveau: 1, parcours: 1, temps_cs: 1812, boule: 'jaune', jour: '2026-12-29'}], hauts_faits: [{nom: 'arrivee', niveau: 1, jour: '2026-12-29'}]};
window.recus = [];
addEventListener('message', event => {
    if (!event.data?.compte) return;
    recus.push(event.data.compte);
    if (event.data.compte.type === 'pret') say(state);
    if (event.data.compte.type === 'progression') say(progress);
});
if (IS_OTHER) setInterval(() => { say(state); say(progress); }, 500);
</script>"""


def serve_page(page: str) -> ThreadingHTTPServer:
    """Another port is another origin. A real server, because Chrome takes a page answered by Playwright for a public one and forbids it to open a local game."""
    class Handler(BaseHTTPRequestHandler):
        def do_GET(self) -> None:
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.end_headers()
            self.wfile.write(page.encode())

        def log_message(self, *_: object) -> None:
            pass

    server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server


def visit(game_url: str, *, is_other: bool, picture: str = "") -> dict:
    """is_other: the page is of another site than the game."""
    html = PAGE.replace("GAME", game_url).replace("IS_OTHER", json.dumps(is_other))
    server = serve_page(html) if is_other else None
    page_url = f"http://127.0.0.1:{server.server_port}/" if server else game_url.replace("index.html", "page.html")
    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(executable_path="/usr/bin/chromium", args=tool.BROWSER_ARGUMENTS)
        page = browser.new_context(viewport={"width": 360, "height": 614}, has_touch=True, is_mobile=True).new_page()
        errors: list[str] = []
        page.on("pageerror", lambda error: errors.append(str(error)))
        page.route("**/page.html", lambda route: route.fulfill(content_type="text/html", body=html))
        page.goto(page_url)
        game = page.query_selector("iframe").content_frame()
        name = "autre site" if is_other else "même site"
        print(name, ": page ouverte,", game.url, flush=True)
        try:
            game.wait_for_function("window.accueil?.is_ready && !accueil.is_loading && images.some(image => image[3])", timeout=READY_MS)
        except TimeoutError:
            print(name, ": île pas prête", game.evaluate("({address: location.href, island: window.accueil ?? null, images: window.images?.length ?? null, body: document.body.innerText.slice(0, 300)})"), errors, flush=True)
            raise
        print(name, ": île prête", flush=True)
        page.wait_for_timeout(SETTLE_MS)
        found = game.evaluate("({stage: accueil.stage, times: accueil.times, ball: accueil.ball_id, screens: images.filter((image, i) => image[3] && !images[i - 1]?.[3]).length})")
        found |= {"told": page.evaluate("recus"), "files": game.evaluate(KEPT_FILES), "errors": errors}
        if picture:
            page.screenshot(path=picture)
        browser.close()
    if server:
        server.shutdown()
    return found


def main() -> None:
    with serve_copy(scale=0.4) as url, ThreadPoolExecutor() as pool:
        same, other = pool.submit(visit, url, is_other=False, picture=sys.argv[1]), pool.submit(visit, url, is_other=True)
        same, other = same.result(), other.result()
    print(json.dumps({"same": same, "other": other}, indent=1))
    kinds = [message["type"] for message in same["told"]]
    rules = {
        "même site : le jeu dit « pret », puis envoie sa progression": kinds[:2] == ["pret", "progression"] and same["told"][1]["memoire"] == "_essai1",
        "même site : la progression du compte est dans le jeu": same["stage"] == 1 and same["times"] == [18.12] and same["ball"] == "jaune",
        "même site : elle est dans le fichier de ce compte": any(name.endswith("memoire_essai1.json") for name in same["files"]) and not any(name.endswith("memoire.json") for name in same["files"]),
        "même site : un seul écran de chargement": same["screens"] == 1,
        "autre site : ses messages sont ignorés": other["stage"] == 0 and other["times"] == [] and other["ball"] == "rouge",
        "autre site : il ne reçoit rien": other["told"] == [],
        "aucune erreur dans la page": not same["errors"] + [error for error in other["errors"] if "postMessage" not in error],
    }
    for rule, is_true in rules.items():
        print("oui" if is_true else "NON", ":", rule)
    if not all(rules.values()):
        raise SystemExit(1)


if __name__ == "__main__":
    main()
