# L'île d'accueil (v8, pont ouvert en v9, petite carte en v12)

`jeu/accueil/accueil.tscn` : le jeu s'ouvre dessus. Il marche au doigt, avec les feuilles, les boutons et les boules de l'artiste (`docs/artiste/menu.md`). L'île est celle de l'artiste (`docs/artiste/accueil.md`).

## L'île : `res://art/accueil/ile_accueil.tscn` (artiste)
1. La scène contient `res://accueil/reperes.tscn`, à l'origine, sans la tourner ni l'agrandir. C'est là que sont `Boule`, `Atelier`, `Arbre`, `Ilot1`, avec en plus `Ilot1/Mat` et `Chemin`.
2. `set_stage(stage)` appelle d'abord `$Reperes.set_stage(stage)`, puis dessine l'étape : 0 premier jour, 1 après une première arrivée. Elle peut être appelée plusieurs fois.
3. `show_feats(count)` est appelée après `set_stage` : le livre est là dès le premier haut fait, jamais avant.
4. `show_balls(shelf, shown)` est appelée à l'ouverture et chaque fois que l'atelier montre une autre boule : `shelf`, les boules gagnées ; `shown`, celle du rond en pierre. L'île dessine les deux, l'accueil ne pose que la boule qui roule.

L'accueil pose lui-même la boule, la caméra, le soleil, le ciel, les noms des lieux et les boutons. L'île dessine tout le reste, mer et mât (`res://art/arrivee.tscn`, échelle 0,5) compris. Aucun contact physique.

Mètres, repère de Godot : x à droite, y en haut, **-z vers le nord**, la mer à y = 0. Places reprises de la planche ; elles sont dans `STAGES` (`reperes.gd`).

| | Étape 0 | Étape 1 |
|---|---|---|
| Terre, ellipse : milieu (x, z) ; demi-axes | (0 ; -0,5) ; 4,3 x 4,9 | (0 ; -1,7) ; 5,0 x 6,6 |
| `Atelier` : pied, tourné | (-2,55 ; -1,9), 14° : le tas de planches | (-2,95 ; -2,3), 21,8° : bâti |
| `Arbre` : le livre des hauts faits, qui garde l'ancien nom | rien | (2,85 ; -3,9) |
| `Ilot1` : milieu, 2,2 x 1,8 | (-1,0 ; -9,2) | (-1,4 ; -12,4) |
| Pont, de z à z | -4,85 à -7,45 | -7,75 à -10,65 |

`Boule`, le rond : (0 ; 0,8), rayon 1,5, aux deux étapes. Boule de 0,78 m de rayon, 0,55 sur l'îlot.

### Ce qui doit rester vrai
- **Sol plat à y = 1,35** partout où la boule peut aller : ellipse de milieu (0 ; -0,5), demi-axes 3,9 x 4,4 à l'étape 0 ; (0 ; -1,7), 4,6 x 6,0 à l'étape 1. Îlot à 1,25. Bosses et rochers en dehors, herbes et fleurs basses permises (moins de 0,3 m).
- **Le chemin** (`Chemin.curve`, ou `$Reperes.road`) : au sol, du rond au pied du mât, large de 1,75 m, 1,15 sur le pont. Le dessus du pont suit sa hauteur (arc de 0,2 m). Rien dessus, bords de 0,25 m de haut au plus.
- **La boule n'est jamais cachée** : rien de plus haut que 0,5 m au sud de z = 1, ni de grand objet ailleurs qu'aux places du tableau. `SOLIDS` arrête la boule contre un lieu, `HIDDEN` derrière lui, là où on n'en verrait plus la moitié. Chacun est un rectangle du sol, autour du repère, avec une distance tout autour. Le rectangle du livre suit le vrai dessin, sans grand cercle de vide devant ni sur les côtés. Sans livre, rien n'arrête la boule à sa place.
- **Rochers et buissons du bord** : la boule les contourne s'ils sont dans `ROUNDS` (`reperes.gd`), x, z et rayon à chaque étape.
- **Un appui touche un lieu entier** : ce qui compte est la boîte du lieu (`BOXES`, autour de son repère, tournée avec lui). Dessine dedans : atelier 4,2 x 3,5 m et 3,1 de haut, livre 3,9 x 2,9 et 2,75 de haut. Le nom s'écrit juste au-dessus de la boîte.

Une place ou une boîte te gêne : demande-la, c'est un nombre à changer dans `reperes.gd` et tout suit (caméra, chemin, appuis).

