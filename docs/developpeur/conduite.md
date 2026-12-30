# La conduite, version 3

**À juger sur le téléphone** : rien ici ne dit si la conduite est agréable. Ces chiffres disent seulement ce que fait la bille.

## Ce qui change pour le joueur
- **C'est sa bille** : les six valeurs qu'il a envoyées sont dans `conduite.tres`. Elle est plus longue à lancer, monte plus haut, s'arrête plus court, et les murs la renvoient moins.
- **Quand il fonce en arrière, la caméra se remet derrière la bille**, même s'il tire sans arrêt vers lui.
- **Un petit recul lent ou un rebond ne tourne pas la caméra.** Le reste de la caméra n'a pas changé.

## 35 m/s au maximum (M040)
Sa demande : « passe la à 35 m/s ». Seul `max_speed_mps` change (16 avant). Le plafond laisse atteindre 35. Sur le plat, 10 s en ligne droite :

| Doigt vers l'avant | Vitesse la plus haute |
|---|---|
| 1200 pixels par seconde | 22,5 m/s |
| ses gestes de la version 4, de 210 à 220 s (1560 en moyenne), tous comptés droit devant | 29,2 m/s, 25 en 2,8 s |
| 1800 | 32,8 m/s |
| 2200 et plus | 34,8 m/s, 34 en 2,7 s |

**Murs** : la bille lancée sur tous les murs du tutoriel, tous les 3 m, à 25, 30 et 35 m/s, à 90, 60, 45, 30 et 15° : 0 traversée sur 26 118 tirs, 24 passages par-dessus. Blocs et mât : 0 sur 1 440. Sonde : copier `espace/developpeur/sondes/murs.*` dans `tests/` d'une copie de `jeu/`, puis `godot --headless --path COPIE --fixed-fps 60 res://tests/murs.tscn -- pas=3 phases=4`.

## Même geste, même vitesse sur tous les écrans (M041)
**Un geste se compte en pixels du téléphone** (ceux des pages web, quelle que soit la densité), plus en part de la largeur. `bille.gd` le convertit avant `push()` : la poussée, la visée de la caméra et le demi-tour suivent donc la même règle.

| Le même geste en pixels, contre 390 de large | Avant (docs/testeur/ecrans.md) | Maintenant |
|---|---|---|
| 360 de large, vitesse max / distance | +12 % / +18 % | 0,4 % / 0,5 % au plus |
| 430 de large, vitesse max / distance | -14 % / -20 % | 0,3 % / 0,5 % au plus |
| 390 de large | | identique : 160 essais, et toutes les mesures de `conduite`, `demi_tour` et `doigts` |

« Maintenant » : 30, 60 et 120 images par seconde, cinq cas dont le virage et le demi-tour. À 15 images par seconde, 1 % au plus, sur les trois largeurs.

**Dans un navigateur**, 200 pixels glissés poussent de : 199,9 (360 de large, densité 3), 200 (390, densités 1 et 3, et dans un cadre de page), 200,1 (412, densité 2,625), 199,9 (430, densité 3). Avant : 216,6 en 360 et 181,3 en 430.

**Ce que cela change** : le même geste en part de la largeur ne donne plus la même vitesse. Sur 430, on a plus de place pour glisser, donc on peut pousser plus fort d'un seul geste.

**Le plafond et la poussée de côté** : sur les gestes de la session 0fd75a7708d9e458, avec les réglages actuels, `max_push_mps` enlève **0,1 % de la poussée de côté** (0,7 m/s sur 518) et 1,4 % de toute la poussée. Aucun des 59 gestes surtout de côté n'est coupé de plus de 1 %. Calculé sans les murs, d'après l'enregistrement : `python espace/developpeur/sondes/plafond.py 0fd75a7708d9e458`.

## La retouche après la version 4 (M038)
Son avis : « il manque de maniabilité et surtout, très légèrement d'accélération », et un plafond à l'accélération. Mêmes gestes, avant puis maintenant :

| Mesure | Avant | Maintenant |
|---|---|---|
| `push_mps_per_pixel` / `turn_strength` | 0,0126 / 1,552 | 0,01386 (+10 %) / 1,862 (+20 %) |
| Temps pour 5 m/s, pour 10 m/s | 0,68 s, 1,45 s | 0,55 s, 1,35 s |
| Virage à 8 m/s, un geste de côté | 36° | 44,5° |
| Vitesse après 10 gestes (maximum réglé : 16, inchangé) | 14,3 m/s | 15,4 m/s |

