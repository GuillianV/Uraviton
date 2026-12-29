# Makes jeu/art/matieres/*.jpg from the CC0 pictures of 2023: same grain, colours of docs/artiste/style.md.
# Side effects: disk. Command line, from the root: python espace/artiste/matieres.py
from pathlib import Path

import numpy as np
from PIL import Image

SOURCE_DIR, TARGET_DIR = Path("jeu/art/textures"), Path("jeu/art/matieres")


def load_grain(name: str, *, blur_px: float) -> np.ndarray:
    """Brightness of the picture without its large stains (they show the repeat), spread over 0..1."""
    grey = np.asarray(Image.open(SOURCE_DIR / name).convert("L"), dtype=float)
    fy, fx = np.meshgrid(np.fft.fftfreq(grey.shape[0]), np.fft.fftfreq(grey.shape[1]), indexing="ij")
    keep = 1 - np.exp(-2 * (np.pi * blur_px) ** 2 * (fx**2 + fy**2))
    grain = np.fft.ifft2(np.fft.fft2(grey) * keep).real
    low, high = np.percentile(grain, [2, 98])
    return np.clip((grain - low) / (high - low), 0, 1)


def paint(grain: np.ndarray, *colours: str) -> np.ndarray:
    """From the first colour (grain 0) to the last (grain 1)."""
    stops = np.array([[int(c[i : i + 2], 16) for i in (0, 2, 4)] for c in colours], dtype=float)
    places = np.linspace(0, 1, len(stops))
    return np.stack([np.interp(grain, places, stops[:, i]) for i in range(3)], axis=-1)


def save(name: str, picture: np.ndarray) -> None:
    Image.fromarray(picture.clip(0, 255).astype(np.uint8)).save(TARGET_DIR / f"{name}.jpg", quality=88)


save("herbe", paint(load_grain("grass_005_basecolor.jpg", blur_px=24), "4a7d33", "6a9e45", "8cb95f"))
save("granit", paint(load_grain("granite_001_color.jpg", blur_px=40), "3b3e45", "62666e", "8d9197"))
save("quartz", paint(load_grain("quartz_003_basecolor.jpg", blur_px=60) ** 0.5, "b3aea4", "c9c4b9", "d2cdc3"))

wood = paint(load_grain("wood_026_basecolor.jpg", blur_px=60), "7a4e2c", "b07c4a", "cda06c")
plank_px = wood.shape[0] // 4
for i in range(4):  # four planks, not all of the same shade
    wood[i * plank_px : (i + 1) * plank_px] *= (1.0, 0.9, 1.05, 0.95)[i]
    wood[i * plank_px : i * plank_px + 4] *= 0.45
save("bois", wood)
