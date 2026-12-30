# Draws the states of the buttons that no photograph shows, with the code of the game and nothing else of it: a few seconds.
# Side effects: a temporary folder, one picture. From the root: python espace/ux/inventaire/etats.py OUT.png
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

PROJECT = """config_version=5
[application]
config/name="etats"
[display]
window/size/viewport_width=390
window/size/viewport_height=665
window/size/window_width_override=1080
window/size/window_height_override=1842
window/stretch/mode="canvas_items"
[rendering]
renderer/rendering_method="gl_compatibility"
"""

with tempfile.TemporaryDirectory() as folder:
    game = Path(folder) / "jeu"
    (game / "interface").mkdir(parents=True)
    (game / "project.godot").write_text(PROJECT)
    for name in ("zone.gd", "bouton.gd", "vegur_gras.otf", "vegur_gras.otf.import"):
        shutil.copy(Path("jeu/interface") / name, game / "interface")
    shutil.copytree(Path(__file__).parent, game / "ux")
    environment = os.environ | {"XDG_DATA_HOME": folder}
    subprocess.run(["godot", "--headless", "--path", game, "--import"], env=environment, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=60)
    run = subprocess.run(["xvfb-run", "-a", "-s", "-screen 0 2000x2000x24", "godot", "--path", game, "res://ux/etats.tscn", "--audio-driver", "Dummy",
        "--resolution", "1080x1842", "--", Path(sys.argv[1]).resolve()], env=environment, capture_output=True, text=True, timeout=60)
    print("\n".join(line for line in (run.stdout + run.stderr).splitlines() if "ERROR" in line))