**Le plafond** : `max_push_mps` = 7. La bille ne garde pas plus de 7 m/s de poussée en attente ; ce qu'un geste donne au-dessus est perdu. Calculé sur ses 349 gestes de la session 0fd75a7708d9e458, avec la nouvelle poussée et sans compter les murs : 23 gestes coupés (7 %), de 12 % en moyenne. À 6,5 : 43 gestes ; à 7,5 : 13.

## Version 2 et version 3, avec ses gestes
Son geste a changé avec cette bille. À la fin de sa partie (290 à 412 s) : 290 pixels en 0,12 s, un toutes les 0,32 s. En version 1, c'était 161 pixels en 0,2 s, un toutes les 0,5 s. Les deux colonnes sont mesurées avec le nouveau geste, à 60 images par seconde.

| Mesure | Version 2 | Version 3 |
|---|---|---|
| Premier mouvement (1 mm) | 17 ms | 17 ms |
| Temps pour 5 m/s | 0,17 s | 0,68 s |
| Temps pour 10 m/s | 0,45 s | 1,45 s |
| Vitesse au début du geste suivant, 10 gestes | 6,5 puis 11,9 m/s | 2,3 / 4,8 / 7,1 / 8,9 / 10,4 / 11,6 / 12,5 / 13,3 / 13,9 / 14,3 m/s |
| Virage à 8 m/s, un geste de côté | 47° | 36° |
| Arrêt depuis 8 m/s, sans doigt | 10,9 m en 3,9 s | 8,4 m en 3,2 s |
| Vitesse rendue par un mur tapé à 4 m/s | 1,8 m/s (45 %) | 1,0 m/s (25 %) |
| ... à 8 m/s | 4,8 m/s (60 %) | 2,65 m/s (33 %) |
| ... à 12 m/s | 8,2 m/s (68 %) | 4,6 m/s (38 %) |
| Rebond de face, et de biais à 15° et 45° : plus grand angle de la caméra | 0° | 0° |
| Écart de vitesse entre 30, 60 et 120 images par seconde | 0,1 % | 0,5 % |

Les mêmes gestes faits deux fois donnent le même trajet, à moins de 0,01 mm.

**Pour le designer** : la vitesse maximum est réglée à 16 m/s, mais ses gestes habituels, sur sol plat, donnent environ 14 m/s après 10 gestes. Il faut donc de la longueur pour aller vite, et de la place pour s'arrêter.

## Le demi-tour et les virages de la caméra
**M082** : la caméra revient deux fois plus vite, et une série de gestes garde la direction du premier. Force, vitesse maximum, freinage et rebond n'ont pas changé.

| Ses gestes, session d2797d47abe12e31 (`jeu/essais/virages.py`) | Avant (v9 rejouée) | Maintenant |
|---|---|---|
| Virages où la caméra a plus de 60° de retard | 23 | 5 |
| Temps pour revenir à moins de 20° : milieu, plus long | 1,22 s, 1,93 s | 0,61 s, 1,02 s |
| Rotation la plus rapide, à-coup le plus fort | 150°/s, 500°/s² | 150°/s, 500°/s² |
| Rebonds qui tournent la caméra de plus de 10° | 2 sur 7 | 1 sur 7 |
| Trajet de la bille, un geste : avant / côté / vers soi | 4° / 44° / 60° | 5° / 47° / 58° |

- **Le trajet d'un geste seul n'a pas bougé** : la poussée part dans le bon sens, mais la bille roule déjà vite ailleurs. Seule la force ou `turn_strength` y changerait quelque chose.
- Le rebond compté (78,8 s) n'en est pas un pour lui : son doigt glisse vers la droite et le mur renvoie la bille à 1° de ce sens.
- `virages.py` lit la demande avec la vue qu'il avait ce jour-là. Dans la nouvelle vue, ses mêmes gestes ne veulent plus tout à fait dire la même chose.

| Essai (`tests/demi_tour.tscn`) | Avant | Maintenant |
|---|---|---|
| **5 gestes de côté de suite : écart entre la bille et le premier geste** | 106° | 0° |
| ... plus grand angle de la caméra | 167° | 89° |
| Ses gestes vers soi, 14 de suite : la caméra part, puis est derrière | 0,53 s, 1,62 s | 0,53 s, 1,53 s |
| Gestes plus lents : derrière | 2,77 s | 2,68 s |
| Mur au bout du recul, il tire encore : distance au mur à la fin | 41 m | 43 m |
| Petits reculs, rebond sans geste : angle de la caméra | 0° | 0° |

