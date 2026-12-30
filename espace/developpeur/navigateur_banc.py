# Plays the exported bench in a phone browser with a finger that stays down, prints its « banc » lines, takes pictures during and after.
# Side effects: processes (chromium), disk (DOSSIER), a local server. After python -m espace.developpeur.banc, from the root:
# python -m espace.developpeur.navigateur_banc DOSSIER 360x614|932x516 [sans_chrono: hides the clock of the graphics card; 120x204 here, or no picture is short enough to be drawn again]
import functools
import http.server
import json
import sys
import threading
import time
from pathlib import Path

from playwright.sync_api import Page, sync_playwright

from espace.developpeur.banc import EXPORT
from outils import jeu as tool

DENSITY = 1  # without a graphics card, a picture with all the pixels of a phone takes seconds
READY_S, RUN_S = 180, 400
WATCH = "window.recus = []; addEventListener('message', e => e.data.uraviton && recus.push(e.data.uraviton));"
HIDE_CLOCK = "const give = WebGL2RenderingContext.prototype.getExtension; WebGL2RenderingContext.prototype.getExtension = function (name) { return name.includes('timer_query') ? null : give.call(this, name) };"


def wait_state(page: Page, state: str, limit_s: float) -> None:
    end_s = time.monotonic() + limit_s
    while page.evaluate("window.bench_state") != state:
        if time.monotonic() > end_s:
            raise SystemExit(f"« {state} » n'est pas venu en {limit_s} s")
        page.wait_for_timeout(500)


def main() -> None:
    folder, size, is_blind = Path(sys.argv[1]), sys.argv[2], "sans_chrono" in sys.argv
    width, height = map(int, size.split("x"))
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(tool.QuietHandler, directory=str(EXPORT)))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    problems: list[str] = []
    name = f"{size}{'_sans_chrono' if is_blind else ''}"
    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(executable_path="/usr/bin/chromium", args=tool.BROWSER_ARGUMENTS)
        page = browser.new_context(viewport={"width": width, "height": height}, device_scale_factor=DENSITY, has_touch=True, is_mobile=True).new_page()
        page.on("pageerror", lambda error: problems.append(f"page : {error}"))
        page.on("console", lambda line: problems.append(f"console : {line.text[:300]}") if line.type == "error" else None)
        page.add_init_script(WATCH + (HIDE_CLOCK if is_blind else ""))
        page.goto(f"http://127.0.0.1:{server.server_port}/index.html")
        wait_state(page, "ready", READY_S)
        page.context.new_cdp_session(page).send("Input.dispatchTouchEvent", {"type": "touchStart", "touchPoints": [{"x": width / 2, "y": height * 0.8}]})
        began_s = time.monotonic()
        page.wait_for_timeout(15_000)
        page.screenshot(path=str(folder / f"{name}_pendant.png"), timeout=120_000)
        wait_state(page, "done", RUN_S)
        print(f"{name} : {time.monotonic() - began_s:.0f} s du doigt posé aux résultats")
        page.wait_for_timeout(1500)
        page.screenshot(path=str(folder / f"{name}_resultats.png"), timeout=120_000)
        for line in page.evaluate("recus"):
            print(json.dumps(line))
        browser.close()
    server.shutdown()
    print("\n".join(problems) or "aucune erreur dans la page")


if __name__ == "__main__":
    main()
