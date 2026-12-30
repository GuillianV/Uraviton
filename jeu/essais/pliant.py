# Folds, unfolds and turns the phone in the middle of everything, in a phone browser, and looks at every button on six sizes of screen. Uses menu.py: the same exported copy, the same probe (menu_sonde.gd).
# From the root: xvfb-run -a -s "-screen 0 1600x1600x24" python jeu/essais/pliant.py DOSSIER [garde] [roule vol doigt image ile_doigt ouvre_vite feuille fin bouton repli charge_932x516 boutons_932x516 ...]     no name: all of them, 5 at a time ; « garde »: the export of the last time (menu.py makes the same)
# Writes pictures (DOSSIER/CAS_*.png). Side effects: disk (DOSSIER), processes, a local server.
import functools
import http.server
import itertools
import sys
import threading
import time
import traceback
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from playwright.sync_api import sync_playwright

import menu

UNFOLDED, FOLDED, TURNED, USUAL = (932, 516), (344, 882), (516, 932), (360, 614)
SIZES = [UNFOLDED, (1280, 800), (1024, 768), (800, 1280), (720, 800), FOLDED]
THUMB_PX = 44.0  # the least side of a button
SAME_PUSH_PX = 0.5
CORNER_PX = 12.0  # two zones may share a corner
FINGER = (300.0, 360.0)  # on the picture, on every size here


def fold(p, size, settle_ms: int = 700) -> None:
    p.page.set_viewport_size({"width": size[0], "height": size[1]})
    p.until(f"Math.abs(etat.toile[0] - {size[0]}) < 2 && Math.abs(etat.toile[1] - {size[1]}) < 2")
    p.wait(settle_ms)


def restart(p) -> None:
    p.tap("recommencer")
    p.until("!etat.part && etat.chrono === 0")
    p.wait(600)


def open_places(p) -> None:
    """The workshop and the tree open nothing before a first finish."""
    p.open_level()
    p.end_game()
    p.until("etat.feuille && !etat.sourde")
    p.go_home()


def told(p) -> dict:
    return p.page.evaluate("({pousse: etat.pousse.px, chrono: etat.chrono, vitesse: etat.vitesse, bille: etat.bille, part: etat.part, departs: recus.filter(e => e.kind === 'debut').length, abandons: recus.filter(e => e.kind === 'abandon').length, chutes: recus.filter(e => e.kind === 'chute').length})")


def goes_on(p, before: dict, name: str) -> dict:
    after = told(p)
    same = all(before[kind] == after[kind] for kind in ("departs", "abandons", "chutes"))
    p.check(same and after["part"] and after["chrono"] > before["chrono"] and abs(after["pousse"] - before["pousse"]) < SAME_PUSH_PX,
            f"{name} : partie gardée, chrono {before['chrono']:.2f} puis {after['chrono']:.2f}, vitesse {before['vitesse']:.2f} puis {after['vitesse']:.2f}, poussée reçue {after['pousse'] - before['pousse']:.1f} px")
    return after


def rolling(p) -> None:
    p.open_level()
    for size in (FOLDED, UNFOLDED, TURNED, UNFOLDED, USUAL, (614, 360), UNFOLDED):
        restart(p)
        p.slide(FINGER, (FINGER[0], FINGER[1] - 110))
        p.until("etat.part && etat.vitesse > 0.5")
        before = told(p)
        fold(p, size)
        goes_on(p, before, f"en roulant, vers {size[0]}x{size[1]}")
    p.is_alive("plis en roulant")


def flying(p) -> None:
    p.open_level()
    for size in (FOLDED, UNFOLDED, TURNED, UNFOLDED):
        restart(p)
        p.slide(FINGER, (FINGER[0], FINGER[1] - 60))
        p.until("etat.part")
        floor_m = p.read("bille")[1]
        p.page.evaluate("ordre.haut_m = 20; ordre.hauts = (ordre.hauts || 0) + 1")
        p.until(f"etat.bille[1] > {floor_m + 5}")
        before = told(p)
        fold(p, size, 0)
        high_m = p.read("bille")[1] - floor_m
        p.check(high_m > 0.5, f"encore en vol quand l'écran a changé : {high_m:.1f} m au-dessus")
        p.until(f"etat.bille[1] < {floor_m + 0.5}")
        goes_on(p, before, f"en vol, vers {size[0]}x{size[1]}")
    p.is_alive("plis en vol")