## Refaire les mesures
```
godot --headless --path jeu --fixed-fps 60 res://tests/conduite.tscn     # aussi avec 30 et 120
godot --headless --path jeu --fixed-fps 60 res://tests/demi_tour.tscn    # la caméra quand la bille revient vers le joueur
godot --headless --path jeu --fixed-fps 60 res://tests/reglages.tscn     # les réglages du joueur, aux deux bouts
godot --headless --path jeu --fixed-fps 60 res://tests/branchement.tscn  # sons, éclats, recommencer, panneau
godot --headless --path jeu --fixed-fps 60 res://tests/coins.tscn        # 162 billes lâchées dans les deux coins
godot --headless --path jeu --fixed-fps 60 res://tests/chute.tscn        # temps de retour au départ
godot --headless --path jeu --fixed-fps 60 res://tests/parcours.tscn     # passe par toutes les parties du terrain
godot --headless --path jeu --fixed-fps 60 res://tests/tailles.tscn      # même geste en pixels du téléphone, même vitesse, sans bande, sur chaque taille et densité
godot --headless --path jeu --fixed-fps 60 res://tests/doigts.tscn       # un doigt de plus, deux pouces qui se relaient
godot --headless --path jeu --fixed-fps 60 res://tests/jointures.tscn    # la bille reste au sol d'un morceau à l'autre
```
Pour une version d'avant, avec le même banc (`2edda3b` : version 2, `d6a538b` : version 1) :
```
mkdir /tmp/v2 && git archive 2edda3b jeu | tar -x -C /tmp/v2
cp jeu/tests/conduite.* jeu/tests/demi_tour.* /tmp/v2/jeu/tests/
godot --headless --path /tmp/v2/jeu --import
godot --headless --path /tmp/v2/jeu --fixed-fps 60 res://tests/conduite.tscn
```
Pour l'ancienne caméra avec sa bille, ajouter à la fin de `demi_tour.tscn` : `-- push_mps_per_pixel=0.0126 push_spread_s=0.305 turn_strength=1.552 max_speed_mps=16 drag_per_s=0.694 wall_bounce=0.395` (`ECHEC` normal).

Ses gestes rejoués sur deux copies de `jeu/` : `python espace/developpeur/sondes/recul.py 3f7a985d64a6d92c 302.1 3.2 AVANT/jeu APRES/jeu`. Le robot : `sh jeu/essais/lancer.sh /tmp/robot 20 1`.

## Le panneau de réglages, pour nos essais
**Pas dans le jeu publié (version 4, sa demande) : même physique pour tous.** La conduite vient seulement de `conduite.tres`, et les réglages gardés sur un téléphone ne sont plus lus. Pour un essai, cocher `has_panel` sur `principal.tscn` posée dans une scène de test, comme `tests/branchement.tscn`.

`jeu/regles/reglages_joueur.gd`. Chacun agit seul et tout de suite. Mesuré aux deux bouts :

| Nom dans le panneau | Dans `conduite.tres` | De | À | Notre valeur | Ce qui change d'un bout à l'autre |
|---|---|---|---|---|---|
| Accélération | `push_mps_per_pixel` | 0,006 | 0,07 | 0,0162 | après un geste : 0,4 à 7,2 m/s |
| Vitesse maximum | `max_speed_mps` | 7 | 40 | 35 | quatre gestes de 400 pixels : 7,0 à 11,7 m/s |
| Poids | `push_spread_s` | 0 | 0,5 | 0,305 | à la fin d'un geste : 1,8 à 0,7 m/s |
| Maniabilité | `turn_strength` | 0,4 | 2 | 1,862 | un geste de côté à 8 m/s : 5° à 26° |
| Freinage | `drag_per_s` | 0,2 | 1,5 | 0,694 | 1 s après 8 m/s, il reste 6,0 à 1,5 m/s |
| Rebond | `wall_bounce` | 0,2 | 0,95 | 0,395 | mur tapé à 10 m/s : rend 1,5 à 7,5 m/s |

**Barres élargies en version 3** : vitesse maximum jusqu'à 24 (16 avant), accélération depuis 0,006 (0,012 avant). Au-dessus de 16, la vitesse maximum ne se sent que si l'accélération monte aussi : avec ses gestes et son accélération, la bille reste à 14,3 m/s ; avec une accélération de 0,03, elle atteint 23,6 m/s. Avec 0,006, elle plafonne à 6,4 m/s après 10 gestes.

À chaque bout, et tout au plus bas ou au plus haut ensemble : pas de saut en croisant une jointure, pas de mur traversé, jamais plus vite que la limite.

