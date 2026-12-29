# Makes jeu/art/matieres/*.jpg: painted like a toy, flat colours and simple shapes, or fine grain and soft patches (bois, plastique), no photo. The file names say the matter in the levels, not what is drawn: see docs/artiste/style.md. Each picture repeats without a seam.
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


def make_noise(seed: int, across: float, along: float | None = None) -> np.ndarray:
    """Soft hills from -1 to 1 that repeat without a seam. across, along: about how many of them fit in the picture, from left to right and from top to bottom."""
    along = along or across
    waves = np.fft.rfft2(np.random.default_rng(seed).standard_normal((SIZE, SIZE)))
    down, right = np.fft.fftfreq(SIZE) * SIZE, np.fft.rfftfreq(SIZE) * SIZE
    hills = np.fft.irfft2(waves * np.exp(-((right[None] / across) ** 2 + (down[:, None] / along) ** 2)), s=(SIZE, SIZE))
    return np.clip(hills / (2.2 * hills.std()), -1, 1)


def scatter(seed: int, count: int, sizes: tuple[float, float], where: np.ndarray) -> np.ndarray:
    """How much each pixel is covered by grains, 0 to 1. sizes: radii, from 0 to 1 as the picture; where: more grains where it is high."""
    chance = random.Random(seed)
    side = SIZE * FINE
    layer = Image.new("L", (side, side))
    pen = ImageDraw.Draw(layer)
    for _ in range(count):
        x, y = chance.random(), chance.random()
        if where[int(y * SIZE), int(x * SIZE)] < chance.uniform(-1.2, 1.0):
            continue
        reach = sizes[0] + (sizes[1] - sizes[0]) * chance.random() ** 2  # most are small
        turn, flat, tone = chance.uniform(0, math.tau), chance.uniform(0.5, 0.9), chance.randint(110, 255)
        ring = []
        for k in range(8):
            dx, dy = reach * math.cos(k * math.tau / 8), reach * flat * math.sin(k * math.tau / 8)
            ring.append((x + dx * math.cos(turn) - dy * math.sin(turn), y + dx * math.sin(turn) + dy * math.cos(turn)))
        for over_x in (-1, 0, 1):
            for over_y in (-1, 0, 1):
                pen.polygon([((dx + over_x) * side, (dy + over_y) * side) for dx, dy in ring], fill=tone)
    return np.asarray(layer.resize((SIZE, SIZE), Image.LANCZOS), dtype=float) / 255


def blend(low: str, high: str, amount: np.ndarray) -> np.ndarray:
    ends = [np.array([int(colour[k:k + 2], 16) for k in (1, 3, 5)], dtype=float) for colour in (low, high)]
    return ends[0] + (ends[1] - ends[0]) * np.clip(amount, 0, 1)[..., None]


def lay(paint: np.ndarray, colour: str, cover: np.ndarray) -> np.ndarray:
    return paint + (blend(colour, colour, cover) - paint) * cover[..., None]


def save_paint(paint: np.ndarray, name: str) -> None:
    Image.fromarray(np.clip(paint + 0.5, 0, 255).astype(np.uint8)).save(TARGET_DIR / f"{name}.jpg", quality=90)


def paint_earth() -> None:  # bois, 4 m: fine beaten earth, for slopes and the plank. No spot has an edge, no stone is drawn (M072)
    soft, fine = make_noise(8, 3), make_noise(9, 16)
    paint = blend("#9d7148", "#b78a5c", 0.54 + 0.17 * soft + 0.15 * fine)
    paint = lay(paint, "#835a36", 0.50 * scatter(10, 11000, (0.0016, 0.0050), -soft))
    paint = lay(paint, "#cfa678", 0.62 * scatter(11, 11000, (0.0014, 0.0048), soft))
    save_paint(paint, "bois")


def paint_sand() -> None:  # plastique, 4 m: fine golden sand, for the shortcut. The wind left soft hollows, without a line (M072)
    soft, bend = make_noise(5, 3), make_noise(6, 2.5)
    down = np.arange(SIZE)[:, None] / SIZE
    ripple = np.sin(math.tau * (9 * down + 0.55 * bend + 0.12 * make_noise(7, 7))) * (0.55 + 0.45 * make_noise(12, 4))
    paint = blend("#d9a232", "#f0c052", 0.5 + 0.28 * soft + 0.20 * ripple)
    paint = lay(paint, "#bf8726", 0.36 * scatter(13, 9000, (0.0011, 0.0030), -ripple))
    paint = lay(paint, "#fbe08f", 0.55 * scatter(14, 11000, (0.0011, 0.0030), ripple))
    save_paint(paint, "plastique")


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
