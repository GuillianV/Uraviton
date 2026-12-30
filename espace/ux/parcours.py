# Photographs every screen of the real game, gone through with a finger from the first day (espace/ux/parcours/parcours.gd).
# Each size gets its own copy of the game and its own player folder: nothing of the base changes.
# The pictures are LARGE times the size of the phone, so that a letter is seen as on a sharp screen.
# Side effects: processes, disk (DOSSIER and temporary copies). From the root: python espace/ux/parcours.py DOSSIER 360x614,390x844,932x516 [nu]
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

LARGE = {"360x614": 3, "390x844": 2, "932x516": 2}

target_dir = Path(sys.argv[1]).resolve()
sizes = sys.argv[2].split(",")
with tempfile.TemporaryDirectory() as folder:
    runs = []
    for size in sizes:
        game_dir = Path(folder) / size / "jeu"
        shutil.copytree("jeu", game_dir)
        shutil.copytree("espace/ux/parcours", game_dir / "ux")
        width, height = (int(side) * LARGE.get(size, 2) for side in size.split("x"))
        project = game_dir / "project.godot"
        text = re.sub(r"(window_width_override)=\d+", rf"\1={width}", project.read_text())
        text = re.sub(r"(window_height_override)=\d+", rf"\1={height}", text)
        project.write_text(text)
        pictures = target_dir / size
        pictures.mkdir(parents=True, exist_ok=True)
        command = ["xvfb-run", "-a", "-s", "-screen 0 2000x2000x24", "godot", "--path", str(game_dir), "res://ux/parcours.tscn", "--rendering-method", "gl_compatibility",
            "--resolution", f"{width}x{height}", "--fixed-fps", "20", "--", str(pictures), str(LARGE.get(size, 2)), *sys.argv[3:]]
        subprocess.run(["godot", "--headless", "--path", str(game_dir), "--import"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)
        log = open(pictures / "journal.txt", "w")
        runs.append(subprocess.Popen(command, env=os.environ | {"XDG_DATA_HOME": str(game_dir.parent)}, stdout=log, stderr=subprocess.STDOUT))
    print([run.wait(timeout=1500) for run in runs])
