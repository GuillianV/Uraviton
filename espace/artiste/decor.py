"""Measure the decor of the tutorial, in a copy of the game: nothing on the path, nothing before the ball.

python espace/artiste/decor.py                          the numbers
python espace/artiste/decor.py /tmp/a.png -4,-140,50    a picture from above, without the numbers: middle x,z and metres shown
python espace/artiste/decor.py temoin                   with a bush on the path: must say À REVOIR
"""

import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

BASE = Path(__file__).resolve().parents[2]
PARTS = 4  # Godot programs at the same time, each one measures its share of the objects
SCENE = '[gd_scene format=3]\n[ext_resource type="Script" path="res://decor_mesure.gd" id="1"]\n[node name="Mesure" type="Node3D"]\nscript = ExtResource("1")\n'

with tempfile.TemporaryDirectory() as folder:
    game = Path(folder) / "jeu"
    shutil.copytree(BASE / "jeu", game)
    shutil.copy(BASE / "espace/artiste/vitrines/decor_mesure.gd", game)
    (game / "decor_mesure.tscn").write_text(SCENE)
    env = {**os.environ, "PYTHONPATH": str(BASE)}
    if len(sys.argv) > 2:
        commands = [[sys.executable, "-m", "outils.jeu", "photo", sys.argv[1], "--scene", "res://decor_mesure.tscn", "--instants", "0.5", "--", f"vue={sys.argv[2]}"]]
    else:
        commands = [["godot", "--path", str(game), "--headless", "res://decor_mesure.tscn", "--", f"part={i}/{PARTS}", *sys.argv[1:]] for i in range(PARTS)]
    runs = [subprocess.Popen(command, cwd=folder, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) for command in commands]
    outputs = [run.communicate()[0] for run in runs]
    is_wrong = any(run.returncode for run in runs) or (len(commands) == PARTS and not all("DECOR BON" in output for output in outputs))
    lines = dict.fromkeys(line for output in outputs for line in output.splitlines() if "DECOR BON" not in line and "DECOR À REVOIR" not in line)
    print("\n".join(line for line in lines if "pied" in line or "DECOR" in line or "regards" in line or "ERROR" in line or "Error" in line or "images" in line))
    if len(commands) == PARTS:
        print("DECOR À REVOIR" if is_wrong else "DECOR BON")
    sys.exit(is_wrong)
