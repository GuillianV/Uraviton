# Makes every sound of the game, and checks each wave: peak, loudness, share heard by a phone speaker, jump at the loop.
# A phone speaker gives almost nothing under 250 Hz (supposed): the weight of a hit comes from the harmonics above it.
# Side effect: writes jeu/sons/*.wav and the picture of the waves. Command line, from the root: python espace/artiste/sons.py PICTURE.png
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

RATE = 32000
PEAK = 0.85  # never above: pitch and mixing keep some room
LOOP_S = 3.0
SPEAKER_HZ = 250
SOUNDS_DIR = Path("jeu/sons")
random = np.random.default_rng(5)

# Name: falling note, start and end (Hz), its time to fade (s), knock of the wall (Hz), its share, share of the dry tick
HITS = {
    "choc_leger": (300, 190, 0.045, 560, 0.7, 0.20),
    "choc_moyen": (260, 130, 0.085, 430, 0.9, 0.28),
    "choc_fort": (230, 85, 0.15, 320, 1.1, 0.36),
}
# Name: hums of the matter (Hz, width, strength), depth of the grain, grains per second
ROLLS = {
    "herbe": ([(260, 170, 1.0), (900, 500, 0.12)], 0.25, 14),
    "granit": ([(330, 160, 1.0), (1150, 450, 0.35)], 0.55, 38),
    "quartz": ([(420, 120, 1.0), (1700, 500, 0.22)], 0.30, 24),
    "bois": ([(290, 60, 1.0), (560, 80, 0.7), (1000, 200, 0.22)], 0.50, 20),
    "plastique": ([(480, 70, 1.0), (980, 110, 0.55), (2000, 300, 0.12)], 0.40, 28),
}


def make_noise(count: int, bands: list[tuple[float, float, float]]) -> np.ndarray:
    """Noise built from whole waves: its end joins its start, so the loop has no seam."""
    pitch = np.fft.rfftfreq(count, 1 / RATE)
    shape = sum(strength * np.exp(-(((pitch - middle) / width) ** 2)) for middle, width, strength in bands)
    return np.fft.irfft(shape * np.exp(2j * np.pi * random.random(len(pitch))), count)


def make_hit(start_hz: float, end_hz: float, fade_s: float, knock_hz: float, knock_share: float, tick_share: float) -> np.ndarray:
    t = np.arange(round(RATE * (fade_s * 6 + 0.02))) / RATE
    pitch = end_hz + (start_hz - end_hz) * np.exp(-t / (fade_s * 0.35))
    body = np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * np.exp(-t / fade_s)
    knock = sum(np.sin(2 * np.pi * knock_hz * ratio * t) * np.exp(-t * ratio / (fade_s * 0.6)) / ratio for ratio in (1, 1.52, 2.41))
    noise = make_noise(len(t), [(1100, 700, 1.0)])
    tick = noise / np.abs(noise).max() * np.exp(-t / 0.008)
    wave = np.tanh(1.6 * (body + knock_share * knock + 0.25 * body**2)) + tick_share * tick  # pressed: dense, and rich above the falling note
    wave *= np.minimum(1, t / 0.0015) * np.minimum(1, (t[-1] - t) / 0.02)  # from zero to zero: no click
    return wave / np.abs(wave).max() * PEAK


def make_roll(bands: list[tuple[float, float, float]], depth: float, grain_hz: float) -> np.ndarray:
    count = round(RATE * LOOP_S)
    grain = make_noise(count, [(0, grain_hz, 1.0)])
    wave = make_noise(count, bands) * (1 + depth * grain / grain.std()).clip(0.5, 2.5)  # never near zero: it would sound like a cut
    wave = np.tanh(wave / wave.std() * 0.45)  # rounds the rare high peaks
    return wave / wave.std() * 0.2  # the same loudness for every matter


def write_wav(name: str, wave: np.ndarray, *, is_loop: bool) -> None:
    data = np.round(wave * 32767).astype("<i2").tobytes()
    chunks = b"fmt " + struct.pack("<IHHIIHH", 16, 1, 1, RATE, RATE * 2, 2, 16) + b"data" + struct.pack("<I", len(data)) + data
    if is_loop:  # Godot reads the loop here
        chunks += b"smpl" + struct.pack("<I9I6I", 60, 0, 0, 10**9 // RATE, 60, 0, 0, 0, 1, 0, 0, 0, 0, len(wave) - 1, 0, 0)
    (SOUNDS_DIR / f"{name}.wav").write_bytes(b"RIFF" + struct.pack("<I", 4 + len(chunks)) + b"WAVE" + chunks)


waves = {name: make_hit(*values) for name, values in HITS.items()} | {f"roule_{name}": make_roll(*values) for name, values in ROLLS.items()}
sheet = Image.new("RGB", (900, 90 * len(waves)), "white")
pen = ImageDraw.Draw(sheet)
for row, (name, wave) in enumerate(waves.items()):
    is_loop = name.startswith("roule_")
    write_wav(name, wave, is_loop=is_loop)
    power = np.abs(np.fft.rfft(wave)) ** 2
    heard = power[np.fft.rfftfreq(len(wave), 1 / RATE) > SPEAKER_HZ].sum() / power.sum()
    steps = np.abs(np.diff(wave))
    seam = f", saut à la boucle {abs(wave[0] - wave[-1]):.3f} (dedans : jusqu'à {steps.max():.3f})" if is_loop else f", début {wave[0]:.3f}, fin {wave[-1]:.3f}"
    print(f"{name:16} {len(wave) / RATE:.2f} s, crête {np.abs(wave).max():.2f}, force moyenne {wave.std():.2f}, au-dessus de {SPEAKER_HZ} Hz {heard:4.0%}{seam}")
    middle = row * 90 + 45
    for x, part in enumerate(np.array_split(wave, 900)):
        pen.line((x, middle - part.max() * 42, x, middle - part.min() * 42), fill="#0d1f38")
    pen.text((4, row * 90 + 2), name, fill="#c03000")
sheet.save(sys.argv[1])
