# Notes du poste niveaux

## Où j'en suis
M078 (v10) : tremplin du raccourci en terre, 8 m de large au lieu de 6, bande blanche de 0,5 m. Même ligne centrale à 1 mm près, `grand_vol` pareil avant et après. Robot pas relancé : les chiffres de chutes du plan sont ceux de 6 m.
- **Déplacer un point change la courbe de son voisin** : l'`arrondi` est limité par la distance au point d'à côté. Écrire la vraie valeur (ici 0,619) avant de déplacer.
- Un essai qui tourne sans fin ou des « Could not find type » : le cache de Godot est en retard, lancer `godot --headless --path jeu --import`.
M034 : trou jaune visible dès le choix (tremplin 30°, lèvre 0,9, réception 0,4, murs finis 2,5 m avant la lèvre). Robot, photos et plan à jour. Pilote (`mesurer_tout.sh`) pas relancé pour le raccourci.
M027 : place du mât fermée, planche de 4 m avec murs à l'entrée et entonnoir à la sortie.
Si la forme change : `mesurer_tout.sh`, `photos_telephone.sh`, robot, vue de dessus, puis le plan, et prévenir l'artiste, qui pose son décor sur ces cotes.

## Appris en construisant (M022)
- **Le choix se règle dans le sol** : ce qui continue tout droit, large et vert, est la voie sûre ; le risqué part de côté.
- **Un endroit de repos est fermé par des murs** (sommet, réception du petit saut) : le robot y tombait après avoir réussi le passage dur.
- **Des murs en entonnoir avant un passage étroit et jusqu'à la lèvre d'un saut** : le risque reste dans la planche ou dans le saut, pas dans l'approche.
- Les murs durent jusqu'au prochain point qui dit autre chose : relire tout l'aval après en avoir ajouté un.
- Marge d'un trou : vitesse du pilote à 80 % de poussée, moins la vitesse nécessaire sans pousser en l'air. Au moins 1 m/s.
- De loin, un trou se voit peu depuis sa rampe : la bande de quartz blanc sur la lèvre l'annonce.

- **Planche (M027)** : élargir ne suffit pas. Au-delà de 3,6 m, le robot ne la croit plus étroite et fonce (4,5 m : 37 % de chutes, 5 m : 36 %). Des murs à l'entrée font plus, mais il faut aussi un entonnoir à la sortie, sinon les chutes passent juste après.
- **Un mât manqué** se mesure avec une main qui pousse encore après, sinon la bille s'arrête avant le mur et rien n'est essayé.

## Faire voir un trou (M034)
- Du haut de la caméra (4 m), la part de falaise visible derrière une lèvre vaut environ : hauteur de la réception - hauteur de la lèvre + longueur du trou x (4 - hauteur de la lèvre) / distance de la caméra à la lèvre. Donc **lèvre basse, réception un peu relevée**, et pas de mur au bord du tremplin.
- Réception aussi haute que la lèvre (0,8 et 0,8 à 25° ; 0,8 et 1,0 à 28°) : l'habitué se met à tomber. À 0,4, il ne tombe plus.
- Une lèvre plus basse raccourcit le saut, une pente plus forte (28 à 30°) le rallonge. Pied de pente à 30° : le robot passe 24 fois sur 24.
- 35 à 40° avec une lèvre de 0,6 à 0,8 : refusé, deux points à moins de 0,5 m.
- Raccourci : plat obligatoire jusqu'à 19,0 m et à partir de 37,6 m environ.
- `mesurer.py` marche sur une copie du niveau : comparer là, puis changer le vrai fichier une seule fois.

## Le format, appris en l'essayant
- Un ruban : pas de grande poche rectangulaire. Demi-tour = deux virages de rayon 7, au moins 14 m entre les deux allées.
- Fourche : le chemin qui part doit rester plat jusqu'à ce qu'il quitte l'autre (13,5 m ici), arrondi de la pente compris (2 m avant le pied). L'erreur donne la longueur voulue.
- Tremplin sans vrai trou : lèvre avec `trou`, point suivant 0,5 m plus loin, au sol.
- Porte : deux blocs de quartz.

