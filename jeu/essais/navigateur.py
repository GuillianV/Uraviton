# Tries in a phone browser what the robot cannot: two fingers, a frozen page, a turned screen. Exports a copy of the game, never the game itself.
# From the root: xvfb-run -a -s "-screen 0 1600x1600x24" python jeu/essais/navigateur.py /tmp/dossier          (all the cases, 3 at a time)
import functools
import http.server
import re
import shutil
import subprocess
import sys
import threading
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from playwright.sync_api import sync_playwright

GAME = Path(__file__).resolve().parents[1]
ARGUMENTS = ["--no-sandbox", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"]


def export(folder: Path) -> Path:
    copy, web = folder / "copie", folder / "web"
    shutil.rmtree(copy, ignore_errors=True)
    shutil.copytree(GAME, copy, ignore=shutil.ignore_patterns("tests"))
    web.mkdir(parents=True, exist_ok=True)
    for name, old, new in [("project.godot", r'run/main_scene=".*"', 'run/main_scene="res://essais/navigateur.tscn"'), ("export_presets.cfg", r'exclude_filter=".*"', 'exclude_filter=""')]:
        path = copy / name
        path.write_text(re.sub(old, new, path.read_text()))
    done = subprocess.run(["godot", "--headless", "--path", str(copy), "--export-release", "Web", str(web / "index.html")], capture_output=True, text=True, timeout=300)
    if not (web / "index.wasm").exists():
        sys.exit(done.stdout + done.stderr)
    return web


class Phone:
    def __init__(self, playwright, url: str, folder: Path, name: str, *, size: tuple[int, int] = (390, 844), density: float = 1):
        self.name, self.folder = name, folder
        self.browser = playwright.chromium.launch(executable_path="/usr/bin/chromium", args=ARGUMENTS, headless=False)
        self.context = self.browser.new_context(viewport={"width": size[0], "height": size[1]}, device_scale_factor=density, has_touch=True, is_mobile=True)
        self.page = self.context.new_page()
        self.errors = []
        self.page.on("pageerror", lambda error: self.errors.append(str(error)))
        self.page.goto(url)
        self.page.wait_for_function("window.etats && etats.length > 30", timeout=90_000)
        self.cdp = self.context.new_cdp_session(self.page)

    def touch(self, kind: str, *points: tuple[int, float, float]) -> None:
        self.cdp.send("Input.dispatchTouchEvent", {"type": f"touch{kind}", "touchPoints": [{"id": i, "x": x, "y": y} for i, x, y in points]})

    def swipe(self, dx: float, dy: float, *, steps: int = 8, start=(195, 600), lift: bool = True) -> None:
        self.touch("Start", (0, *start))
        for step in range(1, steps + 1):
            self.touch("Move", (0, start[0] + dx * step / steps, start[1] + dy * step / steps))
            self.wait(16)
        if lift:
            self.touch("End")

    def wait(self, ms: int) -> None:
        self.page.wait_for_timeout(ms)

    def state(self) -> dict:
        names = ["ms", "x", "y", "z", "vx", "vz", "cap", "evenements", "dx", "dy", "pas"]
        return dict(zip(names, self.page.evaluate("etats[etats.length - 1]")))

    def say(self, moment: str) -> None:
        s = self.state()
        speed = (s["vx"] ** 2 + s["vz"] ** 2) ** 0.5
        print(f"{self.name} | {moment} : x {s['x']:.2f} y {s['y']:.2f} z {s['z']:.2f}, {speed:.2f} m/s, caméra {s['cap']:.0f}°, reçu {s['evenements']} événements, total ({s['dx']:.0f}, {s['dy']:.0f}) px", flush=True)

    def photo(self, name: str) -> None:
        self.page.screenshot(path=str(self.folder / f"{self.name}_{name}.png"))

    def longest_gap_ms(self) -> float:
        return self.page.evaluate("Math.max(...etats.slice(1).map((e, i) => e[0] - etats[i][0]))")

    def rate(self) -> float:
        return self.page.evaluate("(etats.length - 1) / (etats[etats.length - 1][0] - etats[0][0]) * 1000")


def normal(p: Phone) -> None:
    p.say("au repos")
    p.swipe(0, -100)
    p.say("juste après 100 px vers le haut en 8 événements")
    p.wait(3500)
    p.say("3,5 s après")


def fast(p: Phone) -> None:
    p.swipe(0, -600, steps=1, start=(195, 780))
    p.wait(50)
    p.say("juste après 600 px en un seul événement")
    p.wait(5000)
    p.say("5 s après")


def two_fingers(p: Phone) -> None:
    p.touch("Start", (0, 100, 700))
    p.touch("Start", (0, 100, 700), (1, 290, 700))
    for step in range(1, 9):
        p.touch("Move", (0, 100, 700 - 12.5 * step), (1, 290, 700 - 12.5 * step))
        p.wait(16)
    p.say("deux doigts, 100 px chacun vers le haut")
    before = p.state()
    p.touch("End", (0, 100, 600))
    p.wait(100)
    p.say("premier doigt levé, l'autre immobile")
    for step in range(1, 9):
        p.touch("Move", (1, 290, 600 + 5 * step))
        p.wait(16)
    after = p.state()
    p.say("l'autre doigt descend de 40 px")
    print(f"{p.name} | déplacement reçu pour ces 40 px : ({after['dx'] - before['dx']:.0f}, {after['dy'] - before['dy']:.0f})", flush=True)
    p.touch("End")
    p.wait(4000)
    p.say("doigts levés depuis 4 s")


def second_finger(p: Phone) -> None:
    """The first finger never moves. The second one lands and slides 40 px up."""
    p.touch("Start", (0, 100, 700))
    p.wait(100)
    p.touch("Start", (0, 100, 700), (1, 290, 600))
    p.wait(100)
    p.say("deux doigts posés, aucun n'a bougé")
    for step in range(1, 9):
        p.touch("Move", (0, 100, 700), (1, 290, 600 - 5 * step))
        p.wait(16)
    p.say("le second a glissé de 40 px vers le haut")
    p.touch("End")


def thumbs(p: Phone) -> None:
    """Two thumbs in turn, 60 px up each, the second lands before the first lifts."""
    p.touch("Start", (0, 100, 700))
    for step in range(1, 7):
        p.touch("Move", (0, 100, 700 - 10 * step))
        p.wait(16)
    p.say("pouce gauche, 60 px vers le haut")
    p.touch("Start", (0, 100, 640), (1, 290, 700))
    p.touch("End", (0, 100, 640))
    for step in range(1, 7):
        p.touch("Move", (1, 290, 700 - 10 * step))
        p.wait(16)
    p.say("pouce droit posé avant que le gauche se lève, 60 px vers le haut")
    p.touch("End")


def brushed(p: Phone) -> None:
    """The thumb slides up by 10 px steps. Halfway another finger lands and stays still."""
    p.touch("Start", (0, 100, 700))
    for step in range(1, 5):
        p.touch("Move", (0, 100, 700 - 10 * step))
        p.wait(16)
    p.say("le pouce a glissé de 40 px")
    p.photo("1_avant")
    p.touch("Start", (0, 100, 660), (1, 290, 600))
    p.touch("Move", (0, 100, 650), (1, 290, 600))
    p.wait(50)
    p.say("un autre doigt se pose sans bouger, le pouce glisse de 10 px de plus")
    p.photo("2_juste_apres")
    p.touch("End")
    p.wait(1000)
    p.say("1 s après")
    p.photo("3_une_seconde_apres")


def held(p: Phone) -> None:
    """Swipes to the edge on the right, then keeps the finger down, sliding up and down, during the fall."""
    p.swipe(150, 0, start=(100, 700))
    p.wait(900)  # the camera turns to the right
    p.touch("Start", (0, 195, 750))
    place, back_ms, is_falling = 750.0, None, False
    for _ in range(400):
        place = place - 4 if place > 150 else 750.0
        if place == 750.0:
            p.touch("End")
            p.touch("Start", (0, 195, place))
        p.touch("Move", (0, 195, place))
        p.wait(10)
        s = p.state()
        if not is_falling and s["y"] < -0.5:
            is_falling = True
            p.say("en chute, le doigt continue")
        if is_falling and back_ms is None and s["y"] > 0:
            back_ms = s["ms"]
            p.say("de retour au départ, le doigt monte toujours")
        if back_ms and s["ms"] - back_ms > 1000:
            break
    p.say("1 s après le retour, doigt jamais levé")
    p.touch("End")


def frozen(p: Phone) -> None:
    """The whole page stops in the middle of a swipe, as when the phone puts it to sleep."""
    p.swipe(30, -150, lift=False)
    p.say("en plein geste, avant la pause")
    p.cdp.send("Debugger.enable")
    p.cdp.send("Debugger.pause")
    threading.Event().wait(8)
    p.cdp.send("Debugger.resume")
    p.wait(100)
    p.say("0,1 s après 8 s de page arrêtée")
    p.wait(3000)
    p.say("3 s plus tard")
    p.touch("Cancel")
    before = p.state()
    p.swipe(0, -40, start=(60, 300))
    p.wait(50)
    after = p.state()
    print(f"{p.name} | geste neuf de (0, -40) fait ailleurs, reçu : ({after['dx'] - before['dx']:.0f}, {after['dy'] - before['dy']:.0f})", flush=True)


def hidden(p: Phone) -> None:
    p.cdp.send("Emulation.setFocusEmulationEnabled", {"enabled": False})
    p.swipe(0, -120)
    p.say("avant de changer d'onglet")
    window = p.cdp.send("Browser.getWindowForTarget")["windowId"]
    p.cdp.send("Browser.setWindowBounds", {"windowId": window, "bounds": {"windowState": "minimized"}})
    threading.Event().wait(8)
    print(f"{p.name} | page vue comme : {p.page.evaluate('document.visibilityState')}", flush=True)
    p.cdp.send("Browser.setWindowBounds", {"windowId": window, "bounds": {"windowState": "normal"}})
    p.wait(1000)
    p.say("1 s après le retour")


def turned(p: Phone) -> None:
    p.page.set_viewport_size({"width": 844, "height": 390})
    p.wait(800)
    p.photo("couche")
    p.swipe(0, -100, start=(400, 300))
    p.say("écran couché, 100 px vers le haut")
    p.wait(1500)
    p.page.set_viewport_size({"width": 390, "height": 844})
    p.wait(800)
    p.photo("debout")
    p.say("de nouveau debout")


CASES = {"normal": normal, "geste_rapide": fast, "deux_doigts": two_fingers, "second_doigt": second_finger, "pouces_alternes": thumbs, "doigt_qui_frole": brushed, "doigt_qui_frole_dessin": brushed, "doigt_garde": held, "page_gelee": frozen, "onglet_cache": hidden, "ecran_tourne": turned}


DRAWN = {"ecran_tourne", "doigt_qui_frole_dessin"}  # slow: only their pictures count


class QuietHandler(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *_: object) -> None:
        pass


def run(name: str, url: str, folder: Path) -> None:
    with sync_playwright() as playwright:
        phone = Phone(playwright, url, folder, name)
        try:
            CASES[name](phone)
            print(f"{name} | {phone.rate():.0f} images par seconde ici, plus long arrêt {phone.longest_gap_ms():.0f} ms, erreurs : {phone.errors}", flush=True)
        except Exception as error:
            print(f"{name} | ÉCHEC DE L'ESSAI : {error}", flush=True)
        phone.browser.close()


def main() -> None:
    folder = Path(sys.argv[1])
    folder.mkdir(parents=True, exist_ok=True)
    web = export(folder)
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(QuietHandler, directory=str(web)))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    names = sys.argv[2:] or list(CASES)
    with ThreadPoolExecutor(3) as pool:
        list(pool.map(lambda name: run(name, f"http://127.0.0.1:{server.server_port}/index.html" + ("?dessin" if name in DRAWN else ""), folder), names))


if __name__ == "__main__":
    main()
