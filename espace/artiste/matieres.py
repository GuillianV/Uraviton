# Makes jeu/art/matieres/*.jpg: painted like a toy, flat colours and a few large shapes, no photo. The file names say the matter in the levels, not what is drawn: see docs/artiste/style.md. Each picture repeats without a seam.
# Side effects: disk. Command line, from the root: python espace/artiste/matieres.py [herbe granit ...]
import math
import random
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

TARGET_DIR = Path("jeu/art/matieres")
SIZE = 1024
FINE = 2  # drawn larger, then reduced: soft edges


class Sheet:
    """A picture whose right edge meets its left one, and its top its bottom. Places and sizes go from 0 to 1."""

    def __init__(self, colour: str) -> None:
        self.picture = Image.new("RGB", (SIZE * FINE, SIZE * FINE), colour)
        self.pen = ImageDraw.Draw(self.picture)

    def add_shape(self, points: list[tuple[float, float]], colour: str) -> None:
        side = SIZE * FINE
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                self.pen.polygon([((x + dx) * side, (y + dy) * side) for x, y in points], fill=colour)

    def add_blob(self, chance: random.Random, x: float, y: float, radius: float, colour: str, *, flat: float = 1.0) -> None:
        """A soft puddle: a circle whose radius wanders."""
        waves = [(k, chance.uniform(0.04, 0.16), chance.uniform(0, math.tau)) for k in (2, 3, 5)]
        points = []
        for i in range(72):
            turn = math.tau * i / 72
            reach = radius * (1 + sum(size * math.sin(k * turn + shift) for k, size, shift in waves))
            points.append((x + reach * math.cos(turn), y + reach * math.sin(turn) * flat))
        self.add_shape(points, colour)

    def add_pebble(self, chance: random.Random, x: float, y: float, radius: float, colour: str, shade: str) -> None:
        """A flat stone with its small shadow below."""
        turn = chance.uniform(0, math.tau)
        ring = [(math.cos(turn + k * math.tau / 7) * radius * chance.uniform(0.8, 1.15), math.sin(turn + k * math.tau / 7) * radius * chance.uniform(0.6, 0.85)) for k in range(7)]
        self.add_shape([(x + dx, y + dy + radius * 0.35) for dx, dy in ring], shade)
        self.add_shape([(x + dx, y + dy) for dx, dy in ring], colour)

    def add_stones(self, *, seed: int, count: int, long: float, gap: float, round_by: float, colours: tuple[str, ...], light: float) -> None:
        """Flat stones side by side, no two alike, round corners. long: how much wider than high; gap: half the joint; light: the paler upper edge."""
        side = SIZE * FINE
        chance = np.random.default_rng(seed)
        axis = (np.arange(side, dtype=np.float32) + 0.5) / side
        places = chance.random((count, 2), dtype=np.float32)
        scale = np.array([1.0, long], dtype=np.float32)

        def find_offsets(xs: np.ndarray, ys: np.ndarray) -> np.ndarray:
            offsets = np.stack([xs[..., None] - places[:, 0], ys[..., None] - places[:, 1]], axis=-1)
            return (offsets - np.round(offsets)) * scale

        coarse_x, coarse_y = np.meshgrid(axis[::16], axis[::16])
        for _ in range(6):  # each stone moves to its middle: sizes become even
            offsets = find_offsets(coarse_x, coarse_y)
            owner = (offsets ** 2).sum(-1).argmin(-1)
            places = np.array([(places[i] + offsets[owner == i][:, i].mean(0) / scale) % 1.0 for i in range(count)], dtype=np.float32)
        between = places[:, None] - places[None]
        apart = np.sqrt((((between - np.round(between)) * scale) ** 2).sum(-1)) + np.eye(count, dtype=np.float32)
        paint = np.asarray(self.picture).copy()
        tints = np.array([[int(c[k:k + 2], 16) for k in (1, 3, 5)] for c in colours], dtype=float)
        tint_of = tints[np.arange(count) % len(colours)]
        for top in range(0, side, 128):
            xs, ys = np.meshgrid(axis, axis[top:top + 128])
            wander = 0.006 * np.sin(math.tau * 3 * ys + 1.0), 0.006 * np.sin(math.tau * 4 * xs)
            offsets = find_offsets(xs + wander[0], ys + wander[1])
            far = (offsets ** 2).sum(-1)
            owner = far.argmin(-1)
            nearest = np.take_along_axis(far, owner[..., None], -1)
            to_edge = (far - nearest) / (2 * apart[owner])
            np.put_along_axis(to_edge, owner[..., None], 9.0, -1)
            inside = -round_by * np.log(np.exp(-to_edge / round_by).sum(-1))  # a soft minimum: round corners
            up = np.take_along_axis(offsets[..., 1], owner[..., None], -1)[..., 0] < 0
            colour = tint_of[owner]
            colour = np.where((up & (inside < gap + 0.012))[..., None], colour + (255 - colour) * light, colour)
            paint[top:top + 128] = np.where((inside > gap)[..., None], colour, paint[top:top + 128]).astype(np.uint8)
        self.picture = Image.fromarray(paint)
        self.pen = ImageDraw.Draw(self.picture)

    def save(self, name: str) -> None:
        self.picture.resize((SIZE, SIZE), Image.LANCZOS).save(TARGET_DIR / f"{name}.jpg", quality=90)


