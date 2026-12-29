# M060, trial: the first turn in three versions. A: the v7. B: much fuller, lights of today. C: like B, light of the still things baked by Cycles.
# Two checks, to know where the gain comes from. D: B with the shadow of the ball only, nothing baked. E: D on the baked ground of C.
# From the root: python espace/artiste/cuisson.py refaire    places the plants, bakes, then compares (when the path has moved)
#                python espace/artiste/cuisson.py            only compares: pictures and table in docs/artiste/cuisson/
# Side effects: processes (Godot, Blender on 8 threads), disk (temporary copies of the game, the files written below).
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path("espace/artiste")
OUT = HERE / "vitrines/cuisson"
TARGET = Path("docs/artiste/cuisson")
PLACES_M = [14, 26, 36, 44, 54, 64]
VERSIONS = "ABCDE"
SCENE = "res://vitrines/cuisson.tscn"
ROW = 1024


def run(command, limit_s, keep):
    done = subprocess.run(["timeout", str(limit_s), *map(str, command)], capture_output=True, text=True)
    text = done.stdout + done.stderr
    print("\n".join(line for line in text.splitlines() if line.startswith(keep) or "ERROR" in line), flush=True)
    if done.returncode or "SCRIPT ERROR" in text:
        raise SystemExit(f"échec : {command[0]}\n{text[-3000:]}")


def save_light(numbers, target, **how):
    """0 to 1, kept as a square root: eight bits are then enough in the shade."""
    Image.fromarray((np.sqrt(np.clip(numbers, 0, 1)) * 255 + 0.5).astype(np.uint8), "RGB").save(target, "WEBP", method=6, **how)


def redo():
    keep = os.environ.get("GARDER")  # a folder where the bake stays, to look at it
    with tempfile.TemporaryDirectory() as folder:
        folder = keep or folder
        run(["godot", "--headless", "--path", "jeu", "--script", Path(HERE, "cuisson/fournir.gd").resolve(), "--", (OUT / "decor.json").resolve()], 400, "DECOR")
        game, work = Path(folder, "jeu"), Path(folder, "cuisson")
        shutil.copytree("jeu", game)
        shutil.copytree(HERE / "vitrines", game / "vitrines")
        work.mkdir()
        run(["godot", "--headless", "--path", game, "--script", Path(HERE, "cuisson/sortir.gd").resolve(), "--", work], 100, "SORTI")
        run(["blender", "-b", "--python-exit-code", 1, "-P", HERE / "cuisson/cuire.py", "--", work, 8], 3000, "CUIT")
        pack(work)


def pack(work):
    lights = np.load(work / "objets.npy")
    whole = np.zeros((-(-len(lights) // ROW) * ROW, 3))
    whole[:len(lights)] = lights
    save_light(whole.reshape(-1, ROW, 3), OUT / "objets.webp", lossless=True)
    save_light(np.load(work / "sol.npy"), OUT / "sol.webp", quality=90)
    save_light(np.load(work / "pieds.npy"), OUT / "pieds.webp", quality=90)
    base = json.loads((work / "base.json").read_text())
    zone = json.loads((work / "scene.json").read_text())["zone"]
    (OUT / "lumiere.json").write_text(json.dumps({"zone": zone, "tint": {k: [round(v, 3) for v in t] for k, t in base["tint"].items()}, "bases": base["bases"]}) + "\n")


def compare():
    TARGET.mkdir(parents=True, exist_ok=True)
    size = {name: (OUT / name).stat().st_size / 1e6 for name in ("decor.json", "objets.webp", "sol.webp", "pieds.webp", "lumiere.json")}
    added = {"A": 0.0, "B": size["decor.json"], "C": sum(size.values()), "D": size["decor.json"], "E": size["decor.json"] + size["sol.webp"] + size["lumiere.json"]}
    counts = {}
    places = "a=" + ",".join(map(str, PLACES_M))
    env = os.environ | {"TAILLES": "390x665"}
    with tempfile.TemporaryDirectory() as folder:
        look = [sys.executable, HERE / "regarder.py"]
        for version in VERSIONS:
            instants = ",".join(str(i + 0.5) for i in range(len(PLACES_M)))
            count_path = Path(folder, version + ".txt")
            runs = [subprocess.Popen([*look, f"{folder}/{version}", SCENE, instants, places, "version=" + version], env=env, stdout=subprocess.DEVNULL),
                    subprocess.Popen([*look, f"{folder}/{version}c", SCENE, "2.5", places, "version=" + version, f"compte={count_path}"], env=env, stdout=subprocess.DEVNULL)]
            if any([one.wait() for one in runs]):
                raise SystemExit("une photo a échoué")
            found = re.findall(r"à (\d+) m : (\d+) triangles, (\d+) appels", count_path.read_text())
            counts[version] = {int(at): (int(triangles), int(calls)) for at, triangles, calls in found}
        sheets = [Image.open(Path(folder, version, "390x665.png")).convert("RGB") for version in VERSIONS]
        width = (sheets[0].width + 8) // len(PLACES_M)  # 8 white pixels between two pictures
        for name, rows, first, height in (("debut", "ABC", 0, 665), ("suite", "ABC", 3, 665), ("preuve_debut", "DEC", 0, 440), ("preuve_suite", "DEC", 3, 440)):
            whole = Image.new("RGB", (3 * width - 8, len(rows) * (height + 10)), "white")
            for i, row in enumerate(rows):
                whole.paste(sheets[VERSIONS.index(row)].crop((first * width, 0, (first + 3) * width, height)), (0, i * (height + 10)))
            whole.save(TARGET / f"{name}.jpg", quality=88)
        for version, sheet in zip(VERSIONS, sheets):
            sheet.save(TARGET / f"{version}.jpg", quality=90)
    lines = ["| Mètres | " + " | ".join(f"{v} : triangles | {v} : appels" for v in VERSIONS) + " |", "|---" * (1 + 2 * len(VERSIONS)) + "|"]
    for at in PLACES_M:
        lines.append(f"| {at} | " + " | ".join(f"{counts[v][at][0]:,} | {counts[v][at][1]}".replace(",", " ") for v in VERSIONS) + " |")
    lines.append("| Mo ajoutés | " + " | ".join(f"{added[v]:.3f} |".replace(".", ",") for v in VERSIONS) + " |")
    (TARGET / "tableau.md").write_text("\n".join(lines) + "\n")
    print("\n".join(lines))
    print(size)


if __name__ == "__main__":
    if "refaire" in sys.argv:
        redo()
    compare()
