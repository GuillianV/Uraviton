# Écrire un niveau

Un niveau est un fichier de données, sans programme : `jeu/niveaux/tutoriel.json`. L'exemple à copier est `jeu/parcours/exemple.json`.

## Commencer
1. Copier `jeu/parcours/exemple.json` en `jeu/niveaux/tutoriel.json` et `jeu/parcours/exemple.tscn` en `jeu/niveaux/tutoriel.tscn`.
2. Dans `tutoriel.json`, changer `numero` : 1 ou plus, et pas celui d'un autre niveau. Dans `tutoriel.tscn`, mettre `level_path = "res://niveaux/tutoriel.json"`. Cette scène est le vrai jeu (bille, caméra, chrono, relais, chutes, arrivée) sur ce niveau. Dès que `tutoriel.json` existe, le jeu s'ouvre dessus.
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
Un fichier faux n'est pas construit : chaque problème est écrit en français, avec le chemin et le point. En jeu, « Jouer » ramène alors sur l'île, et `tests/niveau.tscn` échoue : un tel fichier ne s'envoie pas.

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
      {"en": [42, 0, -30]}
    ]}
  ],
  "blocs": [{"pres_de": "virage", "avance": 12, "cote": 1.5, "taille": [2, 1.2, 2]}]
}
```
`numero` est obligatoire : un nombre entier, 1 ou plus, différent pour chaque niveau et le même que dans `LEVELS` (`jeu/accueil/accueil.gd`), car les temps sont gardés sous ce numéro. `decor` peut manquer, mais la scène nommée doit exister. `note` est permis partout et n'est pas lu.

### Un point garde ceci du point d'avant, s'il ne dit rien
| Mot | Sans rien au premier point | Sens |
|---|---|---|
| `largeur` | 6 | largeur du sol, 1 au moins ; change en douceur jusqu'au point suivant |
| `matiere` | `herbe` | `herbe`, `granit`, `quartz`, `bois`, `plastique` : image et son, la conduite est la même |
| `gauche`, `droite` | `bordure` | `mur` : 0,8 m de haut, la bille rebondit. `bordure` : dessinée, la bille passe. `rien` |
| `chute` | 3 | la bille est perdue quand son bas est à autant de mètres sous le sol le plus proche |

Matière, bords et chute valent **de ce point jusqu'au suivant**. Dans un virage, le point est au milieu de la courbe : pour un mur sur toute la courbe, mettre un point avant.

### Ceci ne vaut que pour un point
| Mot | Sans rien | Sens |
|---|---|---|
| `nom` | | pour les photos, les blocs et les autres chemins. Sans virgule, une seule fois par chemin |
| `role` | | `depart`, `relais`, `arrivee`. Un seul départ et une seule arrivée |
| `rayon` | 8 | rayon du virage, au milieu du sol. Au moins la moitié de la largeur + 0,5 |
| `arrondi` | 4 | mètres sur lesquels la pente change. Petit : la bille décolle plus tôt |
| `trou` | `false` | `true` : pas de sol de ce point au suivant |

- **Départ, relais, arrivée** : la direction est celle du chemin. Une chute ramène au dernier relais franchi, la caméra dans le sens du chemin. Le sol peut commencer avant le départ.
- **Arrivée** : le point est le pied du mât, au milieu du sol. Le mât est solide : rayon 0,25 m, 8 m de haut. La partie finit quand la bille est à moins de 0,5 m de lui, au sol ou en l'air (son centre à moins de 1,25 m du milieu du mât). Elle est alors freinée toute seule et reste à moins de 3 m du mât, en avant comme de côté. Passer à côté ne finit rien et ne freine rien.
- **Le sol autour du mât** : plat, tout droit, sans trou et sans rétrécir, de 4 m avant à 8 m après au moins, et 4,5 m de large au moins, sinon le fichier est refusé. **12 m après sont conseillés, ou un mur au bout** : une bille passée à côté à 16 m/s va 7,0 m plus loin que le mât si le doigt la retient aussitôt (4,4 m à 12 m/s, 2,4 m à 8 m/s), et un joueur réagit plus tard. Le jeu pose le mât lui-même : n'y mettre aucun bloc.
- **Bosse** : trois points, bas, haut, bas. Le sommet est un peu plus bas que le point, à cause de l'arrondi.
- **Trou** : les points de ses deux bords ne tournent pas. Un tremplin est une pente juste avant. L'élan donné par la commande est prudent : dans l'exemple elle demande 9,4 et 8,9 m/s, et la bille lancée passe dès 8,6 et 7,8 m/s.

### Un autre chemin
`{"nom": "raccourci", "de": "fourche", "vers": "retour", "points": [...]}` part d'un point nommé du chemin principal et y revient plus loin. Son nom est obligatoire, et n'est qu'à lui. Ses deux bouts sont ajoutés tout seuls, au milieu du chemin principal : n'écrire que les points entre les deux.
- La jonction doit être **plate**, sans trou ni autre jonction à côté : deux chemins ne peuvent pas partir du même endroit. Les murs et bordures s'y ouvrent seuls, et se rejoignent seuls (« Les raccords des murs »).
- Il peut aussi se finir par un saut : `"trou": true` sur son dernier point.
- Le départ et l'arrivée sont sur le chemin principal ; un relais peut être sur un autre.

### Un bloc
`pres_de` (point nommé), `chemin` (si ce n'est pas le principal), `avance` (mètres après ce point), `cote` (mètres à droite, négatif à gauche), `monte` (0 : posé), `tourne` (degrés vers la droite), `taille` [largeur, hauteur, longueur], au-dessus de 0, `matiere` (`plastique`).

### Les raccords des murs
Rien à écrire dans le fichier : `jeu/parcours/niveau.gd` les fait partout de la même façon.
- Un mur garde son épaisseur dans les virages et les coins. Là où il touche un autre mur, un autre chemin ou un bloc, tout est réuni en une seule forme : dessus à une seule hauteur, ni fente, ni marche, ni pierre qui dépasse.
- Une bordure qui suit un mur tourne pour se fermer contre son bout.
- **Après tout changement du tracé, des murs ou de `niveau.gd`, refaire l'image du chemin**, sinon le jeu montre les anciens murs :
```
godot --headless --path jeu --script "$PWD/espace/developpeur2/raccords/chemin.gd" -- "$PWD/jeu/art/ile_vivante/chemin.res"
```
- Tous les raccords en images, avant et après, 3 minutes : `python espace/developpeur2/raccords/planche.py` (`docs/developpeur/raccords/`). Autre niveau : `niveau=res://niveaux/x.json`.

