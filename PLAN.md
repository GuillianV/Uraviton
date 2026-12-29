# Plan du jeu

**Le jeu.** On pousse une bille au doigt, vue de derrière, sur un chemin de matières qu'on reconnaît (herbe, granit, quartz, bois, plastique). On va jusqu'à l'arrivée sans tomber, le plus vite possible. Trois niveaux de moins d'une minute, un pouce, un téléphone tenu debout.

## Version 1 : la bille seule
Question posée à l'utilisateur : **la conduite te plaît-elle ?**
- Un terrain d'essai d'environ 40 x 40 m : herbe plate, rampe douce, virages entre des bords, passage étroit, blocs à contourner, un bord sur le vide.
- Le jeu s'ouvre directement sur la bille, sans menu. Une chute ramène au départ en moins d'une seconde.
- Une caméra qui ne se retourne pas quand la bille rebondit.
- Matières et lumière lisibles : `jeu/art/soleil.tscn` avec `jeu/art/ambiance.tres`, un bord de quartz partout où l'on peut tomber, aucun rouge ailleurs que sur la bille (voir `docs/artiste/style.md`).

## Version 2 : après l'avis sur la version 1
3 niveaux, arrivée, chrono, recommencer en un appui, choix du niveau, sons (roulement, choc, arrivée) et bouton pour les couper.

## Décisions
| Décision | Raison |
|---|---|
| La poussée reste celle du prototype : le déplacement du doigt pousse, doigt immobile = rien | C'est l'idée de l'utilisateur. On règle la force, on ne change pas le principe |
| La caméra est refaite | Dans le prototype elle suit la vitesse : au rebond elle fait demi-tour et le même geste pousse à l'envers (lu dans le code, pas encore senti sur un téléphone) |
| Une seule conduite dans la version 1, pas de choix A ou B | L'avis ne porte que sur la version entière : avec deux conduites on ne saurait pas laquelle est jugée |
| Un petit terrain au lieu de 100 x 100 m | Chaque situation à quelques secondes du départ |
| Deux pannes sont corrigées avant de publier : le deuxième doigt et les sauts aux jointures | Le joueur les prendrait pour la conduite (`docs/testeur/version1.md`). Refait par le chef sur 300 parties neuves : 221 sauts avant, 2 après, au coin de la planche quand la bille est déjà au-dessus du vide |
| Le format des niveaux attend la version 2 | Il dépend d'une conduite pas encore jugée |
| Les images de 2023 sont gardées, recolorées | Leur site les donne en CC0 (`docs/artiste/sources.md`). Le ciel de montagne et les rampes, d'origine inconnue, ne sont pas repris |

## Suppositions à vérifier sur le téléphone
- 0,07 m/s par pixel (écran large de 390) est une bonne force. Le prototype avait 0,18 : un geste de 100 pixels faisait rouler la bille 14 m, contre 4,4 m maintenant (mesuré).
- Une vitesse limitée à 12 m/s suffit pour s'amuser.
- Lors d'un demi-tour, la bille roule vers le joueur presque 2 s avant que la caméra soit derrière elle, et jusqu'à 5,2 s si les gestes vers soi se suivent de près (43 fois en 300 parties du robot) : gênant ou non ? À regarder dans les parties enregistrées avant d'y toucher.
- La planche est l'endroit le plus dur : 166 des 228 chutes du robot. Un humain tombera peut-être ailleurs.
- 60 images par seconde : rien ne permet de le mesurer ici.

- Deux doigts qui glissent ensemble poussent deux fois plus : gênant ou non ?

## Coupé
Tonneaux à pousser, grand cylindre penché, boîte à 16 m de haut, menu et sons en version 1. Boutique, compte, monnaie, publicité, quatrième niveau : jamais dans cette étape.
