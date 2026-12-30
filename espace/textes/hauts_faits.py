# Writes docs/textes/hauts_faits.json, the texts for the pictures of the feats: python espace/textes/hauts_faits.py
import json
import re
from pathlib import Path

LEVEL = [  # text, best number shown in the detail ("" when there is none)
    ("Finir en moins de 25 s", "0:23,8"),
    ("Finir en moins de 40 s", "0:23,8"),
    ("Finir en moins de 1 min 30 s", "0:23,8"),
    ("Finir en moins de 50 s malgré une chute", "0:23,8"),
    ("Finir sans toucher un seul mur", ""),
    ("Finir sans faire de saut", ""),
    ("Finir en poussant moins de 10 fois", "8 poussées"),
    ("Finir sans rouler sur l’herbe", ""),
    ("Finir sans rouler sur le sable", ""),
    ("Finir avec l’Uravi rouge", ""),
    ("Traverser le pont sans toucher les bords", ""),
    ("Sauter par-dessus la rivière", ""),
    ("Traverser le lac en un seul saut", ""),
    ("Sauter de la falaise jusqu’au pont", ""),
    ("Passer sous le pont", ""),
    ("Passer entre les deux grands sapins", ""),
    ("Passer dans les 4 anneaux", ""),
    ("Passer derrière la cascade", ""),
    ("Monter sur le plus haut rocher", ""),
    ("Monter sur le toit de la cabane", ""),
    ("Rester 5 s sur le toit du moulin", "7,2 s"),
    ("Rouler 10 s sur le haut d’un mur", "11,4 s"),
    ("Descendre l’escalier sans toucher un mur", ""),
    ("Faire 3 fois le tour du puits", "4 tours"),
    ("Faire tomber les 6 quilles", ""),
    ("Renverser 10 tonneaux avant l’arrivée", "12 tonneaux"),
    ("Pousser un tonneau jusqu’à l’arrivée", ""),
    ("Toucher les 3 cloches avant l’arrivée", ""),
    ("Rouler sur les 8 dalles rouges", ""),
]
ANYWHERE = [
    ("Finir 10 niveaux", ""),
    ("Finir 5 niveaux de suite sans tomber", "6 niveaux"),
    ("Finir 100 parties", ""),
    ("Finir deux fois avec le même temps", ""),
    ("Finir avec 5 Uravis différents", ""),
    ("Battre ton record de moins de 0,1 s", ""),
    ("Battre ton record dans 5 niveaux", ""),
    ("Recommencer 10 fois le même niveau", ""),
    ("Faire 3 sauts en moins de 10 s", "5 sauts"),
    ("Toucher 4 murs pendant un seul saut", "5 murs"),
    ("Renverser 100 tonneaux en tout", ""),
    ("Tomber 100 fois en tout", ""),
    ("Rouler 10 km en tout", ""),
    ("Jouer un 29 février", ""),
]
LEVELS = ["Le jardin", "La plage", "Le port", "Le phare", "La forêt", "La rivière", "Le moulin", "La carrière", "Le village", "Le marais",
          "La falaise", "Le verger", "Le volcan", "La grotte", "Le désert", "La cascade", "Le château", "La ferme", "Le glacier", "Les dunes",
          "Le canyon", "La mine", "Le vignoble", "Les rizières", "Le barrage", "La bambouseraie", "Les ruines", "Le col enneigé", "La baie", "Le sommet"]
COUNTS = [24, 12, 27, 19, 8, 22, 16, 25, 20, 29, 14, 23, 18, 26, 10, 21, 17, 28, 15, 24, 19, 11, 25, 20, 22, 13, 27, 18, 21]  # the last level takes the rest, up to 600
DAYS = ["Aujourd’hui", "Hier", "28 décembre", "1er décembre", "17 novembre", "3 août", "22 septembre 2025"]


def keep_together(text):
    """No line may end between a number and its unit, nor inside « le plus haut »."""
    return re.sub(r"(?<=\d) (?=(s|min|km)\b)|(?<=\ble) (?=plus\b)|(?<=\bplus) (?=haut\b)", "\u00a0", text)


def make(prefix, rows):
    return [{"id": f"{prefix}{i + 1}", "text": keep_together(text), "best": best, "example": True} for i, (text, best) in enumerate(rows)]


level, anywhere = make("level_", LEVEL), make("any_", ANYWHERE)
counts = COUNTS + [600 - len(anywhere) - sum(COUNTS)]
assert len(LEVELS) == len(counts) == 30 and 0 < counts[-1] <= len(level), counts
groups = [{"group": "group_anywhere", "feats": [feat["id"] for feat in anywhere]}]
for i, (name, count) in enumerate(zip(LEVELS, counts)):
    groups.append({"group": name, "feats": [level[(i * 7 + j) % len(level)]["id"] for j in range(count)]})
data = {
    "words": {"feats_title": "Tes hauts faits", "group_anywhere": "N’importe quel niveau", "detail_best": "Ton record", "detail_ball": "Uravi débloqué", "back": "Retour"},
    "max_characters": 40,
    "days": DAYS,
    "levels": [{"text": name, "example": i > 0} for i, name in enumerate(LEVELS)],
    "real_secret": [
        {"id": "arrivee", "group": "group_anywhere", "text": "Finir un niveau", "best": "", "ball": "jaune"},
        {"id": "mat_en_vol", "group": "group_anywhere", "text": "Toucher le mât d’arrivée en plein saut", "best": "", "ball": "ballon"},
        {"id": "mur", "group": "group_anywhere", "text": "Sauter un mur et retomber sur le chemin", "best": "", "ball": "agate"},
        {"id": "minute", "group": "Le jardin", "text": "Finir en moins d’une minute", "best": "0:51,8", "ball": "bleue"},
        {"id": "sans_chute", "group": "Le jardin", "text": "Finir sans tomber", "best": "", "ball": "pasteque"},
    ],
    "examples_level": level,
    "examples_anywhere": anywhere,
    "list_5": [{"group": "group_anywhere", "feats": ["any_9", "any_12"]}, {"group": "Le jardin", "feats": ["level_2", "level_5", "level_19"]}],
    "list_600": groups,
    "details": [
        {"feat": "level_2", "level": "Le jardin", "day": "28 décembre", "best": "0:23,8", "ball": "jaune"},
        {"feat": "level_19", "level": "Le jardin", "day": "Hier", "best": "", "ball": ""},
        {"feat": "any_9", "level": "La cascade", "day": "22 septembre 2025", "best": "5 sauts", "ball": ""},
        {"feat": "any_12", "level": "La bambouseraie", "day": "1er décembre", "best": "", "ball": "jaune"},
    ],
}
texts = [feat["text"] for feat in level + anywhere]
assert len(set(texts)) == len(texts) and sum(len(group["feats"]) for group in groups) == 600
assert all(len(set(group["feats"])) == len(group["feats"]) for group in groups)
assert max(map(len, texts + [feat["text"] for feat in data["real_secret"]])) <= data["max_characters"]
Path("docs/textes/hauts_faits.json").write_text(json.dumps(data, ensure_ascii=False, indent="\t") + "\n")
print(len(texts), "exemples ;", counts, "; le plus long :", max(map(len, texts)))
