# L'île d'accueil (v8, pont ouvert en v9)

`jeu/accueil/accueil.tscn` : le jeu s'ouvre dessus. Il marche au doigt, avec les feuilles, les boutons et les boules de l'artiste (`docs/artiste/menu.md`). L'île est celle de l'artiste (`docs/artiste/accueil.md`).

## L'île : `res://art/accueil/ile_accueil.tscn` (artiste)
1. La scène contient `res://accueil/reperes.tscn`, à l'origine, sans la tourner ni l'agrandir. C'est là que sont `Boule`, `Atelier`, `Arbre`, `Ilot1`, avec en plus `Ilot1/Mat` et `Chemin`.
2. `set_stage(stage)` appelle d'abord `$Reperes.set_stage(stage)`, puis dessine l'étape : 0 premier jour, 1 après une première arrivée. Elle peut être appelée plusieurs fois.
3. `show_feats(count)` est appelée après `set_stage` : une boule dans l'arbre par haut fait, 6 au plus.
4. `show_balls(shelf, shown)` est appelée à l'ouverture et chaque fois que l'atelier montre une autre boule : `shelf`, les boules gagnées ; `shown`, celle du rond en pierre. L'île dessine les deux, l'accueil ne pose que la boule qui roule.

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
- **Rochers et buissons du bord** : la boule les contourne s'ils sont dans `ROUNDS` (`reperes.gd`), x, z et rayon à chaque étape.
- **Un appui touche un lieu entier** : ce qui compte est la boîte du lieu (`BOXES`, autour de son repère, tournée avec lui). Dessine dedans : atelier 4,2 x 3,5 m et 3,1 de haut, arbre 3,2 x 3,2 et 4,2 de haut.

Une place ou une boîte te gêne : demande-la, c'est un nombre à changer dans `reperes.gd` et tout suit (caméra, chemin, appuis).

## Ce que fait l'accueil
- **Un appui** sur un lieu, ou sur son nom : la caméra et la feuille arrivent ensemble en 0,4 s, « Retour » pareil. Toucher l'îlot y envoie la boule, comme « Jouer ».
- **Un doigt qui glisse** de 24 pixels ou plus pousse la boule, même s'il part d'un lieu. Elle reste sur l'herbe et sur le pont, jamais à l'eau, dans un lieu ni cachée derrière.
- **Envoyée au doigt sur l'îlot** : au bout du pont, elle va seule au pied du mât et la feuille monte. Le niveau ne se lance pas seul. « Retour » la remet sur le rond, feuille fermée.
- **« Jouer », ou un appui sur l'îlot** : la boule roule de 1,2 à 1,9 s jusqu'au mât, puis la feuille monte. Un appui pendant qu'elle roule : tout finit en 0,4 s.
- **Le niveau se construit pendant l'accueil**, une étape par image, seulement quand rien ne bouge. S'il n'est pas fini quand on le demande, le reste se fait derrière l'écran de chargement.

## L'écran de chargement (M074)
`jeu/regles/passage.gd` (`LoadingPassage`) le montre et le retire. L'image est `jeu/interface/chargement.tscn`, à l'artiste, avec son mode d'emploi dans `docs/artiste/menu.md`. Il est sous la racine, après la nouvelle scène et avant le journal : c'est lui qui prend les doigts.

Quand : au premier « Jouer » de chaque ouverture du jeu. Il vient à l'image qui suit l'appui, reste pendant la fin de la construction et la première image du niveau, et part après deux images de suite de moins de 50 ms, ou au bout de 1 s si le téléphone reste lent. Le jeu n'entend aucun doigt pendant ce temps ; ensuite le doigt joue tout de suite et l'image s'efface en 0,25 s.

**Le niveau n'est construit qu'une fois.** `GameLoader` passe de l'île à la partie et revient avec le niveau et les scènes. Au retour et aux « Jouer » suivants, plus rien n'est à attendre : l'échange est direct, sans écran, pour ne pas faire d'éclair.

Mesures (avant : le 29/12 ; après : le 30/12), 3 essais, au milieu, en ms après l'appui, sans dessin 3D (`python -m espace.developpeur.chrono_echanges essais=3 sans_3d=1 DOSSIER_AVANT jeu`) :

| | Avant (version 9) | Après, île vivante |
|---|---|---|
| « Jouer », niveau prêt : première réponse | 245 | 34 |
| même appui : niveau visible | 245 | 960 (l'herbe se sème, derrière l'écran) |
| « Jouer » sans attendre : première réponse | 545 | 42 |
| même appui : niveau visible | 545 | 1 214 |
| Retour : île visible | 244 | 126 |
| Retour : niveau prêt derrière elle | 1 788 | 126 |
| « Jouer » encore : niveau visible | 308 | 24 |

