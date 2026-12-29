"""Measure the island, in a copy of the game: nothing on the path, nothing before the ball, nothing that catches a falling ball.

python espace/artiste/ile.py          the numbers
python espace/artiste/ile.py sol      the list of things for jeu/art/ile.gd, with their feet on the ground
python espace/artiste/ile.py temoin   with a bush and some lawn on the path: must say À REVOIR
"""

import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

BASE = Path(__file__).resolve().parents[2]
PARTS = 1 if "sol" in sys.argv else 4  # Godot programs at the same time
SCENE = '[gd_scene format=3]\n[ext_resource type="Script" path="res://ile_mesure.gd" id="1"]\n[node name="Mesure" type="Node3D"]\nscript = ExtResource("1")\n'

with tempfile.TemporaryDirectory() as folder:
    game = Path(folder) / "jeu"
    shutil.copytree(BASE / "jeu", game)
    shutil.copy(BASE / "espace/artiste/vitrines/ile_mesure.gd", game)
    (game / "ile_mesure.tscn").write_text(SCENE)
    commands = [["timeout", "60", "godot", "--path", str(game), "--headless", "res://ile_mesure.tscn", "--", f"part={i}/{PARTS}", *sys.argv[1:]] for i in range(PARTS)]
    runs = [subprocess.Popen(command, cwd=folder, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) for command in commands]
    outputs = [run.communicate()[0] for run in runs]
    for output in outputs:
        print("\n".join(line for line in output.splitlines() if any(word in line for word in ("ILE ", "SOL ", "regards", "pied", "Vector3", "rror"))))
    is_wrong = any(run.returncode for run in runs)
    print("À REVOIR" if is_wrong else "BON")
    sys.exit(is_wrong)
