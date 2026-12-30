# Performance

## La règle
**Rien de lourd ne se crée pendant qu'on joue.** Une matière 3D, une petite scène 3D, une image : prêtes avant la partie, pendant le chargement ou toutes faites dans le jeu. Ce qui se dessine pour la première fois se dessine **une chose à la fois**, avant d'entrer dans l'écran.

## L'arrivée qui se figeait (v20, M168)
Pire image au moment où l'on touche le mât, en millisecondes. Une image normale en prend 17.

| Hauts faits gagnés | v20 | après |
|---|---|---|
| 0 | 48 | 36 |
| 3 | 510 | 51 |
| 6 | 1653 | 51 |

Mesuré une fois par case, page neuve et mémoire vide, 932x476, dans un navigateur sans carte graphique : **ce n'est pas le téléphone de l'utilisateur**. D'un passage à l'autre, le cas zéro, avant l'étalement des formes, a donné 44 à 91 ms : seul l'ordre de grandeur compte.

`python -m outils.pc python -m espace.developpeur.arrivee /tmp/arrivee jeu` (80 s)

- **Le plus lourd** : chaque carte ouvrait une petite scène 3D pour dessiner son Uravi, et ses matières se préparaient à cet instant (25 programmes pour six cartes). Les cartes montrent maintenant des images toutes faites, `jeu/art/boules/images/`. **Une boule change ou s'ajoute : `sh espace/developpeur/sondes/images_uravis.sh`.**
- **Ensuite** : les formes des cartes et des boutons, environ 50 petits envois à la carte graphique par carte, tous à la même image. Elles se dessinent une par une, hors de l'écran, pendant la fête du mât (`feuille_fin.gd`).
- **Sans effet mesurable** : la fête du mât (18 ms, comme une image normale) et l'écriture de la mémoire (toute l'arrivée prend 4 ms de calcul avec six hauts faits).
- **Pas touché** : le détail d'un haut fait, dans le livre, dessine encore son Uravi en 3D à l'ouverture. Pas mesuré.
