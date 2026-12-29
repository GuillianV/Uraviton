# Le tutoriel : le plan

**L'idée** : une bille lourde. L'élan se gagne, se garde, puis se dépense en sautant. Du départ au mât : 429 m par la voie sûre, 398 m par le raccourci.
**Le moment dont on se souvient** : du sommet, on voit d'un coup le plongeon, le tremplin et l'île d'arrivée 5 m plus bas. On y va d'un seul élan.

**Le tracé ne bouge plus.** Ce plan décrit `jeu/niveaux/tutoriel.json` tel qu'il est construit.

![Vue de dessus](tutoriel.png)

## Les passages
La bille fait 1 m de large : une largeur en mètres est aussi une largeur en billes. Vitesses : ses gestes habituels, rejoués par un pilote qui vise juste. « h » : hauteur. Tension : mon estimation, de 0 à 1.

| Passage | Longueur x largeur (m) | Pente | Vitesse (m/s) | Ce qu'on y apprend | Tension |
|---|---|---|---|---|---|
| 1 Pousser | 33 x 10, murs | plat | 0 à 12 | le doigt pousse | 0,1 |
| 2 Tourner | 34 x 10, murs | plat | 6 à 9 | à droite, puis à gauche | 0,2 |
| 3 Élan | 17, puis montée 11 x 10, murs | 10°, h 0 à 2 | jusqu'à 13 | arriver vite pour monter | 0,3 |
| 4 Freiner, rebondir | belvédère 10, descente 11 x 10, demi-tour large de 13, murs | 10°, h 2 à 0 | 7 en descendant, 6 dans le demi-tour | freiner, ou taper le mur du fond sans danger | 0,4 |
| 5 Vers soi | 40 x 9, murs ; porte de 3,5 | tremplin 10°, haut de 1, trou de 0,5 | 7, 12 au plus | la caméra se retourne ; premier saut, impossible à rater | 0,3 |
| 6 Au bord du vide | 23 x 12, bords ouverts | plat | 5 | tourner et freiner, avec un risque | 0,4 |
| 7 Étroit, puis saut | quai 13 x 8 entre murs, **planche 12 x 4** (4 m entre murs, puis 8 m de vide des deux côtés), élan 13 x 8, **trou de 2**, réception 7 x 10 entre murs | tremplin 10°, haut de 1 | 7 sur la planche, 9 au saut | tenir droit, puis sauter pour de vrai | 0,6 puis 0,7 |
| 8 Le choix | sûr : détour 88 x 9, murs. Risqué : 57 m, tremplin de terre x 8, murs jusqu'à 2,5 m du bord, **trou de 6**, réception x 9 entre murs | 30°, haut de 0,9 ; réception h 0,4, puis 0 | 6 à 7, 12 au plus dans le détour | le raccourci : 7 s de moins | 0,3 ou 0,8 |
| 9 Grande montée | 23,5 x 8, puis sommet 9 x 10, murs | 12°, h 0 à 5 | 10 à 11 | l'élan, en grand ; souffler au sommet, d'où l'on ne tombe pas | 0,3 |
| 10 Plongeon et grand saut | plongeon 14, plat 6, tremplin 6 x 8, murs, **trou de 3,5**, île 32 x 16 fermée par des murs, mât au milieu | 12° h 5 à 2, puis 10° h 2 à 3, île h 0 | 14 au plus, 11 au saut | tout ensemble : élan, droit, saut, viser le mât | 0,95 |

**Le choix se règle dans le sol** : la voie sûre continue tout droit, large et verte, au milieu de l'écran. Le raccourci part sur la droite et se voit en second. Aucune couleur ne l'annonce : ce sont la bande blanche, les clôtures cassées et la falaise d'en face.

**Depuis la v10, plus de sable jaune** : le tremplin du raccourci est en terre avec bordures blanches, comme le petit, en un peu plus gros (8 m de large, 30°). Les points gardent leur nom (« tremplin jaune », « trou jaune ») parce que le décor s'en sert.

**Relais** (x, z ; la caméra regarde dans le sens du chemin) : élan (24, -40) nord ; porte (9,5, -62) **sud** ; quai (-5, -62) nord ; choix (-5, -114) nord ; montée (14,5, -172) nord ; sommet (14,5, -203,5) nord, h 5. Départ (0, 10) nord. Pied du mât (14,5, -253,8).

