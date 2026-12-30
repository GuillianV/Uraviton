"""M150: the user's two stops, the order of the triangles, the true angle of the shocks.
python espace/testeur/m150/refaire.py DOSSIER [arrets] [ordre] [angles]     # DOSSIER: the one of « python jeu/essais/v13.py garder=1 sortie=DOSSIER »
"""
import cmath
import collections
import json
import math
import os
import re
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path.insert(0, str(ROOT / "jeu/essais"))
import grand_vol as gv  # noqa: E402

WORK = Path(sys.argv[1]).resolve() / "travail"
SESSION = "4b7e48025f63eee3"
STOPS = {"1": (75.3, 3.9, 16.75, -93.3), "2": (105.5, 2.5, 11.3, -171.6)}  # start and length in s, middle of the picture
GAMES = {"avant": "v12", "apres": "v13"}
PLAYS = ("fdb364f1ffd8ae3e", "8ec68dcbe5ebbe95", "2b0cbd8e7975c99f")
STILL_S = 0.5


def play(game: Path, scene: str, *options: str) -> str:
    data = WORK / "donnees" / re.sub(r"\W+", "_", f"m150{game.name}{scene}{''.join(options)[-60:]}")
    data.mkdir(parents=True, exist_ok=True)
    text = subprocess.run(["godot", "--headless", "--path", str(game), "--fixed-fps", "60", f"res://essais/{scene}.tscn", "--", *options], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=600, env=os.environ | {"XDG_DATA_HOME": str(data)}).stdout
    if "SCRIPT ERROR" in text:
        raise SystemExit(text[text.find("SCRIPT ERROR"):][:1500])
    return text


def make_section(name: str, x: float, z: float) -> list:
    """The walls cut at the height of the middle of the ball."""
    rows = [[float(word) for word in line.split()[1:]] for line in (WORK / f"triangles_{name}.txt").read_text().splitlines()]
    lines = []
    for tri in np.array([row for row in rows if len(row) == 9]).reshape(-1, 3, 3):
        if abs(tri[:, 0] - x).min() > 8 or abs(tri[:, 2] - z).min() > 8:
            continue
        cut = [a + (b - a) * (0.5011 - a[1]) / (b[1] - a[1]) for a, b in zip(tri, np.roll(tri, -1, 0)) if (a[1] - 0.5011) * (b[1] - 0.5011) < 0]
        if len(cut) == 2:
            lines.append(cut)
    return lines


def show_stops() -> None:
    poses, gestures = gv.read(SESSION)
    plays = []
    for stop, (start_s, long_s, *_) in STOPS.items():
        first = next(i for i, pose in enumerate(poses) if pose[0] >= start_s)
        pose, after = poses[first], poses[first + 1]
        speed = [(after[axis] - pose[axis]) / (after[0] - pose[0]) for axis in (1, 2, 3)]
        pulled_s = max((row[0] for row in gestures if row[1] == 0 and row[0] <= pose[0] and row[6] > abs(row[5])), default=0.0)
        for faster in gv.FASTER:
            for turned in gv.TURNED_DEG:
                way = complex(speed[0], speed[2]) * faster * cmath.exp(1j * math.radians(turned))
                plays.append({"nom": stop, "place": pose[1:4], "cap": gv.get_heading(pose), "depuis_tiree": pose[0] - pulled_s, "duree": long_s, "vitesse": [way.real, speed[1], way.imag],
                    "gestes": [[row[0] - pose[0], row[5], row[6]] for row in gestures if row[1] == 0 and pose[0] - 0.6 < row[0] < pose[0] + long_s]})
    (WORK / "arrets.json").write_text(json.dumps(plays))
    side, zoom = 700, 110
    sheet = Image.new("RGB", (2 * side + 10, 2 * side + 10), "black")
    font = ImageFont.truetype("DejaVuSans.ttf", 24)
    for column, (name, version) in enumerate(GAMES.items()):
        for file in ("coince.gd", "coince.tscn"):
            shutil.copy(HERE / file, WORK / name / "essais")
        runs = [json.loads(line[7:]) for line in play(WORK / name, "coince", str(WORK / "arrets.json")).splitlines() if line.startswith("COINCE")]
        for row, (stop, (start_s, long_s, x, z)) in enumerate(STOPS.items()):
            mine = [run for run in runs if run["nom"] == stop]
            many = sum(run["arret_s"] >= STILL_S for run in mine)
            print(f"{version}, ({x} ; {z}) : arrêtée {STILL_S} s ou plus {many} fois sur {len(mine)} ; a touché un mur {sum(run['touche'] > 0 for run in mine)} fois")
            picture = Image.new("RGB", (side, side), (214, 232, 200))
            draw = ImageDraw.Draw(picture)
            at = lambda px, pz: (side / 2 + (px - x) * zoom, side / 2 + (pz - z) * zoom)
            for a, b in make_section(name, x, z):
                draw.line([at(a[0], a[2]), at(b[0], b[2])], fill=(200, 30, 30), width=5)
            for run in mine:
                draw.line([at(*place) for place in run["route"]], fill=(90, 120, 220), width=2)
            draw.line([at(pose[1], pose[3]) for pose in poses if start_s <= pose[0] <= start_s + long_s], fill="black", width=5)
            cx, cz = at(mine[12]["x"], mine[12]["z"])
            draw.ellipse([cx - 55, cz - 55, cx + 55, cz + 55], outline=(20, 40, 160), width=4)
            draw.rectangle([0, 0, side, 40], fill="white")
            draw.text((8, 6), f"{version}, ({x:.0f} ; {z:.0f}) : arrêtée {many} fois sur {len(mine)}", fill="black", font=font)
            sheet.paste(picture, (column * (side + 10), row * (side + 10)))
    sheet.save(WORK.parent / "arrets.png")


