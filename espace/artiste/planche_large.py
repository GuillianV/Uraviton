# M084: the sides of the island on a wide screen, before and after: docs/artiste/large/*.jpg
# From the root: python espace/artiste/planche_large.py OLD_JEU_FOLDER WORK_FOLDER [NAME...]   OLD_JEU_FOLDER is the jeu/ of before M084.
# Side effects: processes (three Godot at once), disk (WORK_FOLDER, the pictures). A sheet already in WORK_FOLDER is kept.
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

OLD, WORK = Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve()
TARGET = Path("docs/artiste/large")
W, H, GAP, BAR = 932, 516, 8, 40
LEVEL, HOME = "res://vitrines/vivant.tscn", "res://vitrines/accueil.tscn"
FLIGHTS = "a=-130,-150,-170,-190"
SHEETS = {  # name of the picture: [title, scene, places or None, arguments]
    "niveau1": [["Niveau, voie sûre", LEVEL, [0, 30, 60, 90, 120], []]],
    "niveau2": [["Niveau, voie sûre", LEVEL, [150, 187, 225, 255, 285], []]],
    "niveau3": [["Niveau, voie sûre", LEVEL, [315, 345, 375, 405, 435], []]],
    "raccourci_et_vols": [["Raccourci", LEVEL, [2, 32], ["chemin=raccourci"]], ["Grand vol 1", LEVEL, [-150], ["vol=8ec68dcbe5ebbe95/18"]],
        ["Grand vol 2", LEVEL, [-150], ["vol=2b0cbd8e7975c99f/52"]], ["Grand vol 3", LEVEL, [-150], ["vol=d2797d47abe12e31/106"]]],
    "accueil": [["Île d'accueil, premier jour", HOME, None, ["etape=0", "vue=ile"]], ["Île d'accueil, ensuite", HOME, None, ["etape=1", "vue=ile", "hauts=6", "boules=6"]]],
}


def shoot(job):
    when, sheet, i, (_, scene, places, more) = job
    folder = WORK / f"{when}_{sheet}_{i}"
    if (folder / "932x516.png").exists():
        return
    instants = "0.5" if places is None else ",".join(f"{0.2 + 0.3 * k:.2f}" for k in range(len(places)))
    where = [] if places is None else [f"a={','.join(map(str, places))}", "pas=0.3"]
    env = os.environ | {"TAILLES": "932x516"} | ({"JEU": str(OLD)} if when == "avant" else {})
    done = subprocess.run(["timeout", "300", sys.executable, "espace/artiste/regarder.py", folder, scene, instants, *where, *more], env=env, capture_output=True, text=True)
    if done.returncode:
        raise SystemExit(f"échec : {folder.name}\n{done.stdout[-800:]}{done.stderr[-800:]}")


names = sys.argv[3:] or list(SHEETS)
with ThreadPoolExecutor(3) as pool:
    list(pool.map(shoot, [(when, name, i, part) for name in names for i, part in enumerate(SHEETS[name]) for when in ("avant", "apres")]))
font = ImageFont.truetype("jeu/interface/vegur_gras.otf", 26)
TARGET.mkdir(exist_ok=True)
for name in names:
    rows = [(part, i, k) for i, part in enumerate(SHEETS[name]) for k in range(len(part[2] or [0]))]
    sheet = Image.new("RGB", (2 * W + GAP, len(rows) * (H + BAR + GAP)), "#fff6e4")
    draw = ImageDraw.Draw(sheet)
    for row, (part, i, k) in enumerate(rows):
        many = len(part[2] or [0])
        for column, when in enumerate(("avant", "apres")):
            shot = Image.open(WORK / f"{when}_{name}_{i}" / "932x516.png").convert("RGB")
            left = round(k * (shot.width - W) / (many - 1)) if many > 1 else 0
            x, y = column * (W + GAP), row * (H + BAR + GAP)
            text = f"{'AVANT' if column == 0 else 'APRÈS'} : {part[0]}" + (f", {part[2][k]} m" if part[2] and "vol" not in part[0] else "")
            draw.text((x + 10, y + 5), text, fill="#2b2440", font=font)
            sheet.paste(shot.crop((left, 0, left + W, H)), (x, y + BAR))
    sheet.save(TARGET / f"{name}.jpg", quality=88)
    print(TARGET / f"{name}.jpg", sheet.size)
