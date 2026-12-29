# M064: the first turn, full of grass that moves in the wind, on a ground baked by Cycles. A trial, never in the published game.
# From the root: python espace/artiste/vivant.py lumiere   bakes the ground (when the path or the things have moved)
#                python espace/artiste/vivant.py sol       paints the picture of the grass, and the colours with brown trunks
#                python espace/artiste/vivant.py herbe     sows the grass
#                python espace/artiste/vivant.py images    pictures and count, in docs/artiste/vivant/
#                python espace/artiste/vivant.py film      the video, the ball really rolling, in docs/artiste/vivant/
# Side effects: processes (Godot, Blender on 6 threads), disk (temporary copies of the game, the files written below).
import json
import math
import os
import random
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

HERE = Path("espace/artiste")
OUT = HERE / "vitrines/vivant"
OLD = HERE / "vitrines/cuisson/decor.json"
TARGET = Path("docs/artiste/vivant")
SCENE = "res://vitrines/vivant.tscn"
PLACES_M = [14, 26, 36, 44, 54, 64]
COUNTED_M = [2, 8, *PLACES_M]  # the start is the heaviest
SOWN = ("ile/herbes_hautes", "objets/touffe")  # the grass that is sown takes their place, for far fewer triangles
IN_THE_WAY = ([-2.8, -33.0], [3.8, -33.5])  # two oaks that hid the gash, seen from 26 and 36 m
ZONE = (-42.0, -104.0, 104.0, 142.0)  # that of cuisson/sortir.gd
SIDE = 1024
FPS = 30
FILM_S = 11
GROUND_M = 5.0  # side of the picture of the grass


def run(command, limit_s, keep, **how):
    done = subprocess.run(["timeout", str(limit_s), *map(str, command)], capture_output=True, text=True, **how)
    text = done.stdout + done.stderr
    print("\n".join(line for line in text.splitlines() if line.startswith(keep)), flush=True)
    if done.returncode or "SCRIPT ERROR" in text or "SHADER ERROR" in text:
        raise SystemExit(f"échec : {command[0]}\n{text[-3000:]}")


def copy_game(folder):
    game = Path(folder, "jeu")
    shutil.copytree("jeu", game)
    shutil.copytree(HERE / "vitrines", game / "vitrines")
    return game


# --- The light

def save_light(numbers, target):
    """0 to 1, kept as a square root: eight bits are then enough in the shade."""
    Image.fromarray((np.sqrt(np.clip(numbers, 0, 1)) * 255 + 0.5).astype(np.uint8), "RGB").save(target, "WEBP", method=6, quality=88)


def bake():
    things = [thing for thing in json.loads(OLD.read_text())["objets"] if thing[0] not in SOWN and [thing[1][0], thing[1][2]] not in map(list, IN_THE_WAY)]
    (OUT / "decor.json").write_text(json.dumps({"objets": things}, separators=(",", ":")) + "\n")
    with tempfile.TemporaryDirectory() as folder:
        game, work = copy_game(folder), Path(folder, "cuisson")
        shutil.copy(OUT / "decor.json", game / "vitrines/cuisson/decor.json")  # the list that sortir.gd reads
        work.mkdir()
        run(["godot", "--headless", "--path", game, "--script", Path(HERE, "cuisson/sortir.gd").resolve(), "--", work], 100, "SORTI")
        run(["blender", "-b", "--python-exit-code", 1, "-P", HERE / "vivant/cuire_sol.py", "--", work, 6], 3000, "CUIT")
        for name in ("sol", "pieds"):
            save_light(np.load(work / f"{name}.npy"), OUT / f"lumiere_{name}.webp")
        tint = json.loads((work / "teinte.json").read_text())
    (OUT / "lumiere.json").write_text(json.dumps({"zone": ZONE, "tint": {k: [round(v, 3) for v in t] for k, t in tint.items()}}) + "\n")


# --- The picture of the ground

