# The card of the islet in a phone browser, with real touches: is the player ever stuck, does the card come or blink when it should not, what is left of it after a game. Same export as menu.py, whose Phone it uses.
# From the root: xvfb-run -a -s "-screen 0 1600x1600x24" python jeu/essais/ilot.py DOSSIER [garde] [3d] [360x614:places ...]     no case: all of them at the three sizes, 5 at a time ; 3d: pictures with the island drawn, slow
# Cases: places (from everywhere, home again and « Jouer »), tremble, doigt, retours, nouveau. Side effects: disk (DOSSIER), processes, a local server.
import functools
import http.server
import json
import math
import random
import sys
import threading
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import menu
from playwright.sync_api import sync_playwright

SIZES = ["360x614", "390x844", "932x516"]
ISLET = [(-1.0, -9.2), (-1.4, -12.4)]  # HomePlaces.STAGES
NORTH = [-5.1, -8.0]
AROUND = {"mât": (-0.5, -0.1), "coin gauche": (-1.0, 0.8), "arbre": (0.3, -0.9), "fond": (0.4, -1.1), "bord droit": (1.4, 0.4), "bout du pont": (0.7, 1.7)}  # from the middle of the islet
STILL = "etat.ile && !etat.roule_seule && etat.boule_mps < 0.02"
CARD = "etat.lieu === 'ilot' && etat.feuille"


class Player(menu.Phone):
    puts = 0

    def put(self, x: float, z: float) -> None:
        self.puts += 1
        self.page.evaluate(f"ordre.pose = {{fois: {self.puts}, x: {x}, z: {z}}}")
        self.until(f"Math.hypot(etat.ou.x - {x}, etat.ou.z - {z}) < 1.2 && {STILL}")

    def cards(self) -> list[dict]:
        return self.read("cartes")

    def push(self, away_deg: float, length: float, hold_ms: int = 0) -> None:
        """away_deg: 0 to the top of the screen, 90 to the right. The whole gesture is on the glass, in its middle."""
        size = self.page.viewport_size
        x, y = (math.sin(math.radians(away_deg)) * length / 2, -math.cos(math.radians(away_deg)) * length / 2)
        middle = (size["width"] / 2, size["height"] * 0.42)
        start, end = (middle[0] - x, middle[1] - y), (middle[0] + x, middle[1] + y)
        if hold_ms:
            self.down(0, *start)
            for step in range(1, 7):
                self.move(0, start[0] + (end[0] - start[0]) * step / 6, start[1] + (end[1] - start[1]) * step / 6)
                self.wait(16)
            self.wait(hold_ms)
        else:
            self.slide(start, end)

    def aim(self, x: float, z: float) -> float:
        """The same in metres on the island: the camera looks north, the push goes the way of the glass."""
        ball = self.read("ou")
        return math.degrees(math.atan2(x - ball["x"], ball["z"] - z))

    def grow(self) -> None:
        self.open_level()
        self.wait(400)
        self.end_game()
        self.until("etat.feuille && !etat.sourde")
        self.go_home()

    def play_card(self, after: str) -> None:
        """« Jouer » of the card opens the level, « Retour » brings the island back without a card."""
        begun = self.count("debut")
        self.until(f"({CARD}) && etat.zones.ilot_jouer[2]", 6000)
        self.wait(450)
        seen = len(self.cards())
        self.tap("ilot_jouer")
        self.until(f"!etat.ile && recus.filter(e => e.kind === 'debut').length > {begun} && etat.ecran === ''")
        self.check(True, f"{after} : « Jouer » de la carte ouvre le niveau")
        self.wait(400)
        self.end_game()
        self.until("etat.feuille && !etat.sourde")
        self.go_home()
        self.wait(1500)
        opened = sum(card["ouvre"] for card in self.cards()[seen:])
        self.check(not self.read("lieu") and self.read("ou.terre") and self.read("zones.jouer")[2] and not opened, f"{after}, retour : boule sur l'île en ({self.read('ou.x'):.1f} ; {self.read('ou.z'):.1f}), pas de carte, « Jouer » montré")
        self.picture("retour")


