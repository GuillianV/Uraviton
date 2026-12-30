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
LIGHT, DARK = (230, 216, 182), (145, 135, 109)  # the sand of the bands and lines; of the dots of the rail (contrast 3.1 on the paper)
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

    def sheet(self, y, h):
        """A paper from the bottom of the screen: only its top is round, only its top has a border."""
        for colour, down in ((NIGHT, 0), (CREAM, BORDER)):
            self.draw.rounded_rectangle([0, (y + down) * K, 390 * K, (y + h) * K], (RADIUS - down) * K, colour, corners=(True, True, False, False))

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
            self.loop(x, y)
        elif icon == "island":
            self.fill([(x + math.cos(math.pi * (1 + i / 24)) * 16, y + 8.5 + math.sin(math.pi * (1 + i / 24)) * 8) for i in range(25)])
            self.line([(x + 1, y + 2), (x + 1, y - 9)])
            for a, b, r in ((1, -11, 6), (-4.5, -7.5, 4.3), (6.5, -7.5, 4.3)):
                self.disc(x + a, y + b, r, NIGHT)
            self.line([(x - 15 + i * 1.25, y + 14 - 1.5 * math.sin(i * math.tau / 12)) for i in range(25)], 3)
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

    def loop(self, x, y, colour=NIGHT):
        self.arc(x, y, 11, -20, 265, colour=colour)
        self.fill([(x - 2, y - 17.5), (x - 2, y - 4.5), (x + 8, y - 11)], colour)

    def action(self, word, x, y, w, has_loop=False):
        self.box(x, y, w, 64, 32, NIGHT, CREAM)
        room = 36 if has_loop else 0  # the loop and its gap, the whole in the middle
        wide = self.write(word, x + (w + room) / 2, y + 32, 28, CREAM, "center")
        if has_loop:
            self.loop(x + (w - room - wide) / 2 + 13, y + 33.5, CREAM)

    def back_to(self, icon, y):
        self.round(icon, 46, y)
        self.write("Retour", 46, y + 39, 17, align="center")

    # The feats: the drawings already approved (espace/artiste/vitrines/m114/icones.gd)
    def medal(self, thing, x, y, r, medal=YELLOW, paper=CREAM):
        s = r / 16
        self.disc(x, y, r, medal)
        k = s * .88
        cx, cy = x - 1.6 * s, y - 1.6 * s

        def at(points):
            return [(cx + a * k, cy + b * k) for a, b in points]
        if thing == "chrono":
            self.ring(*at([(0, 1.5)])[0], 7.8 * k, 2.7 * k)
            for hand in [[(0, -7), (0, -10)], [(-3, -10.6), (3, -10.6)], [(0, 1.5), (3.2, -2.2)]]:
                self.line(at(hand), 2.7 * k)
        elif thing == "mat":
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


def make_world(look):
    """Everything in relief: the island with the book, then a level. Real pictures, with what is written on them in the game."""
    s = Sheet(Image.open(BOOK).convert("RGB").crop((0, 0, WIDTH, 1842)), look)
    s.round("sound", 38, 38)  # these two hide the old wheel and the old button of the picture
    s.action("Jouer", 25, 577.5, 340)
    s.write("Choisir ton Uravi", 116, 250, 17, CREAM, "center", 2.5)
    s.write("Tes hauts faits", 277, 250, 17, CREAM, "center", 2.5)
    island = s.done()
    s = Sheet(Image.open(PHOTOS / "nu_06_jeu_depart.png").convert("RGB").crop((0, 76, WIDTH, 1300)), look)
    s.round("sound", 38, 38)
    s.write("0:02,4", 74, 38, 36, CREAM, edge=3)
    s.round("restart", 352, 38)
    level = s.done()
    world = Image.new("RGB", (WIDTH, island.height + level.height))
    world.paste(island, (0, 0))
    world.paste(level, (0, island.height))
    return world


def make_detail(look):
    """One feat, at the real size; the board shows it small."""
    high = 346
    s = Sheet(Image.new("RGB", (WIDTH, round(high * UNIT)), SEA), look)
    s.sheet(0, high)
    s.medal("chrono", 46, 48, 26)
    s.write("Finir en moins", 88, 36, 20)
    s.write("d’une minute", 88, 61, 20)
    for y in (96, 140, 198):
        s.box(20, y, 350, 1, 0, LIGHT)
    s.write("Le jardin", 20, 118, 17)
    s.write("28 décembre", 370, 118, 17, align="right")
    s.write("Ton record", 20, 169, 17)
    s.write("0:59,4", 370, 169, 36, align="right")
    s.write("Uravi débloqué", 20, 236, 17)
    s.back_to("back", 290)
    return s.done()


