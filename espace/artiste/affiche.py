# Makes the pictures of the loading screen: the home island seen from beside the ball, standing and lying, and one cut-out for each ball, whose soft edge melts into both.
# The lying picture is the same eye through a wider window: the ball has the same pixels in it, so the cut-outs serve twice.
# Side effects: writes jeu/art/chargement/*.webp, two Godot processes at once, a temporary copy of the game. 40 s. Command line, from the root: python espace/artiste/affiche.py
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
LYING = (-180, 110, 1140, 640)  # x, y, width, height of the wide window, in units of the standing picture (390x900). Times SCALE, all four must be whole: else the ball is a part of a pixel away
SOFT = 4  # pixels
EDGE = 0.01  # share of the cut-out that may differ in the lying picture: the smoothed edge of the ball falls a little differently there
SAME = 6  # under this difference, two renders show the same thing

with tempfile.TemporaryDirectory() as folder:
    game_dir, shots = Path(folder) / "jeu", Path(folder)
    shutil.copytree("jeu", game_dir)
    shutil.copytree("espace/artiste/vitrines", game_dir / "vitrines")
    subprocess.run(["godot", "--headless", "--path", game_dir, "--import"], capture_output=True, timeout=120)
    pictures, cuts, runs = {}, {}, {}
    windows = {"ile": (0, 0, 390, 900), "ile_large": LYING}
    for name, window in windows.items():
        (shots / name).mkdir()
        options = [f"sortie={shots / name}", f"fois={SCALE}"] + (["fenetre=" + ",".join(map(str, window))] if name == "ile_large" else [])
        runs[name] = subprocess.Popen(["xvfb-run", "-a", "-s", "-screen 0 800x900x24", "godot", "--path", game_dir, "--rendering-method", "gl_compatibility", "res://vitrines/affiche.tscn", "--", *options], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    said = {name: run.communicate(timeout=300)[0] for name, run in runs.items()}
    for name, window in windows.items():
        place = re.search(r"AFFICHE (\S+) (\S+) (\S+)", said[name])
        if not place:
            sys.exit(said[name])
        empty = Image.open(shots / name / "vide.png").convert("RGB")
        if name == "ile":  # Godot misplaces a point seen through a wide window: the ball is found once
            x, y, radius = float(place[1]) * empty.width, float(place[2]) * empty.height, float(place[3]) * empty.width
            half = round(radius * MARGIN)
            mask = Image.new("L", (2 * half, 2 * half), 0)
            ImageDraw.Draw(mask).ellipse((2 * SOFT, 2 * SOFT, 2 * half - 2 * SOFT, 2 * half - 2 * SOFT), fill=255)
            mask = mask.filter(ImageFilter.GaussianBlur(SOFT))
        left, top = round(x) - half - round(window[0] * SCALE), round(y) - half - round(window[1] * SCALE)
        pictures[name] = (left / empty.width, top / empty.height, 2 * half / empty.width, 2 * half / empty.height)
        TARGET.mkdir(exist_ok=True)
        empty.save(TARGET / f"{name}.webp", quality=88, method=6)
        for shot in sorted((shots / name).glob("*.png")):
            if shot.stem == "vide":
                continue
            picture = Image.open(shot).convert("RGB")
            if name == "ile":
                cut = picture.crop((left, top, left + 2 * half, top + 2 * half))
                cut.putalpha(mask)
                cuts[shot.stem] = cut
                cut.save(TARGET / f"{shot.stem}.webp", quality=90, method=6)
            cut = cuts[shot.stem]
            rebuilt = empty.copy()
            rebuilt.paste(cut, (left, top), cut)
            lost = ImageChops.difference(rebuilt, picture).convert("L").point(lambda value: 255 * (value > SAME))
            share = lost.histogram()[255] / (2 * half) ** 2
            print(name, shot.stem, "entier" if share <= (0 if name == "ile" else EDGE) else f"FAUX : quelque chose dépasse, {share:.2%} dans {lost.getbbox()}")
for name, part in pictures.items():
    print(name, "ball := Rect2(%.5f, %.5f, %.5f, %.5f)" % part)
print(sum(file.stat().st_size for file in TARGET.glob("*.webp")) // 1024, "Ko")
