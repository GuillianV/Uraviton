# Everything about one level and one road, in one command and under 5 minutes: the four players, the closed pits, the flights, a map.
# python jeu/essais/mesurer.py jeu/niveaux/tutoriel.json [raccourci] [--parties 24] [--sortie /tmp/mesure] [aim_deg=8 ...]
# Writes FOLDER/mesure.md, FOLDER/carte.png and the games, one JSON line per event. Other arguments go to robot.gd.
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time

from PIL import Image, ImageDraw, ImageFont

GAME = Path(__file__).resolve().parents[1]
PLAYERS = {"debutant": "débutant", "habitue": "habitué", "bon": "bon", "rapide": "rapide"}
PROGRAMS = 6  # the server is shared
GAMES_PER_JOB = 2
GAME_S = 180  # a game stops there
LAST_START_S = 190  # no new job after that, so that all ends within 5 minutes
STOP_S = 270
FLIGHT_LONG_M = 10.0
FLIGHT_HIGH_M = 1.0
CUT_M = 5.0
ALERTS = ("coincee", "enfermee", "abandon", "change_de_voie", "bille_cachee", "demi_tour", "saute_seule", "repart_seule", "trop_bas", "saut_de_place", "hors_du_sol_3s")


def run_all(copy: Path, folder: Path, level: str, road: str, games: int, others: list[str]) -> tuple[list[str], bool]:
    """Plays in turns, one job of each player after the other: when time is short, all of them lose as many games."""
    began = time.monotonic()
    pits = folder / "creux.json"
    jobs = [("creux", ["res://essais/enfermee.tscn", "--", f"niveau={level}", f"sortie={pits}"])]
    for first in range(1, games + 1, GAMES_PER_JOB):
        for player in PLAYERS:
            count = min(GAMES_PER_JOB, games + 1 - first)
            jobs.append((f"{player}_{first}", ["res://essais/robot.tscn", "--", f"niveau={level}", f"passe={road}", f"joueur={player}",
                f"graine={first}", f"parties={count}", f"duree={GAME_S}", f"sortie={folder}/{player}_{first}.jsonl", *others]))
    running, problems, skipped = {}, [], 0
    while jobs or running:
        spent = time.monotonic() - began
        if spent > LAST_START_S and jobs:
            skipped, jobs = len(jobs), []
        while jobs and len(running) < PROGRAMS:
            name, arguments = jobs.pop(0)
            log = (folder / f"{name}.log").open("w")
            running[name] = subprocess.Popen(["godot", "--headless", "--path", str(copy), "--fixed-fps", "60", *arguments], stdout=log, stderr=log)
        for name, program in list(running.items()):
            if program.poll() is None and spent > STOP_S:
                program.kill()
                program.wait()
                problems.append(f"{name} arrêté après {STOP_S} s : sa partie en cours n'est pas comptée")
                del running[name]
            elif program.poll() is not None:
                if program.returncode and name != "creux" or name == "creux" and not pits.exists():
                    problems.append(f"{name} a échoué, voir {folder}/{name}.log")
                del running[name]
        time.sleep(0.1)
    if skipped:
        problems.append(f"{skipped} lots de {GAMES_PER_JOB} parties non joués, faute de temps")
    return problems, pits.exists()


def read(folder: Path, player: str) -> dict[str, list[dict]]:
    """Only the finished games."""
    kinds = defaultdict(list)
    for path in sorted(folder.glob(f"{player}_*.jsonl")):
        events = []
        for line in path.read_text().splitlines():
            try:
                events.append(json.loads(line))
            except json.JSONDecodeError:
                break  # stopped while writing
        done = {event["graine"] for event in events if event["quoi_arrive"] == "partie"}
        for event in events:
            if event["graine"] in done:
                kinds[event["quoi_arrive"]].append(event)
    return kinds


