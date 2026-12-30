"""The same picture before and after a change? Nineteen places in the real game, at the two sizes of the phone of the user, compared pixel by pixel.

python espace/artiste/pareil.py photos JEU DOSSIER      DOSSIER/SIZE/NAME.png and mesures_PART.txt. JEU: a copy of the game. 6 Godot at the same time
python espace/artiste/pareil.py comparer AVANT APRES     for each place: how many pixels differ by more than 3 levels of 255, the largest, the mean. Sheets in APRES/planches
"""

import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image

SIZES = os.environ.get("TAILLES", "360x614,932x516").split(",")
PLACES = os.environ.get("LIEUX", "")  # NAME,NAME: only these, faster
SCENE = os.environ.get("SCENE", "pareil")  # pareil_suite: the seven balls in seven games, and the party at the mast
PARTS = 3 if SCENE == "pareil" else 1  # of the places, for each size
SEEN = 3  # levels of 255: less is not seen side by side, a supposition


def take(game: Path, target: Path) -> None:
    with tempfile.TemporaryDirectory() as folder:
        runs = []
        for size in SIZES:
            copy = Path(folder) / size
            shutil.copytree(game, copy)
            shutil.copytree("espace/artiste/vitrines", copy / "vitrines", dirs_exist_ok=True)
            width, height = size.split("x")
            project = copy / "project.godot"
            text = re.sub(r"(window_width_override)=\d+", rf"\1={width}", project.read_text())
            project.write_text(re.sub(r"(window_height_override)=\d+", rf"\1={height}", text))
            out = (target / size).resolve()
            shutil.rmtree(out, ignore_errors=True)
            out.mkdir(parents=True)
            command = ["timeout", "400", "xvfb-run", "-a", "-s", "-screen 0 1600x1600x24", "godot", "--path", str(copy), f"res://vitrines/{SCENE}.tscn"]
            command += ["--rendering-method", "gl_compatibility", "--resolution", size, "--fixed-fps", "60", "--", f"pour={out}"] + [f"lieux={PLACES}"] * bool(PLACES)
            for part in range(PARTS):
                log = out / f"godot_{part}.txt"
                runs.append((log, subprocess.Popen([*command, f"part={part}"], stdout=log.open("w"), stderr=subprocess.STDOUT)))
        for log, run in runs:
            run.wait()
            errors = [line for line in log.read_text().splitlines() if "ERROR" in line and "status < 0" not in line]  # that one: no sound card here
            print(log, *errors[:8], sep="\n  ")
        for size in SIZES:
            print(size, len(list((target / size).glob("*.png"))), "images")


def read_counts(folder: Path) -> dict[str, str]:
    lines = [line.split() for part in sorted(folder.glob("mesures_*.txt")) for line in part.read_text().splitlines()]
    return {name: f"{triangles}/{calls}" for name, triangles, calls in lines}


def compare(before: Path, after: Path) -> None:
    sheets = after / "planches"
    sheets.mkdir(exist_ok=True)
    for size in SIZES:
        old_counts, new_counts = read_counts(before / size), read_counts(after / size)
        for name in new_counts:
            old, new = (np.asarray(Image.open(folder / size / f"{name}.png").convert("RGB")).astype(int) for folder in (before, after))
            gap = np.abs(old - new).max(axis=2)
            shares = " ".join(f"{100 * (gap > level).mean():6.2f} % > {level}" for level in (SEEN, 12))
            print(f"{size} {name:18} {shares}  max {gap.max():3}  moyenne {(new - old).mean(axis=(0, 1)).round(2)}  {old_counts[name]} -> {new_counts[name]}")
            seen = np.repeat(np.clip(gap * 8, 0, 255)[:, :, None], 3, axis=2)
            Image.fromarray(np.concatenate([old, new, seen], axis=1).astype("uint8")).save(sheets / f"{size}_{name}.png")


if sys.argv[1] == "photos":
    take(Path(sys.argv[2]), Path(sys.argv[3]))
else:
    compare(Path(sys.argv[2]), Path(sys.argv[3]))
