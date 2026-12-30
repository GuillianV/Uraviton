"""The two sheets of docs/ux/cartes_fin.md: python3 -I espace/ux/cartes_planche.py /tmp/m163 docs/ux/cartes_fin"""
import sys
from pathlib import Path
from PIL import Image

source, out = map(Path, sys.argv[1:3])
out.mkdir(parents=True, exist_ok=True)
for size, names, across in (("360", ("1", "3", "6"), True), ("932", ("1", "3", "6"), False)):
    pictures = [Image.open(source / size / f"cartes_{name}.png").convert("RGB") for name in names]
    share = 1.5 / (3 if across else 2)
    pictures = [p.resize((round(p.width * share), round(p.height * share)), Image.LANCZOS) for p in pictures]
    w, h, gap = *pictures[0].size, 24
    sheet = Image.new("RGB", (3 * w + 2 * gap, h) if across else (w, 3 * h + 2 * gap), "white")
    for i, picture in enumerate(pictures):
        sheet.paste(picture, (i * (w + gap), 0) if across else (0, i * (h + gap)))
    sheet.save(out / f"{size}.jpg", quality=88)
Image.open(source / "360/cartes_sans.png").convert("RGB").crop((0, 0, 1080, 340)).resize((540, 170), Image.LANCZOS).save(out / "sans_uravi.jpg", quality=90)
