"""The small pictures of the Uravis in the list of friends, from those of the game: python3 espace/developpeur2/compte/uravis.py
Writes docs/developpeur/page/uravi_NAME.webp, 108 pixels for a place of 36."""
from pathlib import Path

from PIL import Image

BASE = Path(__file__).resolve().parents[3]
for path in sorted((BASE / "jeu/art/boules/images/grand").glob("*.png")):
    out = BASE / f"docs/developpeur/page/uravi_{path.stem}.webp"
    Image.open(path).convert("RGBA").resize((108, 108), Image.Resampling.LANCZOS).save(out, quality=85, method=6)
    print(out.name, out.stat().st_size)
