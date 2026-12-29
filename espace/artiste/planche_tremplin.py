# M079: the wide ramp of the shortcut, before and after, beside the small one: docs/artiste/textures/tremplin.jpg
# From the root: python espace/artiste/planche_tremplin.py OLD_GAME_FOLDER WORK_FOLDER   OLD_GAME_FOLDER holds the jeu/, espace/ and outils/ of before M078.
# Side effects: processes (three Godot at once), disk (WORK_FOLDER, temporary copies of the game, the picture). A sheet already in WORK_FOLDER is kept.
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

OLD, WORK = Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve()
TARGET = Path("docs/artiste/textures/tremplin.jpg")
W, H, GAP, BAR = 390, 665, 8, 44
SHOTS = {  # name: instants, arguments
    "choix": ("0.5,1.5", ["a=245,263"]),
    "large": ("0.5,1.5,2.5,3.5", ["chemin=raccourci", "a=0,8,16,22"]),
    "petit": ("0.5,1.5,2.5,3.5", ["a=228.4,236.4,244.4,250.4"]),
    "roule": ("0.6,1.2,1.8,2.4,3.0", ["chemin=raccourci", "a=2", "roule=1"]),
}
ROWS = [  # four pictures each: [title, sheet, number]
    [("AVANT : de loin, au choix", "avant_choix", 1), ("APRÈS", "apres_choix", 1), ("AVANT : 25 m avant le trou", "avant_large", 0), ("APRÈS", "apres_large", 0)],
    [("AVANT : de près", "avant_large", 2), ("APRÈS", "apres_large", 2), ("AVANT : dessus", "avant_large", 3), ("APRÈS", "apres_large", 3)],
    [("LE PETIT, 9 m avant", "apres_petit", 2), ("LE GRAND, 9 m avant", "apres_large", 2), ("LE PETIT, dessus", "apres_petit", 3), ("LE GRAND, dessus", "apres_large", 3)],
    [("AVANT : en roulant", "avant_roule", 1), ("APRÈS", "apres_roule", 1), ("AVANT : en roulant", "avant_roule", 3), ("APRÈS", "apres_roule", 3)],
]


def shoot(job):
    when, name = job
    folder = WORK / f"{when}_{name}"
    if not (folder / f"{W}x{H}.png").exists():
        instants, arguments = SHOTS[name]
        done = subprocess.run(["timeout", "300", sys.executable, "espace/artiste/regarder.py", folder, "res://vitrines/vivant.tscn", instants, *arguments],
                              cwd=OLD if when == "avant" else Path.cwd(), env=os.environ | {"TAILLES": f"{W}x{H}"}, capture_output=True, text=True)
        if done.returncode or "SCRIPT ERROR" in done.stdout + done.stderr:
            raise SystemExit(done.stdout + done.stderr)


jobs = sorted({tuple(sheet.split("_")) for row in ROWS for _, sheet, _ in row})
with ThreadPoolExecutor(3) as pool:
    list(pool.map(shoot, jobs))
font = ImageFont.truetype(str(next(Path("jeu/interface").rglob("*.otf"))), 24)
whole = Image.new("RGB", (4 * W + 3 * GAP, len(ROWS) * (H + BAR + GAP) - GAP), "white")
pen = ImageDraw.Draw(whole)
for j, row in enumerate(ROWS):
    for i, (title, sheet, number) in enumerate(row):
        x, y = i * (W + GAP), j * (H + BAR + GAP)
        pen.text((x + W / 2, y + BAR / 2), title, fill="#0d1f38", font=font, anchor="mm")
        whole.paste(Image.open(WORK / sheet / f"{W}x{H}.png").convert("RGB").crop((number * (W + GAP), 0, number * (W + GAP) + W, H)), (x, y + BAR))
whole.save(TARGET, quality=86)
print(TARGET, whole.size, TARGET.stat().st_size // 1000, "Ko")
