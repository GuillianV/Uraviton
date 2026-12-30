# Writes docs/textes/hauts_faits.json, the texts for the pictures of the feats: python espace/textes/hauts_faits.py
# Only things that are in the game (M131). An id never changes its phrase: a phrase that goes takes its id with it, a new one takes the next number.
# The order of the rows is the order of the lists (M139): one kind after the other, and in a kind from the easiest to the hardest.
import json
import re
from pathlib import Path

LEVEL = [  # id, thing to draw, text, best number shown in the detail ("" when there is none)
    (3, "chrono", "Finir en moins de 1 min 30 s", "1:12,4"),
    (30, "chrono", "Finir en moins de 50 s", "0:47,6"),
    (2, "chrono", "Finir en moins de 40 s", "0:38,2"),
    (1, "chrono", "Finir en moins de 25 s", "0:23,8"),
    (31, "chrono", "Finir entre 38 s et 39 s", ""),
    (32, "chrono", "Battre ton record 3 fois de suite", ""),
    (34, "mat", "Toucher le mur du fond avant le mât", ""),
    (33, "mat", "Faire 3 tours du mât sans le toucher", "4 tours"),
    (35, "mur", "Toucher 10 murs avant l’arrivée", "12 murs"),
    (36, "mur", "Toucher 20 murs avant l’arrivée", "23 murs"),
    (37, "mur", "Toucher 3 murs en moins de 2 s", "4 murs"),
    (5, "mur", "Finir sans toucher un seul mur", ""),
    (38, "bloc", "Toucher les deux blocs de pierre", ""),
    (39, "bloc", "Passer entre les blocs sans les toucher", ""),
    (40, "trou", "Sauter un trou sans toucher l’écran", ""),
    (43, "tremplin", "Sauter 4 tremplins dans la même partie", ""),
    (42, "tremplin", "Faire demi-tour sur un tremplin", ""),
    (45, "montee", "S’arrêter en haut de la grande montée", ""),
    (44, "montee", "Passer la grande montée en moins de 3 s", "2,4 s"),
    (46, "descente", "Passer une descente sans pousser", ""),
    (47, "virage", "Passer 3 virages sans toucher un mur", "5 virages"),
    (49, "etroit", "S’arrêter sur le chemin étroit", ""),
    (48, "etroit", "Passer le chemin étroit en moins de 2 s", "1,6 s"),
    (51, "raccourci", "Finir sans prendre le raccourci", ""),
    (50, "raccourci", "Finir par le raccourci", ""),
    (52, "uravi", "Finir avec l’Uravi jaune", ""),
    (55, "doigt", "Rouler 3 s sans toucher l’écran", "4,1 s"),
    (53, "doigt", "Finir en moins de 80 poussées", "68 poussées"),
    (54, "doigt", "Finir en moins de 60 poussées", "57 poussées"),
    (56, "chute", "Tomber 3 fois dans la même partie", "5 chutes"),
    (57, "distance", "Rouler 500 m avant l’arrivée", "612 m"),
]
ANYWHERE = [
    (7, "chrono", "Battre ton record dans 5 niveaux", ""),
    (6, "chrono", "Battre ton record de moins de 0,1 s", ""),
    (4, "chrono", "Finir deux fois avec le même temps", ""),
    (15, "mur", "Toucher 1 000 murs en tout", ""),
    (9, "trou", "Faire 3 sauts en moins de 10 s", "5 sauts"),
    (16, "trou", "Sauter 500 trous en tout", ""),
    (17, "virage", "Passer 1 000 virages en tout", ""),
    (5, "uravi", "Finir avec 5 Uravis différents", ""),
    (18, "doigt", "Pousser 10 000 fois en tout", ""),
    (12, "chute", "Tomber 100 fois en tout", ""),
    (13, "distance", "Rouler 10 km en tout", ""),
    (20, "calendrier", "Jouer 7 jours différents", ""),
    (14, "calendrier", "Jouer un 29 février", ""),
]
# Hidden feats are about a time, a fall, a wall, the mast and a long jump: nothing near them may be written.
NOT_IN_GARDEN = {1, 2, 3, 30, 31}  # a time to beat in Le jardin tells the real one
NOT_IN_GAME = r"cloche|quille|tonneau|moulin|puits|anneau|cascade|sable|toit|pont|rivière|lac|falaise|sapin|rocher|escalier|dalle|cabane|planche"
TOO_NEAR = r"sans tomber|minute|sans chute|plein saut|en l’air|par-dessus|retomber|(saut|sauter) de |mètres|un niveau"
LEVELS = ["Le jardin", "La plage", "Le port", "Le phare", "La forêt", "La rivière", "Le moulin", "La carrière", "Le village", "Le marais",
          "La falaise", "Le verger", "Le volcan", "La grotte", "Le désert", "La cascade", "Le château", "La ferme", "Le glacier", "Les dunes",
          "Le canyon", "La mine", "Le vignoble", "Les rizières", "Le barrage", "La bambouseraie", "Les ruines", "Le col enneigé", "La baie", "Le sommet"]
