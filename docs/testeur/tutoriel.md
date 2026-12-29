# Tutoriel : premiers chiffres, avec le mât (tracé 8a311a4, 29/12)

**Une indication seulement : le tracé peut encore bouger.** À refaire avec `python jeu/essais/mesurer.py jeu/niveaux/tutoriel.json`, puis la même commande avec `raccourci` (graines 1 à 24 par joueur ; 148 s et 122 s de calcul).

| | débutant | habitué | bon |
|---|---|---|---|
| principal : arrivées ; temps du milieu ; chutes par partie | 24 / 24 ; 100 s ; 3,0 | 24 / 24 ; 50 s ; 0,2 | 24 / 24 ; 44 s ; 0 |
| raccourci : arrivées ; temps du milieu ; chutes par partie | 18 / 24 ; 124 s ; 12,2 | 24 / 24 ; 46 s ; 0,2 | 24 / 24 ; 40 s ; 0 |
| principal : mât touché du premier coup ; passages à côté | 15 / 24 ; 10 | 23 / 24 ; 1 | 24 / 24 ; 0 |
| raccourci : mât touché du premier coup ; passages à côté | 10 / 18 ; 8 | 24 / 24 ; 0 | 24 / 24 ; 0 |

0 creux fermé, 0 bille coincée, 0 abandon en 144 parties. Les 6 parties non arrivées ont atteint la limite de 180 s.

**Le mât.** Après un passage à côté, toutes les parties ont fini par le toucher, 1 à 7 s plus tard (2 s au milieu chez le débutant), sans une seule chute de l'île.

**Où l'on tombe** (chutes / venues)
1. **Trou jaune du raccourci** : débutant 166 / 187 (89 %), les autres 0 / 48. Partie la plus touchée : graine 12, 17 chutes à ce trou.
2. **Planche** : débutant 37 / 64 (58 %) et 44 / 75 (59 %), habitué 2 / 27 et 3 / 27, bon 0. Le quai juste avant : débutant 25 et 23 %.
3. **Entrée du raccourci**, avant le tremplin : débutant 41 / 235 (17 %), les autres 0.

**Passages sans aucune chute** : tout ce qui est avant « bord du vide 2 » (200 m sur 435), le détour, et du plongeon au mât. Bon et habitué ne ratent aucun saut.
**Le raccourci fait gagner 4 s** à l'habitué et au bon.
**Petits sauts sans raison connue** : 7, tous chez le débutant, environ 7 cm de haut (calculé). Principal : graine 6 à 79,6 s (x 9,5, z -168,0), graine 17 à 86,8 s (x -16,1, z -151,1), graine 19 à 31,0 s (x 5,5, z -67,3). Raccourci : graine 22 à 64,3 s et graine 6 à 66,8 s (x -0,5, z -119), graine 16 à 66,5 et 69,1 s (x 18, z -167 et -172).

**À quel point ces chiffres bougent** : avant le mât, les mêmes graines donnaient au débutant 9,2 chutes par partie et 22 arrivées au raccourci. Ce n'est pas le nouveau robot : l'ancien, rejoué dans le jeu d'aujourd'hui, tombe aux mêmes endroits, 294 fois aussi. L'écart vient sans doute du mât ajouté au monde, qui change des détails minuscules (supposé). Un écart de cette taille chez le débutant ne prouve donc rien.

Le débutant n'est réglé sur aucune vraie personne, et l'habitué fonce moins que l'utilisateur : ces parts classent les passages, elles ne prédisent pas ses chutes.
