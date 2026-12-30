# Le premier chargement est-il plus long depuis la v24 ? (M201, 30/12)

**Non, pas ici, pour un invité.** De l'ouverture à l'île prête, la v26 met 0,1 à 0,2 s de plus que la v24, pas 15 s. L'écart de 25 à 40 s vu par l'administrateur ne s'est pas reproduit.

## De l'ouverture à l'île prête, en secondes
Médiane (de la plus courte à la plus longue), 3 ouvertures par case.

| | cache vide | cache plein | reçu, cache vide | reçu, cache plein |
|---|---|---|---|---|
| v22 | 13,28 (13,28 à 13,34) | 5,12 (5,09 à 5,17) | 17,88 Mo | 0,10 Mo |
| v24 | 13,38 (13,31 à 14,11) | 5,14 (5,09 à 5,45) | 17,88 Mo | 0,10 Mo |
| v26 | 13,46 (13,45 à 13,49) | 5,32 (5,30 à 5,37) | 17,90 Mo | 0,10 Mo |

## Où passe le temps, cache vide (médianes)
| | v22 | v24 | v26 |
|---|---|---|---|
| fin du téléchargement | 8,08 | 8,07 | 8,08 |
| du téléchargement au premier signe du jeu | 4,05 | 4,14 | 4,06 |
| de l'image de chargement à l'île prête | 1,19 | 1,18 | 1,35 |

- La seule étape qui s'allonge est la dernière : 0,17 s de plus, avec les deux caches et à chaque essai.
- La page met 0,16 à 0,17 s à répondre au jeu. C'est sans doute la cause : depuis la v25, le jeu lit cette réponse derrière l'écran de chargement (lu dans le code). La v25 n'a pas été mesurée.
- Le téléchargement domine : à 20 Mbit/s, 8 s sur 13. Il a le même poids dans les trois versions, à 0,02 Mo près.

## Ce que cette mesure ne dit pas
- **Un joueur connecté n'a pas été essayé.** Depuis la v25, si la page répond avec une autre progression, l'île est construite une seconde fois derrière l'écran de chargement (`_make_again`, `jeu/accueil/accueil.gd`). C'est la première piste si l'administrateur était connecté, ce qu'on ne sait pas.
- Sa fenêtre cachée non plus : la mission demandait une fenêtre visible.
- Sur un téléphone, les durées seront autres. Celles-ci servent à comparer les versions entre elles.

## Conditions
PC de l'utilisateur, avec sa carte graphique (RX 6600 XT), Chromium visible, 360x614, réseau freiné à 20 Mbit/s et 40 ms. Vrai serveur et page d'aujourd'hui pour les trois versions, en invité, sans les réglages des comptes. Versions alternées, tout dans une seule commande (4 min 20 s). « Île prête » : l'écran de chargement a fini de s'effacer. Les 18 images de fin montrent bien l'île.

## Refaire
`COPIE` : un dossier de `/tmp` avec `v022`, `v024` et `v026` copiés de `/publie`.
```
python -m outils.pc xvfb-run -a -s "-screen 0 1280x1024x24" python3 -u espace/testeur/m201/ouverture.py COPIE SORTIE essais=3
```
Toutes les valeurs : `espace/testeur/m201/mesures.json`.