def count_passages(kinds: dict) -> dict[str, tuple[int, int]]:
    """Passage -> falls, and how many times the ball came there (once at most between two returns)."""
    tries, falls = Counter(), Counter()
    for life in kinds["vie"]:
        tries.update(life["passages"])
        falls.update([life["chute_a"]] if life["chute_a"] else [])
    return {name: (falls[name], tries[name]) for name in tries}


def count_missed(kinds: dict) -> dict[int, float]:
    """Seed of each game that missed the mast -> when it did so first."""
    first = {}
    for event in kinds["mat_manque"]:
        first[event["graine"]] = min(event["t"], first.get(event["graine"], event["t"]))
    return first


def is_notable(flight: dict) -> bool:
    """High, long, over a wall or a short cut: not the small hop at the top of every slope."""
    return flight["haut"] >= FLIGHT_HIGH_M or flight["metres"] >= FLIGHT_LONG_M or bool(flight["murs"]) or get_saved(flight) >= CUT_M


def get_saved(flight: dict) -> float:
    """Metres of road that the ball did not have to roll. A flight that ends in a fall saves nothing."""
    return 0.0 if flight["tombe"] else flight["chemin_m"] - flight["metres"]


def tell_flights(plays: dict, shape: dict) -> list[str]:
    """Facts, by the place where the ball leaves the ground."""
    order = {point["passage"]: rank for rank, point in enumerate(point for road in shape["chemins"] for point in road["points"])}
    places = defaultdict(lambda: defaultdict(list))
    for player in PLAYERS:
        for flight in plays[player]["vol"]:
            if is_notable(flight):
                places[flight["de"]][player].append(flight)
    lines = ["", f"Vols (plus de {FLIGHT_LONG_M:.0f} m de long ou {FLIGHT_HIGH_M:.0f} m de haut, par-dessus un mur, ou {CUT_M:.0f} m de chemin gagnés). Des faits, pas des défauts. Parties où c'est arrivé, puis vols finis par une chute :", "",
        "| Décolle de | " + " | ".join(PLAYERS.values()) + " | le plus long | le plus haut | par-dessus le mur de | chemin gagné, au plus | relais manqués |", "|---" * (len(PLAYERS) + 6) + "|"]
    for place in sorted(places, key=lambda name: order.get(name, 999)):
        flights = [flight for player in PLAYERS for flight in places[place][player]]
        cells = []
        for player in PLAYERS:
            mine = places[place][player]
            fallen = sum(flight["tombe"] for flight in mine)
            cells.append((f"{len({flight['graine'] for flight in mine})}" + (f" ({fallen} chutes)" if fallen else "")) if mine else "–")
        walls = Counter(name for flight in flights for name in {wall["mur"] for wall in flight["murs"]})
        relays = Counter(name for flight in flights if not flight["tombe"] for name in flight["relais_manques"])
        longest = max(flights, key=lambda flight: flight["metres"])
        best = max(flights, key=get_saved)
        cut = f"{get_saved(best):.0f} m, vers {best['a']} (graine {best['graine']}, {best['t0']} s)" if get_saved(best) >= CUT_M else "–"
        tell = lambda counts: ", ".join(f"{name} x{count}" for name, count in counts.most_common(3)) or "–"
        lines.append(f"| {place} | " + " | ".join(cells) + f" | {longest['metres']:.0f} m, {longest['duree_vol']:.1f} s | {max(flight['haut'] for flight in flights):.1f} m | {tell(walls)} | {cut} | {tell(relays)} |")
    return lines


def middle(values: list[float]) -> str:
    values = sorted(values)
    return f"{values[0]:.0f} / {values[len(values) // 2]:.0f} / {values[-1]:.0f}" if values else "–"


def get_font(size: int) -> ImageFont.ImageFont:
    """The default font of PIL has no accents."""
    found = [*GAME.rglob("*.ttf"), *Path("/usr/share/fonts").rglob("DejaVuSans.ttf"), *Path("/usr/share/fonts").rglob("LiberationSans-Regular.ttf")]
    return ImageFont.truetype(str(found[0]), size) if found else ImageFont.load_default(size)


