"""Takes the pictures of the chosen book (M132): python espace/artiste/livre.py FOLDER (1 min).

The model first, if it changed: blender -b --python-exit-code 1 -P espace/artiste/m113_objets.py -- livre
Writes docs/artiste/hauts_faits/livre_0.jpg, livre_1.jpg, livre_3.jpg (the island, then near) and livre.jpg (the three near views).
"""
import re
import shutil
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image

sys.path.insert(0, ".")
from outils.jeu import find_error_lines, run_godot

GAP = 36
TARGET = Path("docs/artiste/hauts_faits")
WON = {"0": "", "1": "chrono", "3": "chrono,mat,chute"}
SIZE = (1080, 1842)
AT_ONCE = 4
NEAR = (110, 520, 1000, 1500)  # around the book

folder = Path(sys.argv[1]).resolve()


def take(game, shot):
    number, view = shot
    out = folder / f"{number}_{view}"
    shutil.rmtree(out, ignore_errors=True)
    out.mkdir()
    options = ["objet=livre", f"vue={view}", *([f"gagnes={WON[number]}"] if WON[number] else [])]
    _, output = run_godot("res://vitrines/m113.tscn", "--rendering-method", "gl_compatibility", "--resolution", "x".join(map(str, SIZE)), "--fixed-fps", "10",
                          "--write-movie", f"{out}/i.png", "--quit-after", "6", "--", *options, game_dir=game, has_screen=True)
    frames = sorted(out.glob("i*.png"))
    if not frames or find_error_lines(output):
        raise SystemExit(f"{number}_{view} a échoué :\n{output[-2000:]}")
    return Image.open(frames[-1]).convert("RGB")


folder.mkdir(parents=True, exist_ok=True)
shots = [(number, view) for number in WON for view in ("ile", "pres")]
with tempfile.TemporaryDirectory() as copy, ThreadPoolExecutor(AT_ONCE) as pool:  # one copy, imported once: regarder.py does both again for each picture
    game = Path(copy) / "jeu"
    shutil.copytree("jeu", game)
    shutil.copytree("espace/artiste/vitrines", game / "vitrines")
    project = game / "project.godot"
    text = re.sub(r"(window_width_override)=\d+", rf"\1={SIZE[0]}", project.read_text())
    project.write_text(re.sub(r"(window_height_override)=\d+", rf"\1={SIZE[1]}", text))
    run_godot("--import", game_dir=game)
    pictures = dict(zip(shots, pool.map(lambda shot: take(game, shot), shots)))


def join(parts, name, down):
    step = (parts[0].height if down else parts[0].width) + GAP
    size = (parts[0].width, step * len(parts) - GAP) if down else (step * len(parts) - GAP, parts[0].height)
    sheet = Image.new("RGB", size, "white")
    for i, part in enumerate(parts):
        sheet.paste(part, (0, i * step) if down else (i * step, 0))
    sheet.save(TARGET / name, quality=88)


for number in WON:
    join([pictures[number, "ile"], pictures[number, "pres"]], f"livre_{number}.jpg", True)
join([pictures[number, "pres"].crop(NEAR) for number in ("1", "3", "0")], "livre.jpg", False)
