"""The board of the charter and the three fonts, drawn over real pictures of the game, at the real size of the phone (360x614, x3).
python -I espace/artiste/charte.py PHOTOS AILERON TYPODERMIC.zip OUT [a|b|c]
PHOTOS: the 360x614 folder of « python espace/ux/parcours.py DOSSIER 360x614 nu ». Fonts: see docs/artiste/sources.md. Last word: the font of the board."""
import io
import math
import sys
import zipfile
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

PHOTOS, AILERON, PACK, OUT = map(Path, sys.argv[1:5])
CHOSEN = sys.argv[5] if len(sys.argv) > 5 else "b"
BOOK = Path(__file__).resolve().parents[2] / "docs/artiste/hauts_faits/livre.jpg"
WIDTH = 1080
UNIT = WIDTH / 390  # the game is drawn 390 wide
FINE = 2
K = UNIT * FINE
CREAM, NIGHT, SAND, YELLOW, GREEN = (247, 237, 214), (13, 31, 56), (217, 201, 163), (242, 183, 31), (31, 138, 59)
SEA = (33, 113, 199)
BORDER, STROKE, RADIUS, ROUND = 2, 3.5, 26, 52
# file or weight, roundness, space: for 28 and more, then below
LOOKS = {"a": ((800, 0, 0), (700, 0, 0)), "b": ((600, .03, .03), (700, 0, 0)), "c": (("Kingsbridge Sc Bd", 0, 0),) * 2}


