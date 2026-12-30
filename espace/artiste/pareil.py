"""The same picture before and after a change? Nineteen places in the real game, at the two sizes of the phone of the user, compared pixel by pixel.

python espace/artiste/pareil.py photos JEU DOSSIER      DOSSIER/SIZE/NAME.png and mesures_PART.txt. JEU: a copy of the game. 6 Godot at the same time
python espace/artiste/pareil.py comparer AVANT APRES     for each place: how many pixels differ by more than 3 levels of 255, the largest, the mean. Sheets in APRES/planches
python espace/artiste/pareil.py film AVANT APRES X.mp4   the ball rolls the same way in both games, side by side, with the levels of detail of a screen 1080 pixels wide. AVANT, APRES: copies of the game
CASES=16 in front of photos (with SCENE=pareil_poses) or film: the things grouped by squares of 16 m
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
SCENE = os.environ.get("SCENE", "pareil")  # pareil_suite: the seven balls in seven games, and the party at the mast. pareil_poses: thirteen places of a real game; TAILLES=1080x1842,2451x1357 for the levels of detail of the real screens
SQUARES = os.environ.get("CASES", "")  # with SCENE=pareil_poses: the things grouped by squares of that many metres
PARTS = 1 if SCENE == "pareil_suite" else 3  # of the places, for each size
FILM_FROM_M, FILM_S, FPS, FILM_PX = (2, 150), 9, 30, (540, 921)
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
            command = ["timeout", "400", "xvfb-run", "-a", "-s", "-screen 0 2560x1900x24", "godot", "--path", str(copy), f"res://vitrines/{SCENE}.tscn"]
            command += ["--rendering-method", "gl_compatibility", "--resolution", size, "--fixed-fps", "60", "--", f"pour={out}"] + [f"lieux={PLACES}"] * bool(PLACES) + [f"cases={SQUARES}"] * bool(SQUARES)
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


def film(before: Path, after: Path, target: Path) -> None:
    """The ball rolls the same way in both games, side by side: before on the left, after on the right. The levels of detail are those of the real screen."""
    with tempfile.TemporaryDirectory() as folder:
        runs = []
        for side, game in (("avant", before), ("apres", after)):
            copy = Path(folder) / side
            shutil.copytree(game, copy)
            shutil.copytree("espace/artiste/vitrines", copy / "vitrines", dirs_exist_ok=True)
            project = copy / "project.godot"
            text = re.sub(r"(window_width_override)=\d+", rf"\1={FILM_PX[0]}", project.read_text())
            project.write_text(re.sub(r"(window_height_override)=\d+", rf"\1={FILM_PX[1]}", text))
            for from_m in FILM_FROM_M:
                frames = Path(folder) / f"{side}_{from_m}"
                frames.mkdir()
                command = ["timeout", "500", "xvfb-run", "-a", "-s", "-screen 0 1600x1200x24", "godot", "--path", copy, "--rendering-method", "gl_compatibility", "--resolution", "%dx%d" % FILM_PX, "--fixed-fps", FPS,
                           "--write-movie", frames / "i.png", "--quit-after", FPS * FILM_S, "res://vitrines/vivant.tscn", "--", f"a={from_m}", "roule=1", "pixels=1080"] + [f"cases={SQUARES}"] * bool(SQUARES)
                runs.append(subprocess.Popen([str(word) for word in command], stdout=(frames / "godot.txt").open("w"), stderr=subprocess.STDOUT))
        for run in runs:
            run.wait()
        inputs = [word for from_m in FILM_FROM_M for side in ("avant", "apres") for word in ("-framerate", str(FPS), "-start_number", "2", "-i", f"{folder}/{side}_{from_m}/i%08d.png")]
        pairs = "".join(f"[{2 * i}][{2 * i + 1}]hstack[p{i}];" for i in range(len(FILM_FROM_M)))
        joined = "".join(f"[p{i}]" for i in range(len(FILM_FROM_M))) + f"concat=n={len(FILM_FROM_M)},crop=trunc(iw/2)*2:trunc(ih/2)*2[v]"
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", *inputs, "-filter_complex", pairs + joined, "-map", "[v]", "-c:v", "libx264", "-crf", "24", "-pix_fmt", "yuv420p", "-movflags", "+faststart", target], check=True)
        if os.environ.get("IMAGES"):  # keeps the pictures, to look at one moment
            shutil.copytree(folder, os.environ["IMAGES"], ignore=shutil.ignore_patterns("avant", "apres"), dirs_exist_ok=True)
        print(target, target.stat().st_size // 1000, "Ko")


if sys.argv[1] == "photos":
    take(Path(sys.argv[2]), Path(sys.argv[3]))
elif sys.argv[1] == "film":
    film(Path(sys.argv[2]), Path(sys.argv[3]), Path(sys.argv[4]))
else:
    compare(Path(sys.argv[2]), Path(sys.argv[3]))
