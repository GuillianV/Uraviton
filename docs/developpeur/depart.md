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
