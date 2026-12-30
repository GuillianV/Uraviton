"""The two boards of the accounts and the friends (M171), at the size of the phone.

python3 -I espace/ux/amis_planche.py /tmp/m171 docs/ux/comptes_amis
"""
import sys

from PIL import Image

STATES = ["connexion", "nom", "neuf", "ile", "amis_vide", "code", "code_inconnu", "amis",
          "carte_toi", "carte_amis", "carte_monde", "carte_seul"]
GAP = 24

photos, out = sys.argv[1:3]
for name, size, columns in (("360", (360, 614), 4), ("932", (932, 476), 3)):
    if name == "932":
        size = (699, 357)
    rows = -(-len(STATES) // columns)
    board = Image.new("RGB", (columns * (size[0] + GAP) + GAP, rows * (size[1] + GAP) + GAP), "white")
    for i, state in enumerate(STATES):
        picture = Image.open(f"{photos}/{name}/{state}.png").convert("RGB").resize(size, Image.LANCZOS)
        board.paste(picture, (GAP + i % columns * (size[0] + GAP), GAP + i // columns * (size[1] + GAP)))
    board.save(f"{out}_{name}.jpg", quality=88)
    print(f"{out}_{name}.jpg", board.size)