def make_screens(look):
    """Everything flat. One paper, one screen of the game: the blue between two of them is not a screen."""
    card, feat, end, choice, rows = 84, 242, 336, 536, 796
    small = make_detail(look)
    ball = Image.open(PHOTOS / "17_atelier_plein.png").convert("RGB")
    small.paste(ball.crop((566, 1013, 766, 1213)).resize((160, 160), Image.LANCZOS), (WIDTH - 55 - 160, round(236 * UNIT) - 80))
    small = small.resize((round(small.width * .62), round(small.height * .62)), Image.LANCZOS)
    detail = rows + 474 + 16
    high = detail + small.height / UNIT + 16
    s = Sheet(Image.new("RGB", (WIDTH, round(high * UNIT)), SEA), look)
    # The sound off; a button under the finger
    s.round("mute", 38, 42)
    s.round("restart", 352, 42, YELLOW)
    # The card of a level
    s.box(12, card, 366, 142, RADIUS, CREAM, NIGHT)
    s.write("Le jardin", 28, card + 46, 28)
    s.action("Jouer", 238, card + 14, 126)
    for i, time in enumerate(["0:59,4", "1:04,0", "1:11,3"]):
        x = 28 + i * 114
        s.disc(x + 12, card + 110, 12, YELLOW if i == 0 else SAND)
        s.write(str(i + 1), x + 12, card + 110, 17, align="center")
        s.write(time, x + 31, card + 110, 20)
    # The feat just won
    s.box(12, feat, 366, 78, RADIUS, CREAM, NIGHT)
    s.medal("chrono", 54, feat + 39, 26)
    s.write("Finir en moins", 96, feat + 27, 20)
    s.write("d’une minute", 96, feat + 52, 20)
    # The end
    s.sheet(end, 184)
    s.write("0:59,4", 20, end + 48, 56)
    s.write("Nouveau record", 370, end + 36, 17, align="right")
    s.write("4,6 s de mieux", 370, end + 60, 17, align="right")
    s.back_to("island", end + 126)
    s.action("Recommencer", 90, end + 94, 280, True)
    # The choice of the Uravi
    s.sheet(choice, 244)
    s.write("Rouge", 20, choice + 35, 28)
    s.back_to("island", choice + 186)
    s.write("Choisi", 230, choice + 186, 20, align="center")
    # The feats, a finger on the rail: level names and sentences of docs/textes/hauts_faits.json
    s.sheet(rows, 474)
    s.write("Tes hauts faits", 20, rows + 33, 28)
    s.box(0, rows + 60, 344, 36, 0, LIGHT)
    s.write("La forêt", 20, rows + 78, 20)
    feats = [("chrono", "Finir en moins de 50 s"), ("chrono", "Finir en moins de 40 s"), ("mat", "Faire 3 tours du mât sans le toucher"), ("bloc", "Toucher les deux blocs de pierre"), ("doigt", "Finir en moins de 80 poussées")]
    for i, (thing, phrase) in enumerate(feats):
        y = rows + 96 + i * 52
        s.medal(thing, 30, y + 26, 16)
        s.write(phrase, 55, y + 26, 17)
        s.box(55, y + 51.5, 289, 1, 0, LIGHT)
    s.box(365.5, rows + 34, 3, 406, 0, SAND)
    for i in range(8):
        s.disc(367, rows + 34 + i * 58, 4, DARK)
    s.box(356, rows + 302, 22, 44, 11, YELLOW, NIGHT)
    s.box(65, rows + 246, 262, 116, RADIUS, NIGHT, CREAM)
    for step, name in enumerate(["Le phare", "La forêt", "La rivière"]):
        s.write(name, 196, rows + 268 + step * 36, 28 if step == 1 else 17, CREAM if step == 1 else SAND, "center")
    s.back_to("island", rows + 402)
    done = s.done()
    done.paste(small, ((WIDTH - small.width) // 2, round(detail * UNIT)))
    # Uravis to choose: the only things in relief on a screen
    balls = ball.crop((40, 985, 1040, 1240))
    ImageDraw.Draw(balls).ellipse([-6, 6, 241, 253], None, CREAM, 14)  # its old ring, drawn again below
    middle = choice + 104
    done.paste(balls, (40, round(middle * UNIT) - 128))
    s = Sheet(done, look)
    s.ring(155 / UNIT, middle, 40.5, STROKE)
    return s.done()


def make_fonts():
    """The same time and the same « Jouer » three times, on the real level and the real sea."""
    level = Image.open(PHOTOS / "nu_07_jeu_fin_premiere.png").convert("RGB")
    sea = Image.open(PHOTOS / "nu_13_ile_apres.png").convert("RGB")
    out = Image.new("RGB", (WIDTH, 3 * 614), CREAM)
    for i, look in enumerate("abc"):
        band = Image.new("RGB", (WIDTH, 606))
        band.paste(level.crop((0, 76, WIDTH, 406)), (0, 0))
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
    world, screens = make_world(CHOSEN), make_screens(CHOSEN)
    board = Image.new("RGB", (WIDTH, world.height + screens.height))
    board.paste(world, (0, 0))
    board.paste(screens, (0, world.height))
    board.save(OUT / "planche.jpg", quality=90)
    make_fonts().save(OUT / "polices.jpg", quality=90)
    print(board.size)
