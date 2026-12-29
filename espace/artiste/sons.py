# Makes every sound of the game, and checks each wave: peak, loudness, what a phone speaker leaves of it, jump at the loop.
# A phone speaker loses 12 dB for each octave under about 850 Hz (from patents on small speakers, not measured on his phone).
# Side effect: writes jeu/sons/*.wav and the picture of the waves. Command line, from the root: python espace/artiste/sons.py PICTURE.png
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

RATE = 32000
PEAK = 0.85  # never above: pitch and mixing keep some room
LOOP_S = 3.0
SPEAKER_HZ = 850
SOUNDS_DIR = Path("jeu/sons")
random = np.random.default_rng(5)

# Name: note (Hz), its time to fade (s), how much higher it starts (1 = an octave), the "o" of the mouth when it opens, then closes (Hz)
BONKS = {
    "bonk_1": (330, 0.075, 0.7, 1500, 800),
    "bonk_2": (392, 0.065, 0.9, 1450, 800),
    "bonk_3": (294, 0.085, 1.1, 1400, 740),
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


def make_bonk(note_hz: float, fade_s: float, drop: float, open_hz: float, closed_hz: float) -> np.ndarray:
    """A hollow head: a note that falls at once, through a mouth that says "b-o-nk"."""
    t = np.arange(round(RATE * fade_s * 5.5)) / RATE
    pitch = note_hz * (1 + drop * np.exp(-t / 0.014) - 0.12 * np.minimum(1, t / (fade_s * 3)))
    turn = 2 * np.pi * np.cumsum(pitch) / RATE
    mouth = closed_hz + (open_hz - closed_hz) * np.exp(-t / (fade_s * 0.6))
    voice = 0.5 * np.sin(turn)  # keeps it round
    for harmonic in range(2, 9):
        voice += np.exp(-(((harmonic * pitch - mouth) / 420) ** 2)) * np.sin(harmonic * turn)
    wood = sum(np.sin(2 * np.pi * note_hz * ratio * t) for ratio in (2.76, 5.4)) * np.exp(-t / 0.007)
    wave = np.tanh(1.5 * voice * np.exp(-t / fade_s) + 0.35 * wood)
    wave *= np.minimum(1, t / 0.0015) * np.minimum(1, (t[-1] - t) / 0.02)  # from zero to zero: no click
    return wave / np.abs(wave).max() * PEAK


def make_roll(bands: list[tuple[float, float, float]], depth: float, grain_hz: float) -> np.ndarray:
    count = round(RATE * LOOP_S)
    grain = make_noise(count, [(0, grain_hz, 1.0)])
    wave = make_noise(count, bands) * (1 + depth * grain / grain.std()).clip(0.5, 2.5)  # never near zero: it would sound like a cut
    wave = np.tanh(wave / wave.std() * 0.45)  # rounds the rare high peaks
    return wave / wave.std() * 0.2  # the same loudness for every matter


def through_speaker(wave: np.ndarray) -> np.ndarray:
    ratio = np.fft.rfftfreq(len(wave), 1 / RATE) / SPEAKER_HZ
    return np.fft.irfft(np.fft.rfft(wave) * ratio**2 / np.sqrt(1 + ratio**4), len(wave))


def write_wav(name: str, wave: np.ndarray, *, is_loop: bool) -> None:
    data = np.round(wave * 32767).astype("<i2").tobytes()
    chunks = b"fmt " + struct.pack("<IHHIIHH", 16, 1, 1, RATE, RATE * 2, 2, 16) + b"data" + struct.pack("<I", len(data)) + data
    if is_loop:  # Godot reads the loop here
        chunks += b"smpl" + struct.pack("<I9I6I", 60, 0, 0, 10**9 // RATE, 60, 0, 0, 0, 1, 0, 0, 0, 0, len(wave) - 1, 0, 0)
    (SOUNDS_DIR / f"{name}.wav").write_bytes(b"RIFF" + struct.pack("<I", 4 + len(chunks)) + b"WAVE" + chunks)


random.random(27843)  # drawn by the hits of version 2: without it, the rolls he knows would change
waves = {name: make_bonk(*values) for name, values in BONKS.items()} | {f"roule_{name}": make_roll(*values) for name, values in ROLLS.items()}
sheet = Image.new("RGB", (900, 90 * len(waves)), "white")
pen = ImageDraw.Draw(sheet)
for row, (name, wave) in enumerate(waves.items()):
    is_loop = name.startswith("roule_")
    write_wav(name, wave, is_loop=is_loop)
    left = through_speaker(wave).std() / wave.std()
    steps = np.abs(np.diff(wave))
    seam = f", saut à la boucle {abs(wave[0] - wave[-1]):.3f} (dedans : jusqu'à {steps.max():.3f})" if is_loop else f", début {wave[0]:.3f}, fin {wave[-1]:.3f}"
    print(f"{name:16} {len(wave) / RATE:.2f} s, crête {np.abs(wave).max():.2f}, force moyenne {wave.std():.2f}, reste au haut-parleur {20 * np.log10(left):.0f} dB{seam}")
    middle = row * 90 + 45
    for x, part in enumerate(np.array_split(wave, 900)):
        pen.line((x, middle - part.max() * 42, x, middle - part.min() * 42), fill="#0d1f38")
    pen.text((4, row * 90 + 2), name, fill="#c03000")
sheet.save(sys.argv[1])
