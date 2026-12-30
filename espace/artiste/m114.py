"""Takes the pictures of M114 and counts the gestures: python espace/artiste/m114.py FOLDER [name...] (3 min; names: only these pictures, « gestes »: only the count).

FOLDER keeps the raw pictures and the logs. Writes docs/artiste/hauts_faits/liste_*.jpg.
"""
import os
import re
import shutil
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image

sys.path.insert(0, ".")
from outils.jeu import find_error_lines, run_godot

TARGET = Path("docs/artiste/hauts_faits")
TALL, WIDE, SMALL = "1080x1842", "1864x1032", "360x614"  # 360x614 three times finer, 932x516 twice; the last for the count
AT_ONCE = 5
LIST, END = ("m114", "0.9"), ("m114_fin", "1.2")
SHOTS = {
    "5": (LIST, TALL, "vue=5"),
    "5_large": (LIST, WIDE, "vue=5"),
    **{f"600_{step}": (LIST, TALL, "vue=600", f"pas={step}") for step in range(1, 5)},
    "600_5": (LIST, TALL, "vue=detail", "pas=5"),
    "600_large_1": (LIST, WIDE, "vue=600"),
    "600_large_2": (LIST, WIDE, "vue=600", "pas=2"),
    "detail_1": (LIST, TALL, "vue=detail", "cas=0"),
    "detail_2": (LIST, TALL, "vue=detail", "cas=1"),
    "detail_large": (LIST, WIDE, "vue=detail", "cas=0"),
    "fin_1": (END, TALL, "cas=0"),
    "fin_2": (END, TALL, "cas=1"),
    "fin_large": (END, WIDE, "cas=0"),
    "icones": (LIST, TALL, "vue=icones"),
    "doigt": (LIST, TALL, "vue=600", "pas=2", "doigt=nu"),  # for a_montrer.py, kept in FOLDER only
}

folder = Path(sys.argv[1]).resolve()
folder.mkdir(parents=True, exist_ok=True)
os.environ["MOTS"] = str(Path("docs/textes/hauts_faits.json").resolve())


def copy_game(source, target, size):
    """The game with the scenes of the artist, for one size of screen."""
    shutil.copytree(source, target)
    project = target / "project.godot"
    for side, pixels in zip(("width", "height"), size.split("x")):
        project.write_text(re.sub(rf"(window_{side}_override)=\d+", rf"\1={pixels}", project.read_text()))


def take(copies, name):
    (scene, instant), size, *options = SHOTS[name]
    out = folder / name
    shutil.rmtree(out, ignore_errors=True)
    out.mkdir()
    _, output = run_godot(f"res://vitrines/{scene}.tscn", "--rendering-method", "gl_compatibility", "--resolution", size, "--fixed-fps", "10",
                          "--write-movie", f"{out}/i.png", "--quit-after", str(round(float(instant) * 10) + 2), "--", *options, game_dir=copies / size, has_screen=True)
    (folder / f"{name}.log").write_text(output)
    frames = sorted(out.glob("i*.png"))
    if not frames or find_error_lines(output):
        return f"{name} : échec, voir {folder / name}.log"
    picture = Image.open(frames[round(float(instant) * 10)]).convert("RGB")
    picture.save(out / f"{size}.png")
    if name != "doigt":
        picture.save(TARGET / f"liste_{name}.jpg", quality=88)
    return f"{name} : fait"


def count_gestures(copies):
    """From the open list of 600 to the detail, on a phone 360 x 614."""
    _, output = run_godot("res://vitrines/m114.tscn", "--rendering-driver", "opengl3", "--audio-driver", "Dummy", "--", "vue=compte", game_dir=copies / SMALL, has_screen=True)  # headless, the size would be 480 x 480
    (folder / "gestes.log").write_text(output)
    lines = []
    for way, numbers in re.findall(r"GESTES (\w+) \[(.*)\]", output):
        counts = sorted(int(number) for number in numbers.split(","))
        shares = ", ".join(f"{gestures} gestes : {counts.count(gestures)}" for gestures in sorted(set(counts))[:6])
        lines.append(f"{way} rail, {len(counts)} hauts faits : {sum(counts) / len(counts):.1f} gestes en moyenne, {counts[-1]} au plus ({shares})")
    return "\n".join(lines) or f"gestes : échec, voir {folder}/gestes.log"


names = sys.argv[2:]
with tempfile.TemporaryDirectory() as place, ThreadPoolExecutor(AT_ONCE) as pool:  # imported once for all the pictures
    copies = Path(place)
    copy_game(Path("jeu"), copies / TALL, TALL)
    shutil.copytree("espace/artiste/vitrines", copies / TALL / "vitrines")
    run_godot("--import", game_dir=copies / TALL)
    for size in (WIDE, SMALL):
        copy_game(copies / TALL, copies / size, size)
    jobs = [pool.submit(take, copies, name) for name in names or SHOTS if name in SHOTS]
    if not names or "gestes" in names:
        jobs.append(pool.submit(count_gestures, copies))
    for job in jobs:
        print(job.result(), flush=True)
