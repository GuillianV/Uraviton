# Hauts faits : les mots du prochain panneau (M111, exemples refaits en M131, ordre en M139)

## Les choses réelles, une par dessin
**Aucun exemple ne parle d'une chose qui n'est pas dans le jeu.** Tout vient du vrai niveau, regardé en photos, et de `docs/niveaux/tutoriel.md`. Le nom de gauche est écrit dans `hauts_faits.json`, dans `thing` de chaque exemple : l'icône peut se choisir avec lui, sans liste d'identifiants.

| `thing` | Chose | Ce qu'on en voit | Exemples |
|---|---|---|---|
| `chrono` | Le chrono | le temps de la partie, le record | `level_1`, `level_2`, `level_3`, `level_30`, `level_31`, `level_32`, `any_4`, `any_6`, `any_7` |
| `mat` | Le mât d’arrivée | blanc, drapeau jaune à étoile, un mur derrière | `level_33`, `level_34` |
| `mur` | Un mur | en pierre, bas, au bord du chemin | `level_5`, `level_35`, `level_36`, `level_37`, `any_15` |
| `bloc` | Les deux blocs de pierre | blancs, plats, un passage étroit entre eux, après le premier tremplin | `level_38`, `level_39` |
| `trou` | Un trou | le chemin s’arrête, puis reprend plus loin | `level_40`, `any_9`, `any_16` |
| `tremplin` | Un tremplin | en terre, bande blanche en haut ; il y en a 4 | `level_42`, `level_43` |
| `montee` | La grande montée | en terre, longue ; en haut, le sommet | `level_44`, `level_45` |
| `descente` | Une descente | en terre ; la plus longue part du sommet | `level_46` |
| `virage` | Un virage | le chemin tourne, entre deux murs | `level_47`, `any_17` |
| `etroit` | Le chemin étroit | en terre, sans mur, le vide des deux côtés | `level_48`, `level_49` |
| `raccourci` | Le raccourci | le chemin se sépare en deux : tout droit, ou à droite par le tremplin | `level_50`, `level_51` |
| `uravi` | Un Uravi | la boule du joueur | `level_52`, `any_5` |
| `doigt` | Le doigt | une poussée sur l’écran | `level_53`, `level_54`, `level_55`, `any_18` |
| `chute` | Une chute | l’Uravi tombe du chemin | `level_56`, `any_12` |
| `distance` | La distance | les mètres roulés | `level_57`, `any_13` |
| `calendrier` | Le calendrier | le jour où l’on joue | `any_20`, `any_14` |

**Dans le jeu, mais aucune phrase n'en parle :**
- Sapins, chênes, buissons, fleurs, rochers, souches, troncs, clôtures, ruines, papillons, lac, mer : ils sont hors du chemin, et sortir du chemin compte comme une chute. Le joueur ne peut rien y faire.
- L'île (abri, arbre, petit pont, mât) : il n'y a pas de partie sur l'île, donc rien à y réussir.

