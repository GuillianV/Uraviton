"""Measure the decor of the tutorial, in a copy of the game: nothing on the path, nothing before the ball.

python espace/artiste/decor.py                          the numbers
python espace/artiste/decor.py /tmp/a.png -4,-140,50    the same, and a picture from above: middle x,z and metres shown
python espace/artiste/decor.py temoin                   with a bush on the path: must say À REVOIR
"""

import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

BASE = Path(__file__).resolve().parents[2]
SCENE = '[gd_scene format=3]\n[ext_resource type="Script" path="res://decor_mesure.gd" id="1"]\n[node name="Mesure" type="Node3D"]\nscript = ExtResource("1")\n'

with tempfile.TemporaryDirectory() as folder:
    game = Path(folder) / "jeu"
    shutil.copytree(BASE / "jeu", game)
    shutil.copy(BASE / "espace/artiste/vitrines/decor_mesure.gd", game)
    (game / "decor_mesure.tscn").write_text(SCENE)
    command = ["godot", "--path", str(game), "--headless", "res://decor_mesure.tscn", "--", *sys.argv[1:]]
    if len(sys.argv) > 2:
        command = [sys.executable, "-m", "outils.jeu", "photo", sys.argv[1], "--scene", "res://decor_mesure.tscn", "--instants", "0.5", "--", f"vue={sys.argv[2]}"]
    run = subprocess.run(command, cwd=folder, env={**os.environ, "PYTHONPATH": str(BASE)}, capture_output=True, text=True)
    lines = (run.stdout + run.stderr).splitlines()
    print("\n".join(line for line in lines if "pied" in line or "DECOR" in line or "regards" in line or "ERROR" in line or "Error" in line or "images" in line))
    sys.exit(run.returncode)