class Sheet:
    """Flat drawing. Places in units of the game; y of a word: the middle of its capitals."""

    def __init__(self, back, look):
        self.back, self.look = back, LOOKS[look]
        self.over = Image.new("RGBA", (back.width * FINE, back.height * FINE), (0, 0, 0, 0))
        self.draw = ImageDraw.Draw(self.over)

    def done(self):
        small = self.over.resize(self.back.size, Image.LANCZOS)
        self.back.paste(small, (0, 0), small)
        return self.back

    def box(self, x, y, w, h, radius=0.0, colour=CREAM, border=None):
        self.draw.rounded_rectangle([x * K, y * K, (x + w) * K, (y + h) * K], radius * K, colour, border, round(BORDER * K) if border else 0)

    def disc(self, x, y, r, colour):
        self.draw.ellipse([(x - r) * K, (y - r) * K, (x + r) * K, (y + r) * K], colour)

    def ring(self, x, y, r, width, colour=NIGHT):
        self.draw.ellipse([(x - r - width / 2) * K, (y - r - width / 2) * K, (x + r + width / 2) * K, (y + r + width / 2) * K], None, colour, round(width * K))

    def fill(self, points, colour=NIGHT):
        self.draw.polygon([(x * K, y * K) for x, y in points], colour)

    def line(self, points, width=STROKE, colour=NIGHT):
        """Round ends and round corners, everywhere."""
        self.draw.line([(x * K, y * K) for x, y in points], colour, round(width * K))
        for x, y in points:
            self.disc(x, y, width / 2, colour)

    def arc(self, x, y, r, start, end, width=STROKE, colour=NIGHT):
        turns = [math.radians(start + (end - start) * i / 40) for i in range(41)]
        self.line([(x + r * math.cos(t), y + r * math.sin(t)) for t in turns], width, colour)

    def font(self, size):
        face, roundness, space = self.look[0 if size >= 28 else 1]
        if isinstance(face, int):
            source = str(AILERON / f"aileron-latin-{face}-normal.woff2")
        else:
            with zipfile.ZipFile(PACK) as pack:
                source = io.BytesIO(pack.read(next(n for n in pack.namelist() if n.endswith(f"/{face}.otf") or n == f"{face}.otf")))
        if size == 28:
            roundness /= 2  # else the « e » closes
        return ImageFont.truetype(source, size * K), roundness * size * K, space * size * K

    def write(self, text, x, y, size, ink=NIGHT, align="left", edge=0.0):
        assert size in (56, 36, 28, 20, 17), size
        font, roundness, space = self.font(size)
        wide = (font.getlength(text) + space * (len(text) - 1)) / K
        x -= wide * {"left": 0, "center": .5, "right": 1}[align]
        capital = -font.getbbox("J", anchor="ls")[1] / K
        for layer in ([True, False] if edge else [False]):
            left = x * K
            for i, letter in enumerate(text):
                colour = NIGHT if layer else ink
                self.draw.text((left, (y + capital / 2) * K), letter, colour, font, "ls", stroke_width=roundness + (edge * K if layer else 0), stroke_fill=colour)
                left += font.getlength(text[i:i + 2]) - (font.getlength(text[i + 1]) if i + 1 < len(text) else 0) + space
        return wide

    # The buttons
    def round(self, icon, x, y, paper=CREAM):
        """x, y: the middle."""
        self.box(x - ROUND / 2, y - ROUND / 2, ROUND, ROUND, ROUND / 2, paper, NIGHT)
        if icon == "restart":
            self.arc(x, y, 11, -20, 265)
            self.fill([(x - 2, y - 17.5), (x - 2, y - 4.5), (x + 8, y - 11)])
        elif icon == "back":
            self.line([(x - 10, y), (x + 11, y)])
            self.line([(x - 2, y - 9), (x - 11, y), (x - 2, y + 9)])
        else:
            left = x - 3
            shape = [(-11, -5), (-5, -5), (3, -12), (3, 12), (-5, 5), (-11, 5)]
            self.fill([(left + a, y + b) for a, b in shape])
            if icon == "sound":
                for r in (7, 13.5):
                    self.arc(left + 3, y, r, -50, 50)
            else:
                self.line([(left + 8, y - 5), (left + 18, y + 5)])
                self.line([(left + 8, y + 5), (left + 18, y - 5)])

    def action(self, word, x, y, w):
        self.box(x, y, w, 64, 32, NIGHT, CREAM)
        self.write(word, x + w / 2, y + 32, 28, CREAM, "center")

    # The feats: the drawings already approved (espace/artiste/vitrines/m114/icones.gd)
    def medal(self, thing, x, y, r, medal=YELLOW, paper=CREAM):
        s = r / 16
        self.disc(x, y, r, medal)
        k = s * .88
        cx, cy = x - 1.6 * s, y - 1.6 * s

        def at(points):
            return [(cx + a * k, cy + b * k) for a, b in points]
        if thing == "mat":
            self.line(at([(-7.5, -11.5), (-7.5, 11)]), 2.6 * k)
            self.fill(at([(-7.5, -11.5), (-2, -12.2), (4, -10.8), (11, -11.6), (11, 1.6), (4, 2.4), (-2, 1), (-7.5, 1.7)]))
            self.fill(at([(1.9 + math.sin(i * math.pi / 5) * 5.2 * (.48 if i % 2 else 1), -4.8 - math.cos(i * math.pi / 5) * 5.2 * (.48 if i % 2 else 1)) for i in range(10)]), medal)
        elif thing == "mur":
            self.fill(at([(-12, -6), (12, -6), (12, 7), (-12, 7)]))
            for joint in [[(-12, .4), (12, .4)], [(-4.6, -6), (-4.6, .4)], [(4.4, -6), (4.4, .4)], [(-8.2, .4), (-8.2, 7)], [(0, .4), (0, 7)]]:
                self.line(at(joint), 1.6 * k, medal)
        elif thing == "bloc":
            for d in (-1, 1):
                self.fill(at([(d * 14.5, -1.5), (d * 5.8, -1.5), (d * 5.8, 4), (d * 14.5, 4)]))
                self.fill(at([(d * 14.5, -1.5), (d * 5.8, -1.5), (d * 5, -8.6), (d * 12.4, -8.6)]))
                self.fill(at([(d * 13, -2.6), (d * 6.9, -2.6), (d * 6.2, -7.3), (d * 11.7, -7.3)]), CREAM)
            for b, size in ((-3, 3.7), (4, 1.1), (7.6, 1.1), (11.2, 1.1)):
                self.disc(*at([(0, b)])[0], size * k, NIGHT)
        elif thing == "doigt":
            self.line(at([(-2.5, -5.2), (-2.5, 5)]), 4.6 * k)
            self.line(at([(2, 1.2), (2, 6)]), 4.2 * k)
            self.line(at([(6, 2.6), (6, 6)]), 4 * k)
            self.fill(at([(-4.8, 3), (8, 3), (8, 7.5), (6, 11.5), (-2.6, 11.5), (-8.4, 4.6), (-7, 2.6)]))
            self.arc(*at([(-2.5, -5.2)])[0], 6.2 * k, 165, 375, 2 * k)
        x, y = x + 11 * s, y + 10.5 * s
        self.disc(x, y, 8.9 * s, paper)
        self.disc(x, y, 7.2 * s, GREEN)
        self.line([(x - 3.4 * s, y + .3 * s), (x - s, y + 2.8 * s), (x + 3.5 * s, y - 2.5 * s)], 2.3 * s, CREAM)


def make_world():
    """Everything in relief: the island with the book, then a level. Real pictures, only cut."""
    island = Image.open(BOOK).convert("RGB").crop((0, 178, WIDTH, 1590))
    level = Image.open(PHOTOS / "nu_06_jeu_depart.png").convert("RGB").crop((0, 76, WIDTH, 716))
    world = Image.new("RGB", (WIDTH, island.height + level.height))
    world.paste(island, (0, 0))
    world.paste(level, (0, island.height))
    return world