## Ce que fait l'accueil
- **Un appui** sur un lieu, ou sur son nom : la caméra et la feuille arrivent ensemble en 0,4 s, « Retour » pareil. Toucher un îlot y envoie la boule, comme « Jouer » : sa carte s'ouvre à l'arrivée.
- **Le premier jour, aucun nom** (M096) : l'atelier est vide, le livre n'existe pas, toucher leur place n'ouvre rien. Après une première arrivée (`memory.stage`), qui est aussi le premier haut fait, chacun a son nom jusqu'à ce qu'on le touche. Le livre est retenu sous un autre nom que l'arbre (`TOUCHED_AS`) : qui avait déjà touché l'arbre voit quand même « Tes hauts faits ». Un îlot n'a ni nom ni bulle.
- **Un doigt qui glisse** de 24 pixels ou plus pousse la boule, même s'il part d'un lieu. Elle reste sur l'herbe et sur le pont, jamais à l'eau, dans un lieu ni cachée derrière.
- **La boule est toujours au doigt**, sauf dans les feuilles de l'atelier et du livre. La caméra garde la vue de l'île entière : elle ne va plus vers l'îlot.
- **Presque arrêtée sur un îlot (moins de 0,5 m/s) pendant 0,5 s, doigt levé** : la petite carte monte (nom, meilleurs temps, « Jouer »). Traverser un îlot en roulant n'ouvre rien. Le niveau ne se lance pas seul.
- **Repousser la boule** referme la carte ; si elle s'arrête encore sur l'îlot, la carte revient. Pour rentrer, on la pousse vers le pont : il n'y a plus de « Retour » sur cette carte.
- **« Jouer » de l'île, ou un appui sur un îlot** : la boule y roule seule en 0,5 à 1,9 s, d'où qu'elle soit, puis la carte s'ouvre. Un appui pendant qu'elle roule : tout finit en 0,4 s. Un glissé : le doigt reprend la boule, rien ne s'ouvre.
- **Une carte ouverte n'empêche rien** : l'atelier, le livre ou un autre îlot répondent à un appui.
- **Le niveau se construit derrière l'écran de chargement de l'ouverture** (M170), une étape par image. Quand l'île se montre, tout est prêt : le niveau, et chaque feuille déjà remplie et dessinée une fois.

## Les amis (M191)
Trois petites boules à (2,95 ; 1,20), à l'étape 1 seulement, et seulement quand la page du compte a répondu (`AccountPage.is_there`) et que le réglage `AccountPage.has_friends_sheet` est allumé ; il est éteint pour l'instant (`memoire.md`, « Le compte »). Sans l'un des deux, l'île est celle de la v24 : ni image, ni nom, ni zone, ni rien qui arrête la boule.
- `_show_friends` (`accueil.gd`) met tout ensemble : l'image de l'artiste (`show_friends`), le nom, la zone et le solide (`has_friends` dans `reperes.gd`).
- Leur premier dessin se fait dans `prepare()`, derrière l'écran de chargement, même sans réponse. Si la page répond plus tard, elles viennent sur l'île au repos. Si la boule est à leur place, elles attendent qu'elle soit partie.
- Un appui appelle `open_account("amis")`, pour l'invité aussi. La caméra et la carte ouverte ne bougent pas. Le nom part au premier appui (`amis` dans la mémoire).
- Solide de 0,95 m : la boule s'arrête au bord de la bleue, 1,73 m entre les milieux.
- La zone de leur nom est plus étroite (`FRIENDS_NAME_PX`) : en 932x516, celle des autres noms couvrait la boule au départ.

## Le geste retour du téléphone (M153)
`jeu/accueil/retour.gd` (`BackGesture`), dans un navigateur seulement. Le geste ferme la feuille de l'atelier ou du livre, l'île reste. Rien d'ouvert, carte d'un îlot, partie, fin : il fait ce qu'il a toujours fait, il quitte la page du jeu.

Un navigateur ne sait que reculer dans son historique. Le jeu y met donc une ligne par feuille ouverte. « Retour » retire la ligne en même temps qu'il ferme : aucun geste ne tombe dans le vide. Page rechargée feuille ouverte : la ligne qui reste est retirée à l'ouverture. Sur le site, le jeu est dans un cadre : il écrit dans l'historique de la page autour, car un cadre oublie sa ligne au rechargement.

**Un niveau de plus** (du détail à la liste) : la feuille met `depth` à 2 quand le détail est ouvert, à 1 pour la liste, et sa fonction `go_back()` montre alors la liste (`jeu/interface/feuille.gd`). Le reste suit. Essai : `python -m espace.developpeur2.navigateur_retour DOSSIER seul`.