def draw(folder: Path, shape: dict, plays: dict, pits: list) -> None:
    corners = [corner for road in shape["chemins"] for quad in road["sol"] for corner in quad]
    left, right = min(c[0] for c in corners) - 8, max(c[0] for c in corners) + 16
    top, bottom = min(c[1] for c in corners) - 5, max(c[1] for c in corners) + 5
    scale = min(1500 / (bottom - top), 900 / (right - left), 16)
    wide, high = max(int((right - left) * scale) + 60, 520), int((bottom - top) * scale)
    image = Image.new("RGB", (wide * len(PLAYERS), high + 60), (25, 30, 45))
    pen = ImageDraw.Draw(image, "RGBA")
    font, big = get_font(13), get_font(20)
    for index, (player, label) in enumerate(PLAYERS.items()):
        kinds = plays[player]
        passages = count_passages(kinds)

        def at(x: float, z: float) -> tuple[float, float]:
            return index * wide + (wide - 60 - (right - left) * scale) / 2 + (x - left) * scale, 30 + (z - top) * scale

        def spot(x: float, z: float, radius: float, color: tuple) -> None:
            u, v = at(x, z)
            pen.ellipse((u - radius, v - radius, u + radius, v + radius), fill=color)

        pen.text((index * wide + 10, 5), f"{label} : {len(kinds['arrivee'])} arrivées sur {len(kinds['partie'])}, {len(kinds['chute'])} chutes", fill="white", font=big)
        for road in shape["chemins"]:
            for quad in road["sol"]:
                pen.polygon([at(*corner) for corner in quad], fill=(190, 200, 185))
        pen.line([at(*place) for place in shape["trajet"]], fill=(255, 255, 255), width=2)
        for event in kinds["ici"]:
            spot(event["x"], event["z"], 1.5, (30, 90, 200, 70))
        for flight in kinds["vol"]:
            if is_notable(flight) and not flight["tombe"]:
                pen.line((at(flight["dx"], flight["dz"]), at(flight["ax"], flight["az"])), fill=(0, 170, 190, 110), width=2)
        labels = []
        for road in shape["chemins"]:
            for point in road["points"]:
                if point["role"] == "arrivee":
                    spot(point["x"], point["z"], max(1.25 * scale, 4), (20, 130, 60, 255))  # the mast, as wide as it is touched
                elif point["role"]:
                    pen.line([at(point["x"] + side * point["rx"] * point["demi"], point["z"] + side * point["rz"] * point["demi"]) for side in (-1, 1)], fill=(20, 130, 60), width=4)
                falls, tries = passages.get(point["passage"], (0, 0))
                if tries:
                    labels.append((point, f"{point['passage'].split(' / ')[-1]} {falls}/{tries}", (255, 150, 140) if falls else (170, 180, 200)))
        cells, taken = defaultdict(list), []
        for event in kinds["chute"]:
            cells[(round(event["bx"] / 2), round(event["bz"] / 2))].append(event)
        for falls in cells.values():
            x, z = (sum(fall[key] for fall in falls) / len(falls) for key in ("bx", "bz"))
            radius = 5 + 1.6 * len(falls) ** 0.5
            spot(x, z, radius, (215, 30, 30, 200))
            u, v = at(x, z)
            taken.append((u - radius, v - radius, u + radius, v + radius))
            if len(falls) > 1:
                pen.text(at(x, z), str(len(falls)), fill="white", font=font, anchor="mm")
        for kind in ("coincee", "enfermee", "abandon"):
            for event in kinds[kind]:
                spot(event["x"], event["z"], 7, (240, 150, 0, 230))
        for event in kinds["mat_manque"]:
            spot(event["px"], event["pz"], 4, (240, 220, 0, 230))
        for x, _, z in pits:
            spot(x, z, 9, (150, 0, 170, 255))
        for point, text, color in labels:  # each name beside its place, lower when a fall or another name is already there
            u, v = at(point["x"], point["z"])
            u, v = (u + (point["demi"] + 0.8) * scale, v - 8) if abs(point["rx"]) > 0.5 else (u - 20, v + (point["demi"] + 0.8) * scale)
            box = pen.textbbox((u, v), text, font=font)
            while any(box[0] < b[2] and b[0] < box[2] and box[1] < b[3] and b[1] < box[3] for b in taken):
                v += 4
                box = pen.textbbox((u, v), text, font=font)
            taken.append(box)
            pen.rectangle((box[0] - 2, box[1] - 1, box[2] + 2, box[3] + 1), fill=(25, 30, 45, 215))
            pen.line((at(point["x"], point["z"]), (box[0] - 2, (box[1] + box[3]) / 2)), fill=(*color, 110))
            pen.text((u, v), text, fill=color, font=font)
    pen.text((10, high + 36), "Rouge : dernier sol touché avant une chute. Orange : bille coincée ou abandon. Jaune : mât manqué. Violet : creux fermé. Bleu : trajets. Turquoise : vols. Vert : départ, relais, mât. "
        "À côté d'un nom : chutes / passages.", fill="white", font=font)
    image.save(folder / "carte.png")


