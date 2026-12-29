# L'île d'accueil (v8)

`jeu/accueil/accueil.tscn`, à part, pas branché. Tout y est en formes simples ; chaque fichier de l'artiste prend la place des formes dès qu'il existe, sans rien changer au code.

## L'île : `res://art/accueil/ile_accueil.tscn` (artiste)
1. La scène contient `res://accueil/reperes.tscn`, à l'origine, sans la tourner ni l'agrandir. C'est là que sont `Boule`, `Atelier`, `Arbre`, `Ilot1`, avec en plus `Ilot1/Mat` et `Chemin`.
2. `set_stage(stage)` appelle d'abord `$Reperes.set_stage(stage)`, puis dessine l'étape : 0 premier jour, 1 après une première arrivée. Elle peut être appelée plusieurs fois.
3. Modèle à suivre : `jeu/accueil/ile_simple.gd`, court, qui dessine les deux étapes à partir des repères.

L'accueil pose lui-même la boule, la caméra, le soleil, le ciel, les noms des lieux et les boutons. L'île dessine tout le reste, mer et mât (`res://art/arrivee.tscn`, échelle 0,5) compris. Aucun contact physique.

Mètres, repère de Godot : x à droite, y en haut, **-z vers le nord**, la mer à y = 0. Places reprises de la planche ; elles sont dans `STAGES` (`reperes.gd`).

| | Étape 0 | Étape 1 |
|---|---|---|
| Terre, ellipse : milieu (x, z) ; demi-axes | (0 ; -0,5) ; 4,3 x 4,9 | (0 ; -1,7) ; 5,0 x 6,6 |
| `Atelier` : pied, tourné | (-2,55 ; -1,9), 14° : le tas de planches | (-2,95 ; -2,3), 21,8° : bâti |
| `Arbre` : pied | (2,4 ; -2,5) : la pousse, 1,5 m | (2,85 ; -3,9) : l'arbre, 4 m |
| `Ilot1` : milieu, 2,2 x 1,8 | (-1,0 ; -9,2) | (-1,4 ; -12,4) |
| Pont, de z à z | -4,85 à -7,45 | -7,75 à -10,65 |

`Boule`, le rond : (0 ; 0,8), rayon 1,5, aux deux étapes. Boule de 0,78 m de rayon, 0,55 sur l'îlot.

### Ce qui doit rester vrai
- **Sol plat à y = 1,35** partout où la boule peut aller : ellipse de milieu (0 ; -0,5), demi-axes 3,9 x 4,4 à l'étape 0 ; (0 ; -1,7), 4,6 x 6,0 à l'étape 1. Îlot à 1,25. Bosses et rochers en dehors, herbes et fleurs basses permises (moins de 0,3 m).
- **Le chemin** (`Chemin.curve`, ou `$Reperes.road`) : au sol, du rond au pied du mât, large de 1,75 m, 1,15 sur le pont. Le dessus du pont suit sa hauteur (arc de 0,2 m). Rien dessus, bords de 0,25 m de haut au plus.
- **La boule n'est jamais cachée** : rien de plus haut que 0,5 m au sud de z = 1, ni de grand arbre ailleurs qu'aux places du tableau. Derrière l'atelier et l'arbre, la boule ne va pas (`SOLIDS`).
- **Un appui touche un lieu entier** : ce qui compte est la boîte du lieu (`BOXES`, autour de son repère, tournée avec lui). Dessine dedans : atelier 4,2 x 3,5 m et 3,1 de haut, arbre 3,2 x 3,2 et 4,2 de haut.

Une place ou une boîte te gêne : demande-la, c'est un nombre à changer dans `reperes.gd` et tout suit (caméra, chemin, appuis).

### Regarder
```
python -m outils.jeu photo /tmp/a.png --scene res://accueil/photo.tscn --instants 0.3 -- etape=1 vue=atelier
```
`etape` : 0 ou 1. `vue` : `ile`, `roule` (la caméra pendant que la boule roule), `ilot`, `atelier`, `arbre`. `boule=x,z` la pose ailleurs. Les caméras sont celles du jeu, la feuille est à sa hauteur.
