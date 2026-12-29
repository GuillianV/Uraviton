# Notes du poste niveaux

## Où j'en suis
M019 : plan du tutoriel dans `docs/niveaux/tutoriel.md`. Cotes exactes et brouillon jouable : `banc/parcours.py`. Suite : le construire au format de `docs/developpeur/niveaux.md` (pas encore là au 29/12), dans `jeu/niveaux/tutoriel.*`.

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
- Vérifier la vue à chaque choix : ce qui est droit devant gagne toujours sur ce qui part de côté.

## Le banc
`sh banc/preparer.sh DOSSIER` puis `sh banc/mesurer.sh DOSSIER` (1 min), `vue_dessus.py` pour le dessin, `photos.gd` pour les images depuis la caméra du jeu. Toujours sur une copie du jeu.
