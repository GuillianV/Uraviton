# L'île (M037, première moitié)
`jeu/art/ile.tscn` : le terrain autour de tout le tutoriel, un seul passage habillé, et les six clôtures cassées de la v4 aux trois trous. **Le jeu ne la charge pas.** Pour l'essayer dans le jeu, il suffirait de mettre `"decor": "res://art/ile.tscn"` dans `tutoriel.json` (poste niveaux) ; il manque alors les autres signes de la v4 : poche, choix.

## Terrain
Fait dans Godot par `docs/artiste/modeles/ile_terrain.gd` (5 s), à partir du tracé. 8 morceaux, 7 696 triangles, 125 Ko, sans ombre portée ni contact.
- **Un ravin partout où l'on peut tomber** ; la pelouse ne touche le chemin que là où il a deux murs. Largeurs de chaque côté : table `WIDTHS`.
- La falaise de terre se fond dans le bleu de nuit du vide, entre 0,7 et 3,4 m sous le bord.
- Pas d'eau : aucun endroit ne la demande encore. Place possible : un petit lac le long du détour.
- Si le tracé change, relancer le script, puis `python espace/artiste/ile.py`.

## Neuf modèles
Faits par `docs/artiste/modeles/ile_objets.py`, qui lit les scripts de l'utilisateur dans `/ressources/kaykit` et les allège ; il s'arrête si l'un d'eux a changé. Même matériau et même image que les dix objets d'avant. `jeu/art/ile/*.glb` : 13 584 triangles, 563 Ko.

| Modèle | Triangles | Ko | Large x haut (m) |
|---|---|---|---|
| `sapin_touffu` | 2 500 | 85 | 5,4 x 7,4 |
| `chene_large` | 4 248 | 144 | 8,3 x 7,1 |
| `rocher_mousse` | 766 | 25 | 3,9 x 2,1 |
| `souche_creuse` | 414 | 42 | 2,4 x 1,7 |
| `tronc_couche` | 676 | 58 | 5,2 x 1,0 |
| `herbes_hautes` | 476 | 17 | 2,1 x 1,2 |
| `fougere` | 792 | 58 | 2,2 x 0,5 (à poser 1,2 à 1,4 fois plus grande) |
| `ruine_mur` | 1 712 | 69 | 4,0 x 2,5 ; origine au coin |
| `ruine_colonne` | 2 000 | 67 | 3,6 x 3,0 |

## Le passage habillé
La rive du premier virage : on la voit du départ, et de nouveau en face quand on arrive au bord du vide. 20 objets, dans la liste `THINGS` de `jeu/art/ile.gd` ; un modèle répété n'est dessiné qu'une fois (MultiMesh). Les hauteurs viennent du terrain : `python espace/artiste/ile.py sol` réécrit la liste.

## Mesuré, à côté de la v4
| | v4 | île |
|---|---|---|
| Objets affichés (terrain compris) | 36 | 40 |
| Triangles du décor | 17 316 | 35 218, dont 7 696 de terrain et 24 090 pour le passage |

Dessiné par image, chemin, bille et ombres compris (390x665, bille arrêtée) :

| Endroit | v4 : triangles, appels | île : triangles, appels |
|---|---|---|
| départ, 8 m | 86 791, 74 | 105 323, 76 |
| bord du vide, 183 m | 77 233, 47 | 94 994, 58 |
| bord du vide, 189 m | 72 437, 34 | 100 180, 51 |
| avant le petit trou, 240 m | 84 381, 65 | 82 497, 58 |
| avant le grand trou, 404 m | 75 845, 46 | 77 775, 49 |

Loin du passage, l'île pèse à peu près comme la v4. En vue du passage habillé, l'image compte 18 000 à 28 000 triangles de plus.
`python espace/artiste/ile.py` (10 s) : 0 contact ; rien à moins de 0,14 m du dehors d'un bord ; le terrain reste 0,35 m sous le chemin au plus près, et sous la hauteur de chute jusqu'à 6 m des bords ouverts ; rien entre la caméra et la bille ni devant les 16 m qui suivent. Avec `temoin`, un buisson et une pelouse posés exprès sur le chemin sont trouvés.

## Vu en 390x665, à côté de la v4
Petit trou (233, 240, 251 m), trou jaune (raccourci 8, 14, 19 m), grand trou (396, 404, 411 m) : le vide est aussi sombre et au même endroit, et les mêmes clôtures l'annoncent.
```
TAILLES=390x665 python espace/artiste/regarder.py /tmp/ile res://vitrines/ile.tscn 0.5,1.5,2.5 a=8,183,189
```
Ajouter `decor=v4` pour comparer, `chemin=raccourci`, `vue=0,-30,110` pour voir de dessus.

## Faible
- **Au bord du vide, on voit moins de vide qu'en v4** : une bande sombre, puis la falaise d'en face. Le bord blanc reste net. Élargir ce ravin rétrécirait la rive habillée.
- Une bille qui saute par-dessus un mur traverse la pelouse avant de compter comme tombée : le décor n'a aucun contact.
- Loin du passage, l'île est une pelouse vide : c'est voulu, on attend les images par seconde.
- Pas vérifié : un vrai téléphone.
- Ces fichiers partiront dans la prochaine version publiée même si le jeu ne les charge pas (environ 0,7 Mo).