**Le panneau compte de 0 à 100** : 0 est la colonne « De », 100 la colonne « À ». `slide()` change cette place en unité de `conduite.tres`, et c'est cette valeur qui est gardée et envoyée. Le branchement est dans `jeu/regles/partie.gd`.
- Les valeurs sont gardées dans `user://reglages.cfg`. Vérifié dans un vrai navigateur, sur une copie du jeu : elles sont là si la page est rechargée 0,1 s après le changement ou plus tard, pas si elle l'est au même instant.
- Quand nous changeons une de nos valeurs, celle que le joueur avait gardée pour ce réglage est oubliée : une nouvelle version se joue telle que nous l'avons faite.

## Essayer d'autres réglages
Toutes les valeurs sont dans `jeu/bille/conduite.tres`. L'unité est dans le nom, l'explication dans `jeu/bille/reglages.gd`.

Pour une seule mesure, sans changer le fichier :
```
godot --headless --path jeu --fixed-fps 60 res://tests/conduite.tscn -- push_mps_per_pixel=0.04 max_speed_mps=15
```

| Si l'avis dit | Changer d'abord |
|---|---|
| trop mou, trop de gestes | `push_mps_per_pixel` plus haut |
| part encore trop vite | `push_mps_per_pixel` plus bas |
| manque de poids | `push_spread_s` plus haut |
| répond en retard | `push_spread_s` plus bas, ou `push_direct_part` plus haut |
| tourne trop large ou trop court | `turn_strength` |
| glisse trop, ne s'arrête pas | `drag_per_s` ou `rolling_brake_mps2` plus haut |
| le mur renvoie trop ou pas assez | `wall_bounce` |
| les petits chocs renvoient trop | `wall_bounce_slow_part` plus bas |
| la caméra tourne trop vite ou donne le tournis | `camera_big_turn_per_s` et `camera_max_turn_deg_per_s` plus bas |
| la caméra se retourne trop tôt ou trop tard en reculant | `camera_back_from_mps` plus haut ou plus bas |
| la caméra traîne dans les virages | `camera_big_turn_per_s` plus haut : il compte au-delà de 10° de retard (`camera_big_turn_from_deg`) |
| la caméra suit trop un rebond | `camera_wait_after_hit_s` plus haut |
| le pouce cache la bille | `camera_pitch_deg` plus haut : la bille monte dans l'écran, mais on voit moins loin |

## Le rebond des murs
Il est calculé dans `bille.gd`, pas par la matière : un mur est un contact presque vertical (normale à moins de 0,3 de hauteur). Le mur rend `wall_bounce` à partir de 10 m/s, et la moitié de cette part à très petite vitesse. Ce qui restait à venir de la poussée contre le mur est oublié, sinon il freinerait le rebond.

## Les sons et l'éclat du choc
- `bille.gd` envoie `wall_hit` une fois par choc contre un mur, un bloc ou l'arête du haut d'un mur. `partie.gd` le passe au son et à l'éclat.
- Un même mur ne compte de nouveau que si la bille l'a quitté depuis 0,1 s. Un autre mur, dans un coin, compte tout de suite.
- La vitesse perdue est le changement de vitesse contre le mur, rebond compris : 2,3 pour un mur tapé à 3 m/s, 6,4 à 6 m/s, 15,3 à 12 m/s (3,0, 8,0 et 19,1 en version 2 : chocs et sons un peu plus faibles). L'artiste n'a ni son ni image sous 1 m/s.
- Doigt appuyé 2 s contre un mur en le longeant, ou bille tenue 2 s dans un coin : aucun choc. En arrivant vite dans un coin, 4 rebonds s'entendent. Quatre gestes forts contre un mur, accélération et rebond au plus haut : 3 chocs.
- Le roulement suit la matière du dessin posé sous la bille. Une matière nouvelle demande un son du même nom dans `jeu/sons/sons.gd`.

## Recommencer
Bille arrêtée au départ, caméra derrière elle, réglages gardés, `abandon` écrit dans le Journal. Le chrono, prévu en version 3, sera à remettre dans `_go_to_start()` ou `_restart()` de `partie.gd`.

## Comment la caméra choisit
Elle retient une direction et tourne vers elle. Cette direction devient celle de la bille si la bille va à plus de 1,5 m/s, et :
- soit à moins de 60° de ce que le doigt demande ;
- soit entre la vue et ce que le doigt demande : la caméra part alors dès le début du virage.