## À savoir
- Le décor ne touche jamais la bille : ce qui la touche est dans ce fichier.
- **La pelouse d'une île est une chute** : dans le décor, tout ce qui est dessiné avec la matière `res://art/matieres/ile.tres` et tourné vers le haut (53° de pente au plus) est de la pelouse. La bille est perdue dès que son bas passe dessous. La survoler et retomber sur le chemin reste permis. Le jeu la lit dans le décor à l'ouverture du niveau : un terrain refait est suivi tout seul, s'il garde cette matière. Les flancs des ravins et les petits rochers (`ilot.tres`) ne comptent pas. Sans cette matière dans le décor, seule la `chute` du fichier compte. Test : `tests/pelouse.tscn`.
- Pas de boucle ni de sol penché sur le côté.
- Plat, virage, pente, bosse et jonction : sur l'exemple, la bille lancée à 5, 8 et 12 m/s ne quitte pas le sol de plus de 5 mm (`timeout 60 godot --headless --path jeu --fixed-fps 60 res://tests/niveau.tscn`). Ce test charge aussi chaque fichier de `jeu/niveaux/`, et échoue s'il a un problème.
- Le robot du testeur, sur un niveau : `saut_de_place` est écrit à chaque retour au relais, et `trop_bas` compte 3,5 m sous le départ, pas la `chute` du fichier. Ce ne sont pas des défauts du niveau.
