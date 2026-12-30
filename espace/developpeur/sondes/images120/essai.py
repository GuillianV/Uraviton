# Does Godot's page still draw, take the finger and follow a fold when a worker asks for the frames? Says nothing about speed: no graphics card here.
# python -m espace.developpeur.sondes.images120.essai DOSSIER [temoin]   (exports a copy of the game into DOSSIER, 2 min)
import functools
import http.server
import sys
import threading
from pathlib import Path

from outils import jeu

folder = Path(sys.argv[1])
is_plain = "temoin" in sys.argv
folder.mkdir(parents=True, exist_ok=True)
jeu.export_web(folder)
if not is_plain:
    page_file = folder / "index.html"
    text = page_file.read_text()
    assert '<script src="index.js"></script>' in text
    script = Path(__file__).with_name("page120.js").read_text()
    page_file.write_text(text.replace('<script src="index.js"></script>', f"<script>{script}</script>\n<script src=\"index.js\"></script>"))
name = "temoin" if is_plain else "ouvrier"

from playwright.sync_api import sync_playwright

server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(jeu.QuietHandler, directory=str(folder)))
threading.Thread(target=server.serve_forever, daemon=True).start()
with sync_playwright() as playwright:
    browser = playwright.chromium.launch(executable_path="/usr/bin/chromium", args=jeu.BROWSER_ARGUMENTS)
    print("chromium", browser.version)
    page = browser.new_context(viewport={"width": 360, "height": 614}, has_touch=True, is_mobile=True).new_page()
    page.on("pageerror", lambda error: print("page :", error))
    page.on("console", lambda line: print("console :", line.text[:300]) if line.type == "error" else None)
    page.add_init_script("window.recus = []; addEventListener('message', e => e.data.uraviton && recus.push(e.data.uraviton))")
    page.goto(f"http://127.0.0.1:{server.server_port}/index.html")
    page.wait_for_function("window.recus.some(m => m.kind == 'pret')", timeout=100_000)
    page.wait_for_timeout(3000)
    page.screenshot(path=str(folder / f"{name}_1.png"))
    touch = page.context.new_cdp_session(page)
    touch.send("Input.dispatchTouchEvent", {"type": "touchStart", "touchPoints": [{"x": 180, "y": 500}]})
    for step in range(1, 16):
        touch.send("Input.dispatchTouchEvent", {"type": "touchMove", "touchPoints": [{"x": 180, "y": 500 - 15 * step}]})
        page.wait_for_timeout(30)
    touch.send("Input.dispatchTouchEvent", {"type": "touchEnd", "touchPoints": []})
    page.wait_for_timeout(2500)
    page.screenshot(path=str(folder / f"{name}_2.png"))
    page.set_viewport_size({"width": 932, "height": 476})
    page.wait_for_timeout(4000)
    page.screenshot(path=str(folder / f"{name}_3.png"))
    print("canevas", page.evaluate("[canvas.width, canvas.height, canvas.clientWidth, canvas.clientHeight]"))
    print("sonde", page.evaluate("window.sonde"), "messages", page.evaluate("recus.map(m => m.kind).slice(0, 12)"))
    browser.close()
server.shutdown()
