"""Every joint of the walls, before and after, from the same places: docs/developpeur/raccords/. 3 minutes.
python espace/developpeur2/raccords/planche.py                      # before = the commit before M135, after = jeu/ as it is
python espace/developpeur2/raccords/planche.py avant=COMMIT niveau=res://niveaux/x.json sortie=/tmp/x montrer=26a,30a
After a change in the walls, first bake the picture of the path again:
godot --headless --path jeu --script "$PWD/espace/developpeur2/raccords/chemin.gd" -- "$PWD/jeu/art/ile_vivante/chemin.res"
"""
import json
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
GIVEN = dict(argument.split("=", 1) for argument in sys.argv[1:])
SHOWN = "26a,30a,02a,02b,10b,41a,48b,58a"  # the sheet to show him: first the two places where he said it
SIZE = 280
JOINTS_A_SHEET = 22
HEAD = 34
FONT = "DejaVuSans.ttf"  # the font inside PIL has no "è"


def take(folder: Path, name: str) -> list:
    game = folder / name / "jeu"
    if name == "avant":
        game.parent.mkdir()
        archive = subprocess.run(["git", "archive", GIVEN.get("avant", "a408670"), "jeu"], cwd=ROOT, capture_output=True, check=True).stdout
        subprocess.run(["tar", "-x", "-C", str(game.parent)], input=archive, check=True)
    else:
        shutil.copytree(ROOT / "jeu", game)
    (game / "raccords").mkdir()
    for file in ("raccords.gd", "raccords.tscn"):
        shutil.copy(HERE / file, game / "raccords")
    subprocess.run(["godot", "--headless", "--path", str(game), "--import"], capture_output=True, timeout=600, check=False)
    pictures = folder / f"images_{name}"
    pictures.mkdir()
    done = subprocess.run(["xvfb-run", "-a", "-s", "-screen 0 800x800x24", "godot", "--path", str(game), "--rendering-method", "gl_compatibility", "--resolution", "480x480", "res://raccords/raccords.tscn", "--", f"dossier={pictures}", f"niveau={GIVEN.get('niveau', 'res://niveaux/tutoriel.json')}"], capture_output=True, text=True, timeout=1500, check=False)
    if "SCRIPT ERROR" in done.stdout + done.stderr:
        raise SystemExit((done.stdout + done.stderr)[-2000:])
    return json.loads((pictures / "liste.json").read_text())


def draw(folder: Path, views: list[str], columns: int, size: int, file: Path) -> None:
    """A pair for each view: before on the left, after on the right."""
    gap = 10
    wide = 2 * size + gap
    sheet = Image.new("RGB", (columns * wide - gap, HEAD + -(-len(views) // columns) * (size + gap) - gap), "white")
    pen = ImageDraw.Draw(sheet)
    for column in range(columns):
        for k, word in enumerate(("avant", "après")):
            pen.text((column * wide + k * size + size / 2, HEAD / 2), word, fill="black", font=ImageFont.truetype(FONT, 22), anchor="mm")
    for i, view in enumerate(views):
        x, y = i % columns * wide, HEAD + i // columns * (size + gap)
        for k, name in enumerate(("avant", "apres")):
            sheet.paste(Image.open(folder / f"images_{name}" / f"{view}.png").convert("RGB").resize((size, size), Image.LANCZOS), (x + k * size, y))
        pen.text((x + 6, y + 4), view, fill="white", stroke_width=2, stroke_fill="black", font_size=18)
    sheet.save(file, quality=80)


def main() -> None:
    out = Path(GIVEN.get("sortie", ROOT / "docs/developpeur/raccords"))
    out.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as name:
        folder = Path(name)
        with ThreadPoolExecutor(2) as pool:
            before, after = pool.map(lambda one: take(folder, one), ("avant", "apres"))
        if [(row["x"], row["z"]) for row in before] != [(row["x"], row["z"]) for row in after]:
            raise SystemExit("les raccords ne sont plus aux mêmes endroits : le tracé a changé entre les deux")
        numbers = [row["n"] for row in after]
        for old in out.glob("planche_*.jpg"):
            old.unlink()
        for part, first in enumerate(range(0, len(numbers), JOINTS_A_SHEET)):
            draw(folder, [f"{n:02d}{way}" for n in numbers[first:first + JOINTS_A_SHEET] for way in "ab"], 4, SIZE, out / f"planche_{part + 1}.jpg")
        views = [view for view in GIVEN.get("montrer", SHOWN).split(",") if (folder / "images_apres" / f"{view}.png").exists()]
        draw(folder, views, 1, 480, out / "a_montrer.jpg")
        print(f"{len(numbers)} raccords, deux vues chacun : {out}")


if __name__ == "__main__":
    main()
