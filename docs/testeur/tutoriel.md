# Tutoriel : premiers chiffres, avec le mât (tracé figé 98002dc, 29/12)

**Une indication, pas un jugement.** À refaire avec `python jeu/essais/mesurer.py jeu/niveaux/tutoriel.json`, puis la même commande avec `raccourci` (graines 1 à 24 par joueur ; 125 s et 133 s de calcul).

| | débutant | habitué | bon |
|---|---|---|---|
| principal : arrivées ; temps du milieu ; chutes par partie | 24 / 24 ; 90 s ; 1,8 | 24 / 24 ; 50 s ; 0,04 | 24 / 24 ; 44 s ; 0 |
| raccourci : arrivées ; temps du milieu ; chutes par partie | 19 / 24 ; 110 s ; 8,7 | 24 / 24 ; 46 s ; 0,2 | 24 / 24 ; 41 s ; 0 |
| principal : mât touché du premier coup ; passages à côté | 15 / 24 ; 9 | 22 / 24 ; 2 | 24 / 24 ; 0 |
| raccourci : mât touché du premier coup ; passages à côté | 11 / 19 ; 8 | 24 / 24 ; 0 | 24 / 24 ; 0 |

0 creux fermé. 5 parties sur 144 n'arrivent pas, toutes du débutant au raccourci : 4 atteignent la limite de 180 s, 1 est une erreur du robot (plus bas).

**Le mât.** Après un passage à côté, toutes ces parties ont fini par le toucher, 1 à 4 s plus tard, sans une seule chute de l'île.

**Où l'on tombe** (chutes / venues)
1. **Trou jaune du raccourci** : débutant 158 / 177 (89 %), les autres 0 / 48. Partie la plus touchée : graine 18, 20 chutes à ce trou.
2. **Planche** : débutant 36 / 62 (58 %) et 44 / 71 (62 %), habitué 1 / 25 et 4 / 28, bon 0.
3. **Grand trou**, le dernier : débutant 2 / 26 et 1 / 20, les autres 0.

**Passages sans aucune chute** : les 170 premiers mètres sur 435, le détour, la grande montée, le sommet et l'île.
**Le raccourci fait gagner 3 à 4 s** à l'habitué et au bon.
**Petits sauts sans raison connue** : 4, tous chez le débutant, 5 à 8 cm de haut (calculé). Principal : graine 22 à 42,0 s (x -3,0, z -69,2) et graine 19 à 35,1 s (x -7,6, z -68,3). Raccourci : graine 3 à 41,9 s (x -7,7, z -68,1) et graine 10 à 131,9 s (x -1,4, z -134,8).

## Ce qu'il ne faut pas leur faire dire
- **Une erreur du robot** : raccourci, débutant, graine 24, à 144 s (x -3,8, z -137,3), alerte `enfermee`. Il a raté l'entrée du tremplin jaune et se trouve sur la voie sûre, qui est ouverte ; il s'obstine vers le jaune à travers le mur. Une personne continuerait par la voie sûre.
- **Le hasard pèse chez le débutant** : sur l'ancien tracé, avec les mêmes graines, il est passé de 9,2 à 12,2 chutes par partie au raccourci quand le jeu a reçu le mât. L'ancien robot, rejoué dans le jeu avec mât, donne les mêmes 294 chutes : ce n'est donc pas le nouveau robot. Un écart de cette taille ne prouve rien sur le niveau.
- Le débutant n'est réglé sur aucune vraie personne, et l'habitué fonce moins que l'utilisateur : ces parts classent les passages, elles ne prédisent pas ses chutes.