def finger_down(p) -> None:
    """The finger stays on the glass while the screen changes, then moves by 2 px: the ball must get 2 px. First at rest: the clock must not start by itself."""
    p.page.evaluate("window.leves = 0; for (const kind of ['touchcancel', 'touchend']) addEventListener(kind, () => leves++, true)")
    p.open_level()
    x, y = FINGER
    sizes = [("déplié vers plié", UNFOLDED, FOLDED), ("plié vers déplié", FOLDED, UNFOLDED), ("tourné", UNFOLDED, TURNED), ("tourné, téléphone", USUAL, (614, 360)),
             ("barre du navigateur, couché", UNFOLDED, (932, 460)), ("barre du navigateur, debout", USUAL, (360, 560))]
    for name, start, end in sizes:
        fold(p, start)
        restart(p)
        p.down(0, x, y)
        p.wait(200)
        lifted = p.page.evaluate("leves")
        before = told(p)
        fold(p, end)
        still = told(p)
        p.check(not still["part"] and still["pousse"] == before["pousse"], f"{name}, doigt immobile : poussée {still['pousse'] - before['pousse']:.1f} px, chrono {still['chrono']}")
        p.move(0, x + 2, y)
        p.wait(150)
        after = told(p)
        ghost_px = after["pousse"] - before["pousse"]
        p.check(ghost_px < 2 + SAME_PUSH_PX, f"{name} : le doigt bouge de 2 px, la bille en reçoit {ghost_px:.1f}, vitesse {after['vitesse']:.2f} m/s ; doigts levés par le navigateur : {p.page.evaluate('leves') - lifted}")
        for step in range(1, 5):
            p.move(0, x + 2, y - 10 * step)
            p.wait(16)
        p.wait(150)
        moved_px = told(p)["pousse"] - after["pousse"]
        p.check(abs(moved_px - 40) < 1.5, f"{name} : ensuite 40 px donnent {moved_px:.1f} px")
        p.up(0)
    fold(p, UNFOLDED)
    restart(p)
    p.down(0, x, y)
    p.move(0, x, y - 5)
    p.touch("Cancel")
    p.held.clear()
    p.wait(200)
    before = told(p)
    fold(p, FOLDED)
    p.slide((x, y), (x, y - 40), 4)
    p.wait(200)
    got_px = told(p)["pousse"] - before["pousse"]
    p.check(abs(got_px - 40) < 1.5, f"le téléphone lève le doigt en pliant (touchcancel) : le geste suivant de 40 px donne {got_px:.1f} px")
    p.is_alive("plis, doigt posé")


def ghost(p) -> None:
    """Two pictures of the push nobody gave: the finger on the glass at the start, then the screen unfolded and 2 px of finger."""
    p.open_level()
    p.picture("1_plie")
    p.page.evaluate("ordre.sans_3d = true")
    p.wait(500)
    x, y = 250.0, 500.0
    p.down(0, x, y)
    p.wait(200)
    fold(p, UNFOLDED)
    before = told(p)
    p.move(0, x + 2, y)
    p.until("etat.chrono > 1.5")
    after = told(p)
    p.say(f"doigt posé en ({x:.0f} ; {y:.0f}), déplié, 2 px de doigt : poussée {after['pousse'] - before['pousse']:.1f} px, bille de {before['bille']} à {after['bille']}, chrono {after['chrono']:.1f}")
    p.picture("2_deplie")


def island_finger(p) -> None:
    """The same on the island, where the finger rolls the ball."""
    for name, start, end in [("déplié vers plié", UNFOLDED, FOLDED), ("plié vers déplié", FOLDED, UNFOLDED)]:
        fold(p, start)
        p.until("etat.calme")
        p.down(0, 200, 420)
        p.move(0, 200, 390)
        p.move(0, 200, 389)
        p.wait(1500)
        fold(p, end)
        before = p.read("boule_mps")
        p.move(0, 200, 387)
        p.wait(60)
        p.say(f"île, {name} : vitesse de la boule {before:.2f} puis {p.read('boule_mps'):.2f} m/s après 2 px")
        p.check(p.read("boule_mps") - before < 1.0, f"île, {name} : pas de poussée fantôme")
        p.up(0)
        p.wait(1500)
        p.until("etat.calme")
        if p.read("lieu"):
            p.wait(500)
            p.close_place()
    p.is_alive("plis sur l'île, doigt posé")