**Pour l'artiste, ce qui change :**
- Identifiants enlevés : `level_4`, `level_6` à `level_29`, `any_1`, `any_2`, `any_3`, `any_8`, `any_10`, `any_11`. Un identifiant gardé garde sa phrase ; les phrases nouvelles vont de `level_30` à `level_57` et de `any_15` à `any_20`. `any_19` (« Jouer 7 jours de suite ») est enlevé, remplacé par `any_20`.
- Dans `m114_fin.gd`, `level_2` et `level_19` deviennent `level_53` (avec l'Uravi **jaune**) et `level_38`, tous les deux du jardin. Dans `m114.gd`, `TARGET` devient `level_39`, qui est bien dans « Les ruines ».
- `icones.gd` : les dessins « cloche » et « quille » ne servent plus.

---

Pour des images seulement : rien n'est dans le jeu. Tout est aussi dans `hauts_faits.json`, à lire par programme.

**Images montrées à l'utilisateur : prendre seulement les exemples.** Les vrais hauts faits (`real_secret`) sont cachés, et il joue aussi.

## 1. Les mots
| Où | Clé | Texte | Pourquoi |
|---|---|---|---|
| Île, au-dessus du livre, jusqu'au premier appui | `place_book` | Tes hauts faits | le même mot que le titre qui s'ouvre |
| Liste, titre | `feats_title` | Tes hauts faits | sans lui, « Finir en moins de 40 s » se lit comme une chose à faire |
| Liste, groupe commun, en premier | `group_anywhere` | N’importe quel niveau | voir plus bas |
| Liste, autres groupes | `levels` | Le jardin | le nom du niveau, seul |
| Détail, en haut | | la phrase, avec son icône | la même que dans la liste |
| Détail | | Le jardin | le niveau où il a été gagné, sans « Niveau : » |
| Détail | `days` | 28 décembre | sans « Obtenu le ». « Aujourd’hui », « Hier », et l'année si ce n'est pas celle-ci |
| Détail | `detail_best` | Ton record, puis 0:23,8 | les mots de l'arrivée |
| Détail | `detail_ball` | Uravi débloqué, puis son image | sans les mots, on croit voir l'Uravi avec lequel on a joué. Pas son nom : l'image le montre |
| Liste et détail | `back` | Retour | comme partout |
| Fin de niveau | | l'icône avec une coche, et la phrase, rien d'autre | sans la coche, la phrase se lit comme une chose à faire (M123, `hauts_faits_ecrans.md`). S'il gagne un Uravi : « Uravi débloqué » et son image |

Une ligne sans contenu ne s'écrit pas : pas de record pour « Toucher les deux blocs de pierre », pas d'Uravi si aucun n'est gagné. `details` donne quatre cas ; `level_53` a toutes les lignes, `level_38` presque aucune.

Pas de texte pour une liste vide (l'objet n'ouvre rien avant le premier haut fait), ni « 12 sur 20 » : on ne montre que les gagnés. Un niveau sans haut fait gagné n'est pas dans la liste.

Le groupe commun, trois versions :
1. « N’importe quel niveau » **Gardée** : on comprend qu'un seul niveau suffit, celui qu'on veut.
2. « Tous les niveaux » : on croit qu'il faut le refaire dans chacun.
3. « Partout » : plus court, mais on ne sait pas de quoi on parle.

Le nom du livre, trois versions :
1. « Tes hauts faits » **Gardée** : dit ce qu'on trouve dedans, et c'est déjà le titre de la liste et le nom de l'arbre.
2. « Hauts faits » : plus court, mais on peut croire à une liste de choses à faire.
3. « Ton livre » : on voit déjà que c'est un livre, pas ce qu'il contient.

## 2. La règle d'une phrase
1. Elle commence par un verbe : Finir, Passer, Sauter, Toucher.
2. On sait sans hésiter si c'est réussi : un chiffre, ou une chose de la liste du haut. Jamais « vite », « bien », « presque ».
3. Elle ne répète pas le nom du niveau : il est juste au-dessus dans la liste, et juste dessous dans le détail.
4. Les mots du jeu : Uravi, niveau, haut fait, saut, mur, chemin, mât d'arrivée. Secondes : « 25 s ». Pas de point à la fin.
5. **Une ligne, 40 lettres au plus, espaces compris, et 304 de large** dans la taille de la liste actuelle (17, avec l'icône à gauche). Le jeu fait toujours 390 de large sur un téléphone debout, donc 360 donne la même coupe, en plus petit. Le plus large des exemples fait 282, et 286 avec les vrais. Dans le fichier, une espace insécable lie un chiffre à son unité, pour ne jamais couper « 50 / s ». Une flèche à droite de la ligne ne doit pas prendre plus de 18, marge comprise.

Mesure : `godot --headless --path jeu --script "$PWD/espace/textes/mesurer.gd" -- "$PWD/docs/textes/hauts_faits.json"`

## 3. Les six vrais hauts faits, cachés
| Nom dans le code | Groupe | Phrase | Record |
|---|---|---|---|
| `arrivee` | N’importe quel niveau | Finir un niveau | – |
| `mat_en_vol` | N’importe quel niveau | Toucher le mât d’arrivée en plein saut | – |
| `mur` | N’importe quel niveau | Sauter un mur et retomber sur le chemin | – |
| `grand_vol` | N’importe quel niveau | Faire un saut de plus de 40 mètres | – |
| `minute` | Le jardin | Finir en moins d’une minute | 0:51,8 |
| `sans_chute` | Le jardin | Finir sans tomber | – |

Deux sont plus courts que dans `textes.json`, où ils contiennent « Le jardin » (règle 3). À changer là-bas seulement si le panneau est choisi. Les records et les dates sont inventés.

**Pour ne pas les faire deviner**, aucun exemple ne parle de finir sans tomber, de passer par-dessus un mur, de toucher le mât en l'air ni de la longueur d'un saut. Dans Le jardin, aucun temps à battre. Le seul Uravi montré en récompense est le jaune, gagné à la première arrivée ; le bleu, la pastèque, le ballon, l'agate et le galet viennent chacun d'un haut fait caché.

## 4. Exemples
Les choses sont vraies, les hauts faits sont inventés. Les chiffres suivent les 22 arrivées de l'utilisateur dans `/avis` : de 18 à 45 s et de 66 à 135 poussées, sauf une partie de 116 s et 178 poussées. Je n'ai pas essayé chaque phrase en jouant.

**L'ordre (M139)** : même sorte ensemble, puis du plus facile au plus dur. Les temps et les poussées se rangent par leur chiffre. Pour les autres sortes (murs, montée, raccourci…), la difficulté est supposée, pas mesurée.

**« Jouer 7 jours différents »**, trois versions :
1. « Jouer 7 jours différents » **Gardée** : un jour manqué ne fait rien perdre, et « différents » se lit déjà dans « 5 Uravis différents ».
2. « Jouer 7 jours en tout » : on peut comprendre 7 fois 24 heures de jeu.
3. « Jouer 7 jours, dans n’importe quel ordre » : 40 lettres, le maximum, et des jours n'ont pas d'ordre.

### Dans un niveau
| Exemple | Phrase | Record |
|---|---|---|
| `level_3` | Finir en moins de 1 min 30 s | 1:12,4 |
| `level_30` | Finir en moins de 50 s | 0:47,6 |
| `level_2` | Finir en moins de 40 s | 0:38,2 |
| `level_1` | Finir en moins de 25 s | 0:23,8 |
| `level_31` | Finir entre 38 s et 39 s | – |
| `level_32` | Battre ton record 3 fois de suite | – |
| `level_34` | Toucher le mur du fond avant le mât | – |
| `level_33` | Faire 3 tours du mât sans le toucher | 4 tours |
| `level_35` | Toucher 10 murs avant l’arrivée | 12 murs |
| `level_36` | Toucher 20 murs avant l’arrivée | 23 murs |
| `level_37` | Toucher 3 murs en moins de 2 s | 4 murs |
| `level_5` | Finir sans toucher un seul mur | – |
| `level_38` | Toucher les deux blocs de pierre | – |
| `level_39` | Passer entre les blocs sans les toucher | – |
| `level_40` | Sauter un trou sans toucher l’écran | – |
| `level_43` | Sauter 4 tremplins dans la même partie | – |
| `level_42` | Faire demi-tour sur un tremplin | – |
| `level_45` | S’arrêter en haut de la grande montée | – |
| `level_44` | Passer la grande montée en moins de 3 s | 2,4 s |
| `level_46` | Passer une descente sans pousser | – |
| `level_47` | Passer 3 virages sans toucher un mur | 5 virages |
| `level_49` | S’arrêter sur le chemin étroit | – |
| `level_48` | Passer le chemin étroit en moins de 2 s | 1,6 s |
| `level_51` | Finir sans prendre le raccourci | – |
| `level_50` | Finir par le raccourci | – |
| `level_52` | Finir avec l’Uravi jaune | – |
| `level_55` | Rouler 3 s sans toucher l’écran | 4,1 s |
| `level_53` | Finir en moins de 80 poussées | 68 poussées |
| `level_54` | Finir en moins de 60 poussées | 57 poussées |
| `level_56` | Tomber 3 fois dans la même partie | 5 chutes |
| `level_57` | Rouler 500 m avant l’arrivée | 612 m |

### N’importe quel niveau
| Exemple | Phrase | Record |
|---|---|---|
| `any_7` | Battre ton record dans 5 niveaux | – |
| `any_6` | Battre ton record de moins de 0,1 s | – |
| `any_4` | Finir deux fois avec le même temps | – |
| `any_15` | Toucher 1 000 murs en tout | – |
| `any_9` | Faire 3 sauts en moins de 10 s | 5 sauts |
| `any_16` | Sauter 500 trous en tout | – |
| `any_17` | Passer 1 000 virages en tout | – |
| `any_5` | Finir avec 5 Uravis différents | – |
| `any_18` | Pousser 10 000 fois en tout | – |
| `any_12` | Tomber 100 fois en tout | – |
| `any_13` | Rouler 10 km en tout | – |
| `any_20` | Jouer 7 jours différents | – |
| `any_14` | Jouer un 29 février | – |

Un total (« Tomber 100 fois en tout ») n'a pas de record.

### Noms de niveaux
« Le jardin » est le vrai. Les 29 autres sont des exemples : La plage, Le port, Le phare, La forêt, La rivière, Le moulin, La carrière, Le village, Le marais, La falaise, Le verger, Le volcan, La grotte, Le désert, La cascade, Le château, La ferme, Le glacier, Les dunes, Le canyon, La mine, Le vignoble, Les rizières, Le barrage, La bambouseraie, Les ruines, Le col enneigé, La baie, Le sommet.

## 5. Les deux listes, prêtes
- `list_5` : cinq lignes, deux groupes, que des exemples.
- Les deux listes suivent l'ordre du paragraphe 4. Le jardin n'a aucun temps à battre, à cause du vrai haut fait caché.
- `list_600` : 600 lignes, le groupe commun puis 30 niveaux, de 8 à 29 lignes chacun. Une phrase ne revient jamais deux fois dans un groupe, mais elle revient d'un niveau à l'autre.

Chaque ligne est un `id` à chercher dans `examples_level` ou `examples_anywhere`. Pour refaire le fichier : `python espace/textes/hauts_faits.py`.

## Regardé
Les écrans de l'artiste (M114) dans une copie du jeu, avec ces phrases. En 360x640 : la liste de 5, le début de celle de 600, un détail et une fin de niveau. En 932x516 : la liste de 5. Rien de coupé. Les icônes y étaient les anciennes, choisies à peu près.

**M139**, dans une copie du jeu, en 360x640 et 932x516 : la liste de 5, le début de celle de 600, et l'île avec le nom au-dessus du livre, à côté de « Ton atelier » puis de « Choisir ton Uravi » : les deux noms ne se touchent pas. « Les ruines » (1 min 30 s, 50 s, 40 s, 25 s) et « Jouer 7 jours différents » en 360x640 seulement. Rien de coupé.

## À savoir
- **Artiste** : pour le nom du livre, j'ai pris un point 2,6 au-dessus de son pied. Le bas des lettres touche le haut des pages : le poser un peu plus haut.
- **Artiste** : « Retour » porte aujourd'hui le dessin de l'île. Depuis le détail, il ramène à la liste : ce dessin y serait faux.
- **Si le panneau est choisi** : le jeu ne garde aujourd'hui que l'ordre des hauts faits. Il faudra garder aussi le niveau, la date et le record de chacun (`jeu/regles/memoire.gd`).
