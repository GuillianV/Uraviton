# Notes du testeur

## État
M003 (version 1) : rendu dans `docs/testeur/version1.md`. Deux pannes à corriger : deuxième doigt, sauts aux jointures.
Après correction : relancer `jointures.tscn`, `navigateur.py /tmp/nav doigt_qui_frole deux_doigts`, et `lancer.sh` avec les mêmes graines.

## Outils (`jeu/essais/`)
- `robot.gd` : joue et surveille. Compte en pas de physique : même partie à 15, 30 ou 60 images par seconde, donc une photo montre bien la partie de la graine.
- `lancer.sh` : copie le jeu avec un seul fil de physique. Même résultat, deux fois plus vite ou plus.
- `navigateur.py` : coupe le dessin 3D, sinon 2 images par seconde et le jeu tourne au ralenti.

## Pièges
- D'autres postes changent le jeu pendant une mission : `base recevoir` juste avant d'envoyer, puis refaire les essais si `jeu/` a bougé.
- `PLACES` et `WAYS` du robot sont écrits pour `terrain_essai.tscn` : à refaire pour les niveaux.
- Playwright garde `visibilityState` à « visible » même fenêtre réduite. `Debugger.pause` arrête vraiment la page.
- Première version du robot : il gardait son but après une chute sur deux et coupait par le vide (75 fausses chutes). Toujours regarder la carte avant de croire les chiffres.

## Version 2
Trois sortes de joueurs ; ne pas viser à travers le vide ; régler sur les vraies parties de l'utilisateur.
