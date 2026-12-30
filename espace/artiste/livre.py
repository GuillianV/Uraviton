"""Takes the picture of the chosen book, its right page white: python espace/artiste/livre.py FOLDER (1 min).

The model first, if it changed: blender -b --python-exit-code 1 -P espace/artiste/m113_objets.py -- livre
Writes docs/artiste/hauts_faits/livre.jpg: the island, then near.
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
VIEWS = ("ile", "pres")
SIZE = (1080, 1842)

folder = Path(sys.argv[1]).resolve()


def take(game, view):
    out = folder / view
    shutil.rmtree(out, ignore_errors=True)
    out.mkdir()
    _, output = run_godot("res://vitrines/m113.tscn", "--rendering-method", "gl_compatibility", "--resolution", "x".join(map(str, SIZE)), "--fixed-fps", "10",
                          "--write-movie", f"{out}/i.png", "--quit-after", "6", "--", "objet=livre", f"vue={view}", game_dir=game, has_screen=True)
    frames = sorted(out.glob("i*.png"))
    if not frames or find_error_lines(output):
        raise SystemExit(f"{view} a échoué :\n{output[-2000:]}")
    return Image.open(frames[-1]).convert("RGB")


folder.mkdir(parents=True, exist_ok=True)
with tempfile.TemporaryDirectory() as copy, ThreadPoolExecutor(len(VIEWS)) as pool:  # one copy, imported once: regarder.py does both again for each picture
    game = Path(copy) / "jeu"
    shutil.copytree("jeu", game)
    shutil.copytree("espace/artiste/vitrines", game / "vitrines")
    project = game / "project.godot"
    text = re.sub(r"(window_width_override)=\d+", rf"\1={SIZE[0]}", project.read_text())
    project.write_text(re.sub(r"(window_height_override)=\d+", rf"\1={SIZE[1]}", text))
    run_godot("--import", game_dir=game)
    pictures = list(pool.map(lambda view: take(game, view), VIEWS))

sheet = Image.new("RGB", (SIZE[0], 2 * SIZE[1] + GAP), "white")
for i, picture in enumerate(pictures):
    sheet.paste(picture, (0, i * (SIZE[1] + GAP)))
sheet.save(TARGET / "livre.jpg", quality=88)