## La place du mât
- Le mât est au milieu d'une place de 32 x 16 m : 16 m après la réception du grand trou, 16 m avant le mur du fond, 8 m de chaque côté.
- Elle est fermée : murs de 0,8 m sur les côtés, bloc de 1,6 m au fond. Seul le trou qu'on vient de sauter reste ouvert.
- **20 lancers depuis la lèvre du grand trou**, de 8 à 16 m/s, décalés jusqu'à 3,4 m et de biais jusqu'à 8°, le doigt poussant encore 0,5 s après avoir manqué le mât : 0 chute, 20 reviennent le toucher, 6,1 à 7,3 s après le saut. La bille le dépasse à 13,2 m/s au plus et va jusqu'à 15,2 m derrière : **le mur du fond sert vraiment**. Refait avec le vrai mât, solide : mêmes chiffres.
- Robot débutant : 8 passages à côté du mât, il le touche 1 à 4 s plus tard, sans chute.
- **Le mât se voit** depuis le sommet et depuis le grand tremplin, au milieu de l'écran (photos regardées).
- 175 lancers avec toutes les places et jusqu'à 20° de biais : 0 chute, aucune bille ne passe par-dessus un mur.
- Pas essayé : une bille qui dépasse le mât à 16 m/s. Aucun lancer n'y arrive, le saut et l'atterrissage la ralentissent.

## Ce que disent les mesures
- **Le fichier se charge sans défaut signalé.** Pilote : 10 essais sur 10 arrivent, sans chute, 5 par voie.
- **Durée sans chute** : 55 s par la voie sûre, 48 s par le raccourci. En poussant 20 % moins fort : 64 et 56 s.
- **Aucun creux fermé** : 18 443 billes posées.
- **Marge aux deux trous obligatoires**, pour un joueur 20 % plus doux :

| Trou | Vitesse nécessaire, sans pousser en l'air | Vitesse au bord, 20 % plus doux | Marge |
|---|---|---|---|
| 2 m (passage 7) | 6,0 m/s | 7,8 m/s | 1,8 m/s |
| 3,5 m (passage 10) | 6,6 m/s | 9,1 m/s au moins | 2,5 m/s |

- **Trou jaune de 6 m** : 9,7 m/s nécessaires sans pousser en l'air (calculé par l'outil du développeur ; 10,3 avant). En continuant de pousser, il passe avec moins.
- **Photos en 390x665** : 42 endroits regardés sur le tracé d'avant, puis de nouveau la planche, le choix et l'arrivée après les derniers changements. La suite du chemin se voit, et aucun mur ne la cache.

**Robot du testeur**, voie sûre, 24 parties par joueur (`mesurer.py`, avec le vrai mât). Il classe les passages, il ne prédit pas les chutes d'une vraie personne.

| | Débutant | Habitué | Bon |
|---|---|---|---|
| arrivent | 24 sur 24 | 24 sur 24 | 24 sur 24 |
| sans chute | 9 | 24 | 24 |
| temps du milieu, chutes comprises | 88 s | 47 s | 43 s |
| chutes / venues : bord du vide (6) | 3 / 27 | 0 / 24 | 0 / 24 |
| **planche (7)** | **13 / 40 (32 %)** | 0 / 24 | 0 / 24 |
| après la planche, jusqu'au petit trou compris (7) | 3 chutes | 0 | 0 |
| grand trou (10) | 2 / 26 | 0 / 24 | 0 / 24 |
| mât touché du premier coup (10) | 17 sur 24 | 24 sur 24 | 24 sur 24 |
| chutes sur la place du mât | 0 | 0 | 0 |

Ailleurs, aucune chute. Trois petits sauts sans raison connue (`saute_seule`), tous chez le débutant.

**La planche, avant et après** : 3 m de large et sans mur, le débutant y tombait 36 fois sur 62 (58 %) ; maintenant 13 sur 40. Un autre essai, sur le bout du niveau autour de la planche, donne 26 sur 107 (24 %). Le but, une sur trois au plus, est atteint **de peu** dans le premier. Le vide reste ouvert des deux côtés sur 8 m, et le parcours a la même longueur.

