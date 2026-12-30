"""The board of the charter and the three fonts, drawn over real pictures of the game, at the real size of the phone (360x614, x3).
python -I espace/artiste/charte.py PHOTOS AILERON TYPODERMIC.zip OUT [a|b|c]
PHOTOS: the 360x614 folder of « python espace/ux/parcours.py DOSSIER 360x614 nu ». Fonts: see docs/artiste/sources.md. Last word: the font of the board.
TYPODERMIC.zip is only for the picture of the three fonts: « - » leaves that one as it is."""
import io
import math
import sys
import zipfile
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

PHOTOS, AILERON, PACK, OUT = map(Path, sys.argv[1:5])
CHOSEN = sys.argv[5] if len(sys.argv) > 5 else "b"
ROOT = Path(__file__).resolve().parents[2]
BOOK = ROOT / "docs/artiste/hauts_faits/livre.jpg"
BALLS = ROOT / "jeu/art/boules/images/grand"  # ready-made, the same as in the game
WIDTH = 1080
UNIT = WIDTH / 390  # the game is drawn 390 wide
FINE = 2
K = UNIT * FINE
CREAM, NIGHT, SAND, YELLOW, GREEN = (247, 237, 214), (13, 31, 56), (217, 201, 163), (242, 183, 31), (31, 138, 59)
LIGHT, DARK = (230, 216, 182), (145, 135, 109)  # the sand of the bands and lines; of the dots of the rail (contrast 3.1 on the paper)
FIELD = (250, 243, 228)  # the inside of a box to tick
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
        """x, y: the middle. NIGHT: what it opens is open."""
        self.box(x - ROUND / 2, y - ROUND / 2, ROUND, ROUND, ROUND / 2, paper, CREAM if paper == NIGHT else NIGHT)
        self.icon(icon, x, y, CREAM if paper == NIGHT else NIGHT)

    def icon(self, icon, x, y, ink=NIGHT):
        """The last four: jeu/art/icones/icones_comptes.gd."""
        if icon == "wheel":
            self.ring(x, y, 7.5, 5, ink)
            for i in range(8):
                way, side = [(math.cos(i * math.pi / 4 + turn), math.sin(i * math.pi / 4 + turn)) for turn in (0, math.pi / 2)]
                self.fill([(x + way[0] * far + side[0] * wide, y + way[1] * far + side[1] * wide) for far, wide in ((8.5, -2.25), (14, -2.25), (14, 2.25), (8.5, 2.25))], ink)
        elif icon == "tick":
            self.line([(x - 10, y + .5), (x - 3, y + 7.5), (x + 10.5, y - 7.5)])
        elif icon == "copy":
            for left, top, colour in ((-4, -12.25, None), (-11, -5.75, CREAM)):
                self.draw.rounded_rectangle([(x + left - 1.75) * K, (y + top - 1.75) * K, (x + left + 16.75) * K, (y + top + 19.75) * K], 5.75 * K, colour, NIGHT, round(STROKE * K))
        elif icon == "pen":
            for points in ([(-4.5, 8), (-4.5, -13), (4.5, -13), (4.5, 8), (0, 15), (-4.5, 8)], [(-4.5, -7), (4.5, -7)]):
                self.line([(x + 1 + (a - b) * math.sqrt(.5), y - 1 + (a + b) * math.sqrt(.5)) for a, b in points])
        elif icon == "account":
            self.ring(x, y - 6.5, 5.5, STROKE)
            self.line([(x - 11 * math.cos(math.pi * i / 24), y + 12.5 - 9.5 * math.sin(math.pi * i / 24)) for i in range(25)])
        elif icon == "restart":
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

    def choice(self, icon, word, x, y):
        """What the wheel opens."""
        self.box(x, y, 160, ROUND, ROUND / 2, CREAM, NIGHT)
        left = x + (160 - 42 - self.font(17)[0].getlength(word) / K) / 2
        self.icon(icon, left + 16, y + 26)
        self.write(word, left + 42, y + 26, 17)

    def plate(self, title, word, icon, y):
        """A code or a name, with what the finger does to it."""
        self.write(title, 195, y + 23, 20, align="center")
        wide = self.font(36)[0].getlength(word) / K + (len(word) - 1) * self.font(36)[2] / K + 86
        self.box(195 - wide / 2, y + 42, wide, 56, 28, CREAM, NIGHT)
        self.write(word, 195 - wide / 2 + 24, y + 70, 36)
        self.icon(icon, 195 + wide / 2 - 34, y + 70)

    def link(self, word, x, y):
        wide = self.write(word, x, y, 17, align="center")
        self.box(x - wide / 2, y + 11, wide, 1.5, 0, NIGHT)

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


def put_ball(image, name, x, y, size):
    """An Uravi, the only thing in relief on a screen. x, y: its middle; size: the ball without the edge of its picture."""
    side = round(size / .98 * UNIT)
    ball = Image.open(BALLS / f"{name}.png").convert("RGBA").resize((side, side), Image.LANCZOS)
    image.paste(ball, (round(x * UNIT - side / 2), round(y * UNIT - side / 2)), ball)


