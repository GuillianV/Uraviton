"""What each way to smooth the edges shows, on the true points of his screens, at the same moments of one of his plays. Page: docs/testeur/lissage/LISEZ-MOI.md
python jeu/essais/lissage.py                        # everything again, in docs/testeur/lissage/
python jeu/essais/lissage.py ecran=zfold sans=video # one screen, or without a part: video, preuve, vent, trajet. The numbers are then shown, not kept
python jeu/essais/lissage.py ecran=zfold programmes=3 # both screens at the same time, 3 programs each
python jeu/essais/lissage.py jeu=jeu                # another game than the version he played: a folder
python jeu/essais/lissage.py voir=15,20,25          # small pictures of these moments, to choose places
One more way to smooth: one more line in SETTINGS. The program that draws here only knows 4 samples: see « points ».
"""
import json
import math
import os
import shutil
import subprocess
import sys
import tempfile
import time
from collections.abc import Iterator
from concurrent.futures import ThreadPoolExecutor
from functools import partial
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT))
from outils.jeu import find_error_lines, run_godot  # noqa: E402
from outils.rejeu import build_recording, find_commit, load_lines  # noqa: E402

OUT = ROOT / "docs/testeur/lissage"
CANDIDATE = [ROOT / "espace/developpeur/banc" / name for name in ("fxaa.gd", "fxaa.gdshader")]
VERSION, SESSION = 12, "4250011b51c28c83"  # on his usual phone, without a fall. The view is the same on both screens, wider on the Z Fold
BEGAN_S = 10.66  # his chrono at 0: arrived at 39.02 s in 28.36 s
PROGRAMS = 5
RADIUS_M = 0.5
JUMP_M = 5.0

SCREENS = {"habituel": {"taille": (1080, 1842), "densite": 3.0, "page": "360x614"}, "zfold": {"taille": (2451, 1494), "densite": 2.63, "page": "932x568"}}
CENTRE = [[0, 0]]
TWO = [[0.25, 0.25], [-0.25, -0.25]]  # where the cards take 2 samples, from the centre, right and down: Direct3D and Vulkan write it, OpenGL leaves it free
FOUR = [[-0.125, -0.375], [0.375, -0.125], [-0.375, 0.125], [0.125, 0.375]]
# fenetre: what the window is told. points: one drawing per point, and their mean.
SETTINGS = {
    "4x": {"titre": "4x (aujourd'hui)", "fenetre": {"msaa_3d": 2}, "points": CENTRE},
    "2x": {"titre": "2x", "fenetre": {"msaa_3d": 0}, "points": TWO},
    "fxaa": {"titre": "FXAA", "fenetre": {"msaa_3d": 0}, "points": CENTRE, "fxaa": True},  # drawn by the files of the developer, CANDIDATE
    "sans": {"titre": "sans lissage", "fenetre": {"msaa_3d": 0}, "points": CENTRE},
}
# Only for the proof: what the program gives when asked for 2x, and 4x made as our 2x is.
PROOF = {
    "centre": {"titre": "sans, vue décalée de rien", "fenetre": {"msaa_3d": 0}, "points": [[0.000001, 0]]},
    "4x_retourne": {"titre": "4x par points, retourné", "fenetre": {"msaa_3d": 0}, "points": [[x, -y] for x, y in FOUR]},
    "2x_demande": {"titre": "2x demandé au programme", "fenetre": {"msaa_3d": 1}, "points": CENTRE},
    "4x_points": {"titre": "4x fait par points", "fenetre": {"msaa_3d": 0}, "points": FOUR},
}