## Gardé des recherches, pour une bille, un écran étroit et 20 à 60 s
- Une chose à la fois : sans danger, puis avec un risque, puis variée, puis mêlée (03). Une petite situation sûre juste avant chaque vrai défi. Aucun texte.
- On commence par apprendre. Deux moments forts de suite au plus, un repos juste avant le plus fort, qui est dans le dernier tiers (09).
- Trou obligatoire : 0,7 à 0,8 de la portée mesurée ; facultatif : 0,95 ; jamais plus de 1. Passage : 2 billes de large au moins (20). Un saut doit sembler évident ou impossible.
- Risque : il rapporte nettement, on voit le gain avant de choisir, la voie sûre reste valable (13).
- Relais juste avant un passage dur et après un long, jamais dans le danger ; trop de relais tue la tension (16).
- Un repère lointain visible ; à un choix, le chemin principal plus large ou plus clair (08). Revenir près d'un lieu connu fait plaisir (17).
- Le même signe annonce toujours le même danger (27). Partout où l'on se pose sans tomber, on peut finir (01).
- Figer la forme avant le décor (20).
- Pas utile ici : combat, ennemis, clés, monde ouvert, récompenses à ramasser.

## Mesures de la bille (`banc/saut.gd`, `banc/arret.gd`)
- **Saut**, sans doigt en l'air. Vitesse au bord -> longueur jusqu'à la même hauteur que le pied : 10° haut de 1 : 8,0 -> 3,6 ; 10,2 -> 4,9 ; 12,0 -> 6,0 ; 13,6 -> 6,9. 10° haut de 2 : 9,1 -> 5,5 ; 12,4 -> 7,3. 15° haut de 1 : 7,1 -> 3,5 ; 11,0 -> 5,9. 15° haut de 1,5 : 7,4 -> 4,4 ; 11,3 -> 7,1. 20° haut de 1 : 6,1 -> 3,1 ; 10,8 -> 6,7.
- **Arrêt en freinant** : 6,7 m/s : 2,1 m ; 8,5 : 3,0 ; 9,6 : 3,5 ; 11,8 : 5,0 ; 13,5 : 6,2.
- **Virage à 90°** (devant / de côté) : 6,7 m/s : 3,9 / 4,9 m ; 8,5 : 5,3 / 5,6 ; 11,8 : 8,1 / 7,4 ; 13,5 : 9,6 / 8,7.
- **Vue** : environ 5,5 m de large à la bille, puis 0,65 x la distance. Ce qui est à plus de 18° du cap ne se voit pas.
- Pousser en l'air allonge beaucoup le saut : le trou jaune de 6 m ne passe jamais sans.

## Pièges
- Robot : il freine devant tout vide, et fait demi-tour pour un repère manqué en vol (`joueur.gd`, `_follow`). Ses chutes aux sauts viennent en partie de là.
- Robot : `graine=g parties=k` joue g à g+k-1. Espacer les graines, sinon les mêmes parties comptent deux fois.
- `essais/enfermee.gd` (testeur) ne marche plus avec la bille v3 (`get_push_heading` manque à sa fausse caméra) et dépasse 10 240 corps sur un long niveau. `banc/adapter_enfermee.py` corrige ma copie seulement.
- Compter les parties qui tombent, pas les chutes : une partie en boucle cache le reste. Placer la chute là où la bille a quitté le sol (`bx`, `bz`), pas là où elle est perdue (`chutes_robot.py`).
- Robot : `enfermee` ou `coincee` sur l'île veut dire déjà arrivé.
- `outils.jeu photo --taille` ne change que la fenêtre, l'image reste en 390x844. Pour du vrai 390x665 : `photos_telephone.sh`.
- Une mesure de plus de 2 min se lance en arrière-plan. `lancer.sh` prend déjà 6 programmes : rien de lourd à côté.
- Vérifier la vue à chaque choix : ce qui est droit devant gagne toujours sur ce qui part de côté.

## Le banc
`sh banc/preparer.sh DOSSIER` puis `sh banc/mesurer.sh DOSSIER` (1 min), `vue_dessus.py` pour le dessin, `photos.gd` pour les images depuis la caméra du jeu. Toujours sur une copie du jeu.
Le vrai niveau : `mesurer_tout.sh DOSSIER` (2 min), `photos_telephone.sh DOSSIER` (50 s), `chutes_robot.py CHEMIN.json DOSSIER` après `lancer.sh` (2 min 30 par voie). Les voies du pilote sont dans `voies_niveau.py`, à suivre si la forme change.
`preparer_niveau.sh DOSSIER` puis la scène `banc/lancers.tscn` : le mât manqué (`lancers=20` ou `tout`). `vue_dessus.py` et `parcours.py` décrivent un vieux brouillon, pas le vrai niveau.
Robot : `mesurer.py` du testeur remplace `lancer.sh` + `chutes_robot.py`.