def loading(p, first) -> None:
    """The screen changes while the loading screen is there, twice."""
    p.tap("jouer")
    p.until("etat.lieu === 'ilot' && etat.feuille && etat.calme")
    p.wait(500)
    x, y = p.find("ilot_jouer")
    p.tap_at(x, y, 30)
    p.until("etat.ecran === 'plein' || !etat.ile")
    seen = p.read("ecran")
    other = FOLDED if first != FOLDED else UNFOLDED
    p.page.set_viewport_size({"width": other[0], "height": other[1]})
    p.wait(100)
    p.page.set_viewport_size({"width": TURNED[0], "height": TURNED[1]})
    p.wait(100)
    p.page.set_viewport_size({"width": other[0], "height": other[1]})
    p.until("!etat.ile && etat.ecran === ''")
    p.wait(1200)
    p.check(p.read("toile") == list(other), f"plié pendant l'écran « {seen} » : le jeu remplit {p.read('toile')}")
    p.check(p.read("chrono") == 0 and not p.read("part") and p.read("pousse.px") == 0 and p.count("debut") == 1, f"puis chrono {p.read('chrono')}, poussée {p.read('pousse.px')}, {p.count('debut')} départ")
    p.picture("apres", has_3d=False)
    p.is_alive("plié pendant le chargement")


def opening(p) -> None:
    """The screen changes while the level is being built behind the island."""
    p.say(f"plié avant que le niveau soit prêt : prêt {p.read('pret')}")
    for size in (FOLDED, TURNED, FOLDED):
        p.page.set_viewport_size({"width": size[0], "height": size[1]})
        p.wait(150)
    p.until("etat.pret && etat.calme")
    p.check(p.read("toile") == list(FOLDED), f"le jeu remplit {p.read('toile')}")
    p.is_alive("plié pendant l'ouverture")


def look(p, names: list[str], where: str) -> None:
    """Every button of the list: shown, whole in the page, large enough, apart from the others."""
    size, zones = p.page.viewport_size, p.read("zones")
    boxes = {}
    for name in names:
        x, y, is_shown, width, height = zones[name]
        boxes[name] = (x - width / 2, y - height / 2, x + width / 2, y + height / 2)
        left, top, right, bottom = boxes[name]
        p.check(is_shown and left >= -0.5 and top >= -0.5 and right <= size["width"] + 0.5 and bottom <= size["height"] + 0.5 and min(width, height) >= THUMB_PX,
                f"{where} {size['width']}x{size['height']}, {name} : {width:.0f}x{height:.0f} px, à ({left:.0f} ; {top:.0f})" + ("" if is_shown else ", PAS MONTRÉ"))
    for (a, one), (b, other) in itertools.combinations(boxes.items(), 2):
        width, height = min(one[2], other[2]) - max(one[0], other[0]), min(one[3], other[3]) - max(one[1], other[1])
        if width > 1 and height > 1:
            p.say(f"{where} {size['width']}x{size['height']} : {a} et {b} se couvrent sur {width:.0f}x{height:.0f} px")
            p.check(min(width, height) < CORNER_PX, f"{where} : {a} et {b} se couvrent d'un coin au plus")


BUTTONS = {"ilot": ["ilot_jouer"], "atelier": ["atelier_retour"], "arbre": ["arbre_retour"], "ile": ["jouer", "roue", "ilot", "atelier", "arbre"], "niveau": ["son", "recommencer"], "fin": ["fin_recommencer", "fin_retour"]}


