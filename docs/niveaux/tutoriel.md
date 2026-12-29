# Le tutoriel : le plan

**L'idée** : une bille lourde. L'élan se gagne, se garde, puis se dépense en sautant. Voie sûre 415 m, raccourci 377 m.
**Le moment dont on se souvient** : du sommet, on voit d'un coup le plongeon, le tremplin et l'île d'arrivée 5 m plus bas. On y va d'un seul élan.

![Vue de dessus](tutoriel.png)

## Les passages
La bille fait 1 m de large : une largeur en mètres est aussi une largeur en billes. Vitesses : ses gestes habituels, rejoués sur ce parcours par un pilote qui vise juste. « h » : hauteur.

| Passage | Longueur x largeur (m) | Pente | Vitesse (m/s) | Ce qu'on y apprend | Tension |
|---|---|---|---|---|---|
| 1 Pousser | 28 x 10, murs | plat | 0 à 12 | le doigt pousse | 0,1 |
| 2 Tourner | 34 x 10, murs | plat | 6 à 9 | à droite, puis à gauche | 0,2 |
| 3 Élan | 27, puis montée 11 x 10, murs | 10°, h 0 à 2 | 13, puis 9 en haut | arriver vite pour monter | 0,3 |
| 4 Freiner, rebondir | belvédère 10, descente 11 x 10, poche 17 x 24, murs | 10°, h 2 à 0 | 7 en bas, 6 dans la poche | freiner, ou taper le mur du fond sans danger | 0,4 |
| 5 Vers soi | 33 x 9, murs ; porte de 3,5 | tremplin 10°, haut de 1, sans trou | 11, puis 8 à la porte | la caméra se retourne ; premier saut, impossible à rater | 0,3 |
| 6 Au bord du vide | 23 x 12, sans murs | plat | 5 | tourner et freiner, avec un risque | 0,4 |
| 7 Étroit, puis saut | quai 11 x 8, entrée 4 x 5,5, **planche 12 x 3**, élan 13 x 8, **trou 2,5** | tremplin 10°, haut de 1 | 6 sur la planche, 8 à 9 au saut | tenir droit, puis sauter pour de vrai | 0,6 puis 0,7 |
| 8 Le choix | sûr : détour x 9, murs. Risqué : tremplin jaune x 5, **trou 6** | 20°, haut de 1,5 | 10 des deux côtés | le raccourci, 8 s de moins | 0,3 ou 0,8 |
| 9 Grande montée | 23,5 x 8, murs, puis sommet 9 x 10 | 12°, h 0 à 5 | 11,5 en haut | l'élan, en grand ; souffler au sommet | 0,3 |
| 10 Plongeon et grand saut | plongeon 14, plat 6, tremplin 6 x 8, murs, **trou 4,5**, île 32 x 16 | 12° h 5 à 2, puis 10° h 2 à 3, île h 0 | 14, puis 11 au saut | tout ensemble : élan, droit, saut, arrêt | 0,95 |

**Relais du brouillon** (le cap est celui de la caméra ; les places à jour sont dans `tutoriel.json`) : R1 (24, -40) nord ; R2 (9,5, -61) **sud** ; R3 (-5, -62) nord ; R4 (-5, -112) nord ; R5 (-5, -147) nord ; R6 (-5, -178,6) nord, h 5. Départ (0, 10) nord. Arrivée (-5, -230), au milieu de l'île.

## Ce que disent les mesures
- **Durée, sans chute** : 56 s par la voie sûre, 48 s par le raccourci ; 64 et 56 s en poussant 20 % moins fort. 10 essais sur 10 arrivent.
- **Trou de 2,5** : passe sans toucher l'écran dès 7 m/s ; on y arrive à 7,7 au moins. **Trou de 4,5** : dès 8,2 ; on y arrive à 9,3 au moins. **Trou jaune de 6** : dès 7,8, mais seulement si on pousse encore en l'air.
- **Aucun creux fermé** : 2 recherches, 18 064 billes posées chacune.
- **Robot « habitué », 12 parties par voie, 150 s au plus** : 11 sur 12 arrivent, dans chaque voie. Temps au milieu : 119 s (sûr) et 104 s (raccourci), chutes comprises. Aucune partie sans chute. Il freine devant tout vide et revient chercher un repère manqué : il sert à comparer, pas à prédire.
- **Pas essayé** : une vraie personne, un vrai téléphone. « 45 à 60 s » vaut donc pour quelqu'un qui ne rate rien.

