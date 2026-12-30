# Takes the pictures a style check needs: colour, grey, and pale as under the sun, at the phone sizes, all at once.
# "photo --taille" always gives the size written in project.godot, so each size gets its own copy of the game.
# The scenes of espace/artiste/vitrines are added to the copy, as res://vitrines/: the parts of the artist in the real game.
# TAILLES=390x665,390x844 before the command takes only these sizes: faster.
# A size wider than 390x665 is shown one pixel for one pixel, without the black bands of the game before version 11: TAILLES=932x516,1280x800.
# JEU=/tmp/copie/jeu before the command looks at another copy of the game: for a before and an after.
# Side effects: processes, disk (DOSSIER and temporary copies). Command line, from the root: python espace/artiste/regarder.py DOSSIER [res://scene.tscn] [instants] [arguments of the scene]
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

SIZES = os.environ.get("TAILLES", "390x844,390x665,360x640,430x932").split(",")  # the second is what the browser leaves on the phone of the user
GAME_DIR = os.environ.get("JEU", "jeu")
VEIL = 0.35  # share of white light added by the sun on the glass: a guess, not a measure

target_dir = Path(sys.argv[1])
scene = sys.argv[2] if len(sys.argv) > 2 else "res://vitrines/decor.tscn"
instants = sys.argv[3] if len(sys.argv) > 3 else "0.5,1.5,2.5,3.5,4.5,5.5"
target_dir.mkdir(parents=True, exist_ok=True)
with tempfile.TemporaryDirectory() as folder:
    runs = []
    for size in SIZES:
        game_dir = Path(folder) / size / "jeu"
        shutil.copytree(GAME_DIR, game_dir)
        shutil.copytree("espace/artiste/vitrines", game_dir / "vitrines")
        width, height = size.split("x")
        project = game_dir / "project.godot"
        text = re.sub(r"(window_width_override)=\d+", rf"\1={width}", project.read_text())
        text = re.sub(r"(window_height_override)=\d+", rf"\1={height}", text)
        if int(width) * 665 > int(height) * 390:
            text = text.replace('window/stretch/mode="canvas_items"', 'window/stretch/mode="disabled"')
        project.write_text(text)
        command = [sys.executable, "-m", "outils.jeu", "photo", str(target_dir.resolve() / f"{size}.png"), "--scene", scene, "--instants", instants, "--taille", size, "--", *sys.argv[4:]]
        runs.append(subprocess.Popen(command, cwd=game_dir.parent, env=os.environ | {"PYTHONPATH": str(Path.cwd())}))
    if any([run.wait() for run in runs]):
        raise SystemExit("une photo a échoué")
for size in SIZES:
    colour = Image.open(target_dir / f"{size}.png").convert("RGB")
    grey = colour.convert("L").convert("RGB")
    sheet = Image.new("RGB", (colour.width, colour.height * 2 + 8), "white")
    sheet.paste(colour, (0, 0))
    sheet.paste(grey, (0, colour.height + 8))
    sheet.save(target_dir / f"{size}_gris.png")
    Image.blend(colour, Image.new("RGB", colour.size, "white"), VEIL).save(target_dir / f"{size}_soleil.png")