def paint():
    chance = random.Random(64)
    side = SIDE * 2
    picture = Image.new("RGB", (side, side), "#5f9a3b")
    pen = ImageDraw.Draw(picture)

    def add(points, colour):
        for dx in (-side, 0, side):
            for dy in (-side, 0, side):
                pen.polygon([(x + dx, y + dy) for x, y in points], fill=colour)

    def add_blade(x, y, turn, long, wide, colour):
        """A curved leaf seen from above: round foot, pointed end."""
        bend = chance.uniform(-0.5, 0.5)
        left, right = [], []
        for i in range(7):
            t = i / 6
            at = turn + bend * t
            cx, cy = x + math.cos(at) * long * t, y + math.sin(at) * long * t
            half = wide * 0.5 * (1 - t) ** 0.6 * (0.7 + 0.6 * t)
            left.append((cx - math.sin(at) * half, cy + math.cos(at) * half))
            right.append((cx + math.sin(at) * half, cy - math.cos(at) * half))
        add(left + right[::-1], colour)

    m = side / GROUND_M
    waves = [(chance.choice((1, 2)), chance.choice((-2, -1, 1, 2)), chance.uniform(0, math.tau)) for _ in range(4)]
    dark = ["#578f36", "#5c9539", "#63a03e"]
    fresh = ["#68a642", "#70af48", "#79b84e"]
    spots = [((i + chance.random()) / 34 * side, (j + chance.random()) / 34 * side) for i in range(34) for j in range(34)]
    chance.shuffle(spots)
    for x, y in spots:
        hue = sum(math.sin(math.tau * (a * x + b * y) / side + c) for a, b, c in waves) / 4  # large soft patches
        colours = fresh if hue + chance.uniform(-0.35, 0.35) > -0.05 else dark
        turn = chance.uniform(0, math.tau)
        size = chance.uniform(0.75, 1.25)
        for k in range(chance.randint(5, 8)):
            way = turn + (k - 3) * 0.42 + chance.uniform(-0.15, 0.15)
            long = size * chance.uniform(0.13, 0.25) * m
            add_blade(x, y + 0.012 * m, way, long, 0.055 * m, "#528a34")
            add_blade(x, y, way, long, 0.045 * m, chance.choice(colours))
    picture.resize((SIDE, SIDE), Image.LANCZOS).save(OUT / "herbe.webp", "WEBP", quality=82, method=6)
    mean = np.asarray(picture).reshape(-1, 3).mean(axis=0)
    print("herbe.webp", (OUT / "herbe.webp").stat().st_size // 1000, "Ko, couleur moyenne", mean.round(1))
    # The colours of the things, the bark browner: it turned coral in the sun.
    colours = Image.open("jeu/art/objets/couleurs.png").convert("RGB")
    top, bottom = np.array([134, 98, 66]), np.array([84, 58, 40])
    cell = np.linspace(top, bottom, 64)[:, None].repeat(8, axis=1).round().astype(np.uint8)
    colours.paste(Image.fromarray(cell, "RGB"), (7 * 8, 0))
    colours.save(OUT / "couleurs.png")


# --- The grass

def make_noise(seed, waves_m):
    chance = np.random.default_rng(seed)
    turns, shifts = chance.uniform(0, math.tau, 9), chance.uniform(0, math.tau, 9)
    longs = waves_m * chance.uniform(0.6, 1.6, 9)

    def noise(at):
        total = sum(np.sin((at[:, 0] * math.cos(a) + at[:, 1] * math.sin(a)) * math.tau / long + s) for a, s, long in zip(turns, shifts, longs))
        return np.clip(0.5 + total / 9, 0, 1)
    return noise


def find_nearest(at, spots, reach):
    """Distance to the nearest of many spots, by squares of the size of the reach. Farther than the reach: the reach."""
    best = np.full(len(at), reach)
    boxes = {}
    for i, key in enumerate(map(tuple, np.floor(spots / reach).astype(int))):
        boxes.setdefault(key, []).append(i)
    keys = np.floor(at / reach).astype(int)
    for key in np.unique(keys, axis=0):
        near = [i for dx in (-1, 0, 1) for dz in (-1, 0, 1) for i in boxes.get((key[0] + dx, key[1] + dz), ())]
        if near:
            mine = np.flatnonzero((keys == key).all(axis=1))
            best[mine] = np.minimum(best[mine], np.linalg.norm(at[mine, None] - spots[near][None], axis=2).min(axis=1))
    return best


WALL_M = 0.6
LEAN_M = 0.53  # how far a blade reaches from its foot in the calm, at most: _make_clump() of ile_vivante.gd, 0.66 x the widest scale, 0.8
BEND = 0.64  # and in a gust, for each metre of its height: herbe.gdshader, 0.50 + 0.14
DENSEST = 10.0  # clumps for each square metre, beside the path


def sow():
    with tempfile.TemporaryDirectory() as folder:
        file = Path(folder, "terrain.bin")
        run(["godot", "--headless", "--path", "jeu", "--script", Path(HERE, "vivant/terrain.gd").resolve(), "--", file], 100, "TERRAIN")
        raw, lists, at = file.read_bytes(), [], 0
        for _ in range(3):
            n = int(np.frombuffer(raw, np.uint32, 1, at)[0])
            lists.append(np.frombuffer(raw, np.float32, n, at + 4).astype(float))
            at += 4 + 4 * n
    lawn, gash, road = lists[0].reshape(-1, 3, 3), lists[1].reshape(-1, 2), lists[2].reshape(-1, 6)
    chance = np.random.default_rng(64)
    x, z, width, length = ZONE
    middle = lawn.mean(axis=1)
    lawn = lawn[(middle[:, 0] > x) & (middle[:, 0] < x + width) & (middle[:, 2] > z) & (middle[:, 2] < z + length)]
    areas = np.linalg.norm(np.cross(lawn[:, 1] - lawn[:, 0], lawn[:, 2] - lawn[:, 0])[:, [0, 2, 1]] * (0, 0, 1), axis=1) / 2  # seen from above
    count = int(areas.sum() * DENSEST)
    chosen = lawn[chance.choice(len(lawn), count, p=areas / areas.sum())]
    a, b = np.sqrt(chance.random((count, 1))), chance.random((count, 1))
    points = chosen[:, 0] * (1 - a) + chosen[:, 1] * a * (1 - b) + chosen[:, 2] * a * b
    flat = points[:, [0, 2]]
    beside, far, drop = np.full(count, np.inf), np.full(count, np.inf), np.zeros(count)
    for rx, rz, ux, uz, half, ry in road:  # metres to the outside of the wall; metres to the path, whatever the way, and below it
        away = flat - (rx, rz)
        across, along = np.abs(away @ (ux, uz)), np.abs(away @ (-uz, ux))
        beside = np.where(along < 0.6, np.minimum(beside, across - half - 0.6), beside)
        here = np.hypot(np.maximum(across - half - 0.6, 0), np.maximum(along - 0.5, 0))
        drop = np.where(here < far, np.clip(ry - points[:, 1], 0, 1.0), drop)
        far = np.minimum(far, here)
    to_gash = find_nearest(flat, gash, 4.0)
    patches, tall = make_noise(1, 5.0)(flat), make_noise(2, 9.0)(flat)
    keep = np.interp(far, [0, 4, 9, 16, 26, 38], [1, 0.9, 0.5, 0.24, 0.13, 0]) * np.interp(patches, [0.3, 0.55], [0.55, 1.0])
    ok = (beside > 0.12) & (far > 0.12) & (to_gash > 0.25) & (chance.random(count) < keep)
    drop *= np.interp(far, [4, 7], [1, 0])
    points, flat, far, to_gash, tall, patches, drop = (part[ok] for part in (points, flat, far, to_gash, tall, patches, drop))
    n = len(points)
    height = np.interp(tall, [0.3, 0.5, 0.68], [0.30, 0.48, 0.92]) * chance.uniform(0.75, 1.25, n)
    height = np.maximum(height, np.interp(far, [0.1, 1.0, 2.5, 4.0], [0.9, 1.25, 1.0, 0.3]) * chance.uniform(0.7, 1.15, n) + drop)  # seen over the wall, even from a lower lawn
    height = np.minimum(height, np.interp(far, [0.1, 1.2, 3.0], [1.0, 1.35, 1.35]) + drop)  # a little over the wall, whose white edge stays seen
    height = np.minimum(height, np.interp(to_gash, [0.3, 3.5], [0.26, 1.2]))  # and the hole
    height *= np.interp(far, [8, 25], [1.0, 1.35])  # fewer but larger, far away
    height = np.minimum(height, (far + WALL_M - LEAN_M) / BEND)  # the tip of a blade in the strongest gust stays outside the path
    ok = height > 0.15
    points, flat, far, to_gash, height = (part[ok] for part in (points, flat, far, to_gash, height))
    n = len(points)
    is_flower = (make_noise(3, 6.0)(flat) > 0.6) & (chance.random(n) < 0.22) & (far < 14) & (to_gash > 1.5)
    order = chance.permutation(n)  # any first part of the list is a thinner lawn, everywhere
    table = np.stack([points[:, 0], points[:, 1] - 0.03, points[:, 2], chance.uniform(0, 360, n), height, is_flower], axis=1)[order]
    table.astype("<f4").tofile(OUT / "herbe.bin")
    print(f"HERBE {n} touffes, {is_flower.sum()} fleuries, hauteur moyenne {height.mean():.2f} m, {(OUT / 'herbe.bin').stat().st_size // 1000} Ko")


# --- To look at

def look():
    """The same places as the trial of M060, still, and what is drawn there, with all the grass, half of it and none."""
    TARGET.mkdir(parents=True, exist_ok=True)
    table = {}
    instants = ",".join(str(i + 0.5) for i in range(len(PLACES_M)))
    with tempfile.TemporaryDirectory() as folder:
        def see(name, places, *more):
            run([sys.executable, HERE / "regarder.py", Path(folder, name), SCENE, instants, "a=" + ",".join(map(str, places)), *more], 400, "rien", env=os.environ | {"TAILLES": "390x665"})
        see("images", PLACES_M)  # apart: while it counts, the scene goes faster from place to place
        for density in ("1", "0.5", "0"):
            count = Path(folder, f"{density}.txt")
            see(density, COUNTED_M, f"compte={count}", f"densite={density}")
            table[density] = {m: numbers for m, *numbers in re.findall(r"à (\d+) m : (\d+) triangles, (\d+) appels", count.read_text())}
        for name in ("390x665", "390x665_gris"):
            Image.open(Path(folder, "images", f"{name}.png")).convert("RGB").save(TARGET / f"{name.replace('390x665', 'arrets')}.jpg", quality=88)
    lines = ["| Endroit | Toute l'herbe | La moitié | Sans |", "|---|---|---|---|"]
    lines += [f"| {m} m | " + " | ".join("{} triangles, {} appels".format(*table[d].get(str(m), "??")) for d in table) + " |" for m in COUNTED_M]
    (TARGET / "tableau.md").write_text("\n".join(lines) + "\n")
    print("\n".join(lines))


def film():
    """The ball rolls, pushed as by a finger, with the camera of the game. No sound."""
    TARGET.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as folder:
        game, frames, count = copy_game(folder), Path(folder, "images"), Path(folder, "compte.txt")
        frames.mkdir()
        project = game / "project.godot"
        project.write_text(re.sub(r"(window_height_override)=\d+", r"\1=665", re.sub(r"(window_width_override)=\d+", r"\1=390", project.read_text())))
        run(["godot", "--headless", "--path", game, "--import"], 200, "rien")
        run(["xvfb-run", "-a", "-s", "-screen 0 1000x1000x24", "godot", "--path", game, "--rendering-method", "gl_compatibility", "--resolution", "390x665",
             "--fixed-fps", FPS, "--write-movie", frames / "i.png", "--quit-after", FPS * FILM_S, SCENE, "--", "a=5", "roule=1", f"compte={count}"], 580, "rien")
        found = sorted(frames.glob("*.png"))[2:]  # the first ones are empty
        run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", FPS, "-start_number", 2, "-i", frames / "i%08d.png", "-c:v", "libx264", "-crf", 21, "-pix_fmt", "yuv420p",
             "-vf", "crop=trunc(iw/2)*2:trunc(ih/2)*2", "-movflags", "+faststart", TARGET / "vivant.mp4"], 200, "rien")
        steps = [int(len(found) * k / 8 + len(found) / 16) for k in range(8)]
        first = Image.open(found[0])
        sheet = Image.new("RGB", (first.width * 4 + 24, first.height * 2 + 8), "white")
        for k, i in enumerate(steps):
            sheet.paste(Image.open(found[i]).convert("RGB"), ((k % 4) * (first.width + 8), (k // 4) * (first.height + 8)))
        sheet.save(TARGET / "roule.jpg", quality=88)
        lines = count.read_text().splitlines()
    worst = max(lines, key=lambda line: int(re.search(r"(\d+) triangles", line)[1]))
    print(f"FILM {len(found) / FPS:.1f} s, {(TARGET / 'vivant.mp4').stat().st_size // 1000} Ko ; de « {lines[0]} » à « {lines[-1]} » ; le plus lourd : {worst}")


if __name__ == "__main__":
    {"lumiere": bake, "sol": paint, "herbe": sow, "images": look, "film": film}[sys.argv[1]]()
