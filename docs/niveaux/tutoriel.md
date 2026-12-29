# Le tutoriel : le plan

**L'idée** : une bille lourde. L'élan se gagne, se garde, puis se dépense en sautant. Du départ à la ligne : 429 m par la voie sûre, 398 m par le raccourci.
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
| 7 Étroit, puis saut | quai 13 x 8 entre murs, **planche 12 x 3**, élan 13 x 8, **trou de 2**, réception 7 x 10 entre murs | tremplin 10°, haut de 1 | 7 sur la planche, 9 au saut | tenir droit, puis sauter pour de vrai | 0,6 puis 0,7 |
| 8 Le choix | sûr : détour 88 x 9, murs. Risqué : 57 m, tremplin jaune x 6, murs, **trou de 6** | 20°, haut de 1,5 | 6 à 7, 12 au plus dans le détour | le raccourci : 7 s de moins | 0,3 ou 0,8 |
| 9 Grande montée | 23,5 x 8, puis sommet 9 x 10, murs | 12°, h 0 à 5 | 10 à 11 | l'élan, en grand ; souffler au sommet, d'où l'on ne tombe pas | 0,3 |
| 10 Plongeon et grand saut | plongeon 14, plat 6, tremplin 6 x 8, murs, **trou de 3,5**, île 32 x 16 | 12° h 5 à 2, puis 10° h 2 à 3, île h 0 | 14 au plus, 11 au saut | tout ensemble : élan, droit, saut, arrêt | 0,95 |

**Le choix se règle dans le sol** : la voie sûre continue tout droit, large et verte, au milieu de l'écran. Le jaune part sur la droite et se voit en second.

**Relais** (x, z ; la caméra regarde dans le sens du chemin) : élan (24, -40) nord ; porte (9,5, -62) **sud** ; quai (-5, -62) nord ; choix (-5, -114) nord ; montée (14,5, -172) nord ; sommet (14,5, -203,5) nord, h 5. Départ (0, 10) nord. Arrivée (14,5, -253,8), puis 16 m de sol.

## Ce que disent les mesures
- **Le fichier se charge sans défaut signalé.** Pilote : 10 essais sur 10 arrivent, sans chute, 5 par voie.
- **Durée sans chute** : 55 s par la voie sûre, 48 s par le raccourci. En poussant 20 % moins fort : 64 et 56 s.
- **Aucun creux fermé** : 18 362 billes posées.
- **Marge aux deux trous obligatoires**, pour un joueur 20 % plus doux :

| Trou | Vitesse nécessaire, sans pousser en l'air | Vitesse au bord, 20 % plus doux | Marge |
|---|---|---|---|
| 2 m (passage 7) | 6,0 m/s | 7,8 m/s | 1,8 m/s |
| 3,5 m (passage 10) | 6,6 m/s | 8,9 m/s au moins | 2,3 m/s |

- **Trou jaune de 6 m** : 10,3 m/s nécessaires sans pousser en l'air (calculé par l'outil du développeur). En continuant de pousser, il passe avec moins.
- **Photos en 390x665** : 42 endroits regardés. La suite du chemin se voit partout, et aucun mur ne la cache.

**Robot « habitué »**, 60 parties par voie, 150 s au plus. Il freine devant tout vide et revient chercher un repère manqué : il sert à comparer, pas à prédire.

| | Voie sûre | Raccourci |
|---|---|---|
| finissent | 50 sur 60 | 50 sur 60 |
| sans chute | 18 | 6 |
| temps au milieu, chutes comprises | 125 s | 120 s |
| parties qui tombent : bord du vide (6) | 13 | 10 |
| quai et planche (7) | 20 | 28 |
| petit trou (7) | 5 | 13 |
| réception, jusqu'au choix (7) | 1 | 2 |
| trou jaune (8) | 1 | 51 |
| sommet (9) | 0 | 0 |
| grand trou (10) | 17 | 15 |

La réception du petit saut et le sommet sont fermés par des murs : ce sont les endroits où l'on souffle.

## Où les gens tomberont (supposé)
1. **Trou jaune** : c'est voulu, le risque est dans le saut. Le relais est 27 m avant.
2. **Planche et ses deux bouts.** Relais 10 m avant.
3. **Grand saut** : ceux qui freinent avant le bord. Relais 31 m avant.
4. **Bord du vide**, en sortant trop vite de la porte ou du second virage. Relais juste avant.
5. **Petit trou** : ceux qui s'arrêtent sur le tremplin. Relais 45 m avant, donc la planche est à refaire.

## Mes doutes
- **Personne n'a encore joué ce niveau**, ni sur un vrai téléphone. Tout vient du pilote, du robot et des images.
- **De loin, le vide d'un trou se voit peu depuis la rampe** : c'est la bande de quartz blanc, en haut du tremplin, qui l'annonce.
- **Le choix** : vert au milieu et jaune à droite, c'est vu en image. Qu'un débutant comprenne que les deux mènent à l'arrivée reste supposé.

## Pour l'artiste
**Le tracé est figé : le décor peut être posé.** Les places de ton essai datent du brouillon, voici ce qui change :
- **Choix (8)** : la voie sûre va tout droit. Ta flèche en (-9,8, -128,6) tomberait sur son mur gauche, et n'est plus nécessaire. Plus utile : des `virage` vers la gauche derrière le mur du premier virage du détour, vers z -139, x de -12 à -4.
- **Arrivée** : elle a glissé de 19,5 m vers la droite et de 24 m plus loin. Les deux fanions, à la même distance de la ligne que dans ton essai : (2, -260) et (27, -260).
- **Poche (4) et sortie de la porte (6)** : mur du fond à z -105,5, bord du sol à z -45. Tes places tiennent encore d'après les cotes ; à revoir en image.

**Déjà dans le sol** : bordure de quartz blanc sur les bords ouverts, bande de quartz blanc en haut de chaque tremplin. Garder ce signe pour le danger seul.

**Laisser vide** : les trois zones où l'on retombe, et la vue du sommet vers l'île.

**Matières** : herbe au sol, bois pour les pentes et la planche, jaune pour le raccourci seul.

## Pour le testeur et le développeur
- Le grand trou a une `chute` de 7 : l'île est 3 m plus bas que la lèvre. Partout ailleurs, 3.
- Le trou de 0,5 m du passage 5 est voulu : la bille est plus large que lui.

## Refaire les mesures
```
timeout 20 godot --headless --path jeu res://parcours/points.tscn -- niveau=res://niveaux/tutoriel.json    # défauts, cotes ; chemin=raccourci pour l'autre
sh espace/niveaux/banc/mesurer_tout.sh /tmp/mesures          # pilote, marges, creux fermés : 2 min
sh espace/niveaux/banc/photos_telephone.sh /tmp/photos       # 42 vues en 390x665 : 50 s
python -m outils.jeu photo docs/niveaux/tutoriel.png --scene res://parcours/photo.tscn --instants 0.5 -- niveau=res://niveaux/tutoriel.json dessus=1
```
Robot, une voie (2 min 30) ; `chemin=raccourci` à la première ligne pour l'autre :
```
timeout 20 godot --headless --path jeu res://parcours/points.tscn -- niveau=res://niveaux/tutoriel.json sortie=/tmp/sur.json
sh jeu/essais/lancer.sh /tmp/robot 10 101 scene=res://niveaux/tutoriel.tscn chemin=/tmp/sur.json joueur=habitue flick_mps=17.5 duree=150
python3 espace/niveaux/banc/chutes_robot.py /tmp/sur.json /tmp/robot
```
