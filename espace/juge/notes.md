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

**Au second passage** : regarder surtout le trou jaune depuis le choix, puis juger les étages Il enseigne, Il a un rythme, Il surprend et laisse choisir.
- À vérifier là : freiner est-il appris avant le bord du vide ? Au demi-tour (4), le mur peut freiner à la place du joueur.

## Méthode
- Les photos arrêtées suffisent pour un trou. Pour un virage, prendre le robot en mouvement : `outils.jeu photo` avec `res://essais/robot.tscn`.
- Vrai format téléphone : copier `jeu/` et mettre `window_height_override=665`, comme `espace/niveaux/banc/photos_telephone.sh`.
- Une trace du robot : 11 nombres par pose (temps, bille x y z, caméra x y z, 4 pour l'angle).
