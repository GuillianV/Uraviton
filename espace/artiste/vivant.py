# M064, M067: the island full of plants and of grass that moves in the wind, on a ground baked by Cycles.
# From the root: python espace/artiste/vivant.py refaire   all that follows, in order, when the path has moved
#                python espace/artiste/vivant.py objets    places the things, and joins the flat parts of the path
#                python espace/artiste/vivant.py lumiere   bakes the ground (when the path or the things have moved)
#                python espace/artiste/vivant.py sol       paints the picture of the grass, its uneven end over earth and sand, and the colours with brown trunks
#                python espace/artiste/vivant.py herbe     sows the grass
#                python espace/artiste/vivant.py loin      the middle and far models of the seven heaviest plants (20 s)
#                python espace/artiste/vivant.py images    pictures and count, in docs/artiste/vivant/
#                python espace/artiste/vivant.py film      the video, the ball really rolling, in docs/artiste/vivant/
# Side effects: processes (Godot, Blender on 6 threads), disk (temporary copies of the game, the files written below).
import gzip
import json
import math
import os
import random
import re
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = Path("espace/artiste")
OUT = Path("jeu/art/ile_vivante")
TARGET = Path("docs/artiste/vivant")
SCENE = "res://vitrines/vivant.tscn"
SHEETS = [("tour1", range(0, 120, 15)), ("tour2", range(120, 240, 15)), ("tour3", range(240, 360, 15)), ("tour4", [360, 375, 390, 405, 420, 435, 448, 450]),
          ("raccourci", [2, 8, 14, 20, 26, 34, 42, 52], "chemin=raccourci")]
COUNTED_M = [0, 60, 120, 188, 263, 320, 381, 435]
ZONE = (-70.0, -292.0, 134.0, 330.0)  # x, z, width, length: the whole lawn
SIDE = 1024
FPS = 30
FILM_S = 9  # from each of these places
FILM_FROM_M = [5, 130, 280]
GROUND_M = 5.0  # side of the picture of the grass
FRINGE_M = 4.0  # width of the picture of its end: also in GROUND_CODE of ile_vivante.gd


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


def place():
    """The things, from the path of the level."""
    run(["godot", "--headless", "--path", "jeu", "--script", Path(HERE, "vivant/chemin.gd").resolve(), "--", (OUT / "chemin.res").resolve()], 200, "CHEMIN")
    run(["godot", "--headless", "--path", "jeu", "--script", Path(HERE, "vivant/fournir.gd").resolve(), "--", (OUT / "decor.json").resolve()], 900, "DECOR")


def bake():
    with tempfile.TemporaryDirectory() as folder:
        game, work = copy_game(folder), Path(folder, "cuisson")
        shutil.copy(OUT / "decor.json", game / "vitrines/cuisson/decor.json")  # the list that sortir.gd reads
        work.mkdir()
        run(["godot", "--headless", "--path", game, "--script", Path(HERE, "cuisson/sortir.gd").resolve(), "--", work, ",".join(map(str, ZONE))], 200, "SORTI")
        run(["blender", "-b", "--python-exit-code", 1, "-P", HERE / "vivant/cuire_sol.py", "--", work, 6], 7000, "CUIT")
        for name in ("sol", "pieds"):
            save_light(np.load(work / f"{name}.npy"), OUT / f"lumiere_{name}.webp")
        tint = json.loads((work / "teinte.json").read_text())
    (OUT / "lumiere.json").write_text(json.dumps({"zone": ZONE, "tint": {k: [round(v, 3) for v in t] for k, t in tint.items()}}) + "\n")


def simplify():
    """Blender makes the two simpler models of each plant, Godot joins them to the near one: Godot then chooses by the distance."""
    with tempfile.TemporaryDirectory() as folder:
        run(["blender", "-b", "--python-exit-code", 1, "-P", "docs/artiste/modeles/loin.py", "--", folder], 200, ("LOIN",))
        run(["godot", "--headless", "--path", "jeu", "-s", (HERE / "vivant/loin.gd").resolve(), "--", folder, OUT.resolve()], 100, ("MODELE", "À REVOIR"))


