# Tries to break the menu of the game in a phone browser: the real level with the simulated thumb, the sheets with real touches. Exports a copy that the page can watch (menu_sonde.gd).
# From the root: xvfb-run -a -s "-screen 0 1600x1600x24" python jeu/essais/menu.py DOSSIER [garde] [plat] [taille=360x614] [parcours ile jeu allers doigts relire singe1 vrai attente_tape ...]     no name: all of them, 5 at a time ; « garde » : the export of the last time ; taille: of the page, 390x665 if left out ; plat: pictures without 3D
# Writes pictures and the lines of the journal (DOSSIER/CAS.jsonl), that relire_menu.py plays again. Side effects: disk (DOSSIER), processes, a local server.
import functools
import http.server
import json
import random
import re
import shutil
import subprocess
import sys
import threading
import time
import traceback
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from playwright.sync_api import sync_playwright

GAME = Path(__file__).resolve().parents[1]
ARGUMENTS = ["--no-sandbox", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"]
SIZE = (390, 665)  # of the page; taille= changes it
HAS_3D = True  # on the pictures; plat: no, when the computer is too busy for them
WAIT_MS = 40_000
GAME_MS = 100_000
START = """window.recus = []; window.ordre = {sans_3d: true}; addEventListener('message', e => e.data.uraviton && recus.push(e.data.uraviton));
for (const name of ['instantiate', 'instantiateStreaming']) { const old = WebAssembly[name];
  WebAssembly[name] = async (...a) => { const made = await old.apply(WebAssembly, a); const all = [...Object.values((made.instance || made).exports), ...Object.values(a[1] || {}).flatMap(m => Object.values(m))];
    window.tas = all.find(x => x instanceof WebAssembly.Memory) || window.tas; return made } }"""


# A page that freezes gets the taps of the freeze all at once when it wakes up: 150 taps are booked before, one each 40 ms. They stop as soon as the loading screen leaves the fingers to the game.
STORM = """places => { window.orage = true; window.appuis = 0; const c = document.querySelector('canvas');
  const send = (kind, at) => { const t = new Touch({identifier: 5, target: c, clientX: at[0], clientY: at[1]}), on = kind === 'end' ? [] : [t];
    c.dispatchEvent(new TouchEvent('touch' + kind, {changedTouches: [t], touches: on, targetTouches: on, bubbles: true, cancelable: true})) };
  for (let i = 0; i < 150; i++) setTimeout(() => { if (!window.orage || window.etat.ecran === 'fondu' || (!window.etat.ile && !window.etat.ecran)) { window.orage = false; return }
    const at = places[i % places.length]; send('start', at); send('end', at); window.appuis++ }, 250 + i * 40) }"""


def export(folder: Path) -> Path:
    copy, web = folder / "copie", folder / "web"
    shutil.rmtree(copy, ignore_errors=True)
    shutil.copytree(GAME, copy, ignore=shutil.ignore_patterns("tests", "cote.*"))  # cote.gd stands on a test
    web.mkdir(parents=True, exist_ok=True)
    for name, old, new in [("project.godot", r"\[autoload\]\n", '[autoload]\nMenuSonde="*res://essais/menu_sonde.gd"\n'), ("project.godot", r"\[rendering\]\n", "[rendering]\nscaling_3d/scale=0.5\n"),
                           ("export_presets.cfg", r'exclude_filter=".*"', 'exclude_filter=""')]:
        path = copy / name
        text, count = re.subn(old, new, path.read_text())
        assert count == 1, name
        path.write_text(text)
    done = subprocess.run(["godot", "--headless", "--path", str(copy), "--export-release", "Web", str(web / "index.html")], capture_output=True, text=True, timeout=300)
    if not (web / "index.wasm").exists() or "SCRIPT ERROR" in done.stdout + done.stderr:
        sys.exit(done.stdout + done.stderr)
    return web


class Phone:
    def __init__(self, playwright, url: str, folder: Path, name: str, size: tuple[int, int] | None = None):
        self.name, self.folder, self.problems, self.errors, self.held, self.console = name, folder, [], [], {}, Counter()
        self.browser = playwright.chromium.launch(executable_path="/usr/bin/chromium", args=ARGUMENTS, headless=False)
        width, height = size or SIZE
        context = self.browser.new_context(viewport={"width": width, "height": height}, has_touch=True, is_mobile=True)
        context.add_init_script(START)
        self.page = context.new_page()
        self.page.on("pageerror", lambda error: self.errors.append(f"page : {error}"))
        self.page.on("console", lambda line: self.errors.append(f"console : {line.text[:300]}") if line.type == "error" else None)
        self.page.on("console", lambda line: self.console.update([f"{line.type} : {line.text[:160]}"]) if "JOURNAL" not in line.text else None)
        self.page.goto(url)
        self.cdp = context.new_cdp_session(self.page)
        self.until("etat.ile" if name.endswith("_vite") else "etat.ile && etat.pret")

    # What the page tells

    def read(self, what: str):
        return self.page.evaluate(f"etat.{what}")

    def until(self, rule: str, ms: int = WAIT_MS) -> None:
        self.page.wait_for_function(f"window.etat && ({rule})", timeout=ms)

    def wait(self, ms: int) -> None:
        self.page.wait_for_timeout(ms)

    def count(self, kind: str) -> int:
        return self.page.evaluate(f"recus.filter(e => e.kind === '{kind}').length")

    def lines(self) -> list[dict]:
        return self.page.evaluate("recus")

    def say(self, text: str) -> None:
        print(f"{self.name} | {text}", flush=True)

    def check(self, is_true: bool, rule: str) -> None:
        self.say(f"{'oui' if is_true else 'NON'} : {rule}")
        if not is_true:
            self.problems.append(rule)

    def picture(self, name: str, has_3d: bool = True) -> None:
        self.page.evaluate(f"ordre.sans_3d = {'false' if has_3d and HAS_3D else 'true'}")
        self.wait(1200 if has_3d and HAS_3D else 200)
        self.page.screenshot(path=str(self.folder / f"{self.name}_{name}.png"), timeout=90_000)
        self.page.evaluate("ordre.sans_3d = true")

    def weigh(self) -> dict:
        return self.page.evaluate("({noeuds: etat.noeuds, objets: etat.objets, ressources: etat.ressources, video_mo: +etat.video_mo.toFixed(1), tas_mo: window.tas ? +(tas.buffer.byteLength / 1e6).toFixed(1) : null})")

    # Fingers

    def touch(self, kind: str, *points: tuple[int, float, float]) -> None:
        self.cdp.send("Input.dispatchTouchEvent", {"type": f"touch{kind}", "touchPoints": [{"id": i, "x": x, "y": y} for i, x, y in points]})

    def down(self, finger: int, x: float, y: float) -> None:
        self.held[finger] = (x, y)
        self.touch("Start", *[(i, *at) for i, at in self.held.items()])

    def move(self, finger: int, x: float, y: float) -> None:
        self.held[finger] = (x, y)
        self.touch("Move", *[(i, *at) for i, at in self.held.items()])

    def up(self, finger: int) -> None:
        """Chromium lifts the finger that « touchEnd » names, the others stay."""
        self.touch("End", (finger, *self.held.pop(finger)))

    def find(self, name: str) -> tuple[float, float]:
        return tuple(self.read(f"zones.{name}")[:2])

    def tap_at(self, x: float, y: float, ms: int = 50) -> None:
        self.touch("Start", (0, x, y))
        self.wait(ms)
        self.touch("End")

    def tap(self, name: str) -> None:
        self.tap_at(*self.find(name))

    def slide(self, start: tuple[float, float], end: tuple[float, float], steps: int = 6) -> None:
        self.touch("Start", (0, *start))
        for step in range(1, steps + 1):
            self.touch("Move", (0, *(a + (b - a) * step / steps for a, b in zip(start, end))))
            self.wait(16)
        self.touch("End")

    # Ways through the game

    def open_level(self) -> None:
        begun = self.count("debut")
        self.tap("jouer")
        self.until("etat.lieu === 'ilot' && etat.feuille && etat.calme")
        self.wait(500)
        self.tap("ilot_jouer")
        self.until(f"!etat.ile && recus.filter(e => e.kind === 'debut').length > {begun} && etat.ecran === ''")

    def play_to_mast(self, seed: int, player: str = "rapide") -> None:
        won = self.count("reussite")
        self.page.evaluate(f"Object.assign(ordre, {{pouce: '{player}', graine: {seed}}})")
        self.until(f"recus.filter(e => e.kind === 'reussite').length > {won}", GAME_MS)
        self.page.evaluate("ordre.pouce = null")
        self.until("etat.feuille && !etat.sourde")

    def go_home(self) -> None:
        self.tap("fin_retour")
        self.until("etat.ile && etat.pret && etat.calme")

    def close_place(self) -> None:
        """« Retour ». The card of an islet has none: the finger brings the ball back over the bridge."""
        if self.read("lieu") != "ilot":
            self.tap(f"{self.read('lieu')}_retour")
            self.until("!etat.lieu && etat.calme")
            return
        top = self.page.viewport_size["height"] * 0.35
        for _gesture in range(6):
            self.slide((195, top), (210, top + 150))
            self.wait(300)
            self.until("etat.calme")
            self.wait(1500)  # the card comes back if the ball is still on the islet
            if not self.read("lieu"):
                return
        raise RuntimeError("la boule ne revient pas de l'îlot")

    def end_game(self) -> None:
        """A push, then the ball is put on the mast."""
        won = self.count("reussite")
        self.slide((195, 420), (195, 330))
        self.until("etat.part")
        self.page.evaluate("ordre.mats = (ordre.mats || 0) + 1")
        self.until(f"etat.fini && recus.filter(e => e.kind === 'reussite').length > {won}")

    def is_alive(self, after: str) -> None:
        """From wherever it is: back to the island, into the level, to the mast, and back, by plain taps."""
        try:
            self.wait(1000)  # the last tap may have been « Jouer »: the level opens
            self.until("etat.ecran === ''")
            self.until("etat.ile || !etat.fini || !etat.sourde", 5000)
            if self.read("ile"):
                self.until("etat.calme", 5000)
                if self.read("lieu"):
                    self.until("etat.feuille", 5000)
                    self.wait(450)
                    self.close_place()
                self.open_level()
            if not self.read("fini"):
                self.wait(400)
                self.end_game()
            self.until("etat.feuille && !etat.sourde", 5000)
            self.go_home()
            most = self.read("plus")
            self.check(most == {"niveaux": 1, "scenes": 1, "billes": 1}, f"{after} : pas bloqué, un seul niveau à la fois")
        except Exception as error:
            self.check(False, f"{after} : BLOQUÉ ({str(error).splitlines()[0]}) {self.page.evaluate('JSON.stringify(etat)')[:700]}")
            self.picture("bloque")
            raise


def tour(p: Phone) -> None:
    """The whole visit: island, the real level to the mast, once more, back to the island that has grown, another ball, the level again."""
    p.check(p.read("etape") == 0 and p.count("debut") == 0, "le jeu s'ouvre sur l'île du premier jour")
    p.open_level()
    p.wait(1000)
    p.check(p.read("chrono") == 0 and not p.read("part") and p.read("vitesse") < 0.05, f"avant la première poussée : chrono {p.read('chrono')}, vitesse {p.read('vitesse'):.4f} m/s")
    p.picture("02_niveau")
    p.play_to_mast(1)
    first_s = p.read("chrono")
    p.check(p.read("note") == [], f"fin 1 : {first_s:.2f} s, {p.count('chute')} chute, {p.read('note')}")
    p.picture("03_fin")
    p.tap("fin_recommencer")
    p.until("!etat.feuille && !etat.fini")
    p.check(p.read("chrono") == 0 and not p.read("part") and p.count("debut") == 2, "« Recommencer » : un appui, chrono à 0")
    p.play_to_mast(5)
    second_s = p.read("chrono")
    word = "Nouveau record" if round(second_s, 2) < round(first_s, 2) else "Ton record"
    p.check(p.read("note")[0] == word, f"fin 2 : {second_s:.2f} s, {p.count('chute')} chute en tout, {p.read('note')}")
    p.picture("04_fin_2")
    p.go_home()
    p.check(p.read("etape") == 1 and p.read("lieu") == "", "« Retour » : l'île a grandi")
    p.check([round(t, 2) for t in p.read("temps")] == sorted([round(first_s, 2), round(second_s, 2)]), f"les deux temps sont gardés : {p.read('temps')}")
    p.say(f"boules {p.read('boules')}, succès {p.read('succes')}")
    p.picture("05_ile_grandie")
    p.tap("atelier")
    p.until("etat.lieu === 'atelier' && etat.feuille && etat.calme")
    p.wait(500)
    p.tap("boule_jaune")
    p.wait(400)
    p.picture("06_atelier")
    p.tap("atelier_choisir")
    p.until("etat.boule === 'jaune'")
    p.wait(500)
    if p.read("lieu"):
        p.tap("atelier_retour")
    p.until("etat.lieu === '' && etat.calme")
    p.picture("07_ile_jaune")
    p.open_level()
    p.check(p.read("look") == "jaune", "la boule choisie roule dans le niveau")
    p.play_to_mast(6)
    p.say(f"fin 3 : {p.read('chrono'):.2f} s, {p.read('note')}")
    p.picture("09_fin_3")
    p.check(p.read("plus") == {"niveaux": 1, "scenes": 1, "billes": 1}, f"jamais deux niveaux à la fois : {p.read('plus')}")
    kinds = Counter(line["kind"] for line in p.lines())
    p.check(kinds["debut"] == 3 and kinds["reussite"] == 3 and kinds["images"] > 5, f"journal : {dict(kinds)}")


def open_places(p: Phone) -> None:
    """The workshop and the tree open nothing before a first finish."""
    p.open_level()
    p.end_game()
    p.until("etat.feuille && !etat.sourde")
    p.go_home()


def hurry_home(p: Phone) -> None:
    """On the island, a player who does not wait."""
    play = p.find("jouer")
    p.slide(play, (play[0], play[1] - 200))
    p.wait(300)
    p.check(p.read("lieu") == "", "glisser hors de « Jouer » ne joue pas")
    p.slide((play[0], play[1] - 200), play)
    p.wait(300)
    p.check(p.read("lieu") == "", "glisser vers « Jouer » ne joue pas")
    p.until("etat.calme")
    for name in ("atelier", "arbre"):
        p.tap(name)
        p.wait(600)
        p.check(p.read("lieu") == "", f"premier jour, {name} vide : rien ne s'ouvre")
    open_places(p)
    closed_in = Counter()
    for name in ("atelier", "arbre"):
        for _again in range(4):  # « Retour » at once, while the sheet comes up: the button moves, a tap may fall beside it
            p.until("!etat.lieu && etat.calme", 5000)  # while the view moves, the place of the workshop is soon the one of the tree
            p.tap(name)
            p.until(f"etat.lieu === '{name}' && etat.zones.{name}_retour[2]", 5000)
            taps = 0
            while p.read("lieu") == name and taps < 6:
                p.tap(f"{name}_retour")
                taps += 1
                p.wait(60 if taps < 3 else 600)  # then like a player who looks again
            closed_in[taps] += 1
            p.check(p.read("lieu") == "", f"{name} : « Retour » aussitôt, fermé en {taps} appui(s)")
    p.say(f"appuis pour fermer : {dict(closed_in)}")
    p.is_alive("Retour aussitôt, 8 fois")
    a, b = p.find("jouer"), p.find("atelier")
    p.down(0, *a)
    p.down(1, *b)
    p.wait(60)
    p.up(0)
    p.up(1)
    p.is_alive("« Jouer » et l'atelier, deux doigts ensemble")
    p.down(0, 60, 480)
    p.down(1, *p.find("jouer"))
    p.wait(50)
    p.up(1)
    p.wait(300)
    p.check(p.read("lieu") == "ilot", "un doigt posé sur l'herbe, « Jouer » répond à l'autre")
    p.up(0)
    p.is_alive("un doigt posé sur l'herbe, « Jouer » de l'autre")
    begun = p.count("debut")
    for _tap in range(25):
        p.tap_at(*play, 20)
        p.wait(50)
    p.wait(1500)
    p.check(p.count("debut") - begun <= 1, f"25 appuis à la même place : {p.count('debut') - begun} niveau ouvert, chrono {p.page.evaluate('etat.chrono')}")
    p.is_alive("25 appuis sur « Jouer »")


def hurry_game(p: Phone) -> None:
    """In the level and at its end, a player who does not wait."""
    p.open_level()
    p.wait(500)
    begun, left = p.count("debut"), p.count("abandon")
    for turn in range(10):
        p.slide((195, 450), (195, 250), 4)
        p.wait(250 if turn % 2 else 20)
        p.tap("recommencer")
    p.wait(300)
    p.check(p.count("debut") - begun == 10 and p.count("abandon") - left == 10, f"recommencer dix fois : {p.count('debut') - begun} départs")
    p.check(p.read("chrono") == 0 and p.read("vitesse") < 0.05, f"puis chrono {p.read('chrono')}, vitesse {p.read('vitesse'):.4f}")
    p.tap("recommencer")
    p.tap("recommencer")
    p.wait(600)
    p.down(0, 195, 450)
    p.wait(50)
    p.move(0, 195, 400)
    p.until("etat.part")
    p.down(1, *p.find("recommencer"))
    p.wait(50)
    p.up(1)
    p.until("!etat.part", 3000)
    p.wait(600)
    p.check(p.read("chrono") == 0, f"un doigt qui conduit, l'autre sur « recommencer » : chrono {p.read('chrono'):.2f}")
    p.move(0, 195, 300)
    p.wait(300)
    p.say(f"le doigt resté posé glisse encore : parti {p.read('part')}")
    p.up(0)
    p.wait(300)
    p.end_game()
    for _tap in range(5):  # deaf for 0.6 s
        p.tap("fin_recommencer")
    p.wait(1200)
    p.is_alive("appuis dès que la fin s'ouvre")
    p.open_level()
    p.end_game()
    p.until("!etat.sourde")
    begun = p.count("debut")
    a, b = p.find("fin_recommencer"), p.find("fin_retour")
    p.down(0, *a)
    p.down(1, *b)
    p.wait(50)
    p.up(0)
    p.up(1)
    p.wait(1500)
    p.say(f"« Recommencer » et « Retour » ensemble : {'île' if p.read('ile') else 'niveau'}, {p.count('debut') - begun} départ")
    p.is_alive("« Recommencer » et « Retour », deux doigts ensemble")
    p.open_level()
    p.end_game()
    p.until("!etat.sourde")
    back = p.find("fin_retour")
    for _tap in range(8):
        p.tap_at(*back, 20)
        p.wait(40)
    p.is_alive("huit appuis sur « Retour »")
    p.open_level()
    p.end_game()
    p.until("!etat.sourde")
    p.slide(p.find("fin_recommencer"), (239, 300))
    p.wait(400)
    p.check(p.read("fini"), "glisser hors de « Recommencer » ne recommence pas")


def trips(p: Phone) -> None:
    """Five times island, level, mast, island: is the memory given back?"""
    weights = []
    for trip in range(7):
        p.open_level()
        p.wait(300)
        p.end_game()
        p.until("etat.feuille && !etat.sourde")
        p.go_home()
        p.wait(500)
        weights.append(p.weigh())
        p.say(f"retour {trip + 1} : {weights[-1]}")
    first, last = weights[3], weights[-1]
    for name in ("noeuds", "objets", "ressources", "video_mo", "tas_mo"):
        p.check(last[name] <= first[name], f"{name} après 4 puis 7 retours : {first[name]} puis {last[name]}")


def fingers(p: Phone) -> None:
    """The finger that opens the level pushes nothing; the page is turned, hidden, shown again."""
    p.tap("jouer")
    p.until("etat.lieu === 'ilot' && etat.feuille && etat.calme")
    p.wait(500)
    x, y = p.find("ilot_jouer")
    p.down(1, 195, 250)  # a second finger rests on the picture
    p.down(0, x, y)
    p.wait(50)
    p.up(0)
    p.until("!etat.ile")
    p.wait(600)
    p.check(p.read("chrono") == 0 and p.read("vitesse") < 0.05, f"un autre doigt reste posé : chrono {p.read('chrono')}, vitesse {p.read('vitesse'):.4f}")
    p.move(1, 195, 150)
    p.wait(200)
    p.say(f"ce doigt glisse ensuite de 100 px : parti {p.read('part')}, vitesse {p.read('vitesse'):.2f}")
    p.up(1)
    p.end_game()
    p.until("!etat.sourde")
    p.go_home()
    p.tap("jouer")
    p.until("etat.lieu === 'ilot' && etat.feuille && etat.calme")
    p.wait(500)
    p.tap_at(*p.find("ilot_jouer"), 700)  # a long press
    p.until("!etat.ile")
    p.wait(1000)
    p.check(p.read("chrono") == 0 and not p.read("part") and p.read("vitesse") < 0.05, f"appui long sur « Jouer » : chrono {p.read('chrono')}, vitesse {p.read('vitesse'):.4f}")
    p.slide((195, 450), (195, 350))
    p.wait(300)
    p.page.set_viewport_size({"width": SIZE[1], "height": SIZE[0]})
    p.wait(1200)
    p.picture("couche")
    p.page.set_viewport_size({"width": SIZE[0], "height": SIZE[1]})
    p.wait(1200)
    p.tap("recommencer")
    p.wait(300)
    p.check(p.read("chrono") == 0, "écran couché puis remis debout : « recommencer » répond")
    p.is_alive("écran tourné en jeu")
    p.page.set_viewport_size({"width": SIZE[1], "height": SIZE[0]})
    p.wait(1000)
    p.picture("ile_couchee")
    p.page.set_viewport_size({"width": SIZE[0], "height": SIZE[1]})
    p.wait(1000)
    p.open_level()
    p.slide((195, 450), (195, 350))
    p.cdp.send("Debugger.enable")
    p.cdp.send("Debugger.pause")
    time.sleep(4)
    p.cdp.send("Debugger.resume")
    p.wait(500)
    p.say(f"page arrêtée 4 s en jeu : chrono {p.read('chrono'):.2f}")
    p.is_alive("page arrêtée puis reprise")


def real_level(p: Phone) -> None:
    """The real level by touch, to the mast, four times: first game, after « Retour » twice, after « Recommencer »."""
    for game, way in enumerate(["premier Jouer", "retour puis Jouer", "retour puis Jouer", "Recommencer"]):
        if way == "Recommencer":
            p.tap("fin_recommencer")
            p.until("!etat.fini && !etat.feuille")
        else:
            if game:
                p.go_home()
            p.open_level()
        p.wait(800)
        p.check(p.read("chrono") == 0 and not p.read("part") and p.read("vitesse") < 0.05, f"{way} : chrono {p.read('chrono')}, vitesse {p.read('vitesse'):.4f}, bille {[round(x, 2) for x in p.read('bille')]}")
        if not game:
            p.picture("depart")
        falls, begun_s = p.count("chute"), time.monotonic()
        p.play_to_mast(game + 1)
        p.check(p.read("fini"), f"{way} : au mât, chrono {p.read('chrono'):.2f} s ({time.monotonic() - begun_s:.0f} s de montre), {p.count('chute') - falls} chute, {p.read('note')}")
        if game in (0, 2):
            p.picture(f"fin{game + 1}")
    p.go_home()
    p.check(len(p.read("temps")) == 4 or len(p.read("temps")) == 3, f"temps gardés : {p.read('temps')}")
    p.check(p.read("plus") == {"niveaux": 1, "scenes": 1, "billes": 1}, f"jamais deux niveaux à la fois : {p.read('plus')}")
    p.picture("ile")


def impatient(p: Phone, how: str, is_slow: bool) -> None:
    """The loading screen comes once for each page: one way to be impatient for each case. is_slow: with the 3D picture, a few images per second here."""
    p.page.evaluate(f"ordre.sans_3d = {'false' if is_slow else 'true'}")
    if how == "vite":
        p.until("etat.zones.jouer")
        p.say(f"« Jouer » pendant que le niveau se construit : prêt {p.read('pret')}")
    p.tap("jouer")
    p.until("etat.lieu === 'ilot' && etat.feuille && etat.calme")
    p.wait(500)
    x, y = p.find("ilot_jouer")
    p.page.evaluate("""window.vus = []; window.guet = setInterval(() => { const e = window.etat, last = vus.at(-1); if (!last || last[1] !== e.ecran || last[2] !== e.part || last[3] !== e.ile) vus.push([Math.round(performance.now()), e.ecran, !!e.part, e.ile]) }, 4)""")
    if how in ("tape", "vite"):
        p.page.evaluate(STORM, [[x, y], [195, 300], [330, 40], [60, 500], [195, 450]])
    if how == "deja":
        p.down(1, 195, 250)  # on the picture, before the tap
    if how == "double":
        p.tap_at(x, y, 15)
        p.tap_at(x, y, 15)
        p.tap_at(x, y, 15)
    elif how == "deja":
        p.down(0, x, y)
        p.wait(40)
        p.up(0)
    else:
        p.tap_at(x, y, 30)
    count, ended_s = 0, time.monotonic() + 40
    p.until("etat.ecran !== '' || !etat.ile")
    if how in ("pose", "glisse"):
        p.down(2, 195, 400)
    while p.read("ile") or p.read("ecran") == "plein":
        assert time.monotonic() < ended_s, "l'écran de chargement ne part pas"
        count += 1
        if how == "glisse":
            p.move(2, 195, 400 - count % 2 * 60)  # up and down, never lifted
        p.wait(15)
    told = p.page.evaluate("[etat.chrono, etat.part, etat.vitesse, etat.ecran]")
    p.page.evaluate("window.orage = false")
    if how in ("tape", "vite"):
        count = p.page.evaluate("window.appuis")
    p.say(f"{count} gestes pendant l'écran ; quand il s'efface : chrono {told[0]}, parti {told[1]}, vitesse {told[2]:.3f}, écran « {told[3]} »")
    p.wait(1500)
    p.check(p.read("chrono") == 0 and not p.read("part") and p.read("vitesse") < 0.05, f"1,5 s plus tard, sans nouveau geste : chrono {p.read('chrono'):.2f}, vitesse {p.read('vitesse'):.4f}")
    p.check(p.count("debut") == 1 and p.count("abandon") == 0, f"{p.count('debut')} départ, {p.count('abandon')} abandon ; muet {p.read('muet')}")
    if p.held:
        finger = next(iter(p.held))
        x0, y0 = p.held[finger]
        for step in range(1, 9):
            p.move(finger, x0, y0 - 15 * step)
            p.wait(16)
        p.say(f"le doigt gardé glisse de 120 px : parti {p.read('part')}, vitesse {p.read('vitesse'):.2f}")
        p.up(finger)
        p.wait(200)
        p.tap("recommencer")
        p.wait(700)
        p.check(p.read("chrono") == 0, "« recommencer » répond")
    p.slide((195, 420), (195, 300))
    p.say(f"un geste neuf de 120 px : parti {p.read('part')}, vitesse {p.read('vitesse'):.2f}")
    seen = p.page.evaluate("(clearInterval(guet), vus)")
    p.say("vu : " + ", ".join(f"{at - seen[0][0]} ms {screen or 'rien'}{' parti' if runs else ''}{' île' if home else ''}" for at, screen, runs, home in seen))
    p.page.evaluate("ordre.sans_3d = true")
    p.is_alive(f"chargement, {how}")


def monkey(p: Phone, seed: int) -> None:
    """Forty seconds of anything, ten times per second. The seed gives the same fingers, not the same images."""
    dice, ended_s, done = random.Random(seed), time.monotonic() + 40, Counter()
    while time.monotonic() < ended_s:
        names = [name for name, zone in p.read("zones").items() if zone[2] and 0 < zone[0] < SIZE[0] and 0 < zone[1] < SIZE[1]] or ["son"]
        name, other = dice.choice(names), dice.choice(names)
        anywhere = (dice.uniform(5, SIZE[0] - 5), dice.uniform(5, SIZE[1] - 5))
        act = dice.choices(["appui", "double", "glisse", "deux", "ailleurs", "mat"], [5, 2, 3, 2, 2, 2])[0]
        done[act] += 1
        if act == "appui":
            p.tap(name)
        elif act == "double":
            at = p.find(name)
            p.tap_at(*at, 15)
            p.tap_at(*at)
        elif act == "glisse":
            p.slide(p.find(name) if dice.random() < 0.5 else anywhere, (dice.uniform(5, SIZE[0] - 5), dice.uniform(5, SIZE[1] - 5)), dice.randint(2, 8))
        elif act == "deux":
            p.down(0, *p.find(name))
            p.down(1, *(p.find(other) if other in p.read("zones") else anywhere))
            first = dice.randint(0, 1)
            p.move(first, *anywhere) if dice.random() < 0.5 else None
            p.wait(dice.randint(0, 120))
            p.up(first)
            p.wait(dice.randint(0, 120))
            p.up(1 - first)
        elif act == "ailleurs":
            p.tap_at(*anywhere, 20)
        elif not p.read("ile"):
            p.page.evaluate("ordre.mats = (ordre.mats || 0) + 1")
        p.wait(dice.choice([0, 30, 100, 300, 700]))
    counts = Counter(line["kind"] for line in p.lines())
    p.say(f"{dict(done)} ; {counts['debut']} départs, {counts['reussite']} arrivées")
    p.is_alive(f"singe, graine {seed}")


def short_session(p: Phone) -> None:
    """Every button once, in half a minute: to see it again with relire_menu.py."""
    p.open_level()
    p.page.evaluate("Object.assign(ordre, {pouce: 'bon', graine: 1})")
    p.wait(4000)
    p.page.evaluate("ordre.pouce = null")
    p.wait(300)
    p.end_game()
    p.until("etat.feuille && !etat.sourde")
    p.wait(500)
    p.tap("fin_recommencer")
    p.until("!etat.fini && etat.chrono === 0")
    p.wait(1000)
    p.end_game()
    p.until("etat.feuille && !etat.sourde")
    p.wait(500)
    p.go_home()
    p.wait(500)
    p.open_level()
    p.wait(1500)


CASES = {"parcours": tour, "relire": short_session, "ile": hurry_home, "jeu": hurry_game, "allers": trips, "doigts": fingers, "vrai": real_level, **{f"attente_{how}": functools.partial(impatient, how=how, is_slow=False) for how in ("tape", "double", "pose", "deja", "glisse", "vite")},
         **{f"lent_{how}": functools.partial(impatient, how=how, is_slow=True) for how in ("tape", "pose", "glisse")}, **{f"singe{seed}": functools.partial(monkey, seed=seed) for seed in (1, 2, 3)}}


def run(case: str, url: str, folder: Path) -> list[str]:
    with sync_playwright() as playwright:
        p, begun_s = Phone(playwright, url, folder, case), time.monotonic()
        try:
            CASES[case](p)
        except Exception as error:
            p.problems.append(f"{type(error).__name__} : {str(error)[:200]} ; ligne {[f.lineno for f in traceback.extract_tb(error.__traceback__) if f.filename == __file__]} ; {p.page.evaluate('JSON.stringify(etat)')[:900]}")
            p.picture("echec")
        lines = p.lines()
        (folder / f"{case}.jsonl").write_text("".join(json.dumps(line) + "\n" for line in lines))
        p.say(f"journal : {dict(Counter(line['kind'] for line in lines))} ; {time.monotonic() - begun_s:.0f} s")
        for text, count in p.console.items():
            p.say(f"console, {count} fois : {text}")
        found = p.problems + p.errors
        p.browser.close()
        return [f"{case} : {problem}" for problem in found]


def main() -> None:
    global SIZE, HAS_3D
    folder, names = Path(sys.argv[1]).resolve(), sys.argv[2:]
    for name in [name for name in names if name.startswith("taille=")]:
        SIZE = tuple(int(side) for side in name.removeprefix("taille=").split("x"))
        names.remove(name)
    if "plat" in names:
        names.remove("plat")
        HAS_3D = False
    folder.mkdir(parents=True, exist_ok=True)
    web = folder / "web"
    if "garde" in names:  # the export of the last time
        names.remove("garde")
    else:
        web = export(folder)
    names = names or list(CASES)
    class Quiet(http.server.SimpleHTTPRequestHandler):
        def log_message(self, *_):
            pass
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Quiet, directory=web))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    with ThreadPoolExecutor(5) as pool:
        problems = [problem for found in pool.map(lambda name: run(name, f"http://127.0.0.1:{server.server_port}/index.html", folder), names) for problem in found]
    print("\n".join(problems) or "aucun problème vu")
    sys.exit(1 if problems else 0)


if __name__ == "__main__":
    main()