**Raccourci, refait pour que le vide se voie** (24 parties par joueur ; entre parenthèses, l'ancienne forme, mesurée par le testeur) :

| | Débutant | Habitué | Bon |
|---|---|---|---|
| arrivent | 24 sur 24 (22) | 24 sur 24 (24) | 24 sur 24 (24) |
| chutes / venues au trou jaune | 96 / 120, 80 % (108 / 131, 82 %) | 0 (0) | 0 (0) |
| temps du milieu, chutes comprises | 99 s (103) | 44 s (43) | 39 s (39) |

0 creux fermé, 0 bille coincée. L'écart chez le débutant est trop petit pour dire que c'est plus facile. Le « 48 s » du pilote, plus haut, date de l'ancienne forme.

Ces chiffres sont ceux du tremplin de 6 m de large. À 8 m (v10), le robot n'est pas relancé. Les vrais grands vols de l'utilisateur, rejoués avant et après (`python jeu/essais/grand_vol.py`), donnent les mêmes longueurs au milieu à 2 m près, et autant de chutes.

## Le trou jaune se voit avant le choix
La lèvre est plus basse (0,9 au lieu de 1,5), la réception un peu relevée (0,4), et les murs s'arrêtent 2,5 m avant la lèvre. Le trou et la réception n'ont pas bougé sur la carte. Photos en 390x665, bille arrêtée, avec les clôtures cassées de l'artiste :

| Où | Ce qu'on voit |
|---|---|
| au choix, 25 m avant le bord | une fine falaise brune derrière la bande blanche, une clôture cassée de chaque côté |
| 17 m avant | la falaise, nette |
| 10 m avant, environ 1 s pour l'habitué | toute la falaise, et la mer sombre des deux côtés du tremplin |
| 7 m avant | la bande de vide entre la lèvre et la falaise |

**Du choix, c'est la falaise qui annonce le vide** : le fond du trou lui-même ne se voit qu'à 7 m.

La réception du petit saut et le sommet sont fermés par des murs : ce sont les endroits où l'on souffle.

## Où les gens tomberont (supposé)
1. **Trou jaune** : c'est voulu, le risque est dans le saut. Le relais est 27 m avant.
2. **Planche**, sur les 8 m sans mur. Relais 10 m avant.
3. **Grand saut** : ceux qui freinent avant le bord. Relais 31 m avant.
4. **Bord du vide**, en sortant trop vite de la porte ou du second virage. Relais juste avant.
5. **Petit trou** : ceux qui s'arrêtent sur le tremplin. Relais 45 m avant, donc la planche est à refaire.

## Mes doutes
- **La planche est peut-être encore dure** : 32 %, sur 40 passages seulement, c'est juste sous la limite.
- **Personne n'a encore joué ce niveau**, ni sur un vrai téléphone. Tout vient du pilote, du robot et des images.
- **Trou jaune** : la falaise est fine à l'écran depuis le choix. Qu'une personne en mouvement la remarque et comprenne qu'il faut sauter reste supposé.
- **Le petit et le grand trou se voient peu depuis leur rampe** : c'est la bande de quartz blanc, en haut du tremplin, qui les annonce.
- **Le choix** : l'herbe au milieu et le tremplin de terre à droite, c'est vu en image. La terre se remarque peut-être moins que le jaune. Qu'un débutant comprenne que les deux mènent à l'arrivée reste supposé.

## Pour l'artiste
**Le tracé est figé : le décor peut être posé.** Il guide avec des rochers, des souches, des clôtures de rondins et des fleurs, comme le dit `PLAN.md`.
- **Mât** : pied en (14,5, 0, -253,8). Rien d'autre sur la place : on y roule partout, jusqu'à 15 m derrière lui.
- **Planche (7)** : elle fait maintenant 4 m de large, x de -7 à -3. Murs de z -72 à -76, puis de z -84 à -88. Entre les deux, garder le vide visible des deux côtés.
- **Choix (8)** : la voie sûre va tout droit. L'endroit utile pour guider est derrière le mur du premier virage du détour, vers z -139, x de -12 à -4.
- **Trou jaune (8)** : lèvre à y 0,9, réception à y 0,4. Garder vides les deux côtés du tremplin sur ses 2,5 derniers mètres, et la vue sur la falaise d'en face : c'est par là qu'on voit le vide.
- **Poche (4) et sortie de la porte (6)** : mur du fond à z -105,5, bord du sol à z -45.

**Déjà dans le sol** : bordure de quartz blanc sur les bords ouverts, bande de quartz blanc en haut de chaque tremplin (0,5 m au raccourci, le plus fin que le format permet). Garder ce signe pour le danger seul.

**Laisser vide** : les trois zones où l'on retombe, et la vue du sommet vers l'île.

**Matières** : herbe au sol, terre (`bois`) pour les pentes, tous les tremplins et la planche. Plus de sable jaune (`plastique`) sur le chemin.

## Pour le testeur et le développeur
- Le grand trou a une `chute` de 7 : l'île est 3 m plus bas que la lèvre. Partout ailleurs, 3.
- Le trou de 0,5 m du passage 5 est voulu : la bille est plus large que lui.

## Refaire les mesures
```
timeout 20 godot --headless --path jeu res://parcours/points.tscn -- niveau=res://niveaux/tutoriel.json    # défauts, cotes ; chemin=raccourci pour l'autre
sh espace/niveaux/banc/mesurer_tout.sh /tmp/mesures          # pilote, marges, creux fermés : 2 min
sh espace/niveaux/banc/preparer_niveau.sh /tmp/banc && timeout 110 godot --headless --path /tmp/banc/j --fixed-fps 60 res://banc/lancers.tscn -- lancers=20    # le mât manqué ; lancers=tout : 175
sh espace/niveaux/banc/photos_telephone.sh /tmp/photos       # 42 vues en 390x665 : 50 s
python -m outils.jeu photo docs/niveaux/tutoriel.png --scene res://parcours/photo.tscn --instants 0.5 -- niveau=res://niveaux/tutoriel.json dessus=1
```
Robot, plus de 2 min : ne rien lancer de lourd à côté. Ajouter `raccourci` pour l'autre voie.
```
python jeu/essais/mesurer.py jeu/niveaux/tutoriel.json
```