Elle attend dans deux cas :
1. **Un petit recul** : la bille va à moins de 4 m/s (`camera_back_from_mps`) et revient vers le joueur, ou le doigt a tiré vers lui depuis moins de 0,35 s.
2. **Un choc** : un mur vient d'écarter la bille de ce que le doigt demande. Pendant 0,3 s (`camera_wait_after_hit_s`), la caméra ne suit que si la bille va à moins de 40° de cette demande. Un mur qui aide à tourner ne fait pas attendre.

**Un geste garde le sens de la vue au moment où il commence**, même si la caméra tourne. Les suivants aussi, tant qu'ils vont du même côté de l'écran (moins de 35° d'écart ; 60° pour tirer vers soi pendant un demi-tour). Cette série finit quand :
- le doigt va dans une autre direction ;
- il s'est reposé 0,35 s, la caméra étant derrière la bille ;
- la bille est arrêtée ou renvoyée par un mur, la caméra étant derrière elle : sinon, tirer la gardait collée au mur. Le geste en cours finit d'abord dans sa direction (M093).

**Un doigt qui va droit pousse dans une seule direction, du premier au dernier pixel** (M093). Elle est choisie une fois et ne change que si le doigt lui-même tourne. Quand la série et la vue sont à plus de 15° l'une de l'autre, les premiers pixels ne disent pas encore laquelle suivre : la bille les garde jusqu'à 10 px de geste, 0,05 s au plus, puis ils partent tous ensemble, sans rien perdre. Ce retard touche 82 de ses 702 gestes, d'environ 24 ms.

| Ses 702 gestes, `sauts_poussee.py` | v9 | avant M093 | M093 |
|---|---|---|---|
| Doigt droit, sauts de plus de 30° (bille menée / libre) | 7 / 7 | 26 / 25 | 1 / 2 |
| dont en plein geste | 1 / 1 | 7 / 5 | 0 / 0 |

Sans la retenue, il reste 20 à 23 sauts. Avec elle, mais en ne choisissant qu'à 20 px, 10 ou 11.

**De côté, la poussée suit la vue** (M159) : entre 45° et 135° du haut de l'écran, la série garde son côté de l'écran, pas sa direction dans le monde. Tant que le doigt va à droite, la bille tourne à droite. Avant, elle se bloquait à 90° (son avis sur la v14). Seul le geste droit vers soi garde le cap du début. Mesuré par `tests/demi_tour.tscn`, dix de ses gestes de côté : 90° en v14, 377° maintenant, à droite comme à gauche ; les demi-tours vers soi donnent les mêmes chiffres.

**Vers soi, le demi-tour fini, le geste suivant repart de la nouvelle vue** (M160) : la série finit entre deux gestes, dès que la vue a tourné de plus de 100° et qu'elle est à moins de 10° de la bille (`TURNED_DEG`). La bille freine et refait demi-tour. Avant, il fallait 0,35 s de repos, et ses gestes s'enchaînent en 0,1 à 0,35 s. À 30° au lieu de 10°, le geste suivant part de travers et le retour fait un arc.

**Vers soi en biais, la bille tourne de ce côté sans s'arrêter** (M160) : à plus de 25° du bas de l'écran (`LEANING_DEG`), la poussée suit la vue, comme de côté. Ses gestes droits cités restent sous 21°, ses biais vont de 34 à 47°. Le pouce dessine une courbe : un biais commence souvent droit, alors le sens se relit pendant tout le geste, à partir de 60 px, tant que la vue n'a pas tourné. Un geste fini droit arrête ce virage.

| `tests/demi_tour.tscn`, ses gestes sans pause | v16 | M160 |
|---|---|---|
| Vers soi : vue derrière la bille | 1,53 s | 1,53 s |
| Vers soi : second demi-tour fini | jamais | 4,55 s |
| Dix gestes en biais : la bille tourne de | 135 à 150° puis file droit | 464° |

**Vers l'avant, chaque geste prend la vue qu'il trouve** : dans une courbe, garder celle du premier enverrait la bille dans le mur.

Pour la caméra, un pixel compte 0,0758 (`camera_aim_mps_per_pixel` ; 0,07, la poussée de la version 1, jusqu'à la version 8). Alourdir la bille ne change donc pas la façon dont la caméra comprend le doigt.

## Les morceaux de sol qui se touchent
**La panne** : la bille sautait en passant d'un sol plat à un autre. Le moteur Jolt prépare les chocs 2 cm d'avance. La bille « touchait » donc l'arête du morceau suivant avant d'y être, de biais, et au-delà de 1 m/s de choc elle rebondissait.

**La solution**, dans `project.godot` : `speculative_contact_distance` (choc préparé d'avance) et `penetration_slop` (enfoncement permis) passent de 20 mm à 0,1 mm. Les deux vont ensemble : en changeant seulement le premier (à 0 ou 1 mm), il restait de 12 à 49 mm.

| Écart le plus grand entre la bille et le sol, de 4 à 12 m/s | Avant | Maintenant |
|---|---|---|
| Six passages entre deux sols plats | 334 mm | 2 mm |
| Pied de la rampe, en montant (vrai choc contre la pente) | 152 mm | 12 mm |
| Haut de la rampe, en montant (vrai vol) | 406 mm | 88 mm |
| Haut de la rampe, en descendant (vrai vol) | 584 mm | 116 mm |

Ces chiffres sont ceux de `tests/jointures.tscn`, trois départs par vitesse. Avec d'autres départs, l'ancienne version montait jusqu'à 802 mm : la hauteur dépend de l'endroit où la bille touche l'arête. Pour refaire la colonne « Avant » (`ECHEC` normal) : `git archive 38cc10f jeu` dans un dossier vide, y copier `jeu/tests/jointures.*`, puis `--import` et la scène, comme pour la version 1 plus haut.

À 7 m/s et plus, la bille décolle un peu en haut de la rampe : c'est l'élan, pas une panne. À 4 m/s elle reste au sol, à 3 mm près.

**Il reste un petit saut quand la bille passe une jointure en la longeant presque** : jusqu'à 72 mm à 12 m/s et 40 mm à 9 m/s, entre 70° et 86° de biais (`espace/developpeur/sondes/rase.gd`). La version 1 fait pareil (70 mm). En face et jusqu'à 40° de biais, 9 mm au plus.

**Ce que cela impose aux niveaux** :
1. **Deux sols plats qui se touchent ont le dessus à la même hauteur, à 1 mm près.** Écrire les hauteurs en chiffres ronds, sans morceau posé « à peu près ». Une marche de 1 mm soulève la bille de 7 mm au plus, 2 mm : 27 mm, 5 mm : 101 mm, 10 mm : 168 mm, 20 mm : 301 mm (à 12 m/s, en montant la marche).
2. Descendre une marche de 10 mm ne la soulève que de 9 mm.
3. **Pas de jointure le long du chemin** : la mettre en travers, là où la bille la croise.
4. Rien d'autre : les morceaux peuvent avoir des tailles différentes, se croiser de biais (essayé à 40°), être dans un même corps ou dans des corps séparés.
5. Un pied de pente est un vrai choc. Mesuré à 10° seulement : une pente plus raide sera à mesurer.
6. Tout niveau nouveau passe par le robot du testeur, qui compte les sauts (`saute_seule`).

## Les doigts
Chaque doigt pousse selon son propre déplacement, compté par le jeu entre deux places de ce doigt. `event.relative` ne sert plus : dans un navigateur, Godot range la dernière place par rang dans la liste des doigts, pas par numéro de doigt. Avec deux doigts, il donnait l'écart entre les deux.
- L'écran plié, déplié ou tourné sous un doigt posé : la même place sur le verre a d'autres nombres dans le jeu. `_follow_screen` (`bille.gd`, et le même dans `accueil.gd`) les recalcule avant de lire le geste suivant : 2 px de doigt donnent 2 px de poussée, au lieu de 85 à 121 dans la version 11. Essai : `jeu/essais/pliant.py DOSSIER doigt ile_doigt image`.
- Un doigt posé sans bouger ne fait rien. Deux pouces qui se relaient poussent comme un seul. Deux doigts qui glissent ensemble poussent deux fois.
- **Un geste simulé doit donc envoyer d'abord un `InputEventScreenTouch` appuyé, puis des `position` justes.** Le robot, qui passe par `push()`, n'est pas concerné.

## Pour le robot du testeur
`Principal/Bille.push(Vector2)` est la seule porte, celle du doigt : un déplacement en pixels du téléphone, x vers la droite, y vers le bas. `Principal/Camera.heading` donne la direction de la caméra en radians. `jeu/tests/parcours.gd` est un exemple. La physique fait 120 pas par seconde.

**Un geste pousse selon `Principal/Camera.get_push_heading()`, pas selon `heading`** (M082 : pour toute série de gestes, plus seulement un demi-tour). Un robot ou un test qui vise une direction du monde doit donc tourner son geste avec `get_push_heading()`. `place_behind()` oublie aussi la série.

**Les premiers pixels peuvent partir un peu après `push()`** (M093, `is_holding` dans `bille.gd`), et avec un autre cap que celui de l'appel. `essais/joueur.gd` note sa poussée avec le cap de l'appel : il se trompe alors sur ce que fait la bille.

**Depuis la version 2** : la poussée arrive en partie après le geste. Une vitesse se lit donc 0,3 s plus tard. `repart_seule`, qui n'attend que 14 pas, se déclenche 1 717 fois sur 90 parties, et `essais/jointures.gd` lance la bille d'une seule grande poussée : les deux sont à adapter par le testeur.

## Pour l'artiste
Sur un téléphone debout, l'écran du jeu fait 390 de large, et sa hauteur change avec la page : 693 pour une page de 360 x 640, 845 pour 430 x 932. Sur un écran plus large, il fait plus de 390 : placer par les ancres, et une barre ou une feuille avec `GameScreen.lay_bar`. La conduite, elle, compte en pixels du téléphone (M041).

## Les tailles d'écran
Refait en M081 (version 11). Tout est dans `jeu/regles/ecran.gd` (`GameScreen`), pour le niveau et pour l'île.
- **L'image** remplit l'écran à toutes les tailles. Téléphone debout : 390 de large, et la hauteur suit, comme avant. Écran plus large, en proportion, que 390 x 665 : on voit la hauteur de 390 x 665, et seule la largeur grandit. Les deux règles se rejoignent à 390 x 665, sans saut.
- **Les boutons** gardent la taille d'un pouce : au plus 1,2 pixel du téléphone pour un du jeu (`LARGEST_SCALE`). Écran couché : « Jouer » et les feuilles vont à droite, 390 de large au plus, et la caméra décale l'image pour laisser le sujet à gauche.
- **Le geste** compte en pixels du téléphone, dans le niveau et maintenant sur l'île.
- Plier, déplier ou tourner en pleine partie : la partie et le chrono continuent, une feuille ouverte le reste.
- `window_width_override` et `window_height_override` donnent la taille de la fenêtre et des images de `outils.jeu photo` : 390 x 844. Elles ne changent rien sur le téléphone.

![932 x 516 : île, niveau, fin](grands_ecrans.jpg)

| Mesuré | Résultat |
|---|---|
| Téléphone debout, avant et après, lissage coupé (390x844, 390x665, 360x614, 300x700, dix vues chacun) | 0 pixel différent sur 40 images |
| Même geste, douze tailles de 300x700 à 1280x800, densités 1 et 3 | 2,757 à 2,764 m/s |
| Bille, téléphone debout | 18,5 % de la largeur partout |

```
godot --headless --path jeu --fixed-fps 60 res://tests/tailles.tscn     # vitesse, bille, boutons
python -m espace.developpeur.navigateur_tourner DOSSIER                 # plier et tourner, au navigateur
python -m espace.developpeur.navigateur_partie DOSSIER                  # la visite entière, 932x516 compris
```

## La qualité de l'image (M081)
- **Bords lissés par FXAA** depuis la v13 (M127, choix de l'utilisateur : dessin de 15,1 à 8,0 ms sur son téléphone habituel, de 7,0 à 4,0 sur le Z Fold). **Une seule ligne choisit** : `SMOOTHING` en haut de `jeu/regles/ecran.gd`, `FXAA`, `MSAA_4X` ou `NONE`. Pendant le jeu : `GameScreen.smoothing`. Ne plus mettre `msaa_3d` dans `project.godot`.
- Le FXAA retouche la scène 3D finie, sur une couche placée sous le chrono, les boutons, les feuilles et les menus : eux ne changent pas. L'aperçu de l'atelier garde son 4x : une petite image, dessinée une fois. Ce qu'il fait moins bien que le 4x : `lissage.md`.
- **Filtre 16x** pour le sol vu de biais (`anisotropic_filtering_level`). Il n'agit que sur les matières qui le demandent (`filter_linear_mipmap_anisotropic`) ; celles du sol sont à l'artiste, demande D010.
- **Pleine finesse** partout, jamais baissée.
- **Repli** (`watch_pace`) : cinq secondes de suite sous **25 images par seconde**, pendant une partie, et les bords ne sont plus lissés, ni en FXAA ni en 4x, jusqu'à la prochaine ouverture du jeu. Seuil bas exprès : au-dessus, le jeu reste jouable et la beauté passe avant ; au-dessous, le geste se voit tard, et sous 15 la physique elle-même ralentit. Un arrêt de plus d'une seconde (chargement, page cachée) remet le compte à zéro : un jeu à moins d'une image par seconde ne le déclenche donc pas. Essais : `tests/repli.tscn` (lenteur simulée, puis une vraie partie ralentie exprès) et `navigateur_tourner` (lenteur réelle d'ici : coupé une fois, jamais rallumé).

**Coût du dessin à 932 x 516**, pour l'optimisation d'après. Le temps qu'il prend, lissage compris, ne se mesure pas ici, sans carte graphique.

| Vue | Triangles avant | Après | Appels avant | Après |
|---|---|---|---|---|
| Île | 39 027 | 38 707 | 34 | 34 |
| Atelier | 70 377 | 74 033 | 46 | 49 |
| Niveau, au départ | 78 351 | 110 745 | 83 | 143 |
| Niveau, à 60 m | pas compté | 88 048 | pas compté | 102 |
| Fin | pas compté | 77 688 | pas compté | 97 |

Avec les côtés de l'île garnis par l'artiste (M084), à la même taille : niveau au départ **121 851 et 151**, à 60 m 96 914 et 107, fin 85 414 et 98 ; accueil 39 027 et 34 au premier jour, 73 971 et 42 ensuite, 77 233 et 49 au plus (atelier).

### Ce que le site reçoit
| Ligne | Champ | Sens |
|---|---|---|
| second `pret`, une fois par ouverture, 2 à 10 s après | `largeur`, `hauteur` | taille de la page, en pixels du téléphone |
| | `x` | pixels de l'écran pour un pixel du jeu |
| | `y` | densité : pixels de l'écran pour un pixel du téléphone |
| | `z` | images par seconde de l'écran ; absent si inconnu |
| `images` avec `x` = 0 | `par_seconde` | le lissage vient d'être coupé ; moyenne des cinq secondes lentes |

Le navigateur ne donne pas la fréquence de l'écran. `z` est mesuré : le plus petit temps entre deux images qui revient au moins 20 fois. **C'est donc le rythme le plus rapide que la page a atteint pendant ces secondes** : l'écran fait au moins cela. Si le jeu ne suit jamais un écran de 120, `z` dit 60. Une page fermée avant la mesure n'envoie pas cette ligne.

### Mesures d'avant (M004)
Mesuré avant M041, avec la poussée de la version 1, quand un geste comptait en part de la largeur. Depuis M041, un geste de 290 pixels du téléphone donne 2,31 m/s sur les cinq tailles, en densité 1 et 3.

| Page | Vitesse après un geste d'un quart de la largeur, avant | Maintenant | Largeur de la bille, en part de l'écran, avant | Maintenant |
|---|---|---|---|---|
| 360 x 640 | 7,34 m/s | 6,01 m/s | 15,1 % | 18,5 % |
| 390 x 700 | 7,27 m/s | 6,01 m/s | 15,3 % | 18,5 % |
| 390 x 760 | 6,69 m/s | 6,01 m/s | 16,6 % | 18,5 % |
| 390 x 844 | 6,01 m/s | 6,01 m/s | 18,5 % | 18,5 % |
| 430 x 932 | 6,01 m/s | 6,01 m/s | 18,5 % | 18,5 % |

```
godot --headless --path jeu --fixed-fps 60 res://tests/tailles.tscn   # ces mesures
sh espace/developpeur/tailles.sh /tmp/tailles.png 1                   # les cinq images côte à côte
```

## Limites
- Les délais mesurés sont ceux du jeu. Ceux de l'écran tactile et du navigateur s'y ajoutent, et ne se mesurent pas ici. Le lissage de l'image ajoute aussi jusqu'à un pas de physique (8 ms).
- Les images par seconde ne se jugent que sur le téléphone.
- Le Journal note les gestes dans l'écran du jeu. `outils/rejeu.py` les rejoue à la bonne force pour ses deux appareils ; pas pour un écran où l'échelle est plafonnée à 1,2 (tablette debout de plus de 468 de large).
- Fenêtre presque carrée et basse (560 x 516) : la feuille de fin peut couvrir la bille.
- Un mur qui dévie la bille de plus de 60° ne fait pas tourner la caméra tant que le joueur ne pousse pas dans la nouvelle direction.
- Pendant le demi-tour, la bille roule encore vers le joueur : 1 s entre le début de la rotation et la caméra derrière elle.
- **Une pause de plus de 0,35 s change le sens d'un geste vers soi** après le demi-tour : il freine. Dans sa partie, 5 à 10 % des pauses entre deux gestes vers soi sont plus longues que cela. À regarder dans sa prochaine partie.
- Les gestes vers soi très lents, qui n'amènent jamais la bille à 4 m/s, ne tournent jamais la caméra. C'est voulu : ce seuil est `camera_back_from_mps`.
- Après un choc fort de face, la bille revient vers le joueur sans que la caméra se retourne : 4,6 m/s après un mur tapé à 12 m/s.