## Les hauts faits : la liste, la barre et le détail (M154)
`jeu/interface/feuille_hauts_faits.gd`, ouverte par le livre. Couleurs et tailles : `style.gd`, rien dans la feuille.
- **Un haut fait de plus** : une ligne dans `Feats.ALL` et son texte. La liste se range seule : « N'importe quel niveau », puis les niveaux par numéro. Dans un groupe, l'ordre est celui de la table : y mettre la même sorte ensemble, les temps du plus long au plus court.
- **« Ton record »** n'est écrit que pour les hauts faits de `TIMED`, avec le meilleur temps du niveau.
- **Une ligne inconnue ne s'écrit pas** : niveau, jour, record ou Uravi. L'Uravi, dessous, prend la place qui reste.
- **Elle s'ouvre** au niveau du dernier gagné. Le détail s'ouvre sur le même papier ; « Retour » rend la liste à la même ligne.
- **La barre** n'existe qu'à partir de cinq groupes (`RAIL_LEVELS_MIN`). La liste suit le doigt, la bulle dit le nom, le doigt qui part choisit. Un doigt repris par le téléphone rend la place d'avant.
- **Les jours** : `DayWords` (`jour.gd`), avec les mots `day_...` et `month_...` de `textes.json`.
- **Peu de lignes** : elles s'espacent pour remplir la feuille, 64 de haut au plus (`ROW_HEIGHT_MAX`).
- **Toute la hauteur de l'écran** (avis v18), comme l'atelier : `_open_full()` de `feuille.gd`, puis `_arrange()` si l'écran change. Écran debout, la feuille cache l'île ; couché, le lieu reste visible à gauche. La caméra compte 80 % couverts au plus (`LARGEST_COVERED`), sinon elle n'aurait plus rien à cadrer. La carte d'îlot et la fin gardent la hauteur de leur contenu (`_open`).

Test : `jeu/tests/hauts_faits.tscn`, avec 1, 6 et 620 lignes ; les 620 n'existent que là.

## L'écran de chargement (M074)
`jeu/regles/passage.gd` (`LoadingPassage`) le montre et le retire. L'image est `jeu/interface/chargement.tscn`, à l'artiste, avec son mode d'emploi dans `docs/artiste/menu.md`. Il est sous la racine, après la nouvelle scène et avant le journal : c'est lui qui prend les doigts.

Quand (M170) : à l'ouverture du jeu, à chaque « Jouer » et à chaque retour sur l'île. « Recommencer » n'en a pas besoin. Il vient à l'image qui suit l'appui, reste pendant la fin de la construction et la première image du niveau, et part après que la carte graphique a tout dessiné (`depart.md`), puis deux images de suite de moins de 50 ms, ou au bout de 1 s si le téléphone reste lent. Le jeu n'entend aucun doigt pendant ce temps ; ensuite le doigt joue tout de suite et l'image s'efface en 0,25 s.

**Le niveau n'est construit qu'une fois.** `GameLoader` passe de l'île à la partie et revient avec le niveau et les scènes. Au retour et aux « Jouer » suivants, il ne reste que la première image de la scène, longue elle aussi : l'écran la cache, moins longtemps.

**Une scène prépare ce qu'elle montrera plus tard** dans sa fonction `prepare()`, appelée derrière l'écran : l'accueil y dessine ses feuilles (`draw_ahead()` puis `put_away()`, dans `feuille.gd`), la partie ses cartes de fin. **Une feuille ou une carte de plus s'y ajoute**, sinon son premier dessin arrête l'image en jeu.

**Images toutes faites** : les Uravi des feuilles et des cartes, et les médailles. Un Uravi ou un dessin de haut fait change ou s'ajoute : `sh espace/developpeur2/images.sh boules` ou `medailles`, puis le mettre dans la table (`PICTURES`, `LOOKS`, `BALLS`).

Mesures de la version 10 (avant M170 ; avant : le 29/12 ; après : le 30/12), 3 essais, au milieu, en ms après l'appui, sans dessin 3D (`python -m espace.developpeur.chrono_echanges essais=3 sans_3d=1 DOSSIER_AVANT jeu`) :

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
3. Le record donné à la feuille est celui d'avant la partie : c'est elle qui choisit entre « Ton record », « Nouveau record » et rien (premier temps).
4. « Le jardin » vient de `textes.json` ; `LEVELS` (`accueil.gd`) dit la clé. Il n'est pas lu dans `tutoriel.json`.

## Les textes (M134)
Tout ce que le joueur lit vient de `jeu/textes/textes.json`, par `Texts.read("play")` (`jeu/textes/textes.gd`). Changer un texte : ce fichier seulement. Une clé absente s'écrit telle quelle à l'écran et fait échouer `tests/textes.tscn`, comme une clé qui ne sert plus.
Le nom d'un lieu s'écrit au-dessus de `get_name_point`, le haut de sa boîte (`BOXES`).
Les sept écrans, avec l'arrivée au premier temps, au même temps, moins bien et mieux : images dans `textes/`. Pour les refaire, copier `jeu/` ailleurs, y mettre `espace/developpeur2/prises.*` dans `prises/`, puis `JEU=/copie/jeu TAILLES=390x844 python espace/artiste/regarder.py DOSSIER res://prises/prises.tscn 0.9,1.9,2.9,3.9,4.9,5.9,7.0,8.2,9.4,10.6`.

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

