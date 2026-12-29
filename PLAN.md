# Plan du jeu

**Le jeu.** On pousse une bille au doigt, vue de derrière, sur un chemin de matières qu'on reconnaît (herbe, granit, quartz, bois, plastique). On va jusqu'à l'arrivée sans tomber, le plus vite possible. Trois niveaux de moins d'une minute, un pouce, un téléphone tenu debout.

## Avis reçus
- **v1, Fun (la caméra)** : « fluide et bien ». Accélération trop forte, pas assez de poids, chocs trop faibles. D'où la version 2 : bille lourde, rebond, sons, bouton recommencer, panneau de réglages.
- **v2, Fun (la bille)** : « C'est bien, mais quand je pars en arrière la caméra ne se tourne pas. Pour des micro-mouvements en arrière c'est ok, mais quand je commence à foncer, elle doit se remettre face à la direction. »
- **Ses réglages deviennent les nôtres** : `push_mps_per_pixel` 0,0126, `push_spread_s` 0,305, `turn_strength` 1,552, `max_speed_mps` 16, `drag_per_s` 0,694, `wall_bounce` 0,395.

Vu dans sa partie de la v2 (session 3f7a985d64a6d92c, 412 s, dont environ 326 s à rouler) :
- 19 fois, la bille est revenue vers la caméra pendant 0,8 s ou plus. Son « pénible » (315 s) suit un recul de 2,2 s à 14,5 m/s ; juste avant, un autre de 3,8 s à 17 m/s. Il tire alors sans arrêt vers lui.
- **Cause probable, lue dans `camera.gd`, à confirmer en rejouant ses gestes** : la caméra ne tourne que si le doigt n'a pas tiré vers le joueur depuis 0,35 s. Avec une bille lourde, il faut tirer sans arrêt : elle ne tourne presque jamais.
- 10 chutes, soit 1,8 par minute, 9 autour de la planche et de ses bouts (x 5 à 15). Aucune plainte à ce sujet. 58 à 60 images par seconde.
- Deux réglages sont au bout de leur barre, ou presque : vitesse maximum (100) et accélération (1). Il aurait peut-être été plus loin : supposé, donc on élargit les barres.
- Rien sur les sons : ni bien, ni mal.

## Version 3 : les 3 niveaux
Avec sa bille, et la caméra qui se retourne quand il fonce en arrière. 3 niveaux de 20 à 60 s, arrivée, chrono avec meilleur temps, choix du niveau (les trois ouverts, un appui et on joue). Le panneau de réglages reste : il pourra ajuster sa bille dans de vrais niveaux.

**Noms convenus entre artiste et développeur** (l'artiste fait la scène, le développeur la branche ; ceux de la version 2 restent) :
| Scène | Fonctions | Signaux |
|---|---|---|
| `res://interface/menu.tscn`, choix du niveau | `show_levels(levels: Array)`, une entrée par niveau : `{number, name, best_s}`, `best_s` 0 = jamais fini | `level_chosen(number: int)` |
| `res://interface/ecran_jeu.tscn` | `show_time(time_s: float)` | `restart_pressed`, `menu_pressed` |
| `res://interface/resultat.tscn` | `show_result(time_s: float, best_s: float, is_record: bool, has_next: bool)` | `next_pressed`, `restart_pressed`, `menu_pressed` |
| `res://art/arrivee.tscn`, posée au bout du chemin, sol en y 0, on arrive vers -z | `celebrate()` | |
| `res://sons/sons.tscn` | `checkpoint()`, `finish()` | |

**Règle des niveaux : aucun piège.** Partout où la bille peut se poser, on peut revenir au chemin avec des gestes, ou bien c'est une chute. Donc aucun creux fermé : les coins sont pleins. Penser aussi à une bille qui arrive par les airs ou roule sur un mur.

**Chutes** : retour au dernier relais passé, le chrono continue. « Recommencer » ramène au départ, chrono à zéro. Le chrono part à la première poussée.

## Décisions
| Décision | Raison |
|---|---|
| La poussée reste celle du prototype : le déplacement du doigt pousse, doigt immobile = rien | C'est l'idée de l'utilisateur. On règle la force, on ne change pas le principe |
| La caméra est refaite | Dans le prototype elle suit la vitesse : au rebond elle fait demi-tour et le même geste pousse à l'envers (lu dans le code, pas encore senti sur un téléphone) |
| Une seule conduite dans la version 1, pas de choix A ou B | L'avis ne porte que sur la version entière : avec deux conduites on ne saurait pas laquelle est jugée |
| Un petit terrain au lieu de 100 x 100 m | Chaque situation à quelques secondes du départ |
| Deux pannes sont corrigées avant de publier : le deuxième doigt et les sauts aux jointures | Le joueur les prendrait pour la conduite (`docs/testeur/version1.md`). Refait par le chef sur 300 parties neuves : 221 sauts avant, 2 après, au coin de la planche quand la bille est déjà au-dessus du vide |
| La version 2 refait la bille, les niveaux passent en version 3 | Ses mots sur l'accélération et le poids. Le chef avait d'abord conclu du « Fun » que la conduite convenait : c'était faux |
| Le panneau arrive dès la version 2 | L'utilisateur trouve lui-même sa conduite, sans un aller-retour par essai. Ses valeurs envoyées deviennent celles de `conduite.tres` |
| La caméra ne change que pour les départs en arrière | « Fluide et bien » en v1, sa seule gêne en v2 |
| Le son et la réponse visible du choc arrivent avec le rebond | Un rebond seul ne suffit peut-être pas à faire sentir l'impact (supposé) |
| Trois niveaux ouverts dès le début | Avec trois niveaux, bloquer le suivant n'apporte que de l'attente |
| Les images de 2023 sont gardées, recolorées | Leur site les donne en CC0 (`docs/artiste/sources.md`). Le ciel de montagne et les rampes, d'origine inconnue, ne sont pas repris |

## Suppositions à vérifier sur le téléphone
- Ses réglages, choisis sur le terrain d'essai, conviennent aussi dans un niveau.
- Une bille qui s'arrête lentement ne rend pas les niveaux trop durs : chemins larges d'abord.
- Les sons sont bons : mesurés, jamais écoutés.
- Son pouce reste au milieu et à droite : 90 % des glissés entre x 149 et 325, y 195 et 497, sur un écran de 390 x 665. Une seule partie, donc une indication pour placer les boutons, pas une règle.
- Deux doigts qui glissent ensemble poussent deux fois plus : pas arrivé, il joue à un doigt.

## Coupé
Tonneaux à pousser, grand cylindre penché, boîte à 16 m de haut, terrain d'essai dans le menu, dessin des relais, niveaux à débloquer. Boutique, compte, monnaie, publicité, quatrième niveau : jamais dans cette étape.