PIECE, ZOOM = 120, 4  # points of the screen, and how much they are enlarged
CLEAR = 25  # a tenth of the way from black to white
# The six places: the moment, and the middle of the piece on each screen, in points.
PLACES = [
    {"titre": "Bord d'un mur", "t": 14.8, "habituel": [880, 480], "zfold": [1500, 375]},
    {"titre": "Clôture", "t": 20.8, "habituel": [780, 400], "zfold": [1400, 330]},
    {"titre": "Mât et drapeau", "t": 37.6, "habituel": [700, 150], "zfold": [1360, 130]},
    {"titre": "Herbe", "t": 22.0, "habituel": [640, 520], "zfold": [1300, 425]},
    {"titre": "Arbres sur le ciel", "t": 28.0, "habituel": [620, 80], "zfold": [980, 70]},
    {"titre": "Chemin au loin", "t": 28.0, "habituel": [573, 190], "zfold": [1300, 140]},
]
WHOLE = 5  # the place shown as a whole picture
FILM = {"t": 26.5, "duree": 2.0, "habituel": [270, 160, 540, 440], "zfold": [880, 60, 540, 440]}  # x, y, width, height of the piece. A shared file cannot pass 5 MB
# Where FXAA flickers the most beyond 4x: the « pire endroit » that the whole way finds. Shown side by side with 4x.
WORST = {"duree": 2.0, "habituel": {"t": 27.75, "morceau": [0, 160, 360, 360], "montre": 120}, "zfold": {"t": 11.25, "morceau": [1680, 320, 360, 360], "montre": 90}}  # montre: pictures in the film, 120 would pass 5 MB
WAY = {"de": 10.75, "a": 38.75, "pas": 0.5}  # two pictures in a row, a sixtieth apart, all along his play
STILL = [9.4, 9.7, 10.0, 10.3, 10.6]  # before his first push: the camera and the ball rest, only the wind moves the grass
BLOCK = 20  # points: the places of the worst piece are tried this far apart


def make_poses() -> list[list[float]]:
    """t, ball, camera, camera turn, then the turn of the ball, which the phone does not write: it rolls without sliding. Pure but for the reading."""
    rows = build_recording([line for line in load_lines("traces.jsonl") if line["session"] == SESSION], start_s=0)["poses"]
    if not rows:
        raise SystemExit(f"la partie {SESSION} n'est plus dans /avis/traces.jsonl")
    turn, poses = np.array([0.0, 0.0, 0.0, 1.0]), []
    for i, row in enumerate(rows):
        if i:
            x, z = row[1] - rows[i - 1][1], row[3] - rows[i - 1][3]
            far = math.hypot(x, z)
            if 0 < far < JUMP_M:
                half = far / RADIUS_M / 2
                turn = multiply(np.array([z / far * math.sin(half), 0, -x / far * math.sin(half), math.cos(half)]), turn)
        poses.append([*row, *turn])
    return poses


def multiply(a: np.ndarray, b: np.ndarray) -> np.ndarray:
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return np.array([aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx, aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz])


def slerp(a: np.ndarray, b: np.ndarray, part: float) -> np.ndarray:
    dot = float(a @ b)
    if dot < 0:
        b, dot = -b, -dot
    if dot > 0.9999:
        mixed = a + (b - a) * part
    else:
        angle = math.acos(dot)
        mixed = (math.sin((1 - part) * angle) * a + math.sin(part * angle) * b) / math.sin(angle)
    return mixed / np.linalg.norm(mixed)


def place_at(poses: list[list[float]], at_s: float) -> dict[str, object]:
    """Between two recorded poses, as jeu/journal/journal.gd does."""
    after = next((i for i, pose in enumerate(poses) if pose[0] > at_s), len(poses) - 1)
    a, b = np.array(poses[max(after - 1, 0)]), np.array(poses[after])
    part = min(max((at_s - a[0]) / (b[0] - a[0]), 0.0), 1.0) if b[0] > a[0] else 0.0
    place = a[1:7] + (b[1:7] - a[1:7]) * part
    return {"t": at_s, "chrono": max(at_s - BEGAN_S, 0.0), "pose": [*place, *slerp(a[7:11], b[7:11], part)], "roule": [*slerp(a[11:15], b[11:15], part)]}


def draw(game: Path, *, screen: dict[str, object], pictures: list[dict[str, object]], settings: dict[str, dict], folder: Path, card: bool = False) -> None:
    """One file per picture, setting and point."""
    told = {name for setting in settings.values() for name in setting["fenetre"]}
    settings = {name: setting | {"fenetre": dict.fromkeys(told, 0) | setting["fenetre"]} for name, setting in settings.items()}  # nothing stays from the setting before
    plan = folder / "plan.json"
    plan.write_text(json.dumps({"densite": screen["densite"], "mire": card, "sortie": str(folder), "images": pictures, "reglages": settings}))
    width, height = screen["taille"]
    parts = min(PROGRAMS, len(pictures))

    def run(part: int) -> str:
        done = subprocess.run(["xvfb-run", "-a", "-s", f"-screen 0 {width + 50}x{height + 50}x24", "godot", "--path", str(game), "--rendering-method", "gl_compatibility", "--resolution", f"{width}x{height}",
                               "--fixed-fps", "60", "--audio-driver", "Dummy", "res://essais/lissage.tscn", "--", f"plan={plan}", f"part={part + 1}/{parts}"],
                              stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, check=False, timeout=3000,
                              env=os.environ | {"XDG_DATA_HOME": str(game.parent / f"donnees{part}")})  # its own shader cache: one program reads a file that another has half written
        if done.returncode or "FINI" not in done.stdout or find_error_lines(done.stdout) or f"fenetre ({width}, {height})" not in done.stdout:
            raise SystemExit("le dessin a échoué :\n" + done.stdout[-3000:])
        return done.stdout

    with ThreadPoolExecutor(parts) as pool:
        outputs = list(pool.map(run, range(parts)))
    print(next(line for line in outputs[0].splitlines() if line.startswith("CARTE")), flush=True)


