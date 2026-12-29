# Lightness L* (0 black, 100 white) of each material, the void and the ball on the 390x844 picture of regarder.py; second number: under its veil.
# Command line: python espace/artiste/mesurer.py DOSSIER/390x844.png
import sys

import numpy as np
from PIL import Image

VEIL = 0.35  # as in regarder.py
STEP = 398  # one picture and its margin
BOXES = {name: (i * STEP + 90, 490, i * STEP + 300, 620) for i, name in enumerate(["herbe", "bois", "granit", "quartz", "plastique"])}
BOXES |= {"vide près": (350, 300, 388, 330), "vide loin": (280, 155, 385, 170), "ciel bas": (0, 130, 390, 145)}


def measure(box: tuple[int, int, int, int], *, veil: float, share: float = 50) -> float:
    values = np.asarray(picture.crop(box), dtype=float) / 255 * (1 - veil) + veil
    light = np.where(values <= 0.04045, values / 12.92, ((values + 0.055) / 1.055) ** 2.4) @ [0.2126, 0.7152, 0.0722]
    y = np.percentile(light, share)
    return 116 * y ** (1 / 3) - 16 if y > 0.008856 else 903.3 * y


picture = Image.open(sys.argv[1]).convert("RGB")
for name, box in BOXES.items():
    print(f"{name:10} {measure(box, veil=0):3.0f} {measure(box, veil=VEIL):3.0f}")
for i in range(5):
    box = (i * STEP + 165, 392, i * STEP + 225, 452)
    print(f"bille {i}, sombre et clair : {measure(box, veil=0, share=10):.0f} {measure(box, veil=0, share=90):.0f}")
