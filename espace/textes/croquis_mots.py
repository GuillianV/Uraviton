"""Puts the words of M183 in a copy of the sketch of ux (espace/ux/parcours/amis.gd), to see them in their place.

python3 espace/textes/croquis_mots.py COPIE/espace/ux/parcours/amis.gd
"""
import sys
from pathlib import Path

GUEST = 'await _show_paper("invite", "Retrouve tes amis", "", [], "invite_amis")'
CHANGES = [
    ('"Tu gardes toute ta progression"', '"Avec un compte, tu gardes ta progression"'),
    ('"nom": "C\'est moi"', '"nom": "Valider"'),
    ('"Le code de ton ami" if kind == "code" else "Ton pseudo"', '"Le code de ton ami" if kind == "code" else "Choisis ton pseudo" if kind == "nom" else "Ton pseudo"'),
    ('"Supprimer %s ?" % value', '"Supprimer ton compte ?"'),
    ('["Tout part, pour toujours :", "ton pseudo, ton code, tes amis,", "tes temps et tes hauts faits."]',
     '["Tu perds pour toujours ton pseudo,", "ton code, tes amis, tes temps,", "tes hauts faits et tes Uravis."]'),
    ("Personne pour l'instant", "Donne ton code à un ami"),
    ("ou un parent est d'accord", "ou un parent est d’accord"),
    ('"Aucun joueur avec ce code"', '"Aucun joueur n’a ce code"'),
    ("Compare tes temps avec tes amis", "Vois ta place parmi tes amis"),
    ("Compare tes temps avec tout le monde", "Vois ta place parmi tous les joueurs"),
    (GUEST, "\n\t".join([
        GUEST.replace("Retrouve", "Ajoute"),
        'await _show_paper("invite", "Classement mondial", "", [], "invite_monde")',
        'await _show_paper("nom", "Bi", "Il faut 3 à 12 lettres ou chiffres", [], "nom_court")',
        'await _show_paper("code", "KRT 7PM", "Ta liste ou la sienne a déjà 100 amis", [], "code_plein")',
        'await _show_paper("code", "KRT 7PM", "Trop d’essais. Réessaie dans une heure.", [], "code_trop")'])),
]

path = Path(sys.argv[1])
sketch = path.read_text()
for old, new in CHANGES:
    if old not in sketch:
        sys.exit(f"pas dans le croquis : {old}")
    sketch = sketch.replace(old, new)
path.write_text(sketch)
