# La conduite, version 2

**À juger sur le téléphone** : rien ici ne dit si la conduite est agréable. Ces chiffres disent seulement ce que fait la bille.

## Ce qui change pour le joueur
- **La bille est plus lourde à lancer.** Un geste donnait presque toute la vitesse, il en faut maintenant quatre ou cinq. Une part de la poussée (30 %) arrive tout de suite, pour que la bille bouge dès le début du geste ; le reste arrive en 0,15 s environ.
- **Elle tourne plus large et garde mieux son élan.** La vitesse la plus haute reste 12 m/s.
- **Les murs renvoient la bille deux fois plus fort**, et davantage quand elle tape vite. Les sols gardent leur rebond de la version 1.
- **La caméra a les mêmes réglages** et ne tourne pas quand la bille rebondit.
- **Les deux coins coupés du terrain sont pleins** : plus de creux fermé derrière.

## Version 1 et version 2, avec ses gestes
Son geste habituel, relevé dans sa partie : 161 pixels en 0,2 s, un toutes les 0,5 s. À 60 images par seconde.

| Mesure | Version 1 | Version 2 |
|---|---|---|
| Premier mouvement (1 mm) | 17 ms | 33 ms |
| Temps pour 5 m/s | 0,10 s | 0,68 s |
| Temps pour 10 m/s | 0,57 s | 2,12 s |
| Vitesse 0,5 s après le début de chaque geste | 7,2 / 8,5 / 8,5 / 8,5 / 8,5 m/s | 3,1 / 5,7 / 7,7 / 9,3 / 10,5 m/s |
| Virage à 8 m/s, un geste de côté | 58° | 29° |
| Arrêt depuis 8 m/s, sans doigt | 5,8 m en 2,3 s | 10,9 m en 3,9 s |
| Vitesse rendue par un mur tapé à 4 m/s | 1,1 m/s (27 %) | 1,8 m/s (45 %) |
| ... à 8 m/s | 2,2 m/s (28 %) | 4,8 m/s (60 %) |
| ... à 12 m/s | 3,4 m/s (28 %) | 8,2 m/s (68 %) |
| Rebond de face, et de biais à 15° et 45° : plus grand angle de la caméra | 0° | 0° |
| Vitesse la plus haute (gestes de 300 pixels) | 11,8 m/s | 12,0 m/s |
| Demi-tour voulu : temps pour passer 160° | 1,9 s | 1,9 s |
| Trois gestes de 100 pixels vers soi : vitesse gagnée au troisième | 2,4 m/s | 0,6 m/s |
| Écart de vitesse entre 30, 60 et 120 images par seconde | 1,3 % | 0,1 % |

Les mêmes gestes faits deux fois donnent le même trajet, à moins de 0,01 mm.

**Robot, 90 parties d'une minute, les mêmes sur les deux versions** : 65 chutes en v1, 76 en v2. La bille roule plus de 2 s vers le joueur 9 fois en v1, 17 fois en v2 : un rebond plus fort la ramène plus loin, et la caméra ne se retourne pas. Aucune bille enfermée, aucun mur traversé.

## Refaire les mesures
```
godot --headless --path jeu --fixed-fps 60 res://tests/conduite.tscn     # aussi avec 30 et 120
godot --headless --path jeu --fixed-fps 60 res://tests/reglages.tscn     # les réglages du joueur, aux deux bouts
godot --headless --path jeu --fixed-fps 60 res://tests/branchement.tscn  # sons, éclats, recommencer, panneau
python -m espace.developpeur.navigateur_panneau /tmp/panneau             # le vrai jeu exporté, touché au doigt en 390x665 et 360x640
godot --headless --path jeu --fixed-fps 60 res://tests/coins.tscn        # 162 billes lâchées dans les deux coins
godot --headless --path jeu --fixed-fps 60 res://tests/chute.tscn        # temps de retour au départ
godot --headless --path jeu --fixed-fps 60 res://tests/parcours.tscn     # passe par toutes les parties du terrain
godot --headless --path jeu --fixed-fps 60 res://tests/tailles.tscn      # même geste, même vitesse, sans bande, sur chaque taille
godot --headless --path jeu --fixed-fps 60 res://tests/doigts.tscn       # un doigt de plus, deux pouces qui se relaient
godot --headless --path jeu --fixed-fps 60 res://tests/jointures.tscn    # la bille reste au sol d'un morceau à l'autre
```
Pour la version 1, avec le même banc :
```
mkdir /tmp/v1 && git archive d6a538b jeu | tar -x -C /tmp/v1
cp jeu/tests/conduite.* /tmp/v1/jeu/tests/
godot --headless --path /tmp/v1/jeu --import
godot --headless --path /tmp/v1/jeu --fixed-fps 60 res://tests/conduite.tscn
```

## Les réglages du joueur
`jeu/regles/reglages_joueur.gd`. Chacun agit seul et tout de suite. Mesuré aux deux bouts :

