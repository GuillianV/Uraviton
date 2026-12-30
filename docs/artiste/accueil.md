# L'île d'accueil (M059)

`jeu/art/accueil/ile_accueil.tscn`. Images : `accueil/etape0.jpg` et `accueil/etape1.jpg` (debout 360x614, couché 932x516). Places, caméras et chemin : `docs/developpeur/accueil.md` ; rien n'est posé à la main ici, tout suit `reperes.gd`.

## S'en servir
| Appel | Effet |
|---|---|
| `set_stage(stage)` | 0 : premier jour, un tas de planches, rien à la place du livre. 1 : atelier bâti, décor rempli |
| `show_feats(count)` | le livre des hauts faits, au repère `Arbre` : absent à 0 et à l'étape 0, le même pour 1 ou 600. Couronne en relief à gauche, page de droite blanche, toujours |
| `show_balls(shelf, shown)` | en plus de la mission. `shelf` : les boules gagnées, dans l'étagère, six au plus, dans l'ordre donné (`Array[String]`) ; `shown` : celle du rond, `""` pour aucune. La boule montrée n'est pas dessinée deux fois. Rien à l'étape 0. À appeler aussi quand `feuille_atelier` montre une autre boule |
| `show_friends(is_shown)` | les trois petites boules des amis (bleue, jaune, ballon ; rayons 0,50, 0,42 et 0,36 m, autour de (2,95 ; 1,20)), et les deux touffes de fleurs à leur seconde place. **Cachées au départ** (M184). Rien à l'étape 0. Tout est fait au chargement, l'appel ne fait que montrer ou cacher ; le premier se fait derrière l'écran de chargement |

`show_feats` et `show_balls` se rappellent seuls après `set_stage`. Aucun contact physique.

## Comment c'est fait
- **Dans Godot** : terre, plage, chemin, pont, pierres (`sol.gd`, `terre.gdshader`), mer (`mer.gdshader`, l'écume suit deux ellipses).
- **Dans Blender** : `docs/artiste/modeles/accueil_objets.py` refait sept objets (atelier, planches, deux nuages, deux fleurs, un sapin), `livre.py` le livre (2 392 triangles, 120 Ko ; agrandi de 7 % dans l'île, `BOOK_SIZE`). Le reste vient du niveau (`art/objets`, `art/ile`).
- Tous les objets fixes sont réunis en un seul dessin.
- Sept nuages de plus à gauche et à droite à chaque étape, pour un écran large (M084, `large/`). Au téléphone, seuls leurs bouts dépassent.
- Bois de l'atelier : à mi-chemin entre `wood` et `wood_dark`. `wood` seul devient rouge brique à côté de la boule.

## Mesuré ici
Les totaux de triangles de cette page datent d'avant M110 : **trop bas**, Godot 4.8 oublie les exemplaires. Les vrais : `vivant/LISEZ-MOI.md`, « De loin ».

Mesuré avec l'ancien arbre, pas refait avec le livre (M151). Dix vues, trois tailles, six boules à l'étape 1. Budget du niveau : 110 000 triangles, 109 270 au plus.

| | Triangles | Appels de dessin |
|---|---|---|
| Étape 0 | 34 916 à 40 036 | 13 à 17 |
| Étape 1 | 74 252 à 78 996 | 27 à 31 |

## Différences avec la planche
- Un seul îlot, demandé. Pas de champignons rouges : le rouge reste à la boule.
- Le livre remplace l'arbre et ses médailles, refusées (M151). Sapins à 648 triangles, au lieu des siens, bien plus détaillés.
- Lumière du jeu : ombres plus nettes, pas de lumière douce comme dans Blender.

## Faible
- Rochers et buissons du bord : la boule peut entrer dedans si on la fait rouler là (demandé au développeur, `SOLIDS`). Fleurs et herbes ont 0,45 à 0,7 m de haut, plus que les 0,3 m convenus : la boule passe dessus, regardé, cela ne se voit pas mal.
- Étape 1, vue de départ en 390x665 et 360x640 : la boule est sous le bas de l'écran tant qu'elle n'a pas avancé. C'est la caméra, pas l'île.
- En 390x665 et 360x640, le livre et l'atelier sont petits au-dessus de leur feuille, mais entiers.
- La boule peut entrer dans le livre tant que `SOLIDS.arbre` a la taille de l'ancien tronc (demandé, M151).
- L'ombre du livre dépasse sur le sable et l'eau, à droite.
- Pas vu sur un vrai téléphone.

## À brancher pour les amis (M184)
Pas encore dans `reperes.gd` : milieu `FRIENDS_AT` (2,95 ; 1,20), nom à 1,05 m du sol, milieu du toucher à 0,4 m, zone de 64 au moins. Un solide d'environ 0,95 m de rayon (*proposé, pas essayé*), sinon l'Uravi traverse les trois boules.

## Regarder
```
TAILLES=390x844,390x665,360x640 python espace/artiste/regarder.py /tmp/ile res://vitrines/accueil.tscn 0.4 etape=1 vue=ile hauts=1 boules=6 montree=ballon
```
`vue` : `ile`, `roule`, `ilot`, `atelier`, `arbre`. `amis=1` montre les trois petites boules. `boule=x,z` la pose ailleurs. `compte=/tmp/n.txt` écrit triangles et appels de dessin.
