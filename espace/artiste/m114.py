"""Takes the pictures of M114 and counts the gestures: python espace/artiste/m114.py FOLDER [name...] (3 min; names: only these pictures, « gestes »: only the count).

FOLDER keeps the raw pictures and the logs. Writes docs/artiste/hauts_faits/liste_*.jpg.
"""
import os
import re
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image

TARGET = Path("docs/artiste/hauts_faits")
TALL, WIDE = "1080x1842", "1864x1032"  # 360x614 three times finer, 932x516 twice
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
environment = os.environ | {"MOTS": str(Path("docs/textes/hauts_faits.json").resolve())}


def take(name):
    (scene, instant), size, *options = SHOTS[name]
    picture = folder / name / f"{size}.png"
    picture.unlink(missing_ok=True)
    command = [sys.executable, "espace/artiste/regarder.py", str(folder / name), f"res://vitrines/{scene}.tscn", instant, *options]
    done = subprocess.run(command, env=environment | {"TAILLES": size}, capture_output=True, text=True, timeout=300)
    (folder / f"{name}.log").write_text(done.stdout + done.stderr)
    if not picture.exists() or "SCRIPT ERROR" in done.stdout + done.stderr:
        return f"{name} : échec, voir {folder / name}.log"
    if name != "doigt":
        Image.open(picture).convert("RGB").save(TARGET / f"liste_{name}.jpg", quality=88)
    return f"{name} : fait"


def count_gestures():
    """From the open list of 600 to the detail, on a phone 360 x 614."""
    with tempfile.TemporaryDirectory() as copy:
        game = Path(copy) / "jeu"
        shutil.copytree("jeu", game)
        shutil.copytree("espace/artiste/vitrines", game / "vitrines")
        project = game / "project.godot"
        project.write_text(re.sub(r"(window_height_override)=\d+", r"\1=614", re.sub(r"(window_width_override)=\d+", r"\1=360", project.read_text())))
        godot = ["godot", "--headless", "--path", str(game)]
        subprocess.run([*godot, "--import"], capture_output=True, timeout=300)
        screen = ["xvfb-run", "-a", "godot", "--rendering-driver", "opengl3", "--audio-driver", "Dummy", "--path", str(game)]  # headless, the size would be 480 x 480
        done = subprocess.run([*screen, "res://vitrines/m114.tscn", "--", "vue=compte"], env=environment, capture_output=True, text=True, timeout=120)
    (folder / "gestes.log").write_text(done.stdout + done.stderr)
    for way, numbers in re.findall(r"GESTES (\w+) \[(.*)\]", done.stdout):
        counts = sorted(int(number) for number in numbers.split(","))
        shares = ", ".join(f"{gestures} gestes : {counts.count(gestures)}" for gestures in sorted(set(counts))[:6])
        print(f"{way} rail, {len(counts)} hauts faits : {sum(counts) / len(counts):.1f} gestes en moyenne, {counts[-1]} au plus ({shares})")


names = sys.argv[2:]
with ThreadPoolExecutor(AT_ONCE) as pool:
    for line in pool.map(take, [name for name in names or SHOTS if name in SHOTS]):
        print(line, flush=True)
if not names or "gestes" in names:
    count_gestures()