def paint_grass() -> None:  # 6 m
    chance = random.Random(4)
    sheet = Sheet("#6ba644")
    for i in range(11):
        sheet.add_blob(chance, chance.random(), chance.random(), chance.uniform(0.05, 0.13), "#74af4b" if i % 2 else "#639e3f", flat=0.6)
    for _ in range(46):  # tufts of three blades
        x, y, tall = chance.random(), chance.random(), chance.uniform(0.012, 0.02)
        colour = chance.choice(("#87bf58", "#87bf58", "#558c38"))
        for lean in (-0.55, 0.0, 0.55):
            foot = x + lean * tall * 0.5
            sheet.add_shape([(foot - tall * 0.16, y), (foot + tall * 0.16, y), (foot + lean * tall, y - tall * (1.0 - abs(lean) * 0.4))], colour)
    sheet.save("herbe")


def paint_earth() -> None:  # bois, 4 m: beaten earth, for slopes and the plank
    chance = random.Random(8)
    sheet = Sheet("#a87d52")
    for i in range(14):
        sheet.add_blob(chance, chance.random(), chance.random(), chance.uniform(0.06, 0.15), "#b38859" if i % 2 else "#9c7249", flat=0.55)
    for _ in range(20):
        sheet.add_pebble(chance, chance.random(), chance.random(), chance.uniform(0.010, 0.021), chance.choice(("#d3bd98", "#c7ae88", "#bfa27a")), "#855d39")
    for _ in range(34):
        sheet.add_pebble(chance, chance.random(), chance.random(), chance.uniform(0.004, 0.007), "#c7ae88", "#855d39")
    sheet.save("bois")


def paint_sand() -> None:  # plastique, 4 m: golden sand with the waves of the wind, for the shortcut
    chance = random.Random(5)
    sheet = Sheet("#e3b03c")
    waves = 8
    steps = 128
    for i in range(waves):
        shift, size = chance.uniform(0, math.tau), chance.uniform(0.008, 0.013)
        ridge = [(k / steps, (i + 0.5) / waves + size * math.sin(math.tau * k / steps * 2 + shift) + 0.006 * math.sin(math.tau * k / steps * 5 + shift * 2)) for k in range(steps + 1)]
        for height, colour in ((0.034, "#cd9629"), (-0.03, "#f2cb63")):
            # Thick then thin along the wave: it dies and comes back.
            edge = [(x, y + height * (0.6 + 0.4 * math.sin(math.tau * x * 2 + shift * 3))) for x, y in ridge]
            sheet.add_shape(ridge + edge[::-1], colour)
    sheet.save("plastique")


def paint_flagstones() -> None:  # granit, 4 m: flat stones laid in the grass
    chance = random.Random(15)
    sheet = Sheet("#639e3f")
    sheet.add_stones(seed=15, count=13, long=1.15, gap=0.013, round_by=0.012, colours=("#a3a297", "#969589", "#aeac9f", "#9c9c94"), light=0.25)
    for _ in range(9):
        sheet.add_blob(chance, chance.random(), chance.random(), chance.uniform(0.012, 0.022), "#74af4b")
    sheet.save("granit")


def paint_pale_stone() -> None:  # quartz, 4 m: pale stones side by side, for every edge
    sheet = Sheet("#b0a58d")
    sheet.add_stones(seed=23, count=24, long=1.6, gap=0.005, round_by=0.007, colours=("#dbd4c3", "#d2cab6", "#e0dacb", "#d6cdb9"), light=0.45)
    sheet.save("quartz")


PAINTERS = {"herbe": paint_grass, "bois": paint_earth, "plastique": paint_sand, "granit": paint_flagstones, "quartz": paint_pale_stone}

if __name__ == "__main__":
    with ProcessPoolExecutor(3) as pool:
        for drawing in [pool.submit(PAINTERS[name]) for name in sys.argv[1:] or PAINTERS]:
            drawing.result()
