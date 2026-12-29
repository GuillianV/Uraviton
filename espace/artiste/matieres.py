# Makes jeu/art/matieres/*.jpg: painted like a toy, flat colours and a few large shapes, no photo. Each picture repeats without a seam.
# Side effects: disk. Command line, from the root: python espace/artiste/matieres.py
import math
import random
from pathlib import Path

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


def paint_wood() -> None:  # 4 m, eight planks along x
    chance = random.Random(8)
    sheet = Sheet("#b9783f")
    wide = 1 / 8
    for i, colour in enumerate(("#c98a4b", "#bd7c40", "#d09453", "#c18145", "#cc8e4f", "#b8773c", "#d29857", "#c48548")):
        top = i * wide
        sheet.add_shape([(0, top), (1, top), (1, top + wide), (0, top + wide)], colour)
        for _ in range(3):  # long painted veins, pointed at both ends
            x, y, long = chance.random(), top + wide * chance.uniform(0.2, 0.8), chance.uniform(0.12, 0.3)
            sheet.add_shape([(x, y), (x + long / 2, y - 0.004), (x + long, y), (x + long / 2, y + 0.004)], "#a96b34")
        joint = chance.random()
        sheet.add_shape([(joint, top), (joint + 0.007, top), (joint + 0.007, top + wide), (joint, top + wide)], "#7d4a26")
        sheet.add_shape([(0, top), (1, top), (1, top + 0.009), (0, top + 0.009)], "#7d4a26")
        sheet.add_shape([(0, top + 0.009), (1, top + 0.009), (1, top + 0.015), (0, top + 0.015)], "#e0aa68")
    sheet.save("bois")


def paint_granite() -> None:  # 4 m
    chance = random.Random(15)
    sheet = Sheet("#87908f")
    for i in range(12):
        sheet.add_blob(chance, chance.random(), chance.random(), chance.uniform(0.06, 0.12), "#919a99" if i % 2 else "#7d8685")
    for _ in range(90):  # large grains, as in a terrazzo
        x, y, radius, turn = chance.random(), chance.random(), chance.uniform(0.006, 0.016), chance.uniform(0, math.tau)
        corners = [(x + radius * chance.uniform(0.7, 1.2) * math.cos(turn + k * math.tau / 5), y + radius * chance.uniform(0.7, 1.2) * math.sin(turn + k * math.tau / 5)) for k in range(5)]
        sheet.add_shape(corners, chance.choice(("#aeb6b4", "#aeb6b4", "#676f70")))
    sheet.save("granit")


def paint_quartz() -> None:  # 4 m
    chance = random.Random(23)
    sheet = Sheet("#d9d3c6")
    for i in range(10):
        sheet.add_blob(chance, chance.random(), chance.random(), chance.uniform(0.07, 0.14), "#ddd8cc" if i % 2 else "#d4cdbf")
    sheet.save("quartz")


paint_grass()
paint_wood()
paint_granite()
paint_quartz()