def show_order() -> None:
    """v12 with the same triangles in the other order; the game of today with the walls of before M135."""
    turned, old = WORK / "ordre", WORK / "anciens_murs"
    for game, source in ((turned, "avant"), (old, "apres")):
        shutil.rmtree(game, ignore_errors=True)
        shutil.copytree(WORK / source, game)
    level = turned / "parcours/niveau.gd"
    line = "\tshape.shape.set_faces(_solid)\n"
    text = level.read_text()
    assert text.count(line) == 1
    level.write_text(text.replace(line, "\tvar turned := PackedVector3Array()\n\tfor i in range(_solid.size() - 3, -1, -3):\n\t\tturned.append_array([_solid[i], _solid[i + 1], _solid[i + 2]])\n\tshape.shape.set_faces(turned)\n"))
    (old / "parcours/niveau.gd").write_text(subprocess.run(["git", "show", "4ef3dfd^:jeu/parcours/niveau.gd"], cwd=ROOT, capture_output=True, text=True, check=True).stdout)
    jobs = [(game, session) for game in (turned, old) for session in PLAYS]
    with ThreadPoolExecutor(6) as pool:
        texts = list(pool.map(lambda job: play(job[0], "memes_gestes", f"session={job[1]}", "par=partie", f"sortie={WORK}/{job[1]}_{job[0].name}.bin", "duree=400", "decale=0"), jobs))
    for (game, session), text in zip(jobs, texts):
        ways = [np.fromfile(WORK / f"{session}_{name}.bin", dtype=np.float32).reshape(-1, 3) for name in ("avant", game.name)]
        long = min(map(len, ways))
        gap = np.linalg.norm(ways[0][:long] - ways[1][:long], axis=1)
        chrono = json.loads(re.search(r"FIN (.*)", text)[1])["chrono"]
        print(f"{session[:4]}, {game.name} : écart au plus {gap.max() * 1000:.4f} mm, 1 m après {np.argmax(gap > 1) / 120 if gap.max() > 1 else 0:.2f} s, chutes {text.count(chr(34) + 'chute' + chr(34))}, chrono {chrono}")


def name_place(place: list) -> str:
    x, z = place[0], place[2]
    if 10 < x < 22 and abs(z + 93) < 6:
        return "(15 à 18 ; -93)"
    if abs(x - 12) < 4 and abs(z + 171) < 4:
        return "(12 ; -171)"
    if -14 < x < 3 and abs(z + 87) < 4 or -14 < x < 9 and abs(z + 69) < 4:
        return "bouts de la planche"
    return "ailleurs"


def show_angles() -> None:
    """What a smooth wall leaves of the speed, by the bounce of conduite.tres, against what was left."""
    throws = json.loads((WORK / "tirs.json").read_text())
    for name in GAMES:
        for file in ("accroc.gd", "accroc.tscn"):
            shutil.copy(HERE / file, WORK / name / "essais")
    jobs = [(name, k) for name in GAMES for k in range(1, 7)]
    with ThreadPoolExecutor(6) as pool:
        list(pool.map(lambda job: play(WORK / job[0], "accroc", f"tirs={WORK}/tirs.json", f"sortie={WORK}/angles_{job[0]}_{job[1]}.json", f"part={job[1]}/6"), jobs))
    for name, version in GAMES.items():
        counts = collections.defaultdict(collections.Counter)
        for file in WORK.glob(f"angles_{name}_*.json"):
            for index, kind, left, place, *_, hits in json.loads(file.read_text()):
                if kind != "accroche":
                    continue
                count = counts[name_place(place)]
                count["accrochées"] += 1
                hit = max(filter(None, hits), default=None)
                if hit:
                    mps, angle = throws[index]["vitesse"], math.radians(hit[4])
                    bounce = 0.395 * (0.5 + 0.5 * min(mps * math.sin(angle) / 10.0, 1.0))
                    smooth = math.cos(angle) ** 2 - bounce * math.sin(angle) ** 2
                    count["un mur lisse aussi"] += smooth < 0.6
                    count["perd 0,2 de plus qu'un mur lisse"] += smooth - left > 0.2
        for place, count in counts.items():
            print(f"{version}, {place} : {dict(count)}")


for name, show in (("arrets", show_stops), ("ordre", show_order), ("angles", show_angles)):
    if name in sys.argv[2:] or not sys.argv[2:]:
        show()
