# Le tutoriel : premier passage du juge

Niveau jugé : `jeu/niveaux/tutoriel.json`, envoi 34bc55c, sans décor.

**Verdict : à revoir, pour un seul point.** Le niveau se finit et ses tailles sont bonnes. Il échoue à l'étage **Lisible** : le trou de 6 m du raccourci ne se voit pas quand on choisit, ni à temps quand on y va. Une fois ce point réglé, rien d'autre de ce que j'ai vu n'empêche de le donner à jouer.

![Le trou jaune, de plus en plus près](trou_jaune.png)

## Les étages

| Étage | Résultat | Ce qui le montre |
|---|---|---|
| Finissable | **passe** | Robot, voie sûre : 72 arrivées sur 72, 0 creux fermé, bille jamais coincée. Raccourci : 70 sur 72, les deux échecs chez le débutant |
| À la bonne taille | **passe**, la planche de peu | L'habitué arrive aux deux trous obligatoires à 9 m/s au moins, pour 6,0 et 6,6 nécessaires (chiffres du plan). Planche : 4 fois la bille, mais le débutant y tombe 13 fois sur 40 |
| Lisible | **échoue** | Voir le tableau suivant |
| Il enseigne, rythme, surprise et choix | **pas jugés** | Un étage du dessous échoue. Ce sera pour le second passage |

**Quand le trou lui-même se voit** (photos en 390x665 ; temps du robot, valeur du milieu ; il faut 1 s) :

| Trou | Il apparaît | Débutant | Habitué |
|---|---|---|---|
| jaune, 6 m | 7 m avant le bord, un trait brun | 1,0 s | **0,7 s** |
| petit, 2 m | 1,6 m avant le bord | **0,3 s** | **0,1 s** |
| grand, 3,5 m | du sommet : l'île est détachée, vide sur les côtés. Caché ensuite | 3,0 s | 1,7 s |

La bande blanche se voit de loin, mais elle est la même devant le trou de 0,5 m, sans danger, et devant celui de 6 m. Elle annonce un bord, pas un risque.

## Avant de publier

**1. Le trou jaune (passage 8).**
- **Ce que le joueur vit** : au choix, l'herbe d'en face semble toucher le haut du tremplin. Il croit prendre une simple bosse. Le débutant du robot tombe 108 fois sur 131, l'habitué et le bon jamais.
- **Ce qu'il devrait vivre** : voir, avant de quitter la voie sûre, qu'il y a un grand vide à sauter, et le voir encore 1 s avant le bord.
- Je suppose que cela peut se faire sans bouger le tracé, avec le décor en cours. Au designer et à l'artiste de le dire.

## Peut attendre l'avis de l'utilisateur

**2. Le petit trou (passage 7).** C'est le premier saut où l'on peut tomber, et on ne voit le vide qu'en étant dessus. Celui qui le rate revient 45 m avant et doit refaire la planche, le passage où le débutant tombe le plus. Il devrait voir ce qu'il saute, et recommencer le saut seul. Peu fréquent : 1 chute sur 25 chez le débutant, 0 chez les autres.

**3. Le passage le plus plat : le détour (passage 8, 88 m).** Du choix au relais suivant : 10 s pour l'habitué, 16 s pour le débutant, entre des murs, sans une chute ni un geste nouveau. Il devrait être plus court à vivre, ou donner quelque chose à faire. Si on y touche, enlever plutôt qu'ajouter.

## Où la suite ou le danger se voit mal sans décor
- **Les trois trous**, le jaune d'abord.
- **Bord du vide (6), au milieu du virage** : pendant environ 1 s, l'écran ne montre que l'herbe, le bord et la mer. La suite est à droite, hors de l'écran.
- **Virages 2 et demi-tour 4** : la même chose, mais un mur courbe montre le sens. Moins gênant.
- **Relais** : rien ne les montre. C'est une décision du plan, je la note seulement.

## Écarts avec le plan
- « La suite du chemin se voit » : oui en général, avec la réserve du bord du vide.
- « De loin, le vide se voit peu » : de près aussi, jusqu'à 7 m du bord pour le jaune et 1,6 m pour le petit.
- Raccourci « 7 s de moins » avec le pilote : le robot gagne 4 s, habitué (47 et 43 s) comme bon (43 et 39 s).

## Ce que je n'ai pas vérifié
- Aucune personne n'a joué ce niveau. Le robot classe les passages, il ne prédit pas les chutes de quelqu'un.
- Les distances viennent de photos avec la bille arrêtée. En mouvement, je n'ai regardé qu'une partie de l'habitué, jusqu'au petit trou.
- Je n'ai pas vu le niveau avec son décor. À revoir quand il sera posé.

**Avec le testeur** (`docs/testeur/tutoriel.md`, arrivé après mes mesures) : mêmes chiffres. Il conclut que rien de ce qu'il a mesuré n'empêche de publier. Son robot connaît le tracé : il ne peut pas dire qu'un trou se voit mal.

## Refaire les mesures
Chutes et arrivées : `python jeu/essais/mesurer.py jeu/niveaux/tutoriel.json`, puis la même avec `raccourci` (24 parties par joueur).
Temps avant les trous : `sh espace/juge/annonce.sh /tmp/annonce` (8 parties par joueur et par voie).
Images : `sh espace/niveaux/banc/photos_telephone.sh /tmp/photos` ; pour d'autres endroits, changer les mètres dans ce script (raccourci 8, 17, 19, 24 ; petit trou 251, 252).