def places(p: Player) -> None:
    """From each place of the islet, of the bridge and of the edge of the water: the way home, then « Jouer »."""
    for stage in (0, 1):
        if stage:
            p.grow()
        middle, north = ISLET[stage], NORTH[stage] + 0.25
        spots = {name: (middle[0] + x, middle[1] + z) for name, (x, z) in AROUND.items()}
        most = 0
        for name, spot in spots.items():
            p.put(*spot)
            p.until(CARD, 5000)
            for gesture in range(1, 7):
                before = p.read("ou")
                on_islet = before["ilot"]
                p.push(p.aim(middle[0] + 0.7, north + 1.0) if not on_islet or before["z"] > middle[1] + 1.2 else p.aim(middle[0] + 0.7, middle[1] + 1.75), 150)
                p.wait(200)
                p.until(STILL)
                if p.read("ou.terre"):
                    break
            most = max(most, gesture)
            p.wait(800)
            p.check(p.read("ou.terre") and not p.read("lieu") and p.read("zones.jouer")[2], f"étape {stage}, îlot, {name} : rentrée en {gesture} gestes de 150 px")
        for name, spot in {"début du pont": (middle[0] + 0.7, north - 0.4), "milieu du pont": (middle[0] + 0.7, (north + middle[1] + 1.75) / 2)}.items():
            p.put(*spot)
            seen = len(p.cards())
            p.wait(1500)
            p.check(len(p.cards()) == seen and p.read("zones.jouer")[2], f"étape {stage}, {name} : arrêtée là, pas de carte, « Jouer » montré")
            p.push(0, 200)
            p.until(CARD, 6000)
            p.check(True, f"étape {stage}, {name} : un geste vers le haut mène à la carte")
            p.put(*spot)
            p.push(180, 150)
            p.wait(200)
            p.until(STILL)
            p.check(p.read("ou.terre"), f"étape {stage}, {name} : un geste vers le bas ramène sur l'île")
        for name, (x, z) in {"eau à gauche du pont": (-3.0, NORTH[stage] + 0.6), "eau à droite du pont": (2.0, NORTH[stage] + 0.6), "bord du bas": (0.0, 6.0), "bord droit": (6.0, 0.5), "derrière l'atelier": (-4.5, -2.5)}.items():
            put_near(p, x, z)
            for away in (0, 90, 180, 270):  # held against the edge
                p.push(away, 250)
                p.wait(120)
            p.until(STILL)
            seen, there = len(p.cards()), p.read("ou")
            p.tap("jouer") if not p.read("lieu") else None
            p.until(CARD, 6000)
            p.until(STILL)  # the card comes up 0.4 s before the ball
            p.check(p.read("ou.ilot") == "ilot", f"étape {stage}, {name} : poussée quatre fois, arrêtée en ({there['x']:.1f} ; {there['z']:.1f}), « Jouer » mène à la carte")
    p.picture("fin")


def put_near(p: Player, x: float, z: float) -> None:
    """put() waits for the ball where it was asked. Here: the nearest place where it can be."""
    p.puts += 1
    p.page.evaluate(f"ordre.pose = {{fois: {p.puts}, x: {x}, z: {z}}}")
    p.wait(400)
    p.until(STILL)


def judge(p: Player, since: int, rule: str, most: int) -> None:
    """The card came at most that many times, never under a finger, off the islet nor on a ball that rolls."""
    new = p.cards()[since:]
    opened = [card for card in new if card["ouvre"]]
    wrong = [card for card in opened if card["doigt"] != -1 or not card["ilot"] or card["mps"] >= 0.5]
    short = [b["ms"] - a["ms"] for a, b in zip(new, new[1:]) if a["ouvre"] and b["ms"] - a["ms"] < 300]
    p.check(len(opened) <= most and not wrong and not short, f"{rule} : {len(opened)} ouverture(s) pour {most} au plus, {len(wrong)} à tort, {len(short)} de moins de 0,3 s")
    if wrong or short or len(opened) > most:
        p.say(f"en détail : {new}")