def sheets(p) -> None:
    """Folded while a sheet comes up, then with the sheet open."""
    open_places(p)
    for place in ("ilot", "atelier", "arbre"):
        fold(p, UNFOLDED)
        p.until("!etat.lieu && etat.calme")
        p.tap(place)
        p.until("etat.lieu")
        for size in (FOLDED, UNFOLDED, TURNED, UNFOLDED, FOLDED):
            fold(p, size, 100 if size == FOLDED else 700)
            p.until("etat.feuille && etat.calme")
            p.wait(400)
            p.check(p.read("lieu") == place, f"feuille {place} gardée en {size[0]}x{size[1]}")
            look(p, BUTTONS[place], f"feuille {place}")
        p.picture(place)
        p.close_place()
    p.is_alive("plis, feuilles de l'île ouvertes")


def end_sheet(p) -> None:
    p.open_level()
    for back in ("fin_recommencer", "fin_retour"):
        p.end_game()
        chrono = p.read("chrono")
        for size in (FOLDED, UNFOLDED, TURNED, USUAL, UNFOLDED):
            fold(p, size)
            p.check(p.read("fini") and p.read("feuille") and p.read("chrono") == chrono, f"feuille de fin gardée en {size[0]}x{size[1]}, chrono {p.read('chrono'):.2f}")
            look(p, BUTTONS["fin"], "feuille de fin")
        p.tap(back)
        p.until("!etat.fini && etat.chrono === 0" if back == "fin_recommencer" else "etat.ile && etat.calme")
        p.wait(700)
    p.check(p.read("ile"), "« Retour » après les plis")
    p.is_alive("plis, feuille de fin ouverte")


def held_button(p) -> None:
    p.open_level()
    for start, end in ((UNFOLDED, FOLDED), (FOLDED, UNFOLDED)):
        fold(p, start)
        restart(p)
        p.slide(FINGER, (FINGER[0], FINGER[1] - 60))
        p.until("etat.part")
        begun = p.count("debut")
        p.down(0, *p.find("recommencer"))
        fold(p, end)
        p.up(0)
        p.wait(300)
        p.say(f"doigt sur « Recommencer », plié, puis levé : {p.count('debut') - begun} départ")
        begun = p.count("debut")
        p.tap("recommencer")
        p.wait(300)
        p.check(p.count("debut") == begun + 1, "« Recommencer » répond ensuite")
    p.is_alive("plis, doigt sur un bouton")


def smoothing(p) -> None:
    """The edges stay smooth after a loading, after stops of the page, and after folds, while the game is fast enough. 3D cut: here the drawing itself is too slow."""
    chosen = p.read("lissage")  # GameScreen.smoothing: SMOOTHING until the game is too slow, then 0
    p.check(chosen != 0, f"bords lissés à l'ouverture ({chosen})")
    p.open_level()
    p.check(p.read("lissage") == chosen, "toujours lissés après le chargement")
    p.slide(FINGER, (FINGER[0], FINGER[1] - 40))
    p.until("etat.part")
    p.cdp.send("Debugger.enable")
    for stop_s in (3, 8, 1.5, 6):
        p.cdp.send("Debugger.pause")
        time.sleep(stop_s)
        p.cdp.send("Debugger.resume")
        p.wait(1500)
        p.check(p.read("lissage") == chosen, f"arrière-plan de {stop_s} s en partie : lissage {p.read('lissage')}, {p.read('par_seconde')} images par seconde, chrono {p.read('chrono'):.1f}")
    for size in (FOLDED, UNFOLDED) * 4:
        fold(p, size, 50)
    p.check(p.read("lissage") == chosen, f"huit plis de suite : lissage {p.read('lissage')}")
    brake = "window.frein = setInterval(() => { const end = performance.now() + 90; while (performance.now() < end); }, 95)"
    for _again in range(3):  # what a phone does when the game comes back: slow for a moment
        p.page.evaluate(brake)
        p.wait(3000)
        slow = p.read("par_seconde")
        p.page.evaluate("clearInterval(frein)")
        p.wait(2500)
        p.check(p.read("lissage") == chosen, f"lent 3 s ({slow} images par seconde), puis rapide ({p.read('par_seconde')}) : lissage {p.read('lissage')}")
    p.check(p.page.evaluate("recus.filter(e => e.kind === 'images' && 'x' in e).length") == 0, "rien dit au site")
    p.check(p.read("part"), "la partie court toujours")
    p.page.evaluate(brake)
    p.wait(12000)
    p.page.evaluate("clearInterval(frein)")
    p.check(p.read("lissage") == 0, f"témoin, lent 12 s ({p.read('par_seconde')} images par seconde) : lissage {p.read('lissage')}, dit au site {p.page.evaluate('''recus.filter(e => e.kind === 'images' && 'x' in e)''')}")


