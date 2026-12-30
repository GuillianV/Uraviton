# Is the picture the same when the things are drawn by other squares? Thirteen places of a play of the user, at two sizes, compared pixel by pixel.
# Side effects: processes (6 Godot at most), disk (DOSSIER). python espace/developpeur/sondes/cases.py DOSSIER NOM=JEU NOM=JEU ...    the first one is « before »
# JEU: a copy of the game. JEU@16 : the same with cell_m = 16. Writes DOSSIER/NOM/SIZE/01.png, and DOSSIER/planches: before, after, gap x 8
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).parent
SIZES = ("1080x1842", "2451x1357")  # the real pixels of his two phones: the level of detail depends on them
SEEN, STRONG = 3, 24  # levels of 255


def start(game: str, out: Path, size: str, copy: Path) -> subprocess.Popen:
    source, _, cell = game.partition("@")
    shutil.copytree(source, copy)
    for name in ("cases.gd", "cases.tscn", "cases_poses.json"):
        shutil.copy(HERE / name, copy)
    if cell:
        script = copy / "art/ile_vivante.gd"
        script.write_text(re.sub(r"(var cell_m := )[\d.]+", rf"\g<1>{float(cell)}", script.read_text()))
    project = copy / "project.godot"
    text = project.read_text()
    for side, value in zip(("width", "height"), size.split("x")):
        text = re.sub(rf"(window_{side}_override)=\d+", rf"\1={value}", text)
    project.write_text(text)
    shutil.rmtree(out, ignore_errors=True)
    out.mkdir(parents=True)
    command = ["timeout", "280", "xvfb-run", "-a", "-s", "-screen 0 2600x2000x24", "godot", "--path", str(copy), "res://cases.tscn",
               "--rendering-method", "gl_compatibility", "--resolution", size, "--fixed-fps", "60", "--", f"pour={out.resolve()}"]
    return subprocess.Popen(command, stdout=(out / "godot.txt").open("w"), stderr=subprocess.STDOUT)


def compare(folder: Path, before: str, after: str) -> None:
    sheets = folder / "planches"
    sheets.mkdir(exist_ok=True)
    for size in SIZES:
        for path in sorted((folder / after / size).glob("*.png")):
            old, new = (np.asarray(Image.open(folder / name / size / path.name).convert("RGB")).astype(int) for name in (before, after))
            gap = np.abs(old - new).max(axis=2)
            print(f"{after} {size} {path.stem} : {100 * (gap > SEEN).mean():5.2f} % > {SEEN}   {100 * (gap > STRONG).mean():5.2f} % > {STRONG}   max {gap.max()}")
            seen = np.repeat(np.clip(gap * 8, 0, 255)[:, :, None], 3, axis=2)
            Image.fromarray(np.concatenate([old, new, seen], axis=1 if size == SIZES[0] else 0).astype("uint8")).save(sheets / f"{after}_{size}_{path.stem}.png")


def main() -> None:
    folder = Path(sys.argv[1])
    games = dict(argument.split("=", 1) for argument in sys.argv[2:])
    with tempfile.TemporaryDirectory() as temporary:
        jobs = [(folder / name / size, game, size) for name, game in games.items() for size in SIZES]
        for first in range(0, len(jobs), 6):
            runs = [(out, start(game, out, size, Path(temporary) / f"{first + i}")) for i, (out, game, size) in enumerate(jobs[first:first + 6])]
            for out, run in runs:
                run.wait()
                errors = [line for line in (out / "godot.txt").read_text().splitlines() if "ERROR" in line and "status < 0" not in line]  # that one: no sound card
                print(out, len(list(out.glob("*.png"))), "images", *errors[:5])
    before, *others = games
    for after in others:
        compare(folder, before, after)


if __name__ == "__main__":
    main()
