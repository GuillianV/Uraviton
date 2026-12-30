# Puts together docs/artiste/hauts_faits/planche.jpg: what the feats would look like on the island. Every name on it is invented; nothing of it is in the game.
# 1080 wide: three times a phone of 360. Texts of 42 at least: 14 on the phone.
# Command line, from the root: python espace/artiste/hauts_faits.py DOSSIER [photos]. photos: takes the pictures again first, a minute and a half.
# Side effects: writes in DOSSIER and docs/artiste/hauts_faits/; with « photos », processes.
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

SHOTS = {
    "ile": ("hauts_faits", "0.9", "vue=ile"),
    "pres": ("hauts_faits", "0.9", "vue=pres"),
    "liste": ("hauts_faits", "0.9", "vue=liste"),
    "cache": ("hauts_faits", "0.9", "vue=cache"),
    "ferme": ("hauts_faits", "0.9", "vue=gagne", "ouvre=0"),
    "demi": ("hauts_faits", "0.9", "vue=gagne", "ouvre=0.5"),
    "plein": ("hauts_faits", "0.9", "vue=gagne", "ouvre=1"),
    "nu": ("hauts_faits", "0.9", "vue=nu"),
    "fin": ("hauts_faits_fin", "1.2", "avant=3"),
}
SIZE = "1080x1842"
PER_POINT = 1080 / 390
WIDTH, SIDE, GAP = 1080, 28, 22
INNER = WIDTH - 2 * SIDE
PAPER, NIGHT, SOFT = "#e9f0e2", "#0d1f38", "#ffffff"
BODY = 44

folder = Path(sys.argv[1])


def take(name: str) -> None:
    scene, instant, *options = SHOTS[name]
    command = [sys.executable, "espace/artiste/regarder.py", str(folder / name), f"res://vitrines/{scene}.tscn", instant, *options]
    subprocess.run(command, check=True, env=os.environ | {"TAILLES": SIZE}, stdout=subprocess.DEVNULL)


def font(size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype("jeu/interface/vegur_gras.otf", size)


class Board:
    def __init__(self) -> None:
        self.image = Image.new("RGB", (WIDTH, 12000), PAPER)
        self.draw = ImageDraw.Draw(self.image)
        self.y = 44

    def write(self, text: str, size: int = BODY, after: int = 26) -> None:
        used = font(size)
        line = ""
        for word in text.split(" "):
            longer = f"{line} {word}".strip()
            if used.getlength(longer) > INNER:
                self._put(line, used)
                line = word
            else:
                line = longer
        self._put(line, used)
        self.y += after

    def _put(self, line: str, used: ImageFont.FreeTypeFont) -> None:
        self.draw.text((SIDE, self.y), line, NIGHT, used)
        self.y += round(used.size * 1.26)

    # Each piece: name of the picture, then left, top, right, bottom in points of a phone 390 wide.
    def show(self, *pieces: tuple[str, int, int, int, int], captions: tuple[str, ...] = (), after: int = 30) -> None:
        width = (INNER - GAP * (len(pieces) - 1)) // len(pieces)
        height = 0
        for i, (name, *box) in enumerate(pieces):
            part = Image.open(folder / name / f"{SIZE}.png").convert("RGB").crop([round(edge * PER_POINT) for edge in box])
            part = part.resize((width, round(width * part.height / part.width)), Image.LANCZOS)
            mask = Image.new("L", (part.width * 2, part.height * 2), 0)
            ImageDraw.Draw(mask).rounded_rectangle((0, 0, mask.width - 1, mask.height - 1), 56, 255)
            left = SIDE + i * (width + GAP)
            self.image.paste(part, (left, self.y), mask.resize(part.size, Image.LANCZOS))
            height = part.height
            if captions:
                self.draw.text((left + width / 2, self.y + height + 10), captions[i], NIGHT, font(42), anchor="ma")
        self.y += height + (66 if captions else 0) + after

    def part(self, title: str) -> None:
        self.y += 30
        self.write(title, 62, 14)


if "photos" in sys.argv[2:]:
    with ThreadPoolExecutor(5) as pool:
        list(pool.map(take, SHOTS))

board = Board()
board.write("Tes hauts faits sur l’île", 84, 6)
board.write("Dessin d’essai, rien n’est dans le jeu. Tous les noms sont inventés.", after=0)

board.part("1. Un arbre par îlot")
board.write("Le petit arbre garde les hauts faits de son îlot. Le grand garde ceux de toute l’île.")
board.show(("ile", 0, 60, 390, 600))

board.part("2. Un arbre de près")
board.write("Une médaille : gagné. Un bourgeon : il en reste un à trouver.")
board.show(("pres", 0, 205, 390, 585))

board.part("3. On touche un arbre")
board.write("Ici 34 hauts faits, 17 gagnés, sur un seul écran. On touche une médaille : son nom s’écrit en bas.")
board.show(("liste", 0, 0, 390, 665))
board.write("On touche un bourgeon : il reste caché, sans nom ni indice.")
board.show(("cache", 0, 556, 390, 662))

board.part("4. On en gagne un")
board.write("Au mât, une carte en haut de l’écran. La feuille du temps ne change pas.")
board.show(("fin", 0, 0, 390, 665))
board.write("De retour sur l’île, son bourgeon s’ouvre.")
board.show(*[(name, 188, 218, 344, 374) for name in ("ferme", "demi", "plein")])

board.part("Ce que je conseille")
board.write("1. Un petit arbre par îlot, 12 places par arbre.", after=8)
board.write("2. Garder les bourgeons : ils ne révèlent rien.", after=8)
board.write("3. La carte au mât, le bourgeon s’ouvre sur l’île.")

board.part("À toi de choisir")
board.write("Les bourgeons laissent compter ce qui manque. Ta première planche ne montrait que les gagnés.")
board.show(*[(name, 22, 185, 374, 485) for name in ("ferme", "nu")], captions=("Avec bourgeons", "Sans"))

target = Path("docs/artiste/hauts_faits/planche.jpg")
target.parent.mkdir(parents=True, exist_ok=True)
whole = board.image.crop((0, 0, WIDTH, board.y + 20))
whole.save(target, quality=86, optimize=True)
print(target, whole.size, target.stat().st_size // 1024, "Ko")
