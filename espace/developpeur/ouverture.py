# Measures the time from opening the link to the first push that moves the ball, in a phone browser, on a slowed network.
# Touches the screen from the opening, slides as soon as the level is there, and reads in the journal when its ball first moves.
# From the root: python -m espace.developpeur.ouverture [essais=3] [mbits=20] [appuis=195,785] [DOSSIER ...]
# DOSSIER: a game already exported, such as /publie/v006; « actuel » (alone if none is given) exports the game of this base. They are opened in turn, to be compared under the same load.
# appuis: where to touch until the level is there, for a game that opens on a menu. 195,785 is on both « Jouer » and skips the way between them. Side effects: processes, a temporary folder.
import functools
import gzip
import http.server
import os
import statistics
import sys
import tempfile
import threading
from pathlib import Path

from playwright.sync_api import Page, sync_playwright

from outils import jeu as tool

LATENCY_MS = 40
MOVED_M = 0.05
LIMIT_MS = 120_000
CURRENT = "actuel"
RECEIVE = """
window.recus = [];
addEventListener('message', e => e.data.uraviton && recus.push({...e.data.uraviton, ms: performance.now()}));
"""


class PublishedHandler(tool.QuietHandler):
    """Sends the .gz files, like the site."""

    def send_head(self):
        packed = Path(self.translate_path(self.path) + ".gz")
        if not packed.exists():
            return super().send_head()
        self.send_response(200)
        self.send_header("Content-Type", self.guess_type(str(packed.with_suffix(""))))
        self.send_header("Content-Encoding", "gzip")
        self.send_header("Content-Length", str(packed.stat().st_size))
        self.end_headers()
        return packed.open("rb")


def find_first_move_ms(lines: list[dict]) -> float | None:
    """The clock of the game runs slow here: it is read against the arrival of the messages around."""
    begun = next((i for i, line in enumerate(lines) if line["kind"] == "debut"), None)
    if begun is None:
        return None
    start = None
    for before, line in zip(lines[begun:], lines[begun + 1:]):
        poses = line.get("poses", [])
        for i in range(0, len(poses), 11):
            at_s, x, _, z = poses[i:i + 4]
            if at_s < lines[begun]["t"]:
                continue
            start = start or (x, z)
            if abs(x - start[0]) + abs(z - start[1]) > MOVED_M:
                share = (at_s - before["t"]) / max(line["t"] - before["t"], 0.001)
                return before["ms"] + min(max(share, 0), 1) * (line["ms"] - before["ms"])
    return None


def open_once(page: Page, url: str, *, mbits: float, taps: list[tuple[float, float]]) -> dict[str, float]:
    page.add_init_script(RECEIVE)
    cdp = page.context.new_cdp_session(page)
    cdp.send("Network.enable")
    cdp.send("Network.emulateNetworkConditions", {"offline": False, "latency": LATENCY_MS, "downloadThroughput": mbits * 1e6 / 8, "uploadThroughput": mbits * 1e6 / 8})

    def touch(kind: str, *place: float) -> None:
        cdp.send("Input.dispatchTouchEvent", {"type": f"touch{kind}", "touchPoints": [{"x": place[0], "y": place[1]}] if place else []})

    page.goto(url, wait_until="commit")
    while (now_ms := page.evaluate("performance.now()")) < LIMIT_MS:
        if page.evaluate("recus.some(e => e.kind === 'debut')"):
            touch("Start", 195, 560)
            for step in range(1, 5):
                touch("Move", 195, 560 - 60 * step)
                page.wait_for_timeout(20)
            touch("End")
        else:
            for tap in taps:
                touch("Start", *tap)
                page.wait_for_timeout(50)
                touch("End")
            page.wait_for_timeout(50)
        lines = page.evaluate("recus")
        if move_ms := find_first_move_ms(lines):
            begun_ms = next(line["ms"] for line in lines if line["kind"] == "debut")
            return {"jeu prêt": next(line["ms"] for line in lines if line["kind"] == "pret") / 1000, "niveau en place": begun_ms / 1000, "première poussée": move_ms / 1000}
    raise SystemExit(f"la bille n'a pas bougé en {now_ms / 1000:.0f} s : le jeu s'ouvre-t-il sur un menu ? Voir « appuis »")


def pack(folder: Path) -> float:
    """Megabytes to download."""
    total = 0
    for path in [path for path in folder.iterdir() if path.suffix in tool.COMPRESSED_SUFFIXES]:
        packed = path.with_name(path.name + ".gz")
        if not packed.exists():
            packed.write_bytes(gzip.compress(path.read_bytes(), 9))
        total += packed.stat().st_size
    return total / 1e6


def main() -> None:
    options = dict(argument.split("=", 1) for argument in sys.argv[1:] if "=" in argument)
    names = [argument for argument in sys.argv[1:] if "=" not in argument] or [CURRENT]
    taps = [tuple(map(float, spot.split(","))) for spot in options.get("appuis", "").split(";") if spot]
    mbits = float(options.get("mbits", 20))
    with tempfile.TemporaryDirectory() as temporary, sync_playwright() as playwright:
        urls = {}
        for name in names:
            folder = Path(temporary) if name == CURRENT else Path(name)
            if name == CURRENT:
                tool.export_web(folder)
            print(f"{name} : {pack(folder):.1f} Mo à télécharger", flush=True)
            server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(PublishedHandler, directory=str(folder)))
            threading.Thread(target=server.serve_forever, daemon=True).start()
            urls[name] = f"http://127.0.0.1:{server.server_port}/index.html"
        found = {name: [] for name in names}
        for number in range(int(options.get("essais", 3))):
            for name in names:
                browser = playwright.chromium.launch(executable_path="/usr/bin/chromium", args=tool.BROWSER_ARGUMENTS)  # a new one: nothing is kept from the last time
                page = browser.new_context(viewport={"width": 390, "height": 844}, has_touch=True, is_mobile=True).new_page()
                found[name].append(open_once(page, urls[name], mbits=mbits, taps=taps))
                browser.close()
                print(f"{name}, essai {number + 1} : " + ", ".join(f"{what} {seconds:.1f} s" for what, seconds in found[name][-1].items()) + f" (charge du serveur {os.getloadavg()[0]:.1f})", flush=True)
    for name, times in found.items():
        for what in times[0]:
            values = [one[what] for one in times]
            print(f"{name} | {what} : {statistics.median(values):.1f} s au milieu, de {min(values):.1f} à {max(values):.1f}")


if __name__ == "__main__":
    main()