| Nom dans le panneau | Dans `conduite.tres` | De | À | Notre valeur | Ce qui change d'un bout à l'autre |
|---|---|---|---|---|---|
| Accélération | `push_mps_per_pixel` | 0,012 | 0,07 | 0,026 | après un geste : 1,3 à 8,8 m/s |
| Vitesse maximum | `max_speed_mps` | 7 | 16 | 12 | 7,0 à 15,9 m/s |
| Poids | `push_spread_s` | 0 | 0,5 | 0,15 | à la fin d'un geste : 3,9 à 1,6 m/s |
| Maniabilité | `turn_strength` | 0,4 | 2 | 1 | un geste de côté à 8 m/s : 12° à 50° |
| Freinage | `drag_per_s` | 0,2 | 1,5 | 0,5 | 1 s après 8 m/s, il reste 6,0 à 1,5 m/s |
| Rebond | `wall_bounce` | 0,2 | 0,95 | 0,7 | mur tapé à 10 m/s : rend 1,6 à 8,0 m/s |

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
| la caméra tourne trop vite ou donne le tournis | `camera_turn_per_s` et `camera_max_turn_deg_per_s` plus bas |
| la caméra traîne dans les virages | `camera_turn_per_s` plus haut |
| le pouce cache la bille | `camera_pitch_deg` plus haut : la bille monte dans l'écran, mais on voit moins loin |

## Le rebond des murs
Il est calculé dans `bille.gd`, pas par la matière : un mur est un contact presque vertical (normale à moins de 0,3 de hauteur). Le mur rend `wall_bounce` à partir de 10 m/s, et la moitié de cette part à très petite vitesse. Ce qui restait à venir de la poussée contre le mur est oublié, sinon il freinerait le rebond.

## Les sons et l'éclat du choc
- `bille.gd` envoie `wall_hit` une fois par choc contre un mur, un bloc ou l'arête du haut d'un mur. `partie.gd` le passe au son et à l'éclat.
- Un même mur ne compte de nouveau que si la bille l'a quitté depuis 0,1 s. Un autre mur, dans un coin, compte tout de suite.
- La vitesse perdue est le changement de vitesse contre le mur, rebond compris : 3,0 pour un mur tapé à 3 m/s, 8,0 à 6 m/s, 19,1 à 12 m/s. L'artiste n'a ni son ni image sous 1 m/s.
- Doigt appuyé 2 s contre un mur en le longeant, ou bille tenue 2 s dans un coin : aucun choc. En arrivant dans un coin à 8,5 m/s, 4 rebonds de plus en plus faibles s'entendent. Quatre gestes forts contre un mur, accélération et rebond au plus haut : 3 chocs.
- Le roulement suit la matière du dessin posé sous la bille. Une matière nouvelle demande un son du même nom dans `jeu/sons/sons.gd`.

## Recommencer
Bille arrêtée au départ, caméra derrière elle, réglages gardés, `abandon` écrit dans le Journal. Le chrono, prévu en version 3, sera à remettre dans `_go_to_start()` ou `_restart()` de `partie.gd`.

## Comment la caméra choisit
Elle retient une direction et tourne vers elle. Cette direction devient celle de la bille seulement si :
1. la bille va à plus de 1,5 m/s ;
2. elle va à peu près où le doigt l'a envoyée (moins de 60° d'écart). Un rebond ne compte donc pas ;
3. le doigt n'a pas tiré vers le joueur depuis 0,35 s. Sinon la caméra tournerait entre deux gestes et le suivant pousserait à l'envers.

Pour la caméra, un pixel compte toujours 0,07 (`camera_aim_mps_per_pixel`), la poussée de la version 1. Alourdir la bille ne change donc pas la façon dont la caméra comprend le doigt.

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
- Un doigt posé sans bouger ne fait rien. Deux pouces qui se relaient poussent comme un seul. Deux doigts qui glissent ensemble poussent deux fois.
- **Un geste simulé doit donc envoyer d'abord un `InputEventScreenTouch` appuyé, puis des `position` justes.** Le robot, qui passe par `push()`, n'est pas concerné.

## Pour le robot du testeur
`Principal/Bille.push(Vector2)` est la seule porte, celle du doigt : un déplacement en pixels d'un écran large de 390, x vers la droite, y vers le bas. `Principal/Camera.heading` donne la direction de la caméra en radians. `jeu/tests/parcours.gd` est un exemple. La physique fait 120 pas par seconde.

**Nouveau en version 2** : la poussée arrive en partie après le geste. Une vitesse se lit donc 0,3 s plus tard. `repart_seule`, qui n'attend que 14 pas, se déclenche 1 717 fois sur 90 parties, et `essais/jointures.gd` lance la bille d'une seule grande poussée : les deux sont à adapter par le testeur.

## Pour l'artiste
L'écran du jeu fait toujours 390 de large, et sa hauteur change avec la page : 693 pour une page de 360 x 640, 845 pour 430 x 932. Ainsi, le même geste compte toujours le même nombre de pixels.

## Les tailles d'écran
- `project.godot` : `keep_width` avec une base **carrée** de 390 x 390. Avec 844 de haut, une page moins haute avait des bandes à gauche et à droite. Il n'en reste que si la page est plus large que haute.
- `window_width_override` et `window_height_override` donnent la taille de la fenêtre et des images de `outils.jeu photo` : 390 x 844. Elles ne changent rien sur le téléphone.
- La caméra garde la même **largeur** de vue partout. Sur une page moins haute, on perd du ciel en haut et de l'herbe en bas, et la bille garde sa taille. `camera_fov_deg` reste l'angle du haut au bas d'un écran de 390 x 844, et l'image y est la même qu'avant.

Mesuré avec la poussée de la version 1. Avec celle de la version 2 : 1,60 m/s sur les cinq tailles, une demi-seconde après le geste.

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
- Un mur qui dévie la bille de plus de 60° ne fait pas tourner la caméra tant que le joueur ne pousse pas dans la nouvelle direction.
- Après un demi-tour, la bille roule vers le joueur pendant presque 2 s avant que la caméra soit derrière elle.
- Après un choc fort de face, la bille revient vers le joueur plus longtemps qu'en version 1, sans que la caméra se retourne.
