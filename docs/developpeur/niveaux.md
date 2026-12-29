# Écrire un niveau

Un niveau est un fichier de données, sans programme : `jeu/niveaux/tutoriel.json`. L'exemple à copier est `jeu/parcours/exemple.json`.

## Commencer
1. Copier `jeu/parcours/exemple.json` en `jeu/niveaux/tutoriel.json` et `jeu/parcours/exemple.tscn` en `jeu/niveaux/tutoriel.tscn`.
2. Dans `tutoriel.tscn`, mettre `level_path = "res://niveaux/tutoriel.json"`. Cette scène est le vrai jeu (bille, caméra, chrono, relais, chutes, arrivée) sur ce niveau. Dès que `tutoriel.json` existe, le jeu s'ouvre dessus.
3. Changer le fichier, puis lancer les commandes ci-dessous.

## Voir et vérifier
```
# Dit ce qui ne va pas, et pour chaque point : distance, virage, pente, élan nécessaire pour chaque trou (moins d'1 s)
timeout 20 godot --headless --path jeu res://parcours/points.tscn -- niveau=res://niveaux/tutoriel.json

# De dessus : noms à droite du chemin, mètres à gauche
python -m outils.jeu photo /tmp/dessus.png --scene res://parcours/photo.tscn --instants 0.5 -- niveau=res://niveaux/tutoriel.json dessus=1

# Depuis la caméra du jeu, à des endroits du chemin : un nom de point ou des mètres. Une image par endroit : 0.5, 1.5, 2.5...
python -m outils.jeu photo /tmp/vues.png --scene res://parcours/photo.tscn --instants 0.5,1.5,2.5 -- niveau=res://niveaux/tutoriel.json a=depart,35,virage

# Le chemin en points pour le robot du testeur (centre de la bille, un point tous les 2 m)
timeout 20 godot --headless --path jeu res://parcours/points.tscn -- niveau=res://niveaux/tutoriel.json sortie=/tmp/chemin.json
```
`chemin=raccourci` marche dans les trois : photos et distances de ce chemin-là, ou points qui passent par lui.
Un fichier faux n'est pas construit : chaque problème est écrit en français, avec le chemin et le point.

## Le fichier
Mètres partout. `en` : [x, y, z], le milieu du sol. Sur la vue de dessus, `x` va à droite et `z` va vers le bas ; `y` monte. Le chemin va dans l'ordre des points, dans n'importe quelle direction.
```json
{
  "nom": "tutoriel", "numero": 1, "decor": "res://art/decor_tutoriel.tscn",
  "chemins": [
    {"nom": "principal", "points": [
      {"en": [0, 0, 6], "largeur": 6, "matiere": "herbe"},
      {"nom": "depart", "en": [0, 0, 0], "role": "depart"},
      {"nom": "virage", "en": [0, 0, -30], "rayon": 9, "gauche": "mur"},
      {"nom": "arrivee", "en": [30, 0, -30], "role": "arrivee"},
      {"en": [38, 0, -30]}
    ]}
  ],
  "blocs": [{"pres_de": "virage", "avance": 12, "cote": 1.5, "taille": [2, 1.2, 2]}]
}
```
`decor` est chargé seulement s'il existe. `note` est permis partout et n'est pas lu.

### Un point garde ceci du point d'avant, s'il ne dit rien
| Mot | Sans rien au premier point | Sens |
|---|---|---|
| `largeur` | 6 | largeur du sol ; change en douceur jusqu'au point suivant |
| `matiere` | `herbe` | `herbe`, `granit`, `quartz`, `bois`, `plastique` : image et son, la conduite est la même |
| `gauche`, `droite` | `bordure` | `mur` : 0,8 m de haut, la bille rebondit. `bordure` : dessinée, la bille passe. `rien` |
| `chute` | 3 | la bille est perdue quand son bas est à autant de mètres sous le sol le plus proche |

Matière, bords et chute valent **de ce point jusqu'au suivant**. Dans un virage, le point est au milieu de la courbe : pour un mur sur toute la courbe, mettre un point avant.

### Ceci ne vaut que pour un point
| Mot | Sans rien | Sens |
|---|---|---|
| `nom` | | pour les photos, les blocs et les autres chemins. Sans virgule |
| `role` | | `depart`, `relais`, `arrivee` |
| `rayon` | 8 | rayon du virage, au milieu du sol. Au moins la moitié de la largeur + 0,5 |
| `arrondi` | 4 | mètres sur lesquels la pente change. Petit : la bille décolle plus tôt |
| `trou` | `false` | `true` : pas de sol de ce point au suivant |

- **Départ, relais, arrivée** : la direction est celle du chemin. Une chute ramène au dernier relais franchi, la caméra dans le sens du chemin. Le sol peut commencer avant le départ.
- **Après l'arrivée** : au moins 8 m de sol plat, tout droit, sans trou et sans rétrécir, sinon le fichier est refusé ; 12 m conseillés. La bille y est freinée toute seule et s'arrête à 1 m du bord au plus tard. La ligne, les drapeaux et la coupe sont posés par le jeu : la coupe est juste après le dernier point.
- **Bosse** : trois points, bas, haut, bas. Le sommet est un peu plus bas que le point, à cause de l'arrondi.
- **Trou** : les points de ses deux bords ne tournent pas. Un tremplin est une pente juste avant. L'élan donné par la commande est prudent : dans l'exemple elle demande 9,4 et 8,9 m/s, et la bille lancée passe dès 8,6 et 7,8 m/s.

### Un autre chemin
`{"nom": "raccourci", "de": "fourche", "vers": "retour", "points": [...]}` part d'un point nommé du chemin principal et y revient. Ses deux bouts sont ajoutés tout seuls, au milieu du chemin principal : n'écrire que les points entre les deux.
- La jonction doit être **plate**, sans trou ni autre jonction à côté : deux chemins ne peuvent pas partir du même endroit. Les murs et bordures s'y ouvrent seuls.
- Il peut aussi se finir par un saut : `"trou": true` sur son dernier point.
- Le départ et l'arrivée sont sur le chemin principal ; un relais peut être sur un autre.

### Un bloc
`pres_de` (point nommé), `chemin` (si ce n'est pas le principal), `avance` (mètres après ce point), `cote` (mètres à droite, négatif à gauche), `monte` (0 : posé), `tourne` (degrés vers la droite), `taille` [largeur, hauteur, longueur], `matiere` (`plastique`).

## À savoir
- Le décor ne touche jamais la bille : ce qui la touche est dans ce fichier.
- Pas de boucle ni de sol penché sur le côté.
- Plat, virage, pente, bosse et jonction : sur l'exemple, la bille lancée à 5, 8 et 12 m/s ne quitte pas le sol de plus de 5 mm (`timeout 60 godot --headless --path jeu --fixed-fps 60 res://tests/niveau.tscn`). Ce test charge aussi chaque fichier de `jeu/niveaux/`, et échoue s'il a un problème.
- Le robot du testeur, sur un niveau : `saut_de_place` est écrit à chaque retour au relais, et `trop_bas` compte 3,5 m sous le départ, pas la `chute` du fichier. Ce ne sont pas des défauts du niveau.