def open_picture(folder: Path, name: str, setting: str, settings: dict[str, dict]) -> Image.Image:
    """The mean of its points."""
    layers = [np.asarray(Image.open(folder / f"{name}.{setting}.{i}.ppm"), dtype=np.uint16) for i in range(len(settings[setting]["points"]))]
    return Image.fromarray(((sum(layers) + len(layers) // 2) // len(layers)).astype(np.uint8))


def open_game(folder: Path, given: str | None) -> Path:
    """A copy with these files in it: the version he played, or the folder given."""
    game = folder / "jeu"
    if given:
        shutil.copytree(given, game)
    else:
        archive = subprocess.run(["git", "archive", find_commit(VERSION), "jeu"], cwd=ROOT, capture_output=True, check=True).stdout
        subprocess.run(["tar", "-x", "-C", str(folder)], input=archive, check=True)
    for name in ("lissage.gd", "lissage.tscn"):
        shutil.copy(Path(__file__).with_name(name), game / "essais")
    for file in CANDIDATE:
        shutil.copy(file, game / "essais")
    run_godot("--import", game_dir=game)
    return game


def draw_card(folder: Path, game: Path) -> dict[str, Image.Image]:
    """The test card: a white square on black, turned a little."""
    folder = folder / "mire"
    folder.mkdir()
    settings = SETTINGS | PROOF
    draw(game, screen={"taille": (400, 400), "densite": 1.0}, pictures=[{"nom": "mire", "t": 0.0, "morceau": None, "reglages": list(settings)}], settings=settings, folder=folder, card=True)
    return {name: open_picture(folder, "mire", name, settings) for name in settings}


def draw_screen(game: Path, folder: Path, poses: list, name: str, *, without: list[str]) -> tuple[dict, dict[str, list[str]]]:
    """Every picture of a screen, in one go. The whole pictures, by place and setting, and the names of the pictures of each film."""
    folder = folder / name
    folder.mkdir()
    settings = SETTINGS if "preuve" in without else SETTINGS | {"4x_points": PROOF["4x_points"]}
    pictures = [place_at(poses, place["t"]) | {"nom": f"lieu{i}", "morceau": None, "reglages": list(settings)} for i, place in enumerate(PLACES)]
    if "preuve" not in without:
        pictures.append(pictures[0] | {"nom": "temoin", "reglages": ["4x"]})
    films = {} if "video" in without else {"film": (FILM["t"], FILM[name], FILM["duree"]), "pire": (WORST[name]["t"], WORST[name]["morceau"], WORST["duree"])}
    words = {film: [f"{film}{i:04d}" for i in range(int(length * 60))] for film, (_, _, length) in films.items()}
    for film, (at_s, piece, _) in films.items():
        pictures += [place_at(poses, at_s + i / 60) | {"nom": word, "morceau": piece, "reglages": list(SETTINGS)} for i, word in enumerate(words[film])]
    draw(game, screen=SCREENS[name], pictures=pictures, settings=settings, folder=folder)
    whole = {(i, setting): open_picture(folder, f"lieu{i}", setting, settings) for i in range(len(PLACES)) for setting in settings}
    for word in [f"lieu{i}" for i in range(len(PLACES))] + [names[-1] for names in words.values()]:
        if open_picture(folder, word, "fxaa", settings).tobytes() == open_picture(folder, word, "sans", settings).tobytes():
            raise SystemExit(f"{name}, {word} : FXAA n'a rien changé, il n'est pas dessiné")
    if "preuve" not in without:
        whole["temoin"] = open_picture(folder, "temoin", "4x", settings)
    return whole, words


def write(image: Image.Image, at: tuple[int, int], text: str, size: int = 26) -> None:
    ImageDraw.Draw(image).text(at, text, fill="black", font=ImageFont.truetype("DejaVuSans.ttf", size))


def make_sheet(whole: dict, name: str) -> Image.Image:
    """One line per place, one column per setting, every point of the screen drawn as a square of ZOOM points."""
    side, gap, head = PIECE * ZOOM, 12, 44
    sheet = Image.new("RGB", (len(SETTINGS) * (side + gap) + gap, 50 + len(PLACES) * (side + head) + gap), "white")
    write(sheet, (gap, 10), f"Écran {SCREENS[name]['page']}, {SCREENS[name]['taille'][0]}x{SCREENS[name]['taille'][1]} points. Morceaux de {PIECE} points, agrandis {ZOOM} fois.", 24)
    for i, place in enumerate(PLACES):
        for j, setting in enumerate(SETTINGS):
            x, y = gap + j * (side + gap), 50 + i * (side + head)
            write(sheet, (x, y + 6), f"{place['titre']} : {SETTINGS[setting]['titre']}", 22)
            sheet.paste(cut(whole[i, setting], place[name]).resize((side, side), Image.Resampling.NEAREST), (x, y + head - 4))
    return sheet


def cut(image: Image.Image, centre: list[int]) -> Image.Image:
    left, top = centre[0] - PIECE // 2, centre[1] - PIECE // 2
    if left < 0 or top < 0 or left + PIECE > image.width or top + PIECE > image.height:
        raise SystemExit(f"morceau hors de l'image : {centre}")
    return image.crop((left, top, left + PIECE, top + PIECE))


def measure(a: Image.Image, b: Image.Image) -> tuple[float, float]:
    """The share of the points that change by more than CLEAR levels of 255 in a colour, and the mean change."""
    gap = np.abs(np.asarray(a, dtype=np.int16) - np.asarray(b, dtype=np.int16))
    return float((gap.max(axis=2) > CLEAR).mean() * 100), float(gap.mean())


def change(a: np.ndarray, b: np.ndarray) -> np.ndarray:
    """The largest change of each point, over its three colours."""
    return np.abs(a.astype(np.int16) - b.astype(np.int16)).max(axis=2)


def read_step(folder: Path, before: str, after: str) -> dict[str, np.ndarray]:
    """The change of each point from a picture to the next, by setting."""
    return {setting: change(*(np.asarray(open_picture(folder, name, setting, SETTINGS)) for name in (before, after))) for setting in SETTINGS}


def count_flicker(steps: list[dict[str, np.ndarray]]) -> dict[str, tuple[float, float]]:
    """By setting, in % of the points: those that change clearly from a picture to the next, and those that change clearly more than in 4x."""
    return {setting: (float(np.mean([(step[setting] > CLEAR).mean() for step in steps]) * 100), float(np.mean([(step[setting] - step["4x"] > CLEAR).mean() for step in steps]) * 100)) for setting in SETTINGS}


def draw_steps(game: Path, folder: Path, poses: list, name: str, moments: list[float]) -> Iterator[dict[str, np.ndarray]]:
    """The change of each point of the whole picture during a sixtieth of a second, at each moment."""
    folder = folder / f"{name}_pas"
    for first in range(0, len(moments), 10):  # ten by ten: a whole picture takes 11 MB
        folder.mkdir()
        some = moments[first:first + 10]
        pictures = [place_at(poses, at_s + i / 60) | {"nom": f"{at_s:.2f}_{i}", "morceau": None, "reglages": list(SETTINGS)} for at_s in some for i in range(2)]
        draw(game, screen=SCREENS[name], pictures=pictures, settings=SETTINGS, folder=folder)
        for at_s in some:
            yield read_step(folder, f"{at_s:.2f}_0", f"{at_s:.2f}_1")
        shutil.rmtree(folder)


def follow_way(game: Path, folder: Path, poses: list, name: str) -> tuple[dict[str, tuple[float, float]], str]:
    """The flicker on whole pictures all along the play, and the piece where FXAA has the most beyond 4x during the time of the film."""
    moments = [WAY["de"] + i * WAY["pas"] for i in range(int((WAY["a"] - WAY["de"]) / WAY["pas"]) + 1)]
    side = WORST[name]["morceau"][2]
    counts, sums = [], []
    for step in draw_steps(game, folder, poses, name, moments):
        counts.append(count_flicker([step]))
        total = np.pad((step["fxaa"] - step["4x"] > CLEAR).cumsum(0).cumsum(1), ((1, 0), (1, 0)))
        sums.append(total[side::BLOCK, side::BLOCK] - total[side::BLOCK, :-side:BLOCK] - total[:-side:BLOCK, side::BLOCK] + total[:-side:BLOCK, :-side:BLOCK])
    length = int(WORST["duree"] / WAY["pas"]) + 1
    films = [sum(sums[i:i + length]) / length for i in range(len(sums) - length + 1)]
    best = sorted(range(len(films)), key=lambda i: -films[i].max())[:6]
    found = []
    for i in best:
        y, x = np.unravel_index(films[i].argmax(), films[i].shape)
        found.append(f"t={moments[i]:.2f} morceau=[{x * BLOCK}, {y * BLOCK}, {side}, {side}] {films[i].max() / side ** 2 * 100:.2f} %")
    return {setting: tuple(float(np.mean([count[setting][k] for count in counts])) for k in range(2)) for setting in SETTINGS}, " ; ".join(found)


def make_film(target: Path, images: Iterator[Image.Image]) -> None:
    program = None
    for image in images:
        program = program or subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{image.width}x{image.height}", "-r", "60", "-i", "-", "-c:v", "libx264", "-crf", "18", "-preset", "fast",
                                               "-threads", "2", "-pix_fmt", "yuv420p", "-movflags", "+faststart", str(target)], stdin=subprocess.PIPE)
        program.stdin.write(image.tobytes())
    program.stdin.close()
    if program.wait():
        raise SystemExit("ffmpeg a échoué")


def enlarge(folder: Path, word: str, setting: str, screen: str) -> Image.Image:
    """Each point drawn as a square of 2: the film then keeps the colours of every point."""
    image = open_picture(folder, word, setting, SETTINGS)
    image = image.resize((image.width * 2, image.height * 2), Image.Resampling.NEAREST)
    write_label(image, f"{SETTINGS[setting]['titre']}, {SCREENS[screen]['page']}")
    return image


def put_side_by_side(images: list[Image.Image], gap: int = 8) -> Image.Image:
    sheet = Image.new("RGB", (sum(image.width + gap for image in images) - gap, images[0].height), "white")
    for i, image in enumerate(images):
        sheet.paste(image, (i * (image.width + gap), 0))
    return sheet


def write_label(image: Image.Image, text: str) -> None:
    ImageDraw.Draw(image).text((16, 12), text, fill="white", stroke_width=3, stroke_fill="black", font=ImageFont.truetype("DejaVuSans.ttf", 30))


def report(card: dict | None, wholes: dict[str, dict], flickers: dict[str, dict[str, dict]]) -> str:
    """Numbers, for the page."""
    lines = []
    if card:
        lines.append("MIRE : carré blanc penché sur noir, les gris trouvés sur ses bords")
        for setting, image in card.items():
            levels, counts = np.unique(np.asarray(image)[:, :, 0], return_counts=True)
            lines.append(f"  {(SETTINGS | PROOF)[setting]['titre']:26} {len(levels)} niveaux : " + ", ".join(f"{level} ({count} points)" for level, count in zip(levels, counts)))
        lines.append(f"  le 4x fait par points et le vrai 4x : {measure(card['4x'], card['4x_points'])[0]:.3f} % de points différents")
    for name, whole in wholes.items():
        lines.append(f"{SCREENS[name]['page']} : part des points qui changent de plus de {CLEAR} niveaux sur 255 (et écart moyen), face au vrai 4x")
        others = [setting for setting in (SETTINGS | PROOF) if setting != "4x" and (0, setting) in whole]
        lines.append(" " * 28 + "".join(f"{setting:>18}" for setting in others))
        for i, place in enumerate(PLACES):
            for title, crop in ((place["titre"], True), ("   image entière", False)):
                cells = []
                for setting in others:
                    a, b = whole[i, "4x"], whole[i, setting]
                    share, mean = measure(cut(a, place[name]), cut(b, place[name])) if crop else measure(a, b)
                    cells.append(f"{share:9.2f} % ({mean:4.2f})")
                lines.append(f"  {title:26}" + "".join(f"{cell:>18}" for cell in cells))
        if "temoin" in whole:
            lines.append(f"  témoin, la même image refaite par un autre programme : {measure(whole[0, '4x'], whole['temoin'])[1]:.4f} niveau d'écart moyen")
    for name, flicker in flickers.items():
        if not flicker:
            continue
        lines.append(f"{SCREENS[name]['page']}, scintillement : part des points qui changent de plus de {CLEAR} niveaux d'une image à la suivante (et part de ceux qui changent de plus de {CLEAR} niveaux de plus que dans le 4x)")
        lines.append(" " * 28 + "".join(f"{setting:>20}" for setting in SETTINGS))
        for title, counts in flicker.items():
            lines.append(f"  {title:26}" + "".join(f"{f'{counts[setting][0]:6.2f} % ({counts[setting][1]:5.2f} %)':>20}" for setting in SETTINGS))
    return "\n".join(lines) + "\n"


def look(game: Path, folder: Path, poses: list, moments: list[float], target: Path) -> None:
    for name, screen in SCREENS.items():
        small = {"taille": tuple(side // 3 for side in screen["taille"]), "densite": screen["densite"] / 3}
        pictures = [place_at(poses, at_s) | {"nom": f"{at_s:06.2f}", "morceau": None, "reglages": ["4x"]} for at_s in moments]
        draw(game, screen=small, pictures=pictures, settings={"4x": SETTINGS["4x"]}, folder=folder)
        images = [open_picture(folder, picture["nom"], "4x", SETTINGS) for picture in pictures]
        columns = 6 if name == "habituel" else 3
        width, height = images[0].size
        sheet = Image.new("RGB", (columns * (width + 4), -(-len(images) // columns) * (height + 4)), "white")
        for i, image in enumerate(images):
            ImageDraw.Draw(image).text((6, 6), f"{moments[i]:.2f}", fill="red", font=ImageFont.truetype("DejaVuSans.ttf", 22))
            sheet.paste(image, (i % columns * (width + 4), i // columns * (height + 4)))
        sheet.save(target / f"voir_{name}.png")


def main() -> None:
    global PROGRAMS
    options = dict(argument.split("=", 1) for argument in sys.argv[1:])
    PROGRAMS = int(options.get("programmes", PROGRAMS))
    began = time.monotonic()
    with tempfile.TemporaryDirectory() as temporary:
        folder = Path(temporary)
        game, poses = open_game(folder, options.get("jeu")), make_poses()
        if "voir" in options:
            look(game, folder, poses, [float(word) for word in options["voir"].split(",")], Path(options.get("sortie", "/tmp")))
            return
        without = [word for word in options.get("sans", "").split(",") if word]
        target = Path(options.get("sortie", OUT))
        target.mkdir(parents=True, exist_ok=True)
        card = None if "preuve" in without else draw_card(folder, game)
        wholes, flickers = {}, {}
        for name in [options["ecran"]] if "ecran" in options else SCREENS:
            whole, films = draw_screen(game, folder, poses, name, without=without)
            print(f"{name} dessiné, {time.monotonic() - began:.0f} s", flush=True)
            wholes[name], flickers[name] = whole, {}
            for film, title in (("film", "film, 2 s"), ("pire", "pire endroit, 2 s")):
                if film in films:
                    flickers[name][title] = count_flicker([read_step(folder / name, *pair) for pair in zip(films[film], films[film][1:])])
            if "vent" not in without:
                flickers[name]["arrêté, vent, entière"] = count_flicker(list(draw_steps(game, folder, poses, name, STILL)))
            if "trajet" not in without:
                flickers[name]["tout le trajet, entière"], worst = follow_way(game, folder, poses, name)
                print(f"{name}, pires endroits du FXAA : {worst}\n{time.monotonic() - began:.0f} s", flush=True)
            make_sheet(whole, name).save(target / f"planche_{name}.png", optimize=True)
            with ThreadPoolExecutor(3) as pool:
                jobs = [pool.submit(whole[WHOLE, setting].save, target / f"entiere_{name}_{setting}.webp", lossless=True) for setting in SETTINGS]
                if films:
                    jobs += [pool.submit(make_film, target / f"video_{name}_{setting}.mp4", map(partial(enlarge, folder / name, setting=setting, screen=name), films["film"])) for setting in SETTINGS]
                    jobs.append(pool.submit(make_film, target / f"cote_a_cote_{name}_4x_fxaa.mp4", (put_side_by_side([enlarge(folder / name, word, setting, name) for setting in ("4x", "fxaa")]) for word in films["pire"][:WORST[name]["montre"]])))
                if "garder" in options:
                    jobs += [pool.submit(image.save, Path(options["garder"]) / f"{name}_{key[0]}_{key[1]}.png") for key, image in whole.items() if key != "temoin"]
                for job in jobs:
                    job.result()
        text = report(card, wholes, flickers)
        if not without and len(wholes) == len(SCREENS):
            (target / "mesures.txt").write_text(text)
        print(text)
    print(f"{time.monotonic() - began:.0f} s")


if __name__ == "__main__":
    main()
