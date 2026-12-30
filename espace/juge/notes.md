# Notes du juge

## Tutoriel, premier passage (29 décembre 2026, envoi 34bc55c) : à revoir, étage Lisible
Page : `docs/juge/tutoriel.md`. L'utilisateur n'a pas encore joué ce niveau.

**Ce que je prévois (supposé), à comparer quand il aura joué :**
1. Il prend le jaune dès la première ou la deuxième partie : en v3 il quittait déjà la rampe par le côté.
2. Le robot habitué passe le jaune 24 fois sur 24. L'utilisateur y tombera quand même au moins une fois, en arrivant sous 10 m/s ou de travers.
3. Il tombe surtout au bord du vide et sur la planche, car il roule plus vite que l'habitué (22 % du temps au-dessus de 10 m/s, contre 6 %).
4. Petit trou et grand trou : presque jamais de chute, il a l'élan.
5. Il trouve le détour long s'il le prend.
6. Première partie entre 50 et 90 s.

## Tutoriel, second passage (29 décembre 2026, envois fb984b5 et 17060cb) : prêt
Aucun étage n'échoue. Il n'y aura pas de troisième passage. Les prévisions 1 à 6 restent, le raccourci s'est seulement ouvert. J'ajoute, toujours supposé :

7. Au jaune, il voit qu'il y a un vide : s'il tombe, ses mots parleront d'élan ou de direction, pas de surprise. S'il écrit « je ne l'ai pas vu », mon étage Lisible était mal jugé.
8. S'il trouve quelque chose long, c'est le détour ou les 20 premières secondes, où l'on ne peut pas tomber.
9. Au demi-tour (4), il touche le mur au moins une fois au lieu de freiner.

**Quand il aura joué** : `/avis/avis.jsonl` pour ses mots, `python -m outils.rejeu liste` pour ses parties ; comparer point par point.

## Méthode
- Les photos arrêtées suffisent pour un trou. Pour un virage, prendre le robot en mouvement : `outils.jeu photo` avec `res://essais/robot.tscn`.
- Vrai format téléphone : copier `jeu/` et mettre `window_height_override=665`, comme `espace/niveaux/banc/photos_telephone.sh`.
- Une trace du robot : 11 nombres par pose (temps, bille x y z, caméra x y z, 4 pour l'angle).
- `film.sh` : le robot en mouvement, au vrai format, une image toutes les 0,5 s. `annonce.sh` : temps avant les trous, temps de passage, chocs contre les murs.
- Juste avant de rendre, regarder si un autre poste a envoyé quelque chose sur le même endroit (l'artiste avait bougé les clôtures pendant mon passage).

## Hauts faits, deux images (M103, 30 décembre 2026)
Page : `docs/juge/hauts_faits.md`. Photos : comprises. Trophées : à moitié. Je garde les photos. Prévision (supposée) : l'utilisateur ne dira pas ce qu'il faut faire pour la photo de la forêt.
Méthode : pour un regard neuf, la liste des derniers envois affichée au départ et le nom du dossier en disent déjà trop. Le signaler au chef.

## Île d'accueil, trois objets (M120, 30 décembre 2026)
Page : `docs/juge/ile_objets.md`. Livre : liste de niveaux avec étoiles, ou défis. Couronne : victoires, ou classement. Bouclier : insignes, ou protection. Le livre est le plus clair, sans être sûr. À comparer avec ce que l'utilisateur en dira.
Méthode : écrire chaque réponse dans le fichier avant d'ouvrir l'image suivante. Mon regard n'était pas neuf à cause de M103.

## Quatre écrans (M122, 30 décembre 2026)
Page : `docs/juge/ecrans.md`. Défaut principal : on ne sait pas si un haut fait est réussi ou proposé (lu « à faire » à l'image 2). Second : le dessin 10 ressemble au bouton « Recommencer ». Le défilement se comprend, pas ses points.
Prévision (supposée) : devant un cadre sans récompense, l'utilisateur demandera « c'est fait ou c'est à faire ? ».
Méthode : les noms d'images neutres aident, mais la liste des envois affichée au départ donnait encore le sujet.

## Île d'accueil, image 4 (M125, 30 décembre 2026)
Page : `docs/juge/ile_objets.md`. Livre avec couronne et trois signes : liste d'exploits, puis records. Mieux compris que l'image 1, plus d'idée de niveaux. Doute restant : déjà réussi ou à faire (le même qu'à M122).
Prévision (supposée) : l'utilisateur dira « mes succès » ou « mes records », pas « les niveaux ». S'il bute sur un signe, ce sera la cloche ou la quille.
Méthode : la liste des envois affichée au départ décrivait l'objet lui-même. Pour un vrai regard neuf, il faut quelqu'un qui n'a pas fait M103, M120 et M122. Noter la première idée avant de relire ses notes, pas après.
