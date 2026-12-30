"""The two pictures of docs/artiste/hauts_faits: what was won, the island, a closer look. No word is added.

python espace/artiste/hauts_faits_2.py DOSSIER photos   # takes the five photos first (45 s)
python espace/artiste/hauts_faits_2.py DOSSIER ecrans   # then the six screens, three at a time (2 min)
python espace/artiste/hauts_faits_2.py DOSSIER          # then puts them together
"""
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image

BASE = Path(__file__).resolve().parents[2]
OUT = BASE / "docs/artiste/hauts_faits"
# What the ball sits on (model, x, z, side in degrees, distance, height), then the square kept out of 600x600.
PHOTOS = [
    ("objets/sapin,39,-76,270,11,2", (90, 50, 510, 470)),
    ("ile/ruine_colonne,-10,-15,90,9,1", (70, 30, 530, 490)),
    ("ile/rocher_mousse,2,-67,180,7,1", (40, 30, 560, 550)),
    ("objets/cloture,-33,-163,45,8,1", (50, 40, 550, 540)),
    ("ile/chene_large,0,-100,0,12,2", (50, 20, 550, 520)),
]
STEP = 608  # from one instant to the next in the picture of regarder.py
SCREENS = [("fin", "hauts_faits_fin_2", ""), ("ile", "hauts_faits_2", "vue=ile"), ("pres", "hauts_faits_2", "vue=pres")]
KEPT = {"fin": (0, 1842), "ile": (240, 1660), "pres": (200, 1330)}  # rows of each screen
GAP = 36


def look(folder, size, scene, instants, *arguments):
    subprocess.run([sys.executable, BASE / "espace/artiste/regarder.py", folder, f"res://vitrines/{scene}.tscn", instants, *arguments],
                   env={**os.environ, "TAILLES": size}, check=True, timeout=170)


def take_photos(work):
    def take(part):
        rows = PHOTOS[part * 3:part * 3 + 3]
        instants = ",".join(str(0.4 + i * 0.5) for i in range(len(rows)))
        look(work / f"serie{part}", "600x600", "hauts_faits_photo", instants, "sur=" + ";".join(row[0] for row in rows))
        strip = Image.open(work / f"serie{part}/600x600.png").convert("RGB")
        for i, row in enumerate(rows):
            view = strip.crop((i * STEP, 0, i * STEP + 600, 600)).crop(row[1])
            view.resize((640, 640), Image.LANCZOS).save(work / f"photos/{part * 3 + i + 1}.png")
    (work / "photos").mkdir(parents=True, exist_ok=True)
    with ThreadPoolExecutor(2) as pool:
        list(pool.map(take, range(2)))


def take_screens(work):
    def take(job):
        kept, (name, scene, view) = job
        photo = f"photo={work}/photos/1.png" if name == "fin" else f"photos={work}/photos"
        look(work / f"{kept}_{name}", "1080x1842", scene, "1.0", f"garde={kept}", *([photo] if kept == "photos" else []), *([view] if view else []))
    with ThreadPoolExecutor(3) as pool:
        list(pool.map(take, [(kept, screen) for kept in ("photos", "trophees") for screen in SCREENS]))


def put_together(work):
    for number, kept in enumerate(("photos", "trophees"), 1):
        height = sum(end - start for start, end in KEPT.values()) + GAP * (len(KEPT) - 1)
        sheet = Image.new("RGB", (1080, height), "white")
        y = 0
        for name, (start, end) in KEPT.items():
            screen = Image.open(work / f"{kept}_{name}/1080x1842.png").convert("RGB")
            sheet.paste(screen.crop((0, start, 1080, end)), (0, y))
            y += end - start + GAP
        sheet.save(OUT / f"idee_{number}.jpg", quality=88)
        print(OUT / f"idee_{number}.jpg", sheet.size)


if __name__ == "__main__":
    work = Path(sys.argv[1]).resolve()
    {"photos": take_photos, "ecrans": take_screens}.get("".join(sys.argv[2:3]), put_together)(work)
