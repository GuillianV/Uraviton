# What the game keeps, in a phone browser: a game finished with real slides, the browser closed 0.3 s later and opened again, then a damaged file.
# On a copy of the game with a short straight level and a memory, which the published game does not have yet.
# Side effects: disk (temporary), processes. From the root: python -m espace.developpeur.navigateur_memoire
import functools
import http.server
import json
import shutil
import tempfile
import threading
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from playwright.sync_api import Page, sync_playwright

from espace.developpeur.navigateur_partie import LEVEL
from outils import jeu as tool

PROBE = Path("espace/developpeur/sondes/memoire_page.gd")
SCENE = '[gd_scene format=3]\n[ext_resource type="Script" path="res://memoire_page.gd" id="t"]\n[node name="Essai" type="Node"]\nscript = ExtResource("t")\n'
SHORT_WAIT_MS = 300  # from the last change to the closing of the browser: the page writes a little after the game
PLAY_MS = 90_000
# True once the browser itself has the damaged file: written while the game opens, it takes a few seconds here.
IS_DAMAGE_KEPT = """() => new Promise(tell => { indexedDB.open('/userfs').onsuccess = opened => {
    const base = opened.target.result;
    const files = base.transaction('FILE_DATA').objectStore('FILE_DATA').getAll();
    files.onsuccess = () => { base.close(); tell(files.result.some(file => file.contents && new TextDecoder().decode(file.contents) === '{"times":{"1":[{"ti')); };
} })"""


def slide_until_finish(page: Page) -> None:
    cdp = page.context.new_cdp_session(page)
    for _ in range(PLAY_MS // 200):
        if page.evaluate("recus.some(e => e.kind === 'reussite')"):
            return
        for kind, y in (("Start", 630), ("Move", 500), ("Move", 380), ("End", 0)):
            cdp.send("Input.dispatchTouchEvent", {"type": f"touch{kind}", "touchPoints": [{"x": 195, "y": y}] if y else []})
            page.wait_for_timeout(30)
        page.wait_for_timeout(80)
    raise SystemExit("la bille n'est pas arrivée")


def main() -> None:
    with tempfile.TemporaryDirectory() as temporary:
        copy, web, profile = (Path(temporary) / name for name in ("jeu", "web", "profil"))
        web.mkdir()
        shutil.copytree(tool.GAME_DIR, copy)
        shutil.copy(PROBE, copy)
        (copy / "memoire_page.tscn").write_text(SCENE)
        (copy / "niveaux" / "tutoriel.json").write_text(json.dumps(LEVEL))
        settings = copy / "project.godot"
        settings.write_text(settings.read_text().replace("[rendering]\n", "[rendering]\nscaling_3d/scale=0.4\n").replace('"res://principal.tscn"', '"res://memoire_page.tscn"'))
        code, output = tool.run_godot("--export-release", "Web", str(web / "index.html"), game_dir=copy)
        if code or tool.find_error_lines(output):
            raise SystemExit("l'export a échoué :\n" + output[-3000:])
        server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(tool.QuietHandler, directory=web))
        threading.Thread(target=server.serve_forever, daemon=True).start()

        def visit(query: str, folder: Path = profile, *, plays: bool = False) -> dict:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch_persistent_context(folder, executable_path="/usr/bin/chromium", args=tool.BROWSER_ARGUMENTS, viewport={"width": 390, "height": 844}, has_touch=True, is_mobile=True)
                page = browser.new_page()
                page.on("pageerror", lambda error: print("page :", error))
                page.on("console", lambda line: print("console :", line.text[:200]) if line.type == "error" else None)
                page.add_init_script("window.recus = []; addEventListener('message', e => e.data.uraviton && recus.push(e.data.uraviton))")
                page.goto(f"http://127.0.0.1:{server.server_port}/index.html{query}")
                page.wait_for_function("window.memoire && recus.some(e => e.kind === 'debut')", timeout=tool.READY_TIMEOUT_MS)
                if plays:
                    slide_until_finish(page)
                    page.wait_for_function("memoire.times.length > 0")
                    page.wait_for_timeout(SHORT_WAIT_MS)
                while query and not page.evaluate(IS_DAMAGE_KEPT):  # wait_for_function would not wait for the answer of the promise
                    page.wait_for_timeout(500)
                found = page.evaluate("memoire")
                browser.close()
            print(f"{query or '(lien)'}{' puis une partie' if plays else ''} : {json.dumps(found)}", flush=True)
            return found

        def damage_then_play(folder: Path) -> tuple[dict, dict]:
            return visit("?abime", folder), visit("", folder, plays=True)

        first = visit("", plays=True)
        other = Path(shutil.copytree(profile, Path(temporary) / "autre", symlinks=True))
        with ThreadPoolExecutor() as pool:
            again, damaged = pool.submit(visit, ""), pool.submit(damage_then_play, other)
        opened, after = damaged.result()
        rules = {
            "la partie finie est gardée": len(first["times"]) == 1 and "arrivee" in first["feats"] and first["stage"] == 1,
            "tout est retrouvé, navigateur fermé puis rouvert": again.result() == first,
            "fichier abîmé : le jeu s'ouvre, comme pour un nouveau joueur": opened == {"times": [], "feats": [], "balls": ["rouge"], "ball": "rouge", "stage": 0},
            "et garde de nouveau la partie suivante": len(after["times"]) == 1,
        }
    for rule, is_true in rules.items():
        print("oui" if is_true else "NON", ":", rule)
    if not all(rules.values()):
        raise SystemExit(1)


if __name__ == "__main__":
    main()
