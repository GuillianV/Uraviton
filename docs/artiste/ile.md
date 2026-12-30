# L'île (M048 : une seule île ; M051 : habillée, avec plus d'aspérités)
`jeu/art/ile.tscn` : le terrain, le lac, la mer et le décor. C'est le décor du tutoriel. Cinq images : `docs/artiste/ile/`.

La première île (M037, M043) est refusée par l'utilisateur : le chemin y flottait entre des mini-îles. Maintenant le chemin est incrusté dans une seule île, d'un seul morceau.

## L'île vivante dans le jeu
`res://art/ile_vivante.tscn` remplace `ile.tscn` : terrain, mer, lac, décor, herbe au vent, papillons, mêmes coordonnées, aucun contact. **Pas branchée** : le jeu montre toujours `ile.tscn`. Pour le développeur :
1. **Charger** : dans `jeu/niveaux/tutoriel.json` (fichier du poste niveaux), `"decor": "res://art/ile_vivante.tscn"`. Rien d'autre ne la nomme, sauf un test (point 8).
2. **`bake_ground(level)`**, une seule fois, **après `_find_lawn()`** : il change la matière `ile.tres`, à laquelle le niveau reconnaît la pelouse. Avant, plus aucune chute sur la pelouse. À la fin de `Level._ready()` :
   ```
   for part in get_children():
   	if part.has_method("bake_ground"):
   		part.bake_ground(self)
   ```
