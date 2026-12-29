# L'île (M037, puis M043)
`jeu/art/ile.tscn` : le terrain, un petit lac et le décor autour de tout le tutoriel, trois signes de guidage compris. **Le jeu ne la charge pas encore.** Pour la brancher (poste niveaux) : `"decor": "res://art/ile.tscn"` dans `tutoriel.json`. Elle remplace le décor de la v4, elle ne s'y ajoute pas.

## Si le tracé bouge
```
python espace/artiste/ile.py refaire   # terrain, puis décor, puis mesures
python espace/artiste/compter.py       # triangles par image à 117 endroits : 30 s
```
Tout se place par rapport aux points nommés du tracé (« bord du vide », « petit trou »...) : si un point change de nom, corriger les tables. Ce qui ne trouve pas de sol, ou cacherait la vue, est poussé vers l'extérieur, sinon laissé de côté et écrit à l'écran.

## Terrain et lac
`docs/artiste/modeles/ile_terrain.gd` : 8 morceaux, 7 492 triangles, 126 Ko avec l'eau, sans ombre portée ni contact.
- **Un ravin partout où l'on peut tomber** ; la pelouse ne touche le chemin que là où il a deux murs. Largeurs : table `WIDTHS`.
- **Le vide élargi** au bord du vide : table `VOIDS`, quatre trous ronds ôtés du terrain.
- **Le lac** est dans le creux du détour, là où le chemin a ses murs : table `LAKE`. Turquoise en aplats (`matieres/eau.gdshader`), avec de petites vagues lentes. C'est la seule eau de l'île.

## Décor
`docs/artiste/modeles/ile_decor.gd` écrit `jeu/art/ile/decor.json`, que `ile.gd` lit. 144 objets : 132 sur le terrain, le reste sur 8 îlots de terre.

| Table | Ce qu'elle dit |
|---|---|
| `KINDS` | 8 sortes de grappes : un grand objet et 2 à 4 petits |
| `CLUSTERS` | où sont les grappes le long du chemin ; entre elles, la pelouse reste vide |
| `SIGNS` | clôtures et fleurs des virages, dites depuis la bille qui arrive : mètres devant, mètres à droite |
| `ROCKS` | les îlots du choix : fleurs à gauche, clôture dans le triangle |
| `HOLES` | les clôtures cassées des trois trous |

Un modèle répété n'est dessiné qu'une fois par morceau d'île (MultiMesh). Au loin, Godot prend des formes plus simples (`DETAIL` 0,3 dans `ile.gd`) ; herbes et fougères n'ont pas d'ombre et s'arrêtent à 45 m. C'est ce qui tient le budget.

**Le couloir du grand vol** (M045) : rien de x -2 à 16 et z -126 à -212, bille et caméra comprises (`FLIGHT` dans `ile_regards.gd`). Le placement pousse dehors ce qui y tombe, `ile.py` le vérifie. Seule exception, voulue par le chef : les deux clôtures cassées du trou jaune, jamais entre la caméra et la bille. Pour revoir ses vrais vols dans l'île : `vol=2b0cbd8e7975c99f/52 a=-145,-160,-175,-195` (`a` : des z).

## Neuf modèles
Faits par `docs/artiste/modeles/ile_objets.py`, qui lit les scripts de l'utilisateur dans `/ressources/kaykit` et les allège ; il s'arrête si l'un d'eux a changé. Même matériau et même image que les dix objets d'avant. 13 584 triangles, 563 Ko.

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

## Mesuré
**Triangles par image**, chemin, bille et ombres compris, en 390x665 (`compter.py`) : 117 endroits, **107 288 au plus**, pour un budget supposé de 110 000.

| Où | Endroits | Le plus lourd | Appels de dessin, là |
|---|---|---|---|
| voie sûre | 76 | 107 288, à 240 m | 90 |
| raccourci | 15 | 101 890, à 2 m | 82 |
| bille en vol, 6,8 m plus haut | 26 | 106 031, au départ | 108 |

La v4 demandait 72 000 à 87 000 triangles et 74 appels au départ.

**Vue et contact** (`ile.py`, quelques secondes) : 0 contact. 22 731 regards, aucun caché. Un regard, c'est la vraie place de la caméra, tous les 2 m sur les deux voies, bille au milieu et sur les côtés, à 0, 3 et 6,8 m au-dessus du sol, caméra en retard jusqu'à 50° ; il vise la bille et le chemin à 5, 10, 20 et 30 m, s'il est dans l'image. Rien ne flotte ; le terrain reste 0,35 m sous le chemin au plus près. `ile.py temoin` pose exprès deux buissons et une pelouse au mauvais endroit : ils sont trouvés.

**Part de vide dans l'image**, en % :

| | 180 m | 183 | 186 | 189 | 195 | 202 |
|---|---|---|---|---|---|---|
| v4 | 10,7 | 11,1 | 20,5 | 28,5 | 29,2 | 20,8 |
| île | 8,4 | 10,0 | 20,0 | 28,3 | 29,2 | 10,7 |

## Regardé en 390x665
Les deux voies en entier, en vol, caméra en retard, et 30 m avant chaque virage et chaque trou, en couleur et en gris.
```
TAILLES=390x665 python espace/artiste/regarder.py /tmp/ile res://vitrines/ile.tscn 0.5,1.5,2.5 a=8,183,189
```
On peut ajouter `decor=v4` pour comparer, `chemin=raccourci`, `haut=6` (bille en l'air), `cap=40` (caméra en retard), `vue=0,-30,110` (de dessus).

## Faible
- **Dernier virage du détour** (il commence à 335 m) : la clôture et les fleurs n'entrent dans l'image que vers 312 m et sont entières à 314 m, soit 21 à 23 m avant, pas 30. À 310 m, la caméra sort encore du virage d'avant. En v4, rien ne l'annonçait. Pour gagner les derniers mètres, il faudrait allonger la ligne droite.
- **À 202 m, moitié moins de vide qu'en v4** : on voit la rive d'en face. Entre 183 et 189 m, l'écart est de 1 point au plus.
- **Pas vérifié sur un vrai téléphone** : ni 107 000 triangles, ni 108 appels de dessin. Si cela ralentit, baisser `DETAIL` et `LOW_SEEN_M` dans `ile.gd`, puis ôter des lignes de `CLUSTERS`.
- Une bille qui saute par-dessus un mur traverse la pelouse et l'eau avant de compter comme tombée : le décor n'a aucun contact. La règle « toucher la pelouse = une chute » reste à faire dans le jeu.
- L'île ajoute environ 0,7 Mo au jeu, même si elle n'est pas chargée.