def buttons(p) -> None:
    look(p, BUTTONS["ile"], "île")
    p.picture("1_ile")
    p.tap("roue")
    p.wait(500)
    look(p, ["son"], "île, réglages ouverts")
    p.tap("roue")
    p.wait(500)
    open_places(p)
    for place in ("ilot", "atelier", "arbre"):
        p.tap(place)
        p.until(f"etat.lieu === '{place}' && etat.feuille && etat.calme")
        p.wait(500)
        balls = [name for name in p.read("zones") if name.startswith("boule_")] if place == "atelier" else []
        look(p, BUTTONS[place] + balls, f"feuille {place}")
        p.picture(f"2_{place}")
        p.close_place()
    p.open_level()
    p.wait(600)
    look(p, BUTTONS["niveau"], "niveau")
    p.picture("3_niveau", has_3d=False)
    p.tap("son")
    p.until("etat.muet")
    p.tap("son")
    p.until("!etat.muet")
    p.say("le son se coupe et revient")
    p.slide(FINGER, (FINGER[0], FINGER[1] - 60))
    p.until("etat.part")
    restart(p)
    p.end_game()
    p.until("etat.feuille && !etat.sourde")
    p.wait(500)
    look(p, BUTTONS["fin"], "feuille de fin")
    p.picture("4_fin", has_3d=False)
    p.tap("fin_recommencer")
    p.until("!etat.fini")
    p.wait(700)
    p.is_alive("chaque bouton une fois")


CASES = {"roule": (rolling, UNFOLDED), "vol": (flying, UNFOLDED), "doigt": (finger_down, UNFOLDED), "image": (ghost, FOLDED), "ile_doigt": (island_finger, UNFOLDED), "ouvre_vite": (opening, UNFOLDED), "feuille": (sheets, UNFOLDED), "fin": (end_sheet, UNFOLDED),
         "bouton": (held_button, UNFOLDED), "repli": (smoothing, UNFOLDED), **{f"charge_{w}x{h}": (functools.partial(loading, first=(w, h)), (w, h)) for w, h in (UNFOLDED, FOLDED)}, **{f"boutons_{w}x{h}": (buttons, (w, h)) for w, h in SIZES}}


def run(case: str, url: str, folder: Path) -> list[str]:
    way, size = CASES[case]
    with sync_playwright() as playwright:
        p, begun_s = menu.Phone(playwright, url, folder, case, size), time.monotonic()
        try:
            way(p)
        except Exception as error:
            p.problems.append(f"{type(error).__name__} : {str(error)[:200]} ; ligne {[f.lineno for f in traceback.extract_tb(error.__traceback__) if f.filename == __file__]} ; {p.page.evaluate('JSON.stringify(etat)')[:900]}")
            p.picture("echec", has_3d=False)
        p.say(f"{time.monotonic() - begun_s:.0f} s")
        found = p.problems + p.errors
        p.browser.close()
        return [f"{case} : {problem}" for problem in found]


def main() -> None:
    folder, names = Path(sys.argv[1]).resolve(), sys.argv[2:]
    folder.mkdir(parents=True, exist_ok=True)
    web = folder / "web" if "garde" in names else menu.export(folder)
    names = [name for name in names if name != "garde"] or list(CASES)

    class Quiet(http.server.SimpleHTTPRequestHandler):
        def log_message(self, *_):
            pass
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Quiet, directory=web))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    with ThreadPoolExecutor(5) as pool:
        play = functools.partial(run, url=f"http://127.0.0.1:{server.server_port}/index.html", folder=folder)
        problems = [problem for found in pool.map(play, [name for name in names if name != "repli"]) for problem in found]
    problems += play("repli") if "repli" in names else []  # alone: beside other browsers the game is slow, and right to cut
    print("\n".join(problems) or "aucun problème vu")
    sys.exit(1 if problems else 0)


if __name__ == "__main__":
    main()