def tremble(p: Player) -> None:
    middle = ISLET[0]
    dice = random.Random(1)
    p.put(*middle)
    p.until(CARD, 5000)
    seen = len(p.cards())
    size = p.page.viewport_size
    at = (size["width"] / 2, size["height"] * 0.35)
    for _ in range(6):  # a thumb that shakes without sliding, on the card's own island
        p.down(0, *at)
        for _ in range(12):
            p.move(0, at[0] + dice.uniform(-9, 9), at[1] + dice.uniform(-9, 9))
            p.wait(30)
        p.up(0)
        p.wait(150)
    if p.read("lieu") == "ilot":
        judge(p, seen, "carte ouverte, six appuis qui tremblent de 9 px", 0)
        p.check(p.read("feuille"), "la carte est toujours là")
    else:
        p.say(f"l'appui a touché {p.read('lieu') or 'rien'}")
    for name, away in {"mât": -10, "arbre": 75, "rocher": -100, "fond": 0, "bord droit": 100, "bord gauche": -60}.items():
        p.put(*middle)
        p.wait(1300)
        seen = len(p.cards())
        for _ in range(5):
            p.push(away + dice.uniform(-8, 8), dice.uniform(80, 200))
            p.wait(1900)
        p.check(p.read("ou.ilot") == "ilot", f"{name} : toujours sur l'îlot")
        judge(p, seen, f"{name}, cinq chocs", 5)
    seen = len(p.cards())
    p.put(*middle)
    p.wait(1300)
    seen = len(p.cards())
    for _ in range(12):  # quicker than the half second
        p.push(dice.uniform(-180, 180), 40)
        p.wait(150)
    judge(p, seen, "douze petits gestes vite", 12)
    p.wait(1500)
    p.check(p.read("lieu") == "ilot" or not p.read("ou.ilot"), "puis plus rien : la carte est revenue")
    seen = len(p.cards())  # a fast ball over the islet and back
    p.put(0.0, 0.8)
    p.push(0, 330)
    p.until("etat.ou.ilot === 'ilot'", 8000)
    p.push(178, 330)
    p.until(STILL, 12000)
    p.say(f"aller et retour sans s'arrêter : finie en ({p.read('ou.x'):.1f} ; {p.read('ou.z'):.1f}), {sum(card['ouvre'] for card in p.cards()[seen:])} carte")
    p.picture("fin")


def doigt(p: Player) -> None:
    middle = ISLET[0]
    p.put(0.0, 0.8)
    p.push(-5, 260, hold_ms=1)
    p.until(f"etat.ou.ilot === 'ilot' && {STILL}", 12000)
    p.wait(2500)
    p.check(not p.read("lieu") and p.read("doigt") != -1, "boule arrêtée sur l'îlot, doigt posé 2,5 s : pas de carte")
    p.picture("pose")
    p.up(0)
    p.until(CARD, 3000)
    p.check(True, "doigt levé : la carte monte")
    p.wait(500)
    p.picture("carte")
    x, y = p.page.viewport_size["width"] / 2, p.page.viewport_size["height"] * 0.35
    p.put(0.0, 0.8)
    p.wait(300)
    p.down(0, x, y)  # before the ball is there: its card would come in half a second
    p.down(1, x + 60, y)
    p.put(*middle)
    p.wait(1500)
    p.check(not p.read("lieu"), "deux doigts posés : pas de carte")
    p.up(0)
    p.wait(1500)
    p.say(f"premier doigt levé, second posé : lieu « {p.read('lieu')} », doigt suivi {p.read('doigt')}")
    seen = len(p.cards())
    for step in range(1, 9):
        p.move(1, x + 60 + 10 * step, y)
        p.wait(30)
    p.say(f"ce second doigt glisse : vitesse {p.read('boule_mps'):.2f} m/s")
    p.up(1)
    p.wait(1500)
    judge(p, seen, "deux doigts levés", 1)
    p.put(*middle)
    p.until(CARD, 5000)
    p.push(180, 60, hold_ms=1)
    p.touch("Cancel")  # the phone takes the gesture: a call, the edge of the screen
    p.held.clear()
    p.wait(2500)
    p.check(p.read("doigt") == -1, "geste coupé par le téléphone : le doigt est oublié")
    p.check(p.read("lieu") == "ilot" or not p.read("ou.ilot"), f"et la carte revient si la boule est sur l'îlot ({p.read('ou.ilot') or 'île'})")
    p.put(*middle)
    p.until(CARD, 5000)
    for name in ("atelier", "arbre"):
        p.tap(name)
        p.until(f"etat.lieu === '{name}' && etat.feuille && etat.calme", 6000)
        p.wait(450)
        seen = len(p.cards())
        p.tap(f"{name}_retour")
        p.wait(1500)
        judge(p, seen, f"carte, {name}, « Retour »", 1)
        p.check(p.read("lieu") == "ilot", f"après {name}, la carte est revenue")