Ce ne sont pas les temps d'un téléphone : ils comparent deux versions sur ce serveur. Morceau par morceau, sans navigateur (`espace/developpeur/sondes/morceaux.gd`) : construire le niveau 600 ms, le mettre dans l'arbre la première fois 330 ms, la fois suivante 3 ms.

## Ce qui est branché (M061)
1. Le jeu s'ouvre sur l'accueil (`run/main_scene`). Il crée la seule `GameMemory` et la donne à la partie, avec le niveau déjà construit ; la partie met la boule choisie.
2. À la fin : `feuille_fin.tscn`. « Recommencer » relance la partie sans repasser par l'île ; « Retour » rouvre l'accueil avec la même mémoire, donc l'île grandie après une première arrivée. L'une prend la place de l'autre par `SceneSwap` (`jeu/regles/remplacement.gd`).
3. Le record donné à la feuille est celui d'avant la partie : c'est elle qui choisit « Ton premier temps » ou « Nouveau record ».
4. « Le jardin » est écrit dans `LEVELS` (`accueil.gd`), pas lu dans `tutoriel.json`.

## La boule poussée au doigt (M069)
Réglages en haut de `boule.gd`. Cette boule est une image, sans lien avec `conduite.tres`.

| | v8 | v9 |
|---|---|---|
| Vitesse par pixel d'un écran de 390 | 0,04 m/s | 0,09 m/s |
| Vitesse la plus haute | 6 m/s | 20 m/s |
| Frottement | 1,5 par s | 1,2 par s |

**Depuis M081**, elle compte en pixels du téléphone : 0,0975 m/s par pixel, ce qui rend 0,09 sur son téléphone large de 360. Les longueurs de `tests/envoi.tscn` aussi : 185 à 325 px arrivent toujours, 55 px jamais.

- **Aide** : si elle va déjà vers le chemin à moins de 40°, elle tourne peu à peu vers un point du chemin 2,5 m plus loin, et glisse le long des bords sans ralentir. Dans une autre direction, rien ne l'aide.
- **Entrée du pont** : un entonnoir de 1,2 m. Sur le pont, elle reste à 0,15 m du milieu au plus. Elle passe de 0,78 à 0,55 m de rayon entre 2 m avant le pont et son bout.
- **Mesuré depuis le rond**, par `tests/envoi.tscn` : de 200 à 350 px d'un écran de 390, et jusqu'à 15° de chaque côté, elle arrive toujours, aux deux étapes, à 60 et à 5 images par seconde. À 60 px, jamais. Entre les deux, elle peut s'arrêter sur le pont, et un second geste la fait repartir. Ses propres gestes de la v8 font 147 à 356 px.

## Ajouter un îlot
Un nom, le même partout : `ISLETS`, `STAGES` (sa place), `BOXES` et `get_marker` dans `reperes.gd`, avec son repère dans `reperes.tscn` ; `LEVELS`, `PLACES` et `_sheets` dans `accueil.gd` ; `LOOKS` dans `camera.gd`. La boule choisit seule le chemin le plus proche, et l'îlot où elle arrive devient le niveau de « Jouer ». Pas essayé avec deux îlots. L'île ne dessine aujourd'hui que le premier chemin (`road`), et `get_mast` ne connaît que le premier mât.

## Les grands écrans (M081)
La règle est la même que dans le niveau : `conduite.md`, « Les tailles d'écran ». Écran couché : la feuille est à droite, et `aside_px` (`accueil/camera.gd`) décale l'image pour que le lieu reste visible à gauche. Deux noms de lieux qui se toucheraient s'écartent (`get_name_shift`), vérifié par `tests/accueil.tscn`.

## Regarder et essayer
```
python -m espace.developpeur.navigateur_accueil DOSSIER [390x844:0:envoi ...]   # vrais touchers, taille:étape:partie (envoi ou lieux), une planche d'images par cas
python -m espace.developpeur.navigateur_partie DOSSIER          # la partie entière : île, niveau court, mât, fin, Recommencer, Retour, page rouverte
python -m espace.developpeur.navigateur_partie DOSSIER vrai     # le vrai « Le jardin », ouvert depuis l'île
```
```
python -m outils.jeu photo /tmp/a.png --scene res://accueil/photo.tscn --instants 0.3 -- etape=1 vue=atelier
```
`etape` : 0 ou 1. `vue` : `ile`, `roule` (la caméra pendant que la boule roule), `ilot`, `atelier`, `arbre`. `boule=x,z` la pose ailleurs. `roule` est la vue que la caméra vise à la fin du trajet : avec la boule encore sur le rond, elle peut être hors de l'image. En jeu, la caméra y glisse pendant que la boule avance ; `tests/accueil.tscn` vérifie qu'elle reste à l'écran sur tout le trajet, passé ou non (58 px du bord au moins, six tailles, deux étapes, quatre départs). Les caméras sont celles du jeu, la feuille est à sa hauteur.
