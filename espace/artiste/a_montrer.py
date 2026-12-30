# The one sheet for the user: one column as wide as a phone screen, so that texts keep their real size.
# python espace/artiste/m114.py A ; python espace/artiste/livre.py B ; python espace/artiste/a_montrer.py A B
import sys
from pathlib import Path

from PIL import Image

WIDTH, GAP = 1080, 36
SHOTS = "1080x1842.png"
ISLAND = (130, 480, 1080, 1330)
NEAR = (110, 520, 1000, 1500)  # as in livre.py
OUT = Path(__file__).parents[2] / "docs/artiste/hauts_faits/a_montrer.jpg"


def take(folder: str, name: str, box: tuple | None = None) -> Image.Image:
    place = Path(folder) / name
    single = place / SHOTS
    image = Image.open(single if single.exists() else sorted(place.glob("i*.png"))[-1]).convert("RGB")
    if box:
        image = image.crop(box)
    return image.resize((WIDTH, round(image.height * WIDTH / image.width)), Image.LANCZOS)


lists, book = sys.argv[1:3]
parts = [
    take(book, "3_ile", ISLAND),
    take(book, "3_pres", NEAR),
    take(lists, "5", (0, 460, 1080, 1842)),
    take(lists, "doigt"),
    take(lists, "detail_1", (0, 770, 1080, 1842)),
    take(lists, "fin_2"),
]
sheet = Image.new("RGB", (WIDTH, sum(p.height for p in parts) + GAP * (len(parts) - 1)), "white")
y = 0
for part in parts:
    sheet.paste(part, (0, y))
    y += part.height + GAP
sheet.save(OUT, quality=88)
print(OUT, sheet.size, OUT.stat().st_size // 1024, "Ko")
