# Where the energy of a hit is, raw and after a phone speaker, against the hits of version 2, and against the roll at full speed.
# Side effect: writes the picture. Command line, from the root, after sons.py: python espace/artiste/comparer_chocs.py PICTURE.png
import io
import subprocess
import sys
import wave as wav

import numpy as np
from PIL import Image, ImageDraw, ImageFont

RATE = 32000
SPEAKER_HZ = 850  # as in sons.py
VERSION_2 = "515b88f"
BANDS = (0, 250, 500, 1000, 2000, 4000, 16000)
ROLL_VOLUME, HIT_SOFTEST, HIT_LOUDEST = 0.3, 0.15, 0.6  # as in jeu/sons/sons.gd


def read(data: bytes) -> np.ndarray:
    with wav.open(io.BytesIO(data)) as file:
        return np.frombuffer(file.readframes(file.getnframes()), "<i2") / 32768


def through_speaker(sound: np.ndarray) -> np.ndarray:
    ratio = np.fft.rfftfreq(len(sound), 1 / RATE) / SPEAKER_HZ
    return np.fft.irfft(np.fft.rfft(sound) * ratio**2 / np.sqrt(1 + ratio**4), len(sound))


def loudest(sound: np.ndarray) -> float:
    """Of any 50 ms, in dB."""
    return 10 * np.log10(np.convolve(sound**2, np.ones(1600) / 1600, "valid").max())


def share(sound: np.ndarray) -> np.ndarray:
    power, pitch = np.abs(np.fft.rfft(sound)) ** 2, np.fft.rfftfreq(len(sound), 1 / RATE)
    return np.array([power[(pitch >= low) & (pitch < high)].sum() for low, high in zip(BANDS, BANDS[1:])])


sounds = {f"v2 {name}": read(subprocess.check_output(["git", "show", f"{VERSION_2}:jeu/sons/choc_{name}.wav"])) for name in ("leger", "moyen", "fort")}
sounds |= {f"bonk {i}": read(open(f"jeu/sons/bonk_{i}.wav", "rb").read()) for i in (1, 2, 3)}
sheet = Image.new("RGB", (900, 150 * len(sounds)), "white")
pen, font = ImageDraw.Draw(sheet), ImageFont.truetype("jeu/interface/vegur_gras.otf", 16)
print("part de l'énergie par bande (Hz) :", *(f"{low}-{high}" for low, high in zip(BANDS, BANDS[1:])))
for row, (name, sound) in enumerate(sounds.items()):
    heard = through_speaker(sound)
    raw, kept = share(sound), share(heard)
    print(f"{name:9} entier  {loudest(sound):6.1f} dB ", *(f"{part:5.0%}" for part in raw / raw.sum()))
    print(f"{'':9} téléph. {loudest(heard):6.1f} dB ", *(f"{part:5.0%}" for part in kept / kept.sum()))
    top = row * 150
    pen.text((6, top + 4), f"{name} : gris entier, bleu après le petit haut-parleur", fill="#0d1f38", font=font)
    for i in range(len(BANDS) - 1):  # both against the same total
        for part, colour, shift in ((raw[i], "#b8b0a0", 0), (kept[i], "#1d5fae", 32)):
            x = 10 + i * 75 + shift
            pen.rectangle((x, top + 126 - 95 * part / raw.sum(), x + 28, top + 126), fill=colour)
        pen.text((10 + i * 75, top + 128), f"< {BANDS[i + 1]}", fill="#0d1f38", font=font)
    frames = np.lib.stride_tricks.sliding_window_view(np.pad(sound, (512, 12000)), 1024)[::40][:380] * np.hanning(1024)  # 0 to 0.47 s, 0 to 4 kHz
    level = 20 * np.log10(np.abs(np.fft.rfft(frames))[:, :128].T[::-1] + 1e-3)
    grey = 255 - ((level - level.max() + 50).clip(0) * 5.1).astype(np.uint8)
    sheet.paste(Image.fromarray(grey).resize((380, 140)), (510, top + 5))
sheet.save(sys.argv[1])
print("au téléphone, choc moins roulement à pleine vitesse (dB) : le plus faible, le plus fort")
rolls = {matter: loudest(through_speaker(read(open(f"jeu/sons/roule_{matter}.wav", "rb").read())) * ROLL_VOLUME) for matter in ("herbe", "granit", "quartz", "bois", "plastique")}
for name, sound in sounds.items():
    heard = through_speaker(sound)
    print(f"{name:9}", *(f"{matter} {loudest(heard * HIT_SOFTEST) - level:+.0f} {loudest(heard * HIT_LOUDEST) - level:+.0f}," for matter, level in rolls.items()))