## Où les gens tomberont (supposé)
1. **Trou jaune** (19 chutes du robot en 12 parties) : c'est voulu, le relais est 14 m avant.
2. **Grand saut** (8 et 7) : ceux qui freinent avant le bord. Relais au sommet.
3. **Planche et ses deux bouts** (11 par voie). Relais 10 m avant.
4. **Bord du vide**, en sortant trop vite de la porte (1 par voie).

**Mon plus gros doute** : au choix, le tremplin jaune est droit devant et la voie sûre part par le bord gauche de l'écran. Un débutant peut croire que le jaune est le seul chemin.

## Premier essai au vrai format
`jeu/niveaux/tutoriel.json` se charge et se finit. C'est un essai : la construction est la mission suivante. Les chiffres plus haut sont ceux du brouillon ; ici, 419 m par la voie sûre et 382 m par le raccourci.
- **Pilote** : 10 essais sur 10 arrivent, sans chute. 55 s (sûr) et 46 s (raccourci) ; 63 et 54 s en poussant 20 % moins fort.
- **Aucun creux fermé** : 2 recherches, 17 326 billes chacune. Le robot du testeur n'y a pas encore joué.
- **Marge faible aux deux trous obligatoires** en poussant 20 % moins fort : 7,5 m/s au bord du petit pour 7,3 nécessaires, 8,9 au grand pour 8,5 (sans doigt en l'air).
- **Ce qui change** : virages arrondis (rayon 7) ; la poche (4) devient un demi-tour large de 13, on y rebondit sur le mur du virage ; bordure tout le long des passages sans mur ; tremplin jaune 2,5 m plus loin ; murs de 0,8 partout.
- **Vu en image au choix (8)** : le jaune prend le milieu de l'écran, et la voie sûre ne se voit presque pas. Le doute ci-dessus est confirmé.

## Pour l'artiste
**Guider**
- **Le choix (8), le plus important** : montrer la gauche, plus fort que le jaune.
- Poche (4) : montrer la sortie, à gauche puis vers le joueur. On n'y voit que le mur du fond.
- Après la porte (6) : montrer la droite du joueur, puis le nord.
- Arrivée : un objet **haut de plus de 8 m** (arche, drapeau) devrait se voir au-dessus du sommet dès le départ (calculé, pas vu). Sans lui, on voit au départ la planche, le jaune et la grande montée, mais pas l'arrivée.

**Avertir**, avec le même signe partout, une bordure de quartz blanc : bord extérieur du virage 6, deux bouts de la planche, bord des trois trous. Chaque danger est en vue environ 2 s avant.

**Laisser vide** : les trois zones où l'on retombe, et la vue du sommet vers l'île.

**Matières** : herbe au sol, bois pour les pentes et la planche, granit pour les murs, jaune pour le raccourci seul.

## Pour le développeur
Chaque relais garde un cap (R2 regarde le sud). Aucun sol n'est sous la hauteur du départ : la règle de chute actuelle, 3 m sous le départ, suffit. Toutes les jointures sont en travers du chemin. Les cotes exactes sont dans `jeu/niveaux/tutoriel.json`.

## Refaire les mesures
```
sh espace/niveaux/banc/preparer.sh /tmp/banc     # copie du jeu, avec ce parcours
sh espace/niveaux/banc/mesurer.sh /tmp/banc      # temps, sauts, creux fermés : 1 min
python3 espace/niveaux/banc/vue_dessus.py /tmp/banc docs/niveaux/tutoriel.png
sh espace/niveaux/banc/preparer_niveau.sh /tmp/vrai && sh espace/niveaux/banc/mesurer_niveau.sh /tmp/vrai    # le vrai fichier : 1 à 2 min
```
Robot : `scene=` et `chemin=` de `docs/testeur/robot.md`, joueur habitué, `flick_mps=17.5`, graines 21 à 32.
