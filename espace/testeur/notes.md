# Notes du testeur

## État
M003 (version 1) : `docs/testeur/version1.md`, les deux pannes sont corrigées.
M008 (robot réglé sur la vraie partie) : `docs/testeur/robot.md`. Réglé sur la version 1 (`d6a538b`), seulement essayé sur la version 2.
Ensuite, version 2 (bille lourde, chocs, panneau de réglages) : dès qu'une partie arrive, `comparer.py` avec sa session, corriger `PROFILES`, relancer `enfermee.tscn`.

## Outils (`jeu/essais/`)
- `robot.gd` : joue et surveille. Compte en pas de physique : même partie à 15, 30 ou 60 images par seconde, donc une photo montre bien la partie de la graine.
- `lancer.sh` : copie le jeu avec un seul fil de physique. Même résultat, deux fois plus vite ou plus.
- `navigateur.py` : coupe le dessin 3D, sinon 2 images par seconde et le jeu tourne au ralenti.

- `joueur.gd` : le pouce et ses trois sortes. `comparer.py` : robot et vraies parties côte à côte. `enfermee.tscn` : les creux fermés.

## Pièges
- Une alerte à 0 ne prouve rien tant qu'on ne l'a pas vue sonner : ajouter la panne exprès dans une copie. Une attente fixe après le geste avait rendu `repart_seule` muette avec la bille lourde.
- `repart_seule` lit `_coming_push` de `bille.gd` : si ce nom change, elle recommence à sonner sans raison.
- Chaque partie a son monde physique neuf (`_begin`). Sans cela, la même graine divergeait après 25 à 37 s selon les parties jouées avant.
- `enfermee.gd` : une case n'est « bonne » que si une bille lente et au sol en revient. Compter les vols cachait un creux sur deux avec les graines 2 et 3.
- Vérifier une graine tirée du MILIEU d'un lot, pas la première : la première marchait toujours.
- D'autres postes changent le jeu pendant une mission : `base recevoir` juste avant d'envoyer, puis refaire les essais si `jeu/` a bougé.
- `PLACES` et `WAYS` du robot sont écrits pour `terrain_essai.tscn`. Sur un niveau : `chemin=`. `carte.py` ne lit que le terrain d'essai.
- Playwright garde `visibilityState` à « visible » même fenêtre réduite. `Debugger.pause` arrête vraiment la page.
- Première version du robot : il gardait son but après une chute sur deux et coupait par le vide (75 fausses chutes). Toujours regarder la carte avant de croire les chiffres.