COUNTS = [26, 12, 27, 19, 8, 22, 16, 25, 20, 29, 14, 23, 18, 26, 10, 21, 17, 28, 15, 24, 19, 11, 25, 20, 22, 13, 27, 18, 21]  # the last level takes the rest, up to 600
DAYS = ["Aujourd’hui", "Hier", "28 décembre", "1er décembre", "17 novembre", "3 août", "22 septembre 2025"]


def keep_together(text):
    """No line may end between a number and its unit, nor inside a number."""
    return re.sub(r"(?<=\d) (?=(s|min|km|m)\b|\d{3}\b)", "\u00a0", text)


def make(prefix, rows):
    return [{"id": f"{prefix}{number}", "thing": thing, "text": keep_together(text), "best": best, "example": True} for number, thing, text, best in rows]


level, anywhere = make("level_", LEVEL), make("any_", ANYWHERE)
counts = COUNTS + [600 - len(anywhere) - sum(COUNTS)]
assert len(LEVELS) == len(counts) == 30 and 0 < counts[-1] <= len(level), counts
groups = [{"group": "group_anywhere", "feats": [feat["id"] for feat in anywhere]}]
for i, (name, count) in enumerate(zip(LEVELS, counts)):
    allowed = [feat["id"] for row, feat in zip(LEVEL, level) if i > 0 or row[0] not in NOT_IN_GARDEN]
    groups.append({"group": name, "feats": sorted((allowed[(i * 7 + j * 5) % len(allowed)] for j in range(count)), key=allowed.index)})  # a step of 5: a short list has all kinds
data = {
    "words": {"feats_title": "Tes hauts faits", "group_anywhere": "N’importe quel niveau", "detail_best": "Ton record", "detail_ball": "Uravi débloqué", "back": "Retour", "place_book": "Tes hauts faits"},
    "max_characters": 40,
    "days": DAYS,
    "levels": [{"text": name, "example": i > 0} for i, name in enumerate(LEVELS)],
    "real_secret": [
        {"id": "arrivee", "group": "group_anywhere", "text": "Finir un niveau", "best": "", "ball": "jaune"},
        {"id": "mat_en_vol", "group": "group_anywhere", "text": "Toucher le mât d’arrivée en plein saut", "best": "", "ball": "ballon"},
        {"id": "mur", "group": "group_anywhere", "text": "Sauter un mur et retomber sur le chemin", "best": "", "ball": "agate"},
        {"id": "minute", "group": "Le jardin", "text": "Finir en moins d’une minute", "best": "0:51,8", "ball": "bleue"},
        {"id": "sans_chute", "group": "Le jardin", "text": "Finir sans tomber", "best": "", "ball": "pasteque"},
        {"id": "grand_vol", "group": "group_anywhere", "text": "Faire un saut de plus de 40 mètres", "best": "", "ball": "galet"},
    ],
    "examples_level": level,
    "examples_anywhere": anywhere,
    "list_5": [{"group": "group_anywhere", "feats": ["any_9", "any_12"]}, {"group": "Le jardin", "feats": ["level_33", "level_5", "level_53"]}],
    "list_600": groups,
    "details": [
        {"feat": "level_53", "level": "Le jardin", "day": "28 décembre", "best": "68 poussées", "ball": "jaune"},
        {"feat": "level_38", "level": "Le jardin", "day": "Hier", "best": "", "ball": ""},
        {"feat": "any_9", "level": "La cascade", "day": "22 septembre 2025", "best": "5 sauts", "ball": ""},
        {"feat": "any_12", "level": "La bambouseraie", "day": "1er décembre", "best": "", "ball": "jaune"},
    ],
}
texts = [feat["text"] for feat in level + anywhere]
assert len(set(texts)) == len(texts) and sum(len(group["feats"]) for group in groups) == 600
assert all(len(set(group["feats"])) == len(group["feats"]) for group in groups)
assert not [text for text in texts if re.search(NOT_IN_GAME + "|" + TOO_NEAR, text, re.I)]
order = [feat["id"] for feat in anywhere + level]
assert all(group["feats"] == sorted(group["feats"], key=order.index) for group in data["list_5"] + groups)
assert {detail["feat"] for detail in data["details"][:2]} <= set(groups[1]["feats"])  # both are of Le jardin
assert {detail["ball"] for detail in data["details"]} <= {"", "jaune"}  # the others are the gifts of hidden feats
assert max(map(len, texts + [feat["text"] for feat in data["real_secret"]])) <= data["max_characters"]
Path("docs/textes/hauts_faits.json").write_text(json.dumps(data, ensure_ascii=False, indent="\t") + "\n")
print(len(texts), "exemples ;", counts, "; le plus long :", max(map(len, texts)))
