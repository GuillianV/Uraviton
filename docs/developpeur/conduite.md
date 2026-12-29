# La conduite, version 1

**À juger sur le téléphone** : rien ici ne dit si la conduite est agréable. Ces chiffres disent seulement ce que fait la bille.

## Ce qui change pour le joueur
- **Même principe** : le déplacement du doigt pousse, selon la caméra. Doigt immobile : aucune poussée.
- **Poussée plus faible** : 0,07 m/s par pixel au lieu de 0,18. Avec 0,18, un geste de 100 pixels fait rouler la bille 14 m, soit un tiers du terrain de 40 m. La bonne force reste une supposition.
- **La bille s'arrête vraiment** et ne dépasse pas 12 m/s quand on pousse.
- **La caméra garde sa direction quand la bille rebondit.** Un demi-tour voulu la fait tourner doucement.
- **La bille est plus bas que le milieu de l'écran** : on voit plus loin devant, et il reste de la place pour le pouce dessous.
- **Une chute ramène au départ** en 0,65 s, comptées depuis le bord.

## Mesures
À 60 images par seconde. Un geste dure 0,2 s, les pixels sont ceux d'un écran large de 390.

| Mesure | Prototype | Version 1 |
|---|---|---|
| Délai entre le geste et le mouvement (1 mm) | 33 ms | 17 ms |
| Vitesse après un geste de 100 pixels | 16,3 m/s | 6,2 m/s |
| Distance d'arrêt après ce geste | 14,2 m en 4,7 s | 4,4 m en 2,1 s |
| Vitesse la plus haute (12 gestes de 300 pixels) | 163 m/s | 11,8 m/s |
| Virage : 100 pixels en avant, puis 100 à droite | tourne de 55° en avançant de 2,8 m | tourne de 54° en avançant de 1,1 m |
| Rebond de face : plus grand angle de la caméra | 180° | 0° |
| Rebond sur un mur de biais de 15° | 135° | 0° |
| Choc sur un mur de biais de 45° | 64° | 0° |
| Demi-tour voulu : angle à la fin | 180° | 180° |
| Demi-tour voulu : temps pour passer 160° | 0,2 s, en une seule image | 1,9 s, 150° par seconde au plus |
| Trois gestes vers soi : effet du troisième | freine de 8,7 m/s | accélère de 2,4 m/s |

La même chose selon les images par seconde (30 / 60 / 120) :

| Mesure | Prototype | Version 1 |
|---|---|---|
| Vitesse après 100 pixels | 16,13 / 16,27 / 16,27 m/s | 6,09 / 6,15 / 6,17 m/s |
| Distance d'arrêt | 14,10 / 14,23 / 14,23 m | 4,38 / 4,43 / 4,45 m |
| Délai | 33 / 33 / 33 ms | 33 / 17 / 17 ms |

Écart de vitesse entre les trois : 1,2 %. Le test échoue au-delà de 3 %. Les mêmes gestes faits deux fois donnent le même trajet, à moins de 0,01 mm.

## Refaire les mesures
```
godot --headless --path jeu --fixed-fps 60 res://tests/conduite.tscn     # aussi avec 30 et 120
godot --headless --path jeu --fixed-fps 60 res://tests/chute.tscn        # temps de retour au départ
godot --headless --path jeu --fixed-fps 60 res://tests/parcours.tscn     # passe par toutes les parties du terrain
godot --headless --path jeu --fixed-fps 60 res://tests/tailles.tscn      # même geste, même vitesse, sans bande, sur chaque taille
godot --headless --path jeu --fixed-fps 60 res://tests/doigts.tscn       # un doigt de plus, deux pouces qui se relaient
godot --headless --path jeu --fixed-fps 60 res://tests/jointures.tscn    # la bille reste au sol d'un morceau à l'autre
```
Pour le prototype, avec le même banc (les lignes `ECHEC` sont normales, ce sont ses défauts) :
```
mkdir /tmp/proto && git archive 1a9af28 jeu | tar -x -C /tmp/proto
cp jeu/tests/conduite.* /tmp/proto/jeu/tests/
godot --headless --path /tmp/proto/jeu --import
godot --headless --path /tmp/proto/jeu --fixed-fps 60 res://tests/conduite.tscn
```

## Essayer d'autres réglages
Toutes les valeurs sont dans `jeu/bille/conduite.tres`. L'unité est dans le nom, l'explication dans `jeu/bille/reglages.gd`.

Pour une seule mesure, sans changer le fichier :
```
godot --headless --path jeu --fixed-fps 60 res://tests/conduite.tscn -- push_mps_per_pixel=0.1 max_speed_mps=15
```

| Si l'avis dit | Changer d'abord |
|---|---|
| trop mou, trop de gestes | `push_mps_per_pixel` plus haut |
| trop nerveux | `push_mps_per_pixel` plus bas |
| glisse trop, ne s'arrête pas | `drag_per_s` ou `rolling_brake_mps2` plus haut |
| la caméra tourne trop vite ou donne le tournis | `camera_turn_per_s` et `camera_max_turn_deg_per_s` plus bas |
| la caméra traîne dans les virages | `camera_turn_per_s` plus haut |
| le pouce cache la bille | `camera_pitch_deg` plus haut : la bille monte dans l'écran, mais on voit moins loin |

