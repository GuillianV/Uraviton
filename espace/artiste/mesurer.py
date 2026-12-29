# Lightness L* (0 black, 100 white) of the ground, the void and the ball on the 390x844 picture of regarder.py; second number: under its veil.
# Command line: python espace/artiste/mesurer.py DOSSIER/390x844.png
import sys

import numpy as np
from PIL import Image

VEIL = 0.35  # as in regarder.py
STEP = 398  # one picture and its margin
BOXES = {  # places on the showcase "decor", and the share to read: 50 is the middle, 95 finds a thin light edge
    "herbe": ((420, 585, 770, 825), 50), "bois": ((1255, 585, 1565, 825), 50), "granit": ((1640, 670, 1930, 825), 50),
    "quartz": ((5, 345, 73, 480), 95), "terre": ((20, 528, 155, 572), 50), "îlot": ((810, 256, 895, 280), 50),
    "flèche": ((732, 225, 770, 240), 50), "vide près": ((50, 650, 340, 830), 50), "vide loin": ((1215, 130, 1560, 155), 50),
}


def measure(box: tuple[int, int, int, int], *, veil: float, share: float = 50) -> float:
    values = np.asarray(picture.crop(box), dtype=float) / 255 * (1 - veil) + veil
    light = np.where(values <= 0.04045, values / 12.92, ((values + 0.055) / 1.055) ** 2.4) @ [0.2126, 0.7152, 0.0722]
    y = np.percentile(light, share)
    return 116 * y ** (1 / 3) - 16 if y > 0.008856 else 903.3 * y


picture = Image.open(sys.argv[1]).convert("RGB")
for name, (box, share) in BOXES.items():
    print(f"{name:10} {measure(box, veil=0, share=share):3.0f} {measure(box, veil=VEIL, share=share):3.0f}")
for i in range(6):
    box = (i * STEP + 165, 464, i * STEP + 225, 524)
    print(f"bille {i}, sombre et clair : {measure(box, veil=0, share=10):.0f} {measure(box, veil=0, share=90):.0f}")
