# Le départ d'un niveau, sans saccade (M130)

Derrière l'écran de chargement, avant qu'il parte (`regles/passage.gd`, `regles/premier_dessin.gd`) :
1. une chose de chaque sorte (même forme, même matière) est dessinée une fois, même loin ou hors de vue : herbe, objets, choc, confettis, mât. Rien à écrire dans le niveau : une nouvelle matière est prise toute seule.
2. le jeu attend que la carte graphique ait vraiment tout dessiné, puis deux images de moins de 50 ms de suite, 1 s au plus.

Ne sont pas vues : une chose cachée à ce moment-là (`visible` à faux), et une matière créée plus tard par un script. La mesure ci-dessous les montre.

## Une seule commande, pour n'importe quel niveau
Depuis la racine, une à trois minutes selon la charge du serveur :
```
python -m espace.developpeur.depart /tmp/depart niveau=res://niveaux/tutoriel.json jeu
```
- `niveau=` : un fichier de niveau. Sans lui, le premier niveau. Un chemin du disque marche aussi.
- Deux versions à comparer : mettre deux dossiers `jeu`, chacun dans un dossier à son nom (`avant/jeu apres/jeu`). Pour des durées, lancer plutôt deux commandes en même temps, avec la même charge.
- `parties=visite` : seulement les comptes, sans les durées.

Elle rend le temps de chargement, la pire image des 5 premières secondes, et ce que la carte graphique rencontre pour la première fois une fois l'écran parti, tout le long du chemin, avec un choc et le mât.
**Bon : 0 programme neuf, 0 état neuf, 0 programme construit, écran parti.** Ces comptes ne dépendent pas de la machine. Les durées, si : pas de carte graphique ici, elles ne servent qu'à comparer deux versions.

L'image reste la même : `espace/developpeur/sondes/premier_dessin.gd` (mode d'emploi dans le fichier) compare six endroits avant et après le premier dessin, point par point.

## Mesuré le 30/12, tutoriel (serveur chargé, sans carte graphique, image réduite à 0,1)
| | avant | après |
|---|---|---|
| programmes neufs, états neufs, programmes construits, écran parti, tout le long du chemin | 0, 0, 0 | 0, 0, 0 |
| chargement, 3D dessinée | 25,0 s | 27,8 s |
| pire image des 5 s, 3D dessinée | 3,4 s | 2,0 s |
| chargement, processeur seul | 7,5 s | 8,7 s |
| pire image des 5 s, processeur seul | 292 ms | 184 ms |

Les durées viennent d'une seule paire, lancée en même temps, avec 2 et 3 images en 5 s quand la 3D est dessinée : un indice, pas une preuve. Sur l'exemple de `niveaux.md`, les comptes sont aussi à 0 avant et après.
**Dans ces deux niveaux, tout était donc déjà dessiné derrière l'écran avant ce changement** : la garantie sert aux niveaux où le mât ou un objet est loin du départ. Ses 12 images par seconde en v12 sont la tranche 0 à 10 s, où la partie ne commence qu'à 9,17 s : surtout l'ouverture et le chargement.
Restent neuves après l'écran : 2 textures, à la fin de la visite, quand la bille est au mât (sans doute la feuille de fin, pas vérifié).

Image, six endroits, avant (en haut) et après (en bas) le premier dessin, 0 point changé : `depart.jpg`.
