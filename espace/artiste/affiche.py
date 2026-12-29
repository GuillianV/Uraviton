# Makes the picture of the loading screen: the home island seen from beside the ball, and one cut-out for each ball, whose soft edge melts into it.
# Side effects: writes jeu/art/chargement/*.webp, one Godot process, a temporary copy of the game. 30 s. Command line, from the root: python espace/artiste/affiche.py
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

TARGET = Path("jeu/art/chargement")
SCALE = 2.3  # 897 pixels wide, for a phone screen of 390 units at 2.3 pixels each
MARGIN = 1.16  # of the cut-out, in ball radiuses
SOFT = 4  # pixels
SAME = 6  # under this difference, two renders show the same thing

with tempfile.TemporaryDirectory() as folder:
    game_dir, shots = Path(folder) / "jeu", Path(folder)
    shutil.copytree("jeu", game_dir)
    shutil.copytree("espace/artiste/vitrines", game_dir / "vitrines")
    subprocess.run(["godot", "--headless", "--path", game_dir, "--import"], capture_output=True, timeout=120)
    run = subprocess.run(["xvfb-run", "-a", "-s", "-screen 0 800x900x24", "godot", "--path", game_dir, "--rendering-method", "gl_compatibility", "res://vitrines/affiche.tscn", "--", f"sortie={shots}", f"fois={SCALE}"], capture_output=True, text=True, timeout=150)
    place = re.search(r"AFFICHE (\S+) (\S+) (\S+)", run.stdout)
    if not place:
        sys.exit(run.stdout + run.stderr)
    empty = Image.open(shots / "vide.png").convert("RGB")
    x, y, radius = float(place[1]) * empty.width, float(place[2]) * empty.height, float(place[3]) * empty.width
    half = round(radius * MARGIN)
    box = (round(x) - half, round(y) - half, round(x) + half, round(y) + half)
    mask = Image.new("L", (2 * half, 2 * half), 0)
    ImageDraw.Draw(mask).ellipse((2 * SOFT, 2 * SOFT, 2 * half - 2 * SOFT, 2 * half - 2 * SOFT), fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(SOFT))
    TARGET.mkdir(exist_ok=True)
    empty.save(TARGET / "ile.webp", quality=88, method=6)
    for shot in sorted(shots.glob("*.png")):
        if shot.stem == "vide":
            continue
        picture = Image.open(shot).convert("RGB")
        cut = picture.crop(box)
        cut.putalpha(mask)
        cut.save(TARGET / f"{shot.stem}.webp", quality=90, method=6)
        rebuilt = empty.copy()
        rebuilt.paste(cut, box[:2], cut)
        lost = ImageChops.difference(rebuilt, picture).convert("L").point(lambda value: 255 * (value > SAME)).getbbox()
        print(shot.stem, "entier" if not lost else f"FAUX : quelque chose dépasse, {lost}")
print("BALL_PART := Rect2(%.5f, %.5f, %.5f, %.5f)" % (box[0] / empty.width, box[1] / empty.height, 2 * half / empty.width, 2 * half / empty.height))
print(sum(file.stat().st_size for file in TARGET.glob("*.webp")) // 1024, "Ko")
