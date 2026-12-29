# Plan du jeu

**Le jeu.** On pousse une bille au doigt, vue de derrière, sur un chemin de matières qu'on reconnaît (herbe, granit, quartz, bois, plastique). On va jusqu'à l'arrivée sans tomber, le plus vite possible. Trois niveaux de moins d'une minute, un pouce, un téléphone tenu debout.

## Version 1 : avis « Fun » (29/12/2026)
Ses mots : « La gestion de la camera est fluide et bien ». Une seule partie, 119 s, 59 images par seconde du début à la fin.
- **Vu** : 73 s de conduite, 507 m, 7,2 m/s en moyenne, souvent près des 12 m/s. Aucune chute, au moins 3 passages sur la planche.
- **Vu** : les deux moments « pénible » (79 et 115 s) ont la même cause. À 72 s la bille s'envole du plateau, passe le vide, roule sur le haut d'un mur et tombe dans le creux fermé derrière un coin coupé (x -9, z -19). Elle n'en sort plus : quelques gestes, puis plus rien jusqu'à la fin.
- **Déduit** : la gêne vient du décor et de l'absence de bouton « recommencer », pas de la conduite. On ne touche ni à la conduite ni à la caméra.
- **Supposé** : la planche de 2 m est trop facile pour lui ; le robot, qui y tombe beaucoup, joue moins bien que lui.

## Version 2 : 3 niveaux
3 niveaux de 20 à 60 s, arrivée, chrono avec meilleur temps, recommencer en un appui, choix du niveau (les trois ouverts), sons (roulement, choc, arrivée) et bouton pour les couper. Le jeu s'ouvre sur le choix du niveau : un appui et on joue. Le terrain d'essai ne sert plus qu'aux tests.

**Règle des niveaux : aucun piège.** Partout où la bille peut se poser, on peut revenir au chemin avec des gestes, ou bien c'est une chute. Donc aucun creux fermé : les coins sont pleins. Penser aussi à une bille qui arrive par les airs ou roule sur un mur.

**Chutes** : retour au dernier relais passé, le chrono continue. « Recommencer » ramène au départ, chrono à zéro. Le chrono part à la première poussée.

**Noms convenus entre artiste et développeur** (l'artiste fait la scène, le développeur la branche) :
| Scène | Fonctions | Signaux |
|---|---|---|
| `res://interface/menu.tscn` | `show_times(best_times_s: Array)`, 0 = jamais fini | `level_chosen(number: int)`, de 1 à 3 |
| `res://interface/ecran_jeu.tscn` | `show_time(seconds: float)`, `show_finish(seconds: float, best_s: float, has_next: bool)`, `hide_finish()` | `restart_pressed`, `menu_pressed`, `next_pressed` |
| `res://sons/sons.tscn` | `roll(speed_mps: float, material: String)`, 0 = silence, `hit(speed_mps: float)`, `finish()` | |
| `res://art/arrivee.tscn` | dessin seul, posé au sol, large de 4 m, on passe dedans selon z | |

Le bouton du son agit seul, sans branchement. Un doigt posé sur un bouton ne pousse pas la bille ; un geste de conduite qui passe sur un bouton ne l'appuie pas.

## Décisions
| Décision | Raison |
|---|---|
| La poussée reste celle du prototype : le déplacement du doigt pousse, doigt immobile = rien | C'est l'idée de l'utilisateur. On règle la force, on ne change pas le principe |
| La caméra est refaite | Dans le prototype elle suit la vitesse : au rebond elle fait demi-tour et le même geste pousse à l'envers (lu dans le code, pas encore senti sur un téléphone) |
| Une seule conduite dans la version 1, pas de choix A ou B | L'avis ne porte que sur la version entière : avec deux conduites on ne saurait pas laquelle est jugée |
| Un petit terrain au lieu de 100 x 100 m | Chaque situation à quelques secondes du départ |
| Deux pannes sont corrigées avant de publier : le deuxième doigt et les sauts aux jointures | Le joueur les prendrait pour la conduite (`docs/testeur/version1.md`). Refait par le chef sur 300 parties neuves : 221 sauts avant, 2 après, au coin de la planche quand la bille est déjà au-dessus du vide |
| Conduite et caméra ne changent pas en version 2 | Avis « Fun », caméra citée comme raison, aucune plainte sur la poussée |
| Trois niveaux ouverts dès le début | Avec trois niveaux, bloquer le suivant n'apporte que de l'attente |
| Les images de 2023 sont gardées, recolorées | Leur site les donne en CC0 (`docs/artiste/sources.md`). Le ciel de montagne et les rampes, d'origine inconnue, ne sont pas repris |

## Suppositions à vérifier sur le téléphone
- 0,07 m/s par pixel et 12 m/s au plus conviennent : rien ne dit le contraire, il n'en a pas parlé.
- Les demi-tours lents de la caméra ne gênent pas : il en a fait et trouve la caméra « fluide ».
- Son pouce reste au milieu et à droite : 90 % des glissés entre x 149 et 325, y 195 et 497, sur un écran de 390 x 665. Une seule partie, donc une indication pour placer les boutons, pas une règle.
- Deux doigts qui glissent ensemble poussent deux fois plus : pas arrivé, il joue à un doigt.

## Coupé
Tonneaux à pousser, grand cylindre penché, boîte à 16 m de haut, terrain d'essai dans le menu, dessin des relais, niveaux à débloquer. Boutique, compte, monnaie, publicité, quatrième niveau : jamais dans cette étape.
