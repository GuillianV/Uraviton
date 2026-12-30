"""The two proposals of docs/ux/ecrans.md, drawn over real pictures of the game, at the real points of the phone (360x614, x3).
python -I espace/ux/ecrans.py PHOTOS POLICES SORTIE
PHOTOS: the 360x614 folder of « python espace/ux/parcours.py DOSSIER 360x614 nu ».
POLICES: the folder « files » of https://registry.npmjs.org/@fontsource/aileron/-/aileron-6.0.0.tgz (CC0 1.0)."""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

PHOTOS, FONTS, OUT = map(Path, sys.argv[1:4])
SIZE = (1080, 1842)
UNIT = 1080 / 390  # the game is drawn 390 wide
FINE = 2  # drawn twice larger, then reduced: smooth edges
CREAM, NIGHT, SAND, YELLOW = (247, 237, 214), (13, 31, 56), (217, 201, 163), (242, 183, 31)
# (weight, roundness of the corners, space between letters), in parts of the size
LOOKS = {"a": {"big": (800, 0, 0), "small": (700, 0, 0)}, "b": {"big": (600, .03, .03), "small": (700, 0, 0)}}


class Screen:
    def __init__(self, look, picture):
        self.look = LOOKS[look]
        self.back = Image.open(PHOTOS / picture).convert("RGB")
        assert self.back.size == SIZE, self.back.size
        self.over = Image.new("RGBA", (SIZE[0] * FINE, SIZE[1] * FINE), (0, 0, 0, 0))
        self.draw = ImageDraw.Draw(self.over)
        self.k = UNIT * FINE

    def plate(self, x, y, w, h, radius, colour, border=None):
        k = self.k
        self.draw.rounded_rectangle([x * k, y * k, (x + w) * k, (y + h) * k], radius * k, colour, border, round(2 * k) if border else 0)

    def wipe(self, x, y, w, h):
        """Back to bare paper, to the exact point."""
        self.back.paste(CREAM, [round(v * UNIT) for v in (x, y, x + w, y + h)])

    def _font(self, size):
        weight, roundness, space = self.look["big" if size >= 28 else "small"]
        return ImageFont.truetype(str(FONTS / f"aileron-latin-{weight}-normal.woff2"), size * self.k), roundness * size * self.k, space * size * self.k

    def measure(self, text, size):
        font, _, space = self._font(size)
        return (font.getlength(text) + space * (len(text) - 1)) / self.k

    def write(self, text, x, y, size, ink=NIGHT, align="left", edge=0.0):
        """y: the middle of the capitals."""
        font, roundness, space = self._font(size)
        x -= self.measure(text, size) * {"left": 0, "center": .5, "right": 1}[align]
        base = (y + size * .352) * self.k
        for layer in ([True, False] if edge else [False]):
            left = x * self.k
            for i, letter in enumerate(text):
                width = roundness + (edge * self.k if layer else 0)
                colour = NIGHT if layer else ink
                self.draw.text((left, base), letter, colour, font, "ls", stroke_width=width, stroke_fill=colour)
                left += font.getlength(text[i:i + 2]) - (font.getlength(text[i + 1]) if i + 1 < len(text) else 0) + space

    def round_button(self, picture, box, to):
        """A real round button of the game, moved."""
        side = round(52 * UNIT)
        cut = Image.open(PHOTOS / picture).convert("RGB").crop((round(box[0] * UNIT), round(box[1] * UNIT), round(box[0] * UNIT) + side, round(box[1] * UNIT) + side))
        mask = Image.new("L", (side * 4, side * 4), 0)
        ImageDraw.Draw(mask).ellipse([2 * UNIT * 4 + 2, 2 * UNIT * 4 + 2, side * 4 - 2 * UNIT * 4 - 2, side * 4 - 2 * UNIT * 4 - 2], 255)
        self.back.paste(cut, (round(to[0] * UNIT), round(to[1] * UNIT)), mask.resize((side, side), Image.LANCZOS))

    def play(self):
        self.plate(26, 577, 338, 64, 32, NIGHT, CREAM)
        self.write("Jouer", 195, 609, 28, CREAM, "center")

    def done(self):
        small = self.over.resize(SIZE, Image.LANCZOS)
        self.back.paste(small, (0, 0), small)
        return self.back


def island(look):
    s = Screen(look, "nu_13_ile_apres.png")
    s.round_button("06_jeu_depart.png", (262, 12), (12, 12))
    s.write("Ton atelier", 115, 262, 17, CREAM, "center", 2.5)
    s.write("Tes hauts faits", 272, 226, 17, CREAM, "center", 2.5)
    s.play()
    return s.done()


def card(look):
    s = Screen(look, "nu_18_carte_temps.png")
    s.round_button("06_jeu_depart.png", (262, 12), (12, 12))
    s.plate(12, 482, 366, 171, 26, CREAM, NIGHT)
    s.write("Le jardin", 30, 510, 28)
    x = 30
    for i, time in enumerate(["0:59,4", "1:04,0", "1:11,3"]):
        s.draw.ellipse([x * s.k, 535 * s.k, (x + 24) * s.k, 559 * s.k], YELLOW if i == 0 else SAND)
        s.write(str(i + 1), x + 12, 547, 17, NIGHT, "center")
        s.write(time, x + 30, 547, 20)
        x += 116
    s.play()
    return s.done()


def game(look):
    s = Screen(look, "nu_07_jeu_fin_premiere.png")
    s.round_button("06_jeu_depart.png", (262, 12), (12, 12))
    s.round_button("06_jeu_depart.png", (326, 12), (326, 12))
    s.write("1:11,6", 74, 38, 36, CREAM, "left", 3)
    return s.done()


def finish(look):
    s = Screen(look, "12_fin_record.png")
    s.wipe(4, 474, 382, 86)
    s.wipe(8, 628, 90, 32)
    s.wipe(100, 560, 290, 80)
    s.write("1:04,0", 24, 510, 56)
    s.write("Nouveau record", 370, 498, 17, NIGHT, "right")
    s.write("7,3 s de mieux", 370, 522, 17, NIGHT, "right")
    s.write("Retour", 53, 644, 17, NIGHT, "center")
    s.plate(110, 568, 258, 56, 28, NIGHT)
    wide = 32 + 10 + s.measure("Recommencer", 20)
    s.write("Recommencer", 239 - wide / 2 + 42, 596, 20, CREAM)
    done = s.done()
    arrow = Image.open(PHOTOS / "12_fin_record.png").convert("RGB").crop((round(152 * UNIT), round(574 * UNIT), round(188 * UNIT), round(618 * UNIT)))
    done.paste(arrow, (round((239 - wide / 2 - 2) * UNIT), round(574 * UNIT)))
    return done


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for look in LOOKS:
        screens = {"ile": island(look), "carte": card(look), "jeu": game(look), "fin": finish(look)}
        sheet = Image.new("RGB", (4 * 720 + 3 * 24, 1228), "white")
        for i, (name, picture) in enumerate(screens.items()):
            picture.save(OUT / f"{look}_{name}.jpg", quality=88)
            sheet.paste(picture.resize((720, 1228), Image.LANCZOS), (i * 744, 0))
        sheet.save(OUT / f"{look}.jpg", quality=88)
