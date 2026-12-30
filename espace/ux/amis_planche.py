"""The two boards of the accounts and the friends (M171, M175, M177, M178, M182), at the size of the phone.

python3 -I espace/ux/amis_planche.py /tmp/m171 docs/ux/comptes_amis
"""
import sys

from PIL import Image

GROUPS = [["connexion", "connexion_records", "nom"], ["neuf", "ile"], ["invite_amis", "carte_invite_amis", "carte_invite_monde", "invite_compte"], ["amis_vide", "code", "code_inconnu", "amis", "copie", "retirer"],
          ["carte_toi", "carte_amis", "carte_monde", "carte_seul"], ["roue", "compte", "pseudo", "supprimer"]]  # each one begins a line
GAP = 24

photos, out = sys.argv[1:3]
for name, size, columns in (("360", (360, 614), 4), ("932", (932, 476), 2)):
    if name == "932":
        size = (699, 357)
    lines = [group[i:i + columns] for group in GROUPS for i in range(0, len(group), columns)]
    board = Image.new("RGB", (columns * (size[0] + GAP) + GAP, len(lines) * (size[1] + GAP) + GAP), "white")
    for row, line in enumerate(lines):
        for column, state in enumerate(line):
            picture = Image.open(f"{photos}/{name}/{state}.png").convert("RGB").resize(size, Image.LANCZOS)
            board.paste(picture, (GAP + column * (size[0] + GAP), GAP + row * (size[1] + GAP)))
    board.save(f"{out}_{name}.jpg", quality=88)
    print(f"{out}_{name}.jpg", board.size)