def make_screens(look):
    """Everything flat, one of each."""
    high = 866
    s = Sheet(Image.new("RGB", (WIDTH, round(high * UNIT)), SEA), look)
    # In the game: the sound, the time, start again. Under the finger, and the sound off.
    s.round("sound", 38, 38)
    s.write("1:11,6", 74, 38, 36, CREAM, edge=3)
    s.round("restart", 352, 38)
    s.round("mute", 38, 110)
    s.write("Ton atelier", 195, 110, 17, CREAM, "center", 2.5)
    s.round("restart", 352, 110, YELLOW)
    # The feat just won
    s.box(12, 152, 366, 78, RADIUS, CREAM, NIGHT)
    s.medal("bloc", 54, 191, 26)
    s.write("Toucher les deux", 96, 179, 20)
    s.write("blocs de pierre", 96, 204, 20)
    # The times
    s.box(12, 246, 366, 142, RADIUS, CREAM, NIGHT)
    s.write("1:04,0", 28, 292, 56)
    s.write("Nouveau record", 360, 280, 17, align="right")
    s.write("7,3 s de mieux", 360, 304, 17, align="right")
    for i, time in enumerate(["0:59,4", "1:04,0", "1:11,3"]):
        x = 28 + i * 114
        s.disc(x + 12, 358, 12, YELLOW if i == 0 else SAND)
        s.write(str(i + 1), x + 12, 358, 17, align="center")
        s.write(time, x + 31, 358, 20)
    # The list
    top = 404
    s.box(-BORDER, top, 390 + 2 * BORDER, high - top + 40, RADIUS, CREAM, NIGHT)
    s.write("Tes hauts faits", 20, top + 33, 28)
    s.box(0, top + 60, 344, 36, 0, SAND)
    s.write("Le jardin", 20, top + 78, 20)
    rows = [("mat", "Faire 3 tours du mât sans le toucher"), ("mur", "Finir sans toucher un seul mur"), ("doigt", "Finir en moins de 80 poussées")]
    for i, (thing, phrase) in enumerate(rows):
        y = top + 96 + i * 52
        held = i == 1
        if held:
            s.box(0, y, 344, 52, 0, YELLOW)
        s.medal(thing, 30, y + 26, 16, CREAM if held else YELLOW, YELLOW if held else CREAM)
        s.write(phrase, 55, y + 26, 17)
    s.box(366, top + 34, BORDER, 200, 0, SAND)
    for i in range(11):
        if i not in (6, 7, 8):  # under the handle
            s.disc(367, top + 34 + i * 20, 4, NIGHT)
    s.box(356, top + 152, 22, 44, 11, YELLOW, NIGHT)
    s.box(20, top + 258, 350, BORDER, 0, SAND)
    # Uravis to choose: the only things in relief on a screen
    balls = Image.open(PHOTOS / "17_atelier_plein.png").convert("RGB").crop((40, 985, 1040, 1240))
    middle = top + 312
    done = s.done()
    ImageDraw.Draw(balls).ellipse([-6, 6, 241, 253], None, CREAM, 14)  # its old ring, drawn again below
    done.paste(balls, (40, round(middle * UNIT) - 128))
    s = Sheet(done, look)
    s.ring(155 / UNIT, middle, 40.5, STROKE)
    s.round("back", 46, top + 402)
    s.write("Retour", 46, top + 441, 17, align="center")
    s.action("Jouer", 90, top + 370, 280)
    return s.done()


def make_fonts():
    """The same time and the same « Jouer » three times, on the real level and the real sea."""
    level = Image.open(PHOTOS / "nu_07_jeu_fin_premiere.png").convert("RGB")
    sea = Image.open(PHOTOS / "nu_13_ile_apres.png").convert("RGB")
    out = Image.new("RGB", (WIDTH, 3 * 614), CREAM)
    for i, look in enumerate("abc"):
        band = Image.new("RGB", (WIDTH, 606))
        band.paste(level.crop((0, 0, WIDTH, 330)), (0, 0))
        band.paste(sea.crop((0, 1842 - 276, WIDTH, 1842)), (0, 330))
        s = Sheet(band, look)
        s.round("sound", 38, 38)
        s.write("1:11,6", 74, 38, 36, CREAM, edge=3)
        s.round("restart", 352, 38)
        s.action("Jouer", 26, 137, 338)
        s.disc(195, 38 + 34, 18, CREAM)
        s.write(look.upper(), 195, 72, 20, align="center")
        out.paste(s.done(), (0, i * 618))
    return out


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    world, screens = make_world(), make_screens(CHOSEN)
    board = Image.new("RGB", (WIDTH, world.height + screens.height))
    board.paste(world, (0, 0))
    board.paste(screens, (0, world.height))
    board.save(OUT / "planche.jpg", quality=90)
    make_fonts().save(OUT / "polices.jpg", quality=90)
    print(board.size)
