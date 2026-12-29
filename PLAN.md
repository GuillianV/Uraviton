# Plan du jeu

**Le jeu.** On pousse une bille au doigt, vue de derrière, sur un chemin de matières qu'on reconnaît (herbe, granit, quartz, bois, plastique). On va jusqu'à l'arrivée sans tomber, le plus vite possible. Trois niveaux de moins d'une minute, un pouce, un téléphone tenu debout.

## Version 1 : avis « Fun », puis ses mots (29/12/2026)
- « La gestion de la camera est fluide et bien » : **on garde la caméra**. Le « Fun » porte sur elle.
- « L'accélération est trop forte, la balle est trop maniable et on arrive trop vite à l'accélération maximum. »
- « Manque de poids, mais la bouncyness de celle-ci est trop faible, on sent pas assez l'impact quand on tape un mur. »

Vu dans sa partie (119 s, une seule, 59 images par seconde, aucune chute) :
- Son geste habituel fait 161 pixels en 0,2 s, un toutes les 0,5 s. À 0,07 m/s par pixel, **un seul geste donne 11 m/s sur 12 possibles**. La bille passe souvent de moins de 4 à plus de 10 m/s en 0,2 s.
- Après un choc, il lui reste de 18 à 50 % de sa vitesse (5 chocs repérés, à 0,1 s près).
- Les deux moments « pénible » : la bille quitte le haut de la rampe à 12 m/s, retombe sur un mur, puis dans le creux fermé derrière un coin coupé (x -9, z -19). Enfermée jusqu'à la fin, sans bouton pour recommencer.

## Version 2 : une bille lourde, des chocs qui se sentent
Demande à l'utilisateur : **règle la bille comme tu l'aimes et envoie tes réglages.** Toujours sur le terrain d'essai, publiée vite.
- Plus lourde à lancer et à tourner. La vitesse la plus haute reste 12 m/s, mais se gagne en plusieurs gestes.
- Rebond plus fort sur les murs, plus marqué quand on tape vite. Pas de rebond en plus sur le sol. La caméra ne tourne toujours pas au rebond.
- Son du choc et du roulement, petite réponse visible au choc, bouton pour couper le son.
- Bouton « recommencer » toujours visible, aucun creux fermé dans le terrain.
- **Un panneau de réglages dans le jeu**, à sa demande (« un système pour tweaker les valeurs depuis le jeu, je les ajuste et j'envoie ce qui me convient le plus ») : 6 réglages au plus, effet immédiat, valeurs gardées après une chute et un rechargement, « Remettre », « Envoyer mes réglages ». On publie sans attendre la perfection : c'est lui qui règle.

**Noms convenus entre artiste et développeur** (l'artiste fait la scène, le développeur la branche) :
| Scène | Fonctions | Signaux |
|---|---|---|
| `res://sons/sons.tscn` | `roll(speed_mps: float, material: String)`, 0 = silence, `hit(speed_mps: float)` | |
| `res://art/choc.tscn` | `play(place: Vector3, normal: Vector3, speed_mps: float)` | |
| `res://interface/ecran_jeu.tscn` | aucune pour l'instant | `restart_pressed` |
| `res://interface/panneau.tscn` | `show_settings(settings: Array)`, une ligne par réglage : `{name, label, min, max, step, value}` ; rappelée après « Remettre » | `setting_changed(name: String, value: float)`, `reset_pressed`, `send_pressed` |

`speed_mps` d'un choc : la vitesse perdue contre le mur. Le bouton du son agit seul, sans branchement. Un doigt posé sur un bouton ne pousse pas la bille ; un geste de conduite qui passe sur un bouton ne l'appuie pas.

## Version 3 : les 3 niveaux
Quand l'utilisateur a choisi ses réglages, car les niveaux se dessinent d'après la conduite. 3 niveaux de 20 à 60 s, arrivée, chrono avec meilleur temps, choix du niveau (les trois ouverts, un appui et on joue).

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
| Les réglages de la caméra ne changent pas | « Fluide et bien » |
| Le son et la réponse visible du choc arrivent avec le rebond | Un rebond seul ne suffit peut-être pas à faire sentir l'impact (supposé) |
| Trois niveaux ouverts dès le début | Avec trois niveaux, bloquer le suivant n'apporte que de l'attente |
| Les images de 2023 sont gardées, recolorées | Leur site les donne en CC0 (`docs/artiste/sources.md`). Le ciel de montagne et les rampes, d'origine inconnue, ne sont pas repris |

## Suppositions à vérifier sur le téléphone
- Version 2, la bille lourde lui convient sans être trop lente : 5 m/s en 0,68 s au lieu de 0,10 ; arrêt depuis 8 m/s en 10,9 m au lieu de 5,8 (`docs/developpeur/conduite.md`).
- Elle ne fait pas trop tomber : le robot tombe 2,08 fois par minute au lieu de 0,76, mais il force ses gestes (`docs/testeur/robot.md`).
- Les sons sont bons : mesurés, jamais écoutés.
- 12 m/s au plus conviennent : il trouve qu'on y arrive trop vite, pas que c'est trop.
- Les demi-tours lents de la caméra ne gênent pas : il en a fait et trouve la caméra « fluide ».
- Son pouce reste au milieu et à droite : 90 % des glissés entre x 149 et 325, y 195 et 497, sur un écran de 390 x 665. Une seule partie, donc une indication pour placer les boutons, pas une règle.
- Deux doigts qui glissent ensemble poussent deux fois plus : pas arrivé, il joue à un doigt.

## Coupé
Tonneaux à pousser, grand cylindre penché, boîte à 16 m de haut, terrain d'essai dans le menu, dessin des relais, niveaux à débloquer. Boutique, compte, monnaie, publicité, quatrième niveau : jamais dans cette étape.
