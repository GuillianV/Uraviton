"""Composes the boards of docs/ux/inventaire.md from photographs of the game: python -I espace/ux/inventaire/planches.py PHOTOS ETATS.png OUT

PHOTOS: the 360x614 folder of espace/ux/parcours.py (three times finer). ETATS: made by etats.py. Boxes are in pixels of the 360 wide phone.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

PHOTOS, STATES, OUT = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
WIDTH, EDGE, GAP = 1120, 20, 22
GROUND, INK, SOFT, MARK = "#e4e6e8", "#222222", "#5c6166", "#c2187a"
DEJAVU = "/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf"
SMALL, BOLD, HEAD = (ImageFont.truetype(DEJAVU % bold, size) for bold, size in (("", 12), ("-Bold", 12), ("-Bold", 17)))
UNIT = 360 / 390
_cache = {}


def cut(name, x0, y0, x1, y1, zoom=1):
    """A piece of a photograph, at its size on the phone, or larger."""
    path = {"etats": STATES, "faits": Path("docs/artiste/hauts_faits/a_montrer.jpg")}.get(name)
    path = path or next(PHOTOS.glob(f"{name}_*.png"))
    if path not in _cache:
        _cache[path] = Image.open(path).convert("RGB")
    piece = _cache[path].crop([round(v * 3) for v in (x0, y0, x1, y1)])
    return piece if zoom == 3 else piece.resize((round((x1 - x0) * zoom), round((y1 - y0) * zoom)), Image.LANCZOS)


def state(x, y, w, h, zoom=1):
    """A button of etats.gd, by its place there, in units."""
    return cut("etats", *(v * UNIT for v in (x - 2, y - 2, x + w + 2, y + h + 2)), zoom)


def swatch(colour, w=92, h=56):
    image = Image.new("RGB", (w, h), colour)
    ImageDraw.Draw(image).rectangle((0, 0, w - 1, h - 1), outline="#9aa0a5")
    return image


def board(name, title, rows):
    """rows: (heading, [(picture, label, stands_out)])."""
    image = Image.new("RGB", (WIDTH, 9000), GROUND)
    pen = ImageDraw.Draw(image)
    pen.text((EDGE, 14), title, INK, HEAD)
    y = 48
    for heading, items in rows:
        pen.line((EDGE, y, WIDTH - EDGE, y), "#b9bec3")
        pen.text((EDGE, y + 7), heading, INK, BOLD)
        y += 32
        x, tall = EDGE, 0
        for picture, label, stands_out in items:
            lines = label.split("\n") + (["◆ détonne"] if stands_out else [])
            wide = max([picture.width] + [round(pen.textlength(line, BOLD if line[:1] == "◆" else SMALL)) for line in lines])
            if x + wide > WIDTH - EDGE and x > EDGE:
                x, y, tall = EDGE, y + tall + GAP, 0
            image.paste(picture, (x, y))
            if stands_out:
                pen.rectangle((x - 3, y - 3, x + picture.width + 2, y + picture.height + 2), outline=MARK, width=2)
            for i, line in enumerate(lines):
                is_mark = line[:1] == "◆"
                pen.text((x, y + picture.height + 6 + 15 * i), line, MARK if is_mark else SOFT, BOLD if is_mark else SMALL)
            tall = max(tall, picture.height + 8 + 15 * len(lines))
            x += wide + GAP
        y += tall + GAP
    image = image.crop((0, 0, WIDTH, y))
    image.save(OUT / f"{name}.png", optimize=True)
    print(name, image.size)


OUT.mkdir(parents=True, exist_ok=True)

board("boutons", "1. Boutons et icônes, taille réelle (360x614)", [
    ("« Jouer » : 2 variantes", [
        (cut("01", 18, 526, 342, 598), "île : pleine largeur, lettres 29, un second mot à droite", False),
        (cut("04", 242, 522, 338, 584), "carte : 92 de large, lettres 22", False)]),
    ("« Recommencer » : 2 variantes", [
        (cut("06", 300, 10, 350, 60), "en jeu : rond, icône seule", False),
        (cut("09", 98, 520, 343, 581), "fin : sombre, icône et mot, lettres 22", False)]),
    ("Le son : 2 variantes, et un bouton qui mène à l'une d'elles", [
        (cut("06", 242, 10, 292, 60), "en jeu, à droite", False),
        (state(68, 72, 52, 52), "en jeu, coupé", False),
        (state(8, 136, 160, 52), "île, après la roue : icône et mot", True),
        (state(180, 136, 160, 52), "île, coupé", True),
        (cut("01", 10, 10, 60, 60), "la roue, fermée", False),
        (cut("02", 10, 10, 60, 60), "la roue, ouverte", False)]),
    ("Revenir, choisir : 1 variante de chaque ; à droite, un mot sans bouton à la place d'un bouton", [
        (cut("09", 12, 518, 86, 604), "« Retour » : rond de 57,\nmot dessous, lettres 15", False),
        (state(8, 200, 266, 64), "atelier, autre Uravi : sombre, lettres 22", False),
        (cut("14", 98, 520, 343, 581), "atelier, Uravi déjà choisi : lettres 22", False)]),
    ("Sous le doigt : 1 seule façon, le jaune ; ouvert : le sombre", [
        (state(128, 8, 52, 52), "rond", False),
        (state(8, 276, 266, 64), "principal", False),
        (state(284, 296, 90, 87), "« Retour » : le rond seul", False),
        (state(68, 8, 52, 52), "ouvert, pas sous le doigt", False)]),
    ("Icônes, grossies trois fois : 4 dans le jeu et la croix du son coupé, 1 jamais affichée. Trait en unités de 390", [
        (state(8, 8, 52, 52, 3), "roue : 5 et 4,5", True),
        (state(8, 72, 52, 52, 3), "son : 3,5", False),
        (state(68, 72, 52, 52, 3), "son coupé : 3,5", False),
        (state(128, 72, 52, 52, 3), "recommencer : 3,5", False),
        (state(298, 200, 62, 62, 3), "île : pleine ; tronc 3,5, vague 3", True),
        (state(188, 72, 52, 52, 3), "réglages : 3, jamais affichée", False)]),
])

board("panneaux", "2. Panneaux, arrondis et traits, taille réelle (360x614)", [
    ("Du papier crème qui porte quelque chose : 3 formes", [
        (cut("18", 0, 490, 360, 614), "carte d'îlot : posée, arrondi 26, bord complet de 2", False),
        (cut("03", 90, 540, 270, 590), "bulle : arrondi 16, bord complet de 2", False),
        (cut("09", 0, 420, 360, 614), "feuille de fin : pleine largeur, coins droits, trait en haut de 2", False),
        (cut("15", 0, 358, 360, 614), "feuille des hauts faits : la même", False),
        (cut("14", 0, 324, 360, 614), "feuille de l'atelier : la même", False)]),
    ("Les coins, grossis trois fois : 4 arrondis (un cinquième, 4, jamais affiché)", [
        (cut("09", 0, 420, 60, 460, 3), "feuille : 0", True),
        (cut("03", 98, 543, 158, 583, 3), "bulle : 16", False),
        (cut("18", 8, 501, 68, 541, 3), "carte : 26", False),
        (cut("02", 64, 10, 124, 50, 3), "bouton : la moitié de sa hauteur", False)]),
    ("Des mots posés sur l'image : 2 façons", [
        (cut("06", 55, 10, 170, 62), "chrono : contour 10", False),
        (cut("13", 60, 236, 156, 262), "nom d'un lieu : contour 7", False),
        (cut("13", 192, 182, 312, 208), "nom d'un lieu : contour 7", False),
        (cut("05", 90, 48, 270, 128), "chargement : contours 10 et 6", False),
        (cut("03", 96, 542, 264, 588), "dans une bulle, sans contour", True)]),
    ("Un rond jaune, ou presque : 4 rôles", [
        (cut("15", 14, 422, 200, 462), "haut fait gagné : étoile, rayon 15", False),
        (cut("18", 22, 558, 240, 586), "rangs : jaune, puis sable ; rayon 10", False),
        (state(128, 8, 52, 52), "bouton sous le doigt", False),
        (cut("15", 128, 140, 230, 230), "sur l'arbre, en relief", True)]),
])

SIZES = [
    (60, "09", (16, 446, 172, 496), "temps de fin"), (46, "05", (96, 50, 264, 98), "titre du chargement"), (38, "06", (55, 14, 166, 58), "chrono"),
    (29, "01", (40, 546, 116, 580), "« Jouer », île"), (28, "15", (14, 384, 180, 414), "titre d'une feuille"), (26, "18", (22, 520, 116, 550), "nom sur la carte"),
    (22, "09", (174, 536, 306, 566), "bouton principal"), (20, "05", (124, 102, 236, 124), "sous le titre du chargement"), (19, "12", (218, 446, 350, 494), "note de fin"),
    (18, "01", (246, 552, 318, 574), "second mot de « Jouer »"), (18, "13", (64, 238, 152, 260), "nom d'un lieu"), (17, "15", (56, 430, 200, 456), "texte courant"),
    (17, "02", (142, 24, 180, 48), "mot « Son »"), (16, "03", (110, 555, 250, 577), "bulle"), (15, "09", (24, 584, 74, 606), "« Retour »"), (13, "18", (24, 560, 90, 584), "chiffre du rang"),
]
board("lettres_couleurs", "3. Lettres et couleurs, taille réelle (360x614)", [
    ("Une seule police, Vegur grasse ; 14 tailles, en unités de 390 (fois 0,92 sur son téléphone)", [
        (cut(photo, *box), f"{size} : {role}", False) for size, photo, box, role in SIZES]),
    ("5 couleurs d'écran vues dans le jeu", [
        (swatch("#0d1f38"), "nuit 0d1f38\nlettres, traits,\nboutons sombres", False), (swatch("#f7edd6"), "crème f7edd6\npapier, boutons,\nlettres sur l'image", False),
        (swatch("#f2b71f"), "jaune f2b71f\nsous le doigt, haut fait,\npremier rang", False), (swatch("#d9c9a3"), "sable d9c9a3\nrangs 2 et 3", False),
        (swatch("#fff6df"), "crème claire fff6df\nl'étoile, et rien d'autre", True)]),
    ("Écrite dans le code, jamais affichée ; et les deux crèmes l'une contre l'autre", [
        (swatch("#e6d8b6"), "sable clair e6d8b6\nune feuille jamais ouverte", False),
        ((lambda a, b: (a.paste(b, (92, 0)), a)[1])(swatch("#f7edd6", 184), swatch("#fff6df")), "f7edd6 | fff6df", False),
        (cut("15", 18, 426, 50, 458, 3), "l'étoile, grossie trois fois", False)]),
])

board("ile", "4. L'île d'accueil : tout y est en relief. Taille réelle, chaque objet sur l'écran où on le voit de plus près", [
    ("L'île entière : premier jour, puis après une partie", [
        (cut("nu_01", 0, 100, 360, 560), "premier jour", False), (cut("nu_18", 0, 80, 360, 540), "ensuite", False)]),
    ("Arbres : 3 modèles, le chêne à 2 tailles", [
        (cut("nu_15", 118, 118, 272, 276), "chêne (chene) : celui des hauts faits", False), (cut("nu_15", 44, 90, 112, 162), "le même, sur l'îlot", False),
        (cut("nu_01", 84, 260, 124, 304), "sapin (sapin_vert)", False), (cut("nu_01", 212, 268, 264, 326), "pousse et son rond de\nterre : premier jour", False)]),
    ("Herbes : 3 modèles ; fleurs : 1 forme, 2 couleurs ; buisson : 1", [
        (cut("nu_15", 168, 446, 220, 490), "touffe", False), (cut("nu_14", 114, 354, 190, 416), "herbes_hautes", False), (cut("nu_15", 134, 262, 164, 286), "fougere", False),
        (cut("nu_14", 106, 298, 172, 346), "fleurs_blanches", False), (cut("nu_15", 190, 356, 238, 396), "fleurs_bleues", False), (cut("nu_14", 18, 236, 110, 292), "buisson", False)]),
    ("Pierres : 2 modèles de rocher, et les pierres taillées du muret", [
        (cut("nu_15", 256, 296, 342, 354), "rocher_mousse", False), (cut("nu_15", 272, 354, 300, 382), "rocher", False), (cut("nu_14", 0, 524, 44, 584), "rocher, sur la plage", False),
        (cut("nu_15", 80, 180, 160, 320), "muret, chemin d'herbe rayée", False), (cut("nu_15", 30, 164, 86, 206), "pont", False)]),
    ("Constructions et boules : bois brun, socle gris, toit bleu", [
        (cut("nu_18", 42, 230, 164, 354), "atelier", False), (cut("nu_01", 86, 298, 148, 330), "planches :\npremier jour", False),
        (cut("nu_17", 110, 60, 268, 204), "atelier de près : la boule choisie\ndevant, les autres sur l'étagère", False), (cut("nu_15", 8, 304, 110, 406), "Uravi rouge", False)]),
    ("Nuages : 2 façons", [
        (cut("nu_15", 40, 4, 260, 84), "en relief, sur la mer, avec leur ombre (nuage_court, nuage_long)", False), (cut("nu_05", 180, 160, 360, 270), "au chargement : à plat dans le ciel\n(ciel.gdshader), derrière ceux en relief", True)]),
    ("L'étoile : 3 façons, à taille réelle puis grossies trois fois", [
        (cut("nu_15", 0, 18, 64, 74), "arrivée : bleue sur jaune", False), (cut("15", 18, 426, 50, 458), "liste : claire sur jaune,\nà plat", False), (cut("nu_15", 174, 152, 212, 192), "arbre : blanche sur jaune,\nen relief", True),
        (cut("nu_15", 0, 38, 62, 78, 3), "", False), (cut("15", 18, 426, 50, 458, 3), "", False), (cut("nu_15", 174, 152, 212, 192, 3), "", False)]),
])

board("hauts_faits", "5. Les hauts faits validés, pas encore dans le jeu, taille réelle : ce qu'ils ajoutent", [
    ("Le livre, en relief : remplace l'arbre aux étoiles", [
        (cut("faits", 186, 84, 296, 184), "sur l'île", False), (cut("faits", 0, 370, 344, 676), "de près", False)]),
    ("« Retour » : même mot, même rond, 2 dessins", [
        (cut("faits", 16, 1106, 84, 1194), "liste : l'île", False), (cut("faits", 16, 2100, 84, 2188), "détail : une flèche, trait 4", True)]),
    ("Haut fait gagné : rond jaune, dessin nuit, coche verte ; 2 tailles, 16 dessins (7 ici), traits 2,7. L'étoile s'en va", [
        (cut("faits", 8, 834, 50, 874), "saut", False), (cut("faits", 8, 882, 50, 922), "chute", False), (cut("faits", 8, 963, 50, 1003), "mât", False), (cut("faits", 8, 1011, 50, 1051), "mur", False),
        (cut("faits", 8, 1059, 50, 1099), "poussées", False), (cut("faits", 8, 1304, 50, 1344), "temps", False), (cut("faits", 14, 1840, 78, 1904), "grand : détail", False), (cut("faits", 26, 2236, 90, 2300), "grand : carte de fin", False)]),
    ("Panneaux : 2 de plus, arrondis 20 ; et la poignée du rail, arrondi 11", [
        (cut("faits", 10, 2226, 350, 2314), "carte de fin : crème, bord complet de 2, comme la carte d'îlot (26)", True), (cut("faits", 54, 1608, 308, 1726), "bulle du rail : sombre, sans bord", True),
        (cut("faits", 316, 1690, 360, 1804), "rail 3,\npoignée", False)]),
    ("Listes : bandes et filets", [
        (cut("faits", 0, 790, 360, 880), "bande de groupe, filet de 1", False), (cut("faits", 0, 1922, 360, 2090), "détail : filets de 2, lettres 32 pour le meilleur chiffre", False)]),
    ("Couleurs : 4 de plus à l'écran", [
        (swatch("#1f8a3b"), "vert 1f8a3b\nla coche", False), (swatch("#ffffff"), "blanc ffffff\nle trait de la coche", True), (swatch("#e6d8b6"), "sable clair e6d8b6\nbandes et filets", False),
        (swatch("#a3977a"), "sable foncé\n(sable moins 25 %)\npoints du rail", True)]),
])