def remake():
    simplify()
    place()
    paint()
    sow()
    bake()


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
    paint_fringe()


def paint_fringe():
    """M072: how grass ends over earth or sand, seen from above. FRINGE_M wide, 1 m from the grass (top) to the bare ground (middle), then the same upside down: it repeats both ways.
    Red: where there is grass. Green: its tone, 0.5 = that of the lawn. Blue: its soft shade on the ground."""
    chance = random.Random(72)
    side = SIDE * 2
    m = side / FRINGE_M
    cover, tone = Image.new("L", (side, int(m))), Image.new("L", (side, int(m)), 128)
    pens = ImageDraw.Draw(cover), ImageDraw.Draw(tone)
    waves = [(k, size, chance.uniform(0, math.tau)) for k, size in ((1, 0.07), (2, 0.06), (5, 0.045), (9, 0.03))]

    def get_edge(x):
        return max(0.06, 0.20 + sum(size * math.sin(math.tau * k * x / side + shift) for k, size, shift in waves)) * m

    def add(points, light):
        for dx in (-side, 0, side):
            moved = [(x + dx, y) for x, y in points]
            pens[0].polygon(moved, fill=255)
            pens[1].polygon(moved, fill=light)

    add([(0, -9), *((x, get_edge(x)) for x in range(0, side + 1, 8)), (side, -9)], 128)
    for row in range(5):  # from the tips back to the lawn, as tufts lie on one another
        for i in range(110):
            x = (i + chance.random()) / 110 * side
            y = get_edge(x) - row * 0.045 * m
            turn = math.pi / 2 + chance.gauss(0, 0.55)
            long = chance.uniform(0.10, 0.24) * m * (1.25 if chance.random() < 0.12 else 1)
            bend, wide = chance.uniform(-0.6, 0.6), 0.046 * m
            left, right = [], []
            for k in range(7):
                t = k / 6
                at = turn + bend * t
                cx, cy = x + math.cos(at) * long * t, y + math.sin(at) * long * t
                half = wide * 0.5 * (1 - t) ** 0.6 * (0.7 + 0.6 * t)
                left.append((cx - math.sin(at) * half, cy + math.cos(at) * half))
                right.append((cx + math.sin(at) * half, cy - math.cos(at) * half))
            add(left + right[::-1], chance.randint(108, 158))
    wide_cover = Image.new("L", (side * 3, int(m) * 2))  # blurred with its neighbours, so that the shade repeats too
    for k in range(3):
        wide_cover.paste(cover, (k * side, int(0.02 * m)))
    wide_cover.paste(255, (0, 0, side * 3, int(0.03 * m)))
    shade = wide_cover.filter(ImageFilter.GaussianBlur(0.035 * m)).crop((side, 0, side * 2, int(m)))
    half = Image.merge("RGB", (cover, tone, shade)).resize((SIDE, int(SIDE / FRINGE_M)), Image.LANCZOS)
    whole = Image.new("RGB", (SIDE, half.height * 2))
    whole.paste(half, (0, 0))
    whole.paste(half.transpose(Image.FLIP_TOP_BOTTOM), (0, half.height))
    whole.save(OUT / "bord.webp", "WEBP", quality=90, method=6)
    print("bord.webp", (OUT / "bord.webp").stat().st_size // 1000, "Ko")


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


# The grass of each place, the same places as in vivant/fournir.gd: [road, to this metre, how high, share of flowers]
PLACES = [(0, 84, 1.0, 0.22), (0, 114, 0.85, 0.08), (0, 146, 1.0, 0.36), (0, 186, 0.9, 0.2), (0, 211, 0.6, 0.1), (0, 247, 1.15, 0.06), (0, 262, 0.9, 0.25),
          (0, 300, 1.05, 0.5), (0, 353, 1.35, 0.1), (0, 412, 0.75, 0.22), (0, 999, 1.0, 0.36), (1, 999, 0.7, 0.16)]
START_CAMERA = (0.0, 17.0)  # x, z: seen first in every game. No butterfly close to it
FLIGHT = (-2.0, 16.0, -212.0, -126.0)  # x, z: the great jump. No thing there, so more grass and flowers, but low
TUFTS_PER_M = 9.0  # inside the path, along each wall, where there are some
TUFTS_COVER = (0.8, 0.4, 0.4, 0.35)  # share of the walls with tufts: grass, earth, stone, sand
CELL_M, FLOWER_CELL_M = 8.0, 16.0


def read_ground():
    with tempfile.TemporaryDirectory() as folder:
        file = Path(folder, "terrain.bin")
        run(["godot", "--headless", "--path", "jeu", "--script", Path(HERE, "vivant/terrain.gd").resolve(), "--", file], 200, "TERRAIN")
        raw, lists, at = file.read_bytes(), [], 0
        for _ in range(4):
            n = int(np.frombuffer(raw, np.uint32, 1, at)[0])
            lists.append(np.frombuffer(raw, np.float32, n, at + 4).astype(float))
            at += 4 + 4 * n
    return lists[0].reshape(-1, 3, 3), lists[1].reshape(-1, 2), lists[2].reshape(-1, 8), lists[3].reshape(-1, 11)


def look_at_path(points, road, reach=40.0):
    """For each point: metres to the outside of the wall beside it; metres to the path, whatever the way; how far below it; the nearest slice."""
    n = len(points)
    beside, far, drop, nearest = np.full(n, np.inf), np.full(n, np.inf), np.zeros(n), np.zeros(n, int)
    keys = np.floor(points[:, [0, 2]] / 10.0).astype(int)
    order = np.lexsort(keys.T)
    for mine in np.split(order, np.flatnonzero(np.diff(keys[order], axis=0).any(axis=1)) + 1):
        flat = points[mine][:, [0, 2]]
        near = np.flatnonzero(np.hypot(*(road[:, :2] - flat.mean(axis=0)).T) < reach + 14.0)
        if not len(near):
            continue
        rx, rz, ux, uz, half, ry = road[near, :6].T
        dx, dz = flat[:, :1] - rx, flat[:, 1:] - rz
        across, along = np.abs(dx * ux + dz * uz), np.abs(dz * ux - dx * uz)
        beside[mine] = np.where(along < 0.6, across - half - WALL_M, np.inf).min(axis=1)
        here = np.hypot(np.maximum(across - half - WALL_M, 0), np.maximum(along - 0.5, 0))
        best = here.argmin(axis=1)
        far[mine], nearest[mine] = here.min(axis=1), near[best]
        drop[mine] = np.clip(ry[best] - points[mine, 1], 0, 1.0)
    return beside, far, drop, nearest


def grow_tufts(foot, chance):
    """At the foot of the walls, inside the path: low, in groups, never where a hole comes (vivant/terrain.gd leaves these places out)."""
    each = foot[np.repeat(np.arange(len(foot)), chance.poisson(TUFTS_PER_M * 0.4, len(foot)))]  # a slice each 0.4 m or so
    n = len(each)
    along, inside = chance.uniform(-0.25, 0.25, n), 0.06 + 0.34 * chance.random(n) ** 1.5
    at = each[:, :3] + each[:, [3, 7, 4]] * (inside[:, None] * (1, 0, 1)) + each[:, [5, 7, 6]] * along[:, None]
    groups = make_noise(8, 3.4)(at[:, [0, 2]])
    limits = np.array([np.quantile(groups, 1 - cover) for cover in TUFTS_COVER])[each[:, 8].astype(int)]
    strong = np.clip((groups - limits) / 0.12, 0, 1)  # lower at the ends of a group
    height = (0.24 + 0.2 * strong) * chance.uniform(0.8, 1.1, n) * (1.1 - 0.9 * inside)  # under half of the ball
    ok = groups > limits
    return at[ok] - (0, 0.03, 0), height[ok]


def sow():
    lawn, gash, road, foot = read_ground()
    chance = np.random.default_rng(64)
    areas = np.linalg.norm(np.cross(lawn[:, 1] - lawn[:, 0], lawn[:, 2] - lawn[:, 0])[:, [0, 2, 1]] * (0, 0, 1), axis=1) / 2  # seen from above
    count = int(areas.sum() * DENSEST)
    chosen = lawn[chance.choice(len(lawn), count, p=areas / areas.sum())]
    a, b = np.sqrt(chance.random((count, 1))), chance.random((count, 1))
    points = chosen[:, 0] * (1 - a) + chosen[:, 1] * a * (1 - b) + chosen[:, 2] * a * b
    beside, far, drop, nearest = look_at_path(points, road)
    flat = points[:, [0, 2]]
    x0, x1, z0, z1 = FLIGHT
    in_flight = (flat[:, 0] > x0) & (flat[:, 0] < x1) & (flat[:, 1] > z0) & (flat[:, 1] < z1)
    place = np.array([next(i for i, (number, to, *_) in enumerate(PLACES) if number == slice_[6] and slice_[7] <= to) for slice_ in road])[nearest]
    high, share = np.array([p[2] for p in PLACES])[place], np.array([p[3] for p in PLACES])[place]
    to_gash = find_nearest(flat, gash, 4.0)
    patches, tall = make_noise(1, 5.0)(flat), make_noise(2, 9.0)(flat)
    keep = np.interp(far, [0, 4, 9, 16, 26, 38, 60], [1, 0.9, 0.55, 0.34, 0.24, 0.16, 0.12]) * np.interp(patches, [0.3, 0.55], [0.55, 1.0])
    keep *= np.where(flat[:, 1] > 20, 0.45, 1.0)  # behind the start, right under the camera: it cost more than any other place
    keep = np.where(in_flight, np.maximum(keep, np.interp(far, [4, 12], [0.9, 0.5])), keep)
    ok = (beside > 0.12) & (far > 0.12) & (to_gash > 0.25) & (chance.random(count) < keep)
    drop *= np.interp(far, [4, 7], [1, 0])
    points, flat, far, to_gash, tall, drop, high, share, in_flight = (part[ok] for part in (points, flat, far, to_gash, tall, drop, high, share, in_flight))
    n = len(points)
    height = np.interp(tall, [0.3, 0.5, 0.68], [0.30, 0.48, 0.92]) * chance.uniform(0.75, 1.25, n) * high
    height = np.maximum(height, np.interp(far, [0.1, 1.0, 2.5, 4.0], [0.9, 1.25, 1.0, 0.3]) * chance.uniform(0.7, 1.15, n) + drop)  # seen over the wall, even from a lower lawn
    height = np.minimum(height, np.interp(far, [0.1, 1.2, 3.0], [1.0, 1.35, 1.35]) + drop)  # a little over the wall, whose white edge stays seen
    height = np.minimum(height, np.interp(to_gash, [0.3, 3.5], [0.26, 1.2]))  # and the hole
    height *= np.interp(far, [8, 25], [1.0, 1.35])  # fewer but larger, far away
    height = np.where(in_flight & (far > 3), np.minimum(height, 0.6), height)
    height = np.minimum(height, (far + WALL_M - LEAN_M) / BEND)  # the tip of a blade in the strongest gust stays outside the path
    ok = height > 0.15
    points, flat, far, to_gash, height, share, in_flight = (part[ok] for part in (points, flat, far, to_gash, height, share, in_flight))
    is_flower = (make_noise(3, 6.0)(flat) > np.where(share > 0.3, 0.5, 0.6)) & (chance.random(len(points)) < share + 0.1 * in_flight) & (far < 14) & (to_gash > 1.5)
    tufts, low = grow_tufts(foot, chance)
    save_grass(np.concatenate([points - (0, 0.03, 0), tufts]), np.concatenate([height, low]), np.concatenate([is_flower, np.zeros(len(tufts), bool)]), chance)
    # Butterflies: one place every 14 m or so beside each path.
    good = points[(far > 1.8) & (far < 4.5) & (to_gash > 2.0) & ~in_flight]
    homes = []
    for at in good[chance.permutation(len(good))]:
        if all(math.dist(at[[0, 2]], (home[0], home[2])) > 12.0 for home in homes):
            homes.append(at.round(1).tolist())
    homes = [home for home in homes if math.dist((home[0], home[2]), START_CAMERA) > 8.0]  # one there fills a corner of the first picture
    (OUT / "papillons.json").write_text(json.dumps(homes) + "\n")
    print(f"HERBE {len(points)} touffes dehors, dont {is_flower.sum()} fleuries ; {len(tufts)} au pied des murs, dedans ; {len(homes)} papillons ; {(OUT / 'herbe.bin').stat().st_size // 1000} Ko")


def save_grass(at, height, is_flower, chance):
    """Ready for the game, that has no loop to do: for each cell, the numbers that a MultiMesh takes as they are. Rounded, so that the file packs well.
    {number of cells, then for each: x, y, z of the middle, flower or not, clumps; then all the clumps, 12 numbers each}, float32, gzip."""
    order = chance.permutation(len(at))  # any first part of a cell is a thinner lawn, everywhere
    at, height, is_flower = at[order], height[order], is_flower[order]
    height = np.maximum(np.round(height * 32), 5) / 32
    turn = chance.integers(0, 32, len(at)) * math.tau / 32
    wide = np.minimum(0.45 + 0.6 * height, 0.8)
    side = np.where(is_flower, FLOWER_CELL_M, CELL_M)
    keys = np.stack([np.floor(at[:, 0] / side), np.floor(at[:, 2] / side), is_flower], axis=1).astype(int)
    by_cell = np.lexsort(keys.T)  # stable: the order inside a cell stays the drawn one
    heads, bodies = [], []
    for mine in np.split(by_cell, np.flatnonzero(np.diff(keys[by_cell], axis=0).any(axis=1)) + 1):
        middle = np.array([(keys[mine[0], 0] + 0.5) * side[mine[0]], round(at[mine, 1].mean() * 8) / 8, (keys[mine[0], 1] + 0.5) * side[mine[0]]])
        x, y, z = (np.round((at[mine] - middle) * 64) / 64).T
        c, s, none = (wide * np.cos(turn))[mine], (wide * np.sin(turn))[mine], np.zeros(len(mine))
        heads.append([*middle, is_flower[mine[0]], len(mine)])
        bodies.append(np.stack([c, none, s, x, none, height[mine], none, y, -s, none, c, z], axis=1))
    numbers = np.concatenate([[len(heads)], np.ravel(heads), np.concatenate(bodies).ravel()]).astype("<f4")
    (OUT / "herbe.bin").write_bytes(gzip.compress(numbers.tobytes(), 9, mtime=0))


# --- To look at

def look():
    """A picture every 15 m of the safe way and every 8 m of the shortcut, still; then what is drawn with all the grass, half of it and none."""
    TARGET.mkdir(parents=True, exist_ok=True)
    table = {}
    with tempfile.TemporaryDirectory() as folder:
        def see(name, places, *more):
            instants = ",".join(str(i + 0.5) for i in range(len(places)))
            run([sys.executable, HERE / "regarder.py", Path(folder, name), SCENE, instants, "a=" + ",".join(map(str, places)), *more], 400, "rien", env=os.environ | {"TAILLES": "390x665"})
        for name, places, *more in SHEETS:
            see(name, places, *more)
            for grey in ("", "_gris"):
                wide = Image.open(Path(folder, name, f"390x665{grey}.png")).convert("RGB")
                step = (wide.width + 8) // len(places)
                sheet = Image.new("RGB", (step * 4 - 8, wide.height * 2 + 8), "white")
                for i in range(len(places)):
                    sheet.paste(wide.crop((i * step, 0, i * step + step - 8, wide.height)), (i % 4 * step, i // 4 * (wide.height + 8)))
                if grey:
                    sheet = sheet.convert("L").reduce(2)
                sheet.save(TARGET / f"{name}{grey}.jpg", quality=84)
        for density in ("1", "0.5", "0"):  # apart: while it counts, the scene goes faster from place to place
            count = Path(folder, f"{density}.txt")
            see(density, COUNTED_M, f"compte={count}", f"densite={density}")
            table[density] = {m: numbers for m, *numbers in re.findall(r"à (\d+) m : (\d+) triangles, (\d+) appels", count.read_text())}
    lines = ["| Endroit | Toute l'herbe | La moitié | Sans |", "|---|---|---|---|"]
    lines += [f"| {m} m | " + " | ".join("{} triangles, {} appels".format(*table[d].get(str(m), "??")) for d in table) + " |" for m in COUNTED_M]
    (TARGET / "tableau.md").write_text("\n".join(lines) + "\n")
    print("\n".join(lines))


def film():
    """The ball rolls, pushed as by a finger, with the camera of the game, from three places. No sound."""
    TARGET.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as folder:
        game = copy_game(folder)
        project = game / "project.godot"
        project.write_text(re.sub(r"(window_height_override)=\d+", r"\1=665", re.sub(r"(window_width_override)=\d+", r"\1=390", project.read_text())))
        run(["godot", "--headless", "--path", game, "--import"], 200, "rien")

        def roll(from_m):
            frames, part = Path(folder, f"images{from_m}"), Path(folder, f"{from_m}.mp4")
            frames.mkdir()
            run(["xvfb-run", "-a", "-s", "-screen 0 1000x1000x24", "godot", "--path", game, "--rendering-method", "gl_compatibility", "--resolution", "390x665", "--fixed-fps", FPS,
                 "--write-movie", frames / "i.png", "--quit-after", FPS * FILM_S, SCENE, "--", f"a={from_m}", "roule=1", f"compte={folder}/{from_m}.txt"], 900, "rien")
            run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", FPS, "-start_number", 2, "-i", frames / "i%08d.png", "-c:v", "libx264", "-crf", 26, "-maxrate", "1300k", "-bufsize", "2600k", "-pix_fmt", "yuv420p",  # the first pictures are empty
                 "-vf", "crop=trunc(iw/2)*2:trunc(ih/2)*2", part], 200, "rien")
            return part

        with ThreadPoolExecutor(3) as pool:
            parts = list(pool.map(roll, FILM_FROM_M))
        Path(folder, "liste.txt").write_text("".join(f"file '{part}'\n" for part in parts))
        run(["ffmpeg", "-y", "-loglevel", "error", "-f", "concat", "-safe", 0, "-i", Path(folder, "liste.txt"), "-c", "copy", "-movflags", "+faststart", TARGET / "vivant.mp4"], 200, "rien")
        lines = [line for from_m in FILM_FROM_M for line in Path(folder, f"{from_m}.txt").read_text().splitlines()]
    worst = max(lines, key=lambda line: int(re.search(r"(\d+) triangles", line)[1]))
    print(f"FILM {(TARGET / 'vivant.mp4').stat().st_size // 1000} Ko ; {len(lines)} comptes, le plus lourd : {worst}")


if __name__ == "__main__":
    {"refaire": remake, "objets": place, "lumiere": bake, "sol": paint, "herbe": sow, "loin": simplify, "images": look, "film": film}[sys.argv[1]]()