def make_world(look):
    """Everything in relief: the island with the book, then a level. Real pictures, with what is written on them in the game."""
    s = Sheet(Image.open(BOOK).convert("RGB").crop((0, 0, WIDTH, 1842)), look)
    s.round("wheel", 38, 38)  # these two hide the old wheel and the old button of the picture
    s.action("Jouer", 25, 577.5, 340)
    s.write("Choisir ton Uravi", 116, 250, 17, CREAM, "center", 2.5)
    s.write("Tes hauts faits", 277, 250, 17, CREAM, "center", 2.5)
    island = s.done()
    s = Sheet(Image.open(PHOTOS / "nu_07_jeu_fin_premiere.png").convert("RGB").crop((0, 76, WIDTH, 1300)), look)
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
    card, feat, end, choice, rows, friends, account, copied, asked = 160, 416, 510, 710, 970, 1460, 1894, 2182, 2310
    small = make_detail(look)
    put_ball(small, "bleue", 390 - 20 - 27, 236, 54)
    small = small.resize((round(small.width * .62), round(small.height * .62)), Image.LANCZOS)
    detail = asked + 94
    high = detail + small.height / UNIT + 16
    s = Sheet(Image.new("RGB", (WIDTH, round(high * UNIT)), SEA), look)
    # The wheel of the island, open; the sound off; a button under the finger
    s.round("wheel", 38, 42, NIGHT)
    s.choice("sound", "Son", 72, 16)
    s.choice("account", "Compte", 72, 76)
    s.round("mute", 352, 102)
    s.round("restart", 352, 42, YELLOW)
    # The card of a level: tabs, ranks with the Uravi of each, and an old time without its Uravi
    s.box(12, card, 366, 240, RADIUS, CREAM, NIGHT)
    s.box(30, card + 44, 330, 1, 0, SAND)
    for i, tab in enumerate(["Toi", "Amis", "Monde"]):
        wide = s.write(tab, 24 + (i + .5) * 114, card + 29, 17, align="center")
        if i == 0:
            s.box(24 + 57 - wide / 2 - 6, card + 41, wide + 12, 4, 2, NIGHT)
    ranks = [("rouge", "Aujourd’hui", "0:59,4"), ("jaune", "Hier", "1:04,0"), (None, "25 décembre", "1:11,3")]
    for i, (ball, day, time) in enumerate(ranks):
        y = card + 57 + (i + .5) * 31
        s.disc(40, y, 12, YELLOW if i == 0 else SAND)
        s.write(str(i + 1), 40, y, 17, align="center")
        if not ball:
            s.ring(75, y, 11.5, 2, DARK)
        s.write(day, 96, y, 17)
        s.write(time, 362, y, 17, align="right")
    s.write("Le jardin", 28, card + 188, 28)
    s.action("Jouer", 238, card + 156, 126)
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
    # The friends
    s.sheet(friends, 418)
    s.plate("Ton code", "WDJ 4HT", "copy", friends)
    s.box(0, friends + 110, 390, 36, 0, LIGHT)
    s.write("Tes amis", 20, friends + 128, 20)
    s.write("3", 370, friends + 128, 20, align="right")
    names = [("jaune", "Anouk"), ("pasteque", "Kiwi"), ("galet", "Lou")]
    for i, (_, name) in enumerate(names):
        s.write(name, 70, friends + 146 + (i + .5) * 52, 17)
        if i:
            s.box(70, friends + 146 + i * 52, 320, 1, 0, LIGHT)
    s.back_to("island", friends + 346)
    s.action("Ajouter un ami", 90, friends + 314, 280)
    # The account
    s.sheet(account, 272)
    s.plate("Ton pseudo", "Bilou", "pen", account)
    s.link("Supprimer mon compte", 195, account + 136)
    s.back_to("island", account + 200)
    # The code just copied; the box to tick
    s.box(12, copied, 366, 112, RADIUS, CREAM, NIGHT)
    s.plate("Copié", "WDJ 4HT", "tick", copied)
    s.box(12, asked, 366, 78, RADIUS, CREAM, NIGHT)
    s.box(40, asked + 25, 28, 28, 7, FIELD, NIGHT)
    s.write("15 ans ou plus,", 82, asked + 28, 17)
    s.write("ou un parent est d’accord", 82, asked + 50, 17)
    middle = choice + 104
    s.ring(56, middle, 40.5, STROKE)
    done = s.done()
    done.paste(small, ((WIDTH - small.width) // 2, round(detail * UNIT)))
    for i, name in enumerate(["rouge", "jaune", "bleue", "pasteque"]):
        put_ball(done, name, 56 + i * 92.7, middle, 67)
    for i, (name, _, _) in enumerate(ranks):
        if name:
            put_ball(done, name, 75, card + 57 + (i + .5) * 31, 26)
    for i, (name, _) in enumerate(names):
        put_ball(done, name, 38, friends + 146 + (i + .5) * 52, 36)
    return done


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
    if PACK.name != "-":
        make_fonts().save(OUT / "polices.jpg", quality=90)
    print(board.size)