### Sur l'îlot (M083)
Elle n'est plus aspirée au pied du mât : elle s'y arrête d'elle-même, le frottement y est de 4 par s au lieu de 1,2. Elle reste dans une ellipse de 1,5 x 1,1 m (`ISLET_ROOM`), hors du mât, de l'arbre et du rocher (`ISLET_ROUNDS`, à changer si l'artiste les bouge). Un entonnoir (`ISLET_MOUTH`) la guide vers le pont quand on la pousse vers l'île.

Mesuré par `tests/envoi.tscn` et `tests/accueil.tscn`, aux deux étapes : carte ouverte 0,5 s après l'arrêt, soit 1,5 s après le geste à l'étape 0 et 2,0 s à l'étape 1 ; de partout sur l'îlot, 4 gestes de 150 px au plus ramènent la boule sur l'île s'ils visent le pont à 15° près (207 essais par étape). Un geste qui vise à côté du pont la laisse sur l'îlot.

## Ajouter un îlot
Un nom, le même partout : `ISLETS`, `STAGES` (sa place), `BOXES` et `get_marker` dans `reperes.gd`, avec son repère dans `reperes.tscn` ; `LEVELS`, `PLACES` et `_sheets` (la même carte) dans `accueil.gd`. La boule est aidée vers le chemin le plus en face de ce que le doigt a demandé, même si un bord la dévie ensuite ; l'îlot où elle arrive devient le niveau de « Jouer ».

**Essayé avec deux îlots**, dans une copie faite par `espace/developpeur/deux_ilots.py` (tous les changements y sont) : chaque îlot ouvre sa carte, on passe de l'un à l'autre en le touchant, et un geste vers la gauche ou vers la droite mène à celui qu'on vise. Mesuré par `espace/developpeur/sondes/fourche.gd` (commande en tête), boule partie du rond, à 60 et à 10 images par seconde :

| Étape | Premier îlot | Second îlot |
|---|---|---|
| 0, gestes de 185 à 325 px | de -30° à -3° | de 0° à 30° |
| 1, gestes de 230 et 325 px | de -30° à 3° | de 6° à 30° |

À l'étape 1, 185 px ne suffisent pas pour le second, plus loin : un autre geste finit. À l'étape 1, l'atelier barre la gauche : un premier pont à x = -1,3 m n'y est pas atteint d'un geste, à -0,7 m (sa place d'aujourd'hui) oui.

Reste à faire le jour où le second niveau existe :
- **artiste** : dessiner le second îlot, son pont et son chemin (l'île ne dessine que `road`, celui du premier), et déplacer le livre, qui gêne le second pont ;
- **développeur** : `get_mast` et `_get_name_point` ne connaissent que le premier mât.

## Les grands écrans (M081)
La règle est la même que dans le niveau : `conduite.md`, « Les tailles d'écran ». Écran couché : la feuille est à droite, et `aside_px` (`accueil/camera.gd`) décale l'image pour que le lieu reste visible à gauche. Deux noms de lieux qui se toucheraient s'écartent (`get_name_shift`), vérifié par `tests/accueil.tscn`.

## Regarder et essayer
```
python -m espace.developpeur.navigateur_accueil DOSSIER [390x844:0:envoi ...]   # vrais touchers, taille:étape:partie (envoi, lieux, ou deux pour deux îlots), une planche d'images par cas
python -m espace.developpeur2.navigateur_retour DOSSIER [seul|page]   # le geste retour, jeu seul puis dans une page qui le contient
python -m espace.developpeur.navigateur_partie DOSSIER          # la partie entière : île, niveau court, mât, fin, Recommencer, Retour, page rouverte
python -m espace.developpeur.navigateur_partie DOSSIER vrai     # le vrai « Le jardin », ouvert depuis l'île
```
```
python -m outils.jeu photo /tmp/a.png --scene res://accueil/photo.tscn --instants 0.3 -- etape=1 vue=atelier
```
`etape` : 0 ou 1. `vue` : `ile`, `atelier`, `arbre` (le livre). `boule=x,z` la pose ailleurs. `tests/accueil.tscn` vérifie que la boule reste à l'écran sur tout le trajet (58 px du bord au moins) et jamais sous la carte. Les caméras sont celles du jeu ; la feuille y garde sa hauteur d'avant la v19, pour laisser voir le lieu.
