"""The island: made again from the path of the level, then measured in a copy of the game.
Measured: nothing on the path, nothing before the ball or the way (on the floor and in the air), nothing that floats, nothing that catches a falling ball.

python espace/artiste/ile.py          the numbers
python espace/artiste/ile.py refaire  first the land, then what stands on it: after any change of the level
python espace/artiste/ile.py temoin   with a bush and some lawn on the path, and a bush in the air: must say À REVOIR
python espace/artiste/ile.py vivante  the same measures for what stands on the living island (vitrines/vivant/decor.json)
"""

import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

BASE = Path(__file__).resolve().parents[2]
PARTS = 4  # Godot programs at the same time
SCENE = '[gd_scene format=3]\n[ext_resource type="Script" path="res://ile_mesure.gd" id="1"]\n[node name="Mesure" type="Node3D"]\nscript = ExtResource("1")\n'

if "refaire" in sys.argv:
    for name in ("ile_terrain.gd", "ile_decor.gd"):
        made = subprocess.run(["timeout", "100", "godot", "--headless", "--path", str(BASE / "jeu"), "--script", str(BASE / "docs/artiste/modeles" / name)], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        print("\n".join(line for line in made.stdout.splitlines() if any(word in line for word in ("TERRAIN", "DECOR", "rror"))))

with tempfile.TemporaryDirectory() as folder:
    game = Path(folder) / "jeu"
    shutil.copytree(BASE / "jeu", game)
    shutil.copy(BASE / "espace/artiste/vitrines/ile_mesure.gd", game)
    if "vivante" in sys.argv:
        shutil.copy(BASE / "espace/artiste/vitrines/vivant/decor.json", game / "art/ile/decor.json")
    shutil.copy(BASE / "docs/artiste/modeles/ile_regards.gd", game)
    (game / "ile_mesure.tscn").write_text(SCENE)
    commands = [["timeout", "100", "godot", "--path", str(game), "--headless", "res://ile_mesure.tscn", "--", f"part={i}/{PARTS}", *sys.argv[1:]] for i in range(PARTS)]
    runs = [subprocess.Popen(command, cwd=folder, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) for command in commands]
    outputs = [run.communicate()[0] for run in runs]
    for output in outputs:
        print("\n".join(line for line in output.splitlines() if any(word in line for word in ("ILE ", "SOL ", "rror"))))
    is_wrong = any(run.returncode for run in runs)
    print("À REVOIR" if is_wrong else "BON")
    sys.exit(is_wrong)
