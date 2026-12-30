"""Puts the pictures of M113 together, the island then the near view: python espace/artiste/m113.py FOLDER [model...] (filled by m113_photos.sh)."""
import sys
from pathlib import Path

from PIL import Image

GAP = 36
TARGET = Path("docs/artiste/hauts_faits")

MODELS = ("un", "deux", "trois", "quatre")

for model in sys.argv[2:] or MODELS:
    number = MODELS.index(model) + 1
    views = [Image.open(Path(sys.argv[1]) / f"{model}_{view}" / "1080x1842.png").convert("RGB") for view in ("ile", "pres")]
    sheet = Image.new("RGB", (views[0].width, 2 * views[0].height + GAP), "white")
    for i, view in enumerate(views):
        sheet.paste(view, (0, i * (view.height + GAP)))
    sheet.save(TARGET / f"objet_{number}.jpg", quality=88)
