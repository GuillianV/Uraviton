# Le départ d'un niveau, sans saccade (M130, allégé en M147)

Derrière l'écran de chargement, avant qu'il parte (`regles/passage.gd`) : le jeu attend que la carte graphique ait vraiment dessiné la première image du niveau, puis deux images de moins de 50 ms de suite. Cette seconde attente dure 1 s au plus, plus la fin de l'image en cours : sur un téléphone toujours lent, le niveau part quand même (`tests/passage.gd`). La première image, elle, n'a pas de limite : on ne peut pas l'interrompre.

Enlevé en M147 (réponse D015) : dessiner d'avance une chose de chaque sorte, même hors de vue. Au tutoriel, tout était déjà dessiné sans cela. Dans un niveau où le mât ou un objet est loin du départ, une matière peut donc être neuve en pleine partie : la commande ci-dessous le montre.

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

## Mesuré le 30/12 en M130, tutoriel, « après » avec le dessin d'avance enlevé depuis ; pas remesuré (serveur chargé, sans carte graphique, image réduite à 0,1)
| | avant | après |
|---|---|---|
| programmes neufs, états neufs, programmes construits, écran parti, tout le long du chemin | 0, 0, 0 | 0, 0, 0 |
| chargement, 3D dessinée | 25,0 s | 27,8 s |
| pire image des 5 s, 3D dessinée | 3,4 s | 2,0 s |
| chargement, processeur seul | 7,5 s | 8,7 s |
| pire image des 5 s, processeur seul | 292 ms | 184 ms |

Les durées viennent d'une seule paire, lancée en même temps, avec 2 et 3 images en 5 s quand la 3D est dessinée : un indice, pas une preuve. Sur l'exemple de `niveaux.md`, les comptes sont aussi à 0 avant et après.
**Dans ces deux niveaux, tout était donc déjà dessiné derrière l'écran avant ce changement**. Ses 12 images par seconde en v12 sont la tranche 0 à 10 s, où la partie ne commence qu'à 9,17 s : surtout l'ouverture et le chargement.
Restent neuves après l'écran : 2 textures, à la fin de la visite, quand la bille est au mât (sans doute la feuille de fin, pas vérifié).