def write(folder: Path, title: str, shape: dict, plays: dict, pits: list | None, problems: list[str], spent: float) -> str:
    lines = [f"# {title}", "", "| | " + " | ".join(PLAYERS.values()) + " |", "|---" * (len(PLAYERS) + 1) + "|"]

    def row(label: str, tell) -> None:
        lines.append(f"| {label} | " + " | ".join(str(tell(plays[player])) for player in PLAYERS) + " |")

    row("arrivées / parties", lambda k: f"{len(k['arrivee'])} / {len(k['partie'])}")
    row("temps à l'arrivée, chutes comprises : le plus court / milieu / le plus long (s)", lambda k: middle([e["duree"] for e in k["arrivee"]]))
    row("arrivées sans une chute", lambda k: len({e["graine"] for e in k["arrivee"]} - {e["graine"] for e in k["chute"]}))
    for mps in (10, 16):
        row(f"temps au-dessus de {mps} m/s", lambda k: f"{100 * sum(e['v'] > mps for e in k['ici']) / max(len(k['ici']), 1):.0f} %")
    row("vitesse la plus haute (m/s)", lambda k: f"{max((e['v'] for e in k['ici']), default=0):.0f}")
    row("chutes par partie", lambda k: f"{len(k['chute']) / max(len(k['partie']), 1):.1f}")
    row("mât touché du premier coup / parties arrivées", lambda k: f"{len({e['graine'] for e in k['arrivee']} - set(count_missed(k)))} / {len(k['arrivee'])}")
    row("mât touché en plein vol", lambda k: sum(bool(f.get("au_mat")) for f in k["vol"]))
    row("mâts manqués (passages à côté), en tout", lambda k: len(k["mat_manque"]))
    row("du premier mât manqué à l'arrivée (s)", lambda k: middle([e["duree"] - count_missed(k)[e["graine"]] for e in k["arrivee"] if e["graine"] in count_missed(k)]))
    row("chutes après un mât manqué", lambda k: sum(e["t"] > count_missed(k).get(e["graine"], 1e9) for e in k["chute"]))
    for kind in ALERTS:
        if kind in ALERTS[:3] or any(plays[player][kind] for player in PLAYERS):
            row(f"`{kind}`", lambda k: len(k[kind]))
    lines += ["", "Chutes / fois où la bille y est venue, dans l'ordre du chemin :", "", "| Passage | mètre | " + " | ".join(PLAYERS.values()) + " |", "|---" * (len(PLAYERS) + 2) + "|"]
    counts = {player: count_passages(plays[player]) for player in PLAYERS}
    seen = set()
    for road in shape["chemins"]:
        for point in road["points"]:
            name = point["passage"]
            tries = [counts[player].get(name, (0, 0)) for player in PLAYERS]
            if name not in seen and any(all_ for _, all_ in tries):
                seen.add(name)
                lines.append(f"| {name} | {point['metre']:.0f} | " + " | ".join(f"{falls} / {all_} ({100 * falls / all_:.0f} %)" if all_ else "–" for falls, all_ in tries) + " |")
    lines += tell_flights(plays, shape)
    lines.append("")
    for player, label in PLAYERS.items():
        for kind in ("coincee", "enfermee", "abandon", "trop_bas", "saut_de_place"):
            for event in plays[player][kind][:5]:
                lines.append(f"- {label}, `{kind}`, graine {event['graine']}, à {event['t']} s : x {event['x']}, y {event['y']}, z {event['z']}")
        for event in plays[player]["mat_manque"][:5]:
            lines.append(f"- {label}, mât manqué, graine {event['graine']}, à {event['t']} s : passé à {event['distance']:.1f} m du milieu du mât, à {event['v']:.0f} m/s")
    if pits is None:
        lines.append("- **Creux fermés : pas de réponse**, la recherche n'est pas allée au bout.")
    else:
        lines.append(f"- Creux fermés : {len(pits)}" + "".join(f" ; x {x:.1f}, y {y:.1f}, z {z:.1f}" for x, y, z in pits))
    lines += [f"- Attention : {problem}." for problem in problems]
    lines += [f"- Carte : {folder}/carte.png. Calcul : {spent:.0f} s."]
    return "\n".join(lines) + "\n"


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("niveau", type=Path)
    parser.add_argument("chemin", nargs="?", default="")
    parser.add_argument("--parties", type=int, default=24, help="par joueur")
    parser.add_argument("--sortie", type=Path)
    options, others = parser.parse_known_args()
    if "=" in options.chemin:
        others, options.chemin = [options.chemin, *others], ""
    began = time.monotonic()
    level = options.niveau.resolve()
    road = "" if options.chemin == "principal" else options.chemin
    folder = (options.sortie or Path(tempfile.gettempdir()) / f"mesure_{level.stem}_{road or 'principal'}").resolve()
    folder.mkdir(parents=True, exist_ok=True)
    for old in [*folder.glob("*.jsonl"), *folder.glob("*.log"), folder / "creux.json"]:
        old.unlink(missing_ok=True)
    with tempfile.TemporaryDirectory() as place:
        # A copy with one physics thread: the same games, twice as fast. And nobody changes it meanwhile.
        copy = Path(place) / "jeu"
        shutil.copytree(GAME, copy)
        (copy / "override.cfg").write_text("[threading]\nworker_pool/max_threads=1\n")
        shutil.copy(level, copy / "niveau_mesure.json")
        subprocess.run(["godot", "--headless", "--path", str(copy), "--import"], capture_output=True, timeout=120)
        problems, has_pits = run_all(copy, folder, "res://niveau_mesure.json", road, options.parties, others)
    plays = {player: read(folder, player) for player in PLAYERS}
    shapes = [event for kinds in plays.values() for event in kinds["niveau"]]
    if not shapes:
        print("Aucune partie finie.", *problems, sep="\n")
        print("\n".join(line for path in sorted(folder.glob("*.log"))[:1] for line in path.read_text().splitlines() if "ERROR" in line))
        return 1
    pits = json.loads((folder / "creux.json").read_text()) if has_pits else None
    draw(folder, shapes[0], plays, pits or [])
    text = write(folder, f"{level.stem}, chemin {road or 'principal'}", shapes[0], plays, pits, problems, time.monotonic() - began)
    (folder / "mesure.md").write_text(text)
    print(text)
    return 0


sys.exit(main())