## Comment la caméra choisit
Elle retient une direction et tourne vers elle. Cette direction devient celle de la bille seulement si :
1. la bille va à plus de 1,5 m/s ;
2. elle va à peu près où le doigt l'a envoyée (moins de 60° d'écart). Un rebond ne compte donc pas ;
3. le doigt n'a pas tiré vers le joueur depuis 0,35 s. Sinon la caméra tournerait entre deux gestes et le suivant pousserait à l'envers.

## Les morceaux de sol qui se touchent
**La panne** : la bille sautait en passant d'un sol plat à un autre. Le moteur Jolt prépare les chocs 2 cm d'avance. La bille « touchait » donc l'arête du morceau suivant avant d'y être, de biais, et au-delà de 1 m/s de choc elle rebondissait.

**La solution**, dans `project.godot` : `speculative_contact_distance` (choc préparé d'avance) et `penetration_slop` (enfoncement permis) passent de 20 mm à 0,1 mm. Les deux vont ensemble : en changeant seulement le premier (à 0 ou 1 mm), il restait de 12 à 49 mm.

| Écart le plus grand entre la bille et le sol, de 4 à 12 m/s | Avant | Maintenant |
|---|---|---|
| Six passages entre deux sols plats | 334 mm | 3 mm |
| Pied de la rampe, en montant (vrai choc contre la pente) | 152 mm | 12 mm |
| Haut de la rampe, en montant (vrai vol) | 406 mm | 80 mm |
| Haut de la rampe, en descendant (vrai vol) | 584 mm | 101 mm |

Ces chiffres sont ceux de `tests/jointures.tscn`, trois départs par vitesse. Avec d'autres départs, l'ancienne version montait jusqu'à 802 mm : la hauteur dépend de l'endroit où la bille touche l'arête. Pour refaire la colonne « Avant » (`ECHEC` normal) : `git archive 38cc10f jeu` dans un dossier vide, y copier `jeu/tests/jointures.*`, puis `--import` et la scène, comme pour le prototype plus haut.

À 7 m/s et plus, la bille décolle un peu en haut de la rampe : c'est l'élan, pas une panne. À 4 m/s elle reste au sol, à 1 mm près.

**Ce que cela impose aux niveaux de la version 2** :
1. **Deux sols plats qui se touchent ont le dessus à la même hauteur, à 1 mm près.** Écrire les hauteurs en chiffres ronds, sans morceau posé « à peu près ». Une marche de 1 mm soulève la bille de 7 mm au plus, 2 mm : 27 mm, 5 mm : 101 mm, 10 mm : 168 mm, 20 mm : 301 mm (à 12 m/s, en montant la marche).
2. Descendre une marche de 10 mm ne la soulève que de 9 mm.
3. Rien d'autre : les morceaux peuvent avoir des tailles différentes, se croiser de biais (essayé à 40°), être dans un même corps ou dans des corps séparés.
4. Un pied de pente est un vrai choc. Mesuré à 10° seulement : une pente plus raide sera à mesurer.
5. Tout niveau nouveau passe par le robot du testeur, qui compte les sauts (`saute_seule`).

## Les doigts
Chaque doigt pousse selon son propre déplacement, compté par le jeu entre deux places de ce doigt. `event.relative` ne sert plus : dans un navigateur, Godot range la dernière place par rang dans la liste des doigts, pas par numéro de doigt. Avec deux doigts, il donnait l'écart entre les deux.
- Un doigt posé sans bouger ne fait rien. Deux pouces qui se relaient poussent comme un seul. Deux doigts qui glissent ensemble poussent deux fois.
- **Un geste simulé doit donc envoyer d'abord un `InputEventScreenTouch` appuyé, puis des `position` justes.** Le robot, qui passe par `push()`, n'est pas concerné.

## Pour le robot du testeur
`Principal/Bille.push(Vector2)` est la seule porte, celle du doigt : un déplacement en pixels d'un écran large de 390, x vers la droite, y vers le bas. `Principal/Camera.heading` donne la direction de la caméra en radians. `jeu/tests/parcours.gd` est un exemple. La physique fait 120 pas par seconde.

## Pour l'artiste
L'écran du jeu fait toujours 390 de large, et sa hauteur change avec la page : 693 pour une page de 360 x 640, 845 pour 430 x 932. Ainsi, le même geste compte toujours le même nombre de pixels.

## Les tailles d'écran
- `project.godot` : `keep_width` avec une base **carrée** de 390 x 390. Avec 844 de haut, une page moins haute avait des bandes à gauche et à droite. Il n'en reste que si la page est plus large que haute.
- `window_width_override` et `window_height_override` donnent la taille de la fenêtre et des images de `outils.jeu photo` : 390 x 844. Elles ne changent rien sur le téléphone.
- La caméra garde la même **largeur** de vue partout. Sur une page moins haute, on perd du ciel en haut et de l'herbe en bas, et la bille garde sa taille. `camera_fov_deg` reste l'angle du haut au bas d'un écran de 390 x 844, et l'image y est la même qu'avant.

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