def retours(p: Player) -> None:
    """The card, a game, back; three times, the island grows after the first. Then both « Jouer » in a hurry."""
    for turn, stage in enumerate((0, 1, 1)):
        p.check(p.read("etape") == stage, f"tour {turn + 1} : étape {stage}")
        p.put(0.0, 0.8)
        gestures = 0
        while p.read("ou.ilot") != "ilot" and gestures < 8:
            middle, ball = ISLET[stage], p.read("ou")
            p.push(p.aim(middle[0] + 0.7, NORTH[stage]) if ball["z"] > NORTH[stage] + 1 else 0, 250)
            gestures += 1
            p.wait(200)
            p.until(STILL)
        p.check(p.read("ou.ilot") == "ilot", f"tour {turn + 1} : sur l'îlot en {gestures} geste(s) de 250 px")
        p.play_card(f"tour {turn + 1}")
    begun = p.count("debut")
    p.tap("jouer")
    p.wait(60)
    for _ in range(12):  # on the way, then on the card that comes up
        size = p.page.viewport_size
        p.tap_at(size["width"] - 195 if size["width"] > size["height"] else size["width"] / 2, size["height"] - 45, 30)
        p.wait(90)
    p.wait(2500)
    p.say(f"« Jouer » puis douze appuis vite au même endroit : {'niveau ouvert' if not p.read('ile') else 'sur l’île, lieu ' + p.read('lieu')}, {p.count('debut') - begun} partie")
    p.is_alive("après les appuis vite")


def nouveau(p: Player) -> None:
    """Six players who push any way, until « Jouer » of the card is there: the same as hasard.gd, through the browser."""
    gestures = []
    for seed in range(1, 7):
        dice = random.Random(seed)
        p.put(0.0, 0.8)
        p.wait(300)
        seen, begun = len(p.cards()), time.monotonic()
        for count in range(1, 61):
            p.push(dice.uniform(-180, 180), dice.uniform(60, 300))
            p.wait(int(dice.uniform(400, 1600)))
            if any(card["ouvre"] for card in p.cards()[seen:]):
                break
        gestures.append((count, round(time.monotonic() - begun)))
        judge(p, seen, f"joueur au hasard {seed} : {count} gestes, {time.monotonic() - begun:.0f} s", 1)
        p.check(any(card["ouvre"] for card in p.cards()[seen:]), f"joueur {seed} : la carte est venue")
    p.say(f"(gestes, secondes) : {sorted(gestures)}")
    p.put(0.0, 0.8)
    p.wait(500)
    begun = time.monotonic()
    p.tap("ilot")
    p.until(CARD, 6000)
    p.check(p.count("debut") == 0, "aucun niveau ouvert par ces six joueurs")
    p.say(f"îlot touché tout de suite : carte en {time.monotonic() - begun:.1f} s")
    p.wait(500)
    p.picture("carte")


CASES = {"places": places, "tremble": tremble, "doigt": doigt, "retours": retours, "nouveau": nouveau}


def run(job: str, url: str, folder: Path) -> list[str]:
    size, case = job.split(":")
    with sync_playwright() as playwright:
        p, begun = Player(playwright, url, folder, f"{size}_{case}", tuple(int(side) for side in size.split("x"))), time.monotonic()
        try:
            CASES[case](p)
        except Exception as error:
            p.problems.append(f"{type(error).__name__} : {str(error)[:200]} ; {p.page.evaluate('JSON.stringify(etat)')[:1200]}")
            p.picture("echec")
        p.say(f"{time.monotonic() - begun:.0f} s")
        found = p.problems + p.errors
        p.browser.close()
        return [f"{job} : {problem}" for problem in found]


def main() -> None:
    folder, words = Path(sys.argv[1]).resolve(), sys.argv[2:]
    menu.HAS_3D = "3d" in words
    folder.mkdir(parents=True, exist_ok=True)
    web = folder / "web" if "garde" in words else menu.export(folder)
    jobs = [word for word in words if ":" in word] or [f"{size}:{case}" for case in CASES for size in SIZES]
    class Quiet(http.server.SimpleHTTPRequestHandler):
        def log_message(self, *_):
            pass
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Quiet, directory=web))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    with ThreadPoolExecutor(5) as pool:
        problems = [problem for found in pool.map(lambda job: run(job, f"http://127.0.0.1:{server.server_port}/index.html", folder), jobs) for problem in found]
    print("\n".join(problems) or "aucun problème vu")
    sys.exit(1 if problems else 0)


if __name__ == "__main__":
    main()
