# Draws where the robot goes, falls and jumps, seen from above, and prints the numbers. North (z = -20) is at the top.
# python jeu/essais/carte.py FOLDER_OF_JSONL OUT.png
import json
import re
import sys
from collections import Counter, defaultdict
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

SCALE, MARGIN = 20, 24
TERRAIN = Path(__file__).resolve().parents[1] / "terrain/terrain_essai.tscn"
COLORS = {"Sols": (190, 200, 185), "Murs": (120, 120, 120), "Blocs": (225, 190, 60)}


def read_boxes() -> list[tuple[str, list[tuple[float, float]]]]:
    text = TERRAIN.read_text()
    sizes = {name: [float(v) for v in size.split(",")] for name, size in re.findall(r'id="f_(\w+)"\]\nsize = Vector3\((.*?)\)', text)}
    boxes = []
    for name, parent, numbers in re.findall(r'name="(\w+)" type="CollisionShape3D" parent="(\w+)"\]\ntransform = Transform3D\((.*?)\)', text):
        t = [float(v) for v in numbers.split(",")]
        w, _, d = sizes[name]
        corners = [(-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2, d / 2)]
        boxes.append((parent, [(t[0] * x + t[2] * z + t[9], t[6] * x + t[8] * z + t[11]) for x, z in corners]))
    return boxes


def at(x: float, z: float) -> tuple[float, float]:
    return MARGIN + (x + 20.5) * SCALE, MARGIN + (z + 20.5) * SCALE


def main() -> None:
    folder, target = Path(sys.argv[1]), Path(sys.argv[2])
    kinds = defaultdict(list)
    for path in sorted(folder.glob("*.jsonl")):
        for line in path.read_text().splitlines():
            event = json.loads(line)
            if "quoi_arrive" not in event:
                continue
            kinds[event["quoi_arrive"]].append(event)
    games = kinds["partie"]
    side = int(41 * SCALE + 2 * MARGIN)
    image = Image.new("RGB", (side, side + 30), (25, 30, 45))
    draw = ImageDraw.Draw(image, "RGBA")
    font = ImageFont.load_default(15)
    for parent, corners in read_boxes():
        draw.polygon([at(*corner) for corner in corners], fill=COLORS[parent])
    for event in kinds["ici"]:
        x, y = at(event["x"], event["z"])
        draw.ellipse((x - 1.5, y - 1.5, x + 1.5, y + 1.5), fill=(30, 90, 200, 60))
    for event in kinds["saute_seule"]:
        x, y = at(event["x"], event["z"])
        draw.line((x - 4, y - 4, x + 4, y + 4), fill=(150, 0, 170, 255), width=2)
        draw.line((x - 4, y + 4, x + 4, y - 4), fill=(150, 0, 170, 255), width=2)
    cells = defaultdict(list)
    for event in kinds["chute"]:
        cells[(round(event["bx"] / 3), round(event["bz"] / 3))].append(event)
    for falls in cells.values():
        x, y = at(sum(f["bx"] for f in falls) / len(falls), sum(f["bz"] for f in falls) / len(falls))
        radius = 6 + 2 * len(falls) ** 0.5
        draw.ellipse((x - radius, y - radius, x + radius, y + radius), fill=(215, 30, 30, 190))
        draw.text((x, y), str(len(falls)), fill="white", font=font, anchor="mm")
    draw.text((MARGIN, side), f"{len(games)} parties. Rouge : chutes. Bleu : trajets. Croix violette : saut sans raison sur sol plat.", fill="white", font=font)
    image.save(target)

    print("événements :", {kind: (len(events), f"{len({e['graine'] for e in events})} parties") for kind, events in kinds.items() if kind != "ici"})
    for name in ("chutes", "buts", "gestes", "envers_s", "cache_s"):
        print(f"{name} par partie : {sum(g[name] for g in games) / len(games):.2f}")
    print("parties selon leurs chutes :", dict(sorted(Counter(g["chutes"] for g in games).items())))
    print("chutes selon le sol quitté :", dict(Counter(f["bord"] for f in kinds["chute"]).most_common()))


main()
