# The proof sheet of docs/ux/hauts_faits.md, at the size of a 360x614 phone. A 44 px circle stands for a 7 mm finger.
# python espace/ux/hauts_faits.py docs/artiste/hauts_faits docs/ux/hauts_faits.jpg
import sys
from PIL import Image, ImageDraw, ImageFont

FONT = ImageFont.truetype("jeu/interface/vegur_gras.otf", 30)
PINK = (214, 0, 140)
folder, out = sys.argv[1:]
names = ["livre_0", "liste_600_3", "liste_fin_1"]
sheet = Image.new("RGB", (3 * 720 + 40, 1228), "white")
draw = ImageDraw.Draw(sheet)
for i, name in enumerate(names):
    picture = Image.open(f"{folder}/{name}.jpg").convert("RGB").crop((0, 0, 1080, 1842)).resize((720, 1228), Image.LANCZOS)
    sheet.paste(picture, (i * 740, 0))


def ring(panel, x, y, w, h, letter):  # in phone pixels
    left, top = panel * 740 + x * 2, y * 2
    draw.rounded_rectangle((left, top, left + w * 2, top + h * 2), 14, outline=PINK, width=6)
    draw.ellipse((left - 24, top - 24, left + 24, top + 24), fill=PINK)
    draw.text((left, top), letter, "white", FONT, anchor="mm")


ring(0, 210, 236, 92, 78, "A")
ring(1, 8, 90, 232, 234, "B")
x, y = 740 + 339 * 2, 290 * 2
draw.ellipse((x - 44, y - 44, x + 44, y + 44), outline=PINK, width=6)
draw.ellipse((x - 64, y - 64, x - 16, y - 16), fill=PINK)
draw.text((x - 40, y - 40), "C", "white", FONT, anchor="mm")
ring(2, 16, 22, 328, 136, "D")
sheet.save(out, quality=82)