3. Il pose la lumière cuite, remplace l'image du chemin par la même en moins de triangles, et coupe les ombres de tout le niveau. Depuis M101, l'île ôte aussi l'ombre du soleil de la partie et dessine elle-même celles de la bille et du mât (`vivant/LISEZ-MOI.md`). Un autre objet n'aurait donc pas d'ombre.
4. **Export** : la ligne exacte de `jeu/export_presets.cfg` est `include_filter="*.json, *.bin"`. Sans `*.bin`, `herbe.bin` manque et il n'y a pas d'herbe. Les images partent déjà, grâce à `importer="keep"` dans leurs `.import`, à garder.
5. **`density`**, sur la racine de la scène : 1 toute l'herbe, 0,5 la moitié, 0 aucune. Se lit une fois, quand l'île entre dans l'arbre.
6. **Temps ici**, sans carte graphique, trois passages, contre `ile.tscn` : lire 20 à 22 ms (6 à 7) ; entrer dans l'arbre, où l'herbe se sème, 354 à 389 ms (93 à 94), **d'un seul bloc** ; `bake_ground` 11 à 13 ms ; trois premières images 1,05 à 1,13 s (0,62 à 0,65). Pas mesuré sur un téléphone. Se refait avec `vitrines/temps.tscn`.
7. **Si le tracé bouge** : `ile.py refaire`, puis `vivant.py refaire` (16 min), sinon la lumière et l'herbe restent à l'ancienne place.
8. **Essayé branché ainsi, sur une copie** : tous les tests passent, l'export s'ouvre dans Chromium sans erreur (l'île elle-même y a été regardée au départ, par la vitrine), la pelouse trouvée est la même (5 984 triangles). `tests/pelouse.gd` nomme `ile.tscn` : y mettre la nouvelle île, il passe aussi.

## Si le tracé bouge
```
python espace/artiste/ile.py refaire   # le terrain, le décor, puis contacts, vue cachée, pelouse, un seul morceau
SCENE=res://vitrines/ile.tscn python espace/artiste/compter.py chemins   # triangles par image à 117 endroits
```
Tout se place par rapport aux points nommés du tracé (« bord du vide 2 », « petit trou »...) : si un point change de nom, corriger les tables.

## Terrain et eau
`docs/artiste/modeles/ile_terrain.gd` : 10 007 triangles en 9 morceaux, 180 Ko avec l'eau, sans ombre portée ni contact.
- **La pelouse part du bord du chemin**, 0,13 m sous lui au plus près, des deux côtés. Un chemin haut tire la terre à lui : le belvédère, la grande montée, le sommet et les tremplins sont des collines.
- **Cinq entailles**, et elles seules : table `GASHES` (contour en mètres, vu par la bille qui arrive). Haut net et clair, puis terre de plus en plus sombre, sans couches : avec des couches, la paroi ressemblait à une marche. Même lumière sur toutes les parois, sinon celle du bord du vide était noire. Une face de cette terre pend aussi sous le bord du chemin (`_hang_apron`). Elles sont larges de chaque côté du chemin et commencent avant la lèvre : à 30 m/s, c'est par les côtés qu'on voit un trou.
- **Aspérités**, à plus de 6 m du chemin : bosses et creux (`KNOLLS`), pointes et criques (`CAPES`), cinq marches de roche (`OUTCROPS`). Une marche est une pièce à part, pied enfoncé, qui se fond dans la pelouse par derrière. Une bosse monte de 0,3 m de plus par mètre d'éloignement, au plus.
- **Le lac** : table `LAKE`, dans le creux du détour. **La mer** : 5,6 m plus bas que le départ, tout autour, derrière une falaise basse et du sable. Ses couleurs suivent la distance au bord de l'eau, lue dans une petite image que le même script écrit (`jeu/art/ile/rivage.res`, 1 pixel par mètre, 83 Ko) : avec des anneaux de triangles, l'eau claire finissait en lignes droites et en rayures dans les criques.
- **Bord sans mur** : la bordure blanche du chemin, puis l'entaille brune ou la pelouse vert sombre.

## Mesuré
Les totaux de triangles de cette page datent d'avant M110 : **trop bas**, Godot 4.8 oublie les exemplaires. Les vrais : `vivant/LISEZ-MOI.md`, « De loin ».

| Mesure | Résultat |
|---|---|
| Contact | 0 |
| Morceaux de terre | 1 ; pied des marches de roche à 0,28 m au moins sous la pelouse |
| Pelouse sous le chemin | 0,13 m au plus près |
| Fond des trous | 1,53 m plus bas que la hauteur où une chute compte |
| Regards | 22 543, aucun gêné |
| Triangles par image, 390x665 | **109 270 au plus**, sur 117 endroits ; budget 110 000 |

Regardé en 390x665, en couleur et en gris, 30 m avant : bord du vide, planche, petit trou, grand trou ; trou jaune à 25 m (le raccourci commence là) et avant le choix.

## Faible
- **La planche ne se voit pas 30 m avant** : on est dans le virage, on regarde ailleurs. On la voit à 18 m. C'est le tracé.
- **Budget presque plein** : 730 triangles de reste. Pour ajouter un objet, en ôter un ou baisser `DETAIL`.
- La mer et la pelouse ont presque la même clarté en gris. Cela ne sert pas à jouer.
- Le sommet cache le grand trou jusqu'en haut de la montée : c'est le chemin lui-même. Après, il se voit à plus de 30 m.
- Toucher la pelouse = une chute : le jeu la reconnaît à la matière `ile.tres`, à garder (`tests/pelouse.tscn` la trouve). Le dessus des marches de roche est aussi de la pelouse ; leur paroi verticale n'en est pas. Pas essayé en roulant sur tout le terrain : à faire au branchement.
- Pas vu sur un vrai téléphone.

## Décor
`docs/artiste/modeles/ile_decor.gd` écrit `jeu/art/ile/decor.json`, que `ile.gd` lit. 143 objets, tous posés sur l'île, enfoncés de 0,1 m. Un objet trop en pente ou dans le couloir du grand vol est laissé de côté (10), et le script le dit.

| Table | Ce qu'elle dit |
|---|---|
| `KINDS` | 8 sortes de grappes : un grand objet et 2 à 4 petits |
| `CLUSTERS` | où sont les grappes le long du chemin ; entre elles, la pelouse reste vide |
| `SIGNS` | clôtures et fleurs des virages, dites depuis la bille qui arrive : mètres devant, mètres à droite |
| `HOLES` | les clôtures cassées des trois trous et de la planche, sur le bord lointain de l'entaille |

Un modèle répété n'est dessiné qu'une fois par morceau d'île (MultiMesh). Au loin, Godot prend des formes plus simples (`DETAIL` 0,27 dans `ile.gd`) ; herbes et fougères n'ont pas d'ombre et s'arrêtent à 45 m. C'est ce qui tient le budget.

**Le couloir du grand vol** (M045) : rien de x -2 à 16 et z -126 à -212, bille et caméra comprises (`FLIGHT` dans `ile_regards.gd`). Le placement pousse dehors ce qui y tombe, `ile.py` le vérifie. Seule exception, voulue par le chef : les deux clôtures cassées du trou jaune, jamais entre la caméra et la bille. Pour revoir ses vrais vols dans l'île : `vol=2b0cbd8e7975c99f/52 a=-145,-160,-175,-195` (`a` : des z).

## Neuf modèles
Faits par `docs/artiste/modeles/ile_objets.py`, qui lit les scripts de l'utilisateur dans `/ressources/kaykit` et les allège ; il s'arrête si l'un d'eux a changé. Même matériau et même image que les neuf objets de `jeu/art/objets/`. 13 584 triangles, 563 Ko.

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

## Regarder
```
TAILLES=390x665 python espace/artiste/regarder.py /tmp/ile res://vitrines/ile.tscn 0.5,1.5,2.5 a=8,187,352
TAILLES=1200x800 python espace/artiste/regarder.py /tmp/haut res://vitrines/ile.tscn 1 oeil=-178,185,155,17,-5,-88
```
Une place par seconde. On peut ajouter `chemin=raccourci`, `haut=6` (bille en l'air), `cap=40` (caméra en retard), `vue=0,-30,110` (de dessus).
