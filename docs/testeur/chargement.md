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
- Un joueur connecté : mesuré ensuite, plus bas (M202).
- La fenêtre cachée de l'administrateur n'a pas été essayée : la mission demandait une fenêtre visible.
- Sur un téléphone, les durées seront autres. Celles-ci servent à comparer les versions entre elles.

## Conditions
PC de l'utilisateur, avec sa carte graphique (RX 6600 XT), Chromium visible, 360x614, réseau freiné à 20 Mbit/s et 40 ms. Vrai serveur et page d'aujourd'hui pour les trois versions, en invité, sans les réglages des comptes. Versions alternées, tout dans une seule commande (4 min 20 s). « Île prête » : l'écran de chargement a fini de s'effacer. Les 18 images de fin montrent bien l'île.

## Refaire
`COPIE` : un dossier de `/tmp` avec `v022`, `v024` et `v026` copiés de `/publie`.
```
python -m outils.pc xvfb-run -a -s "-screen 0 1280x1024x24" python3 -u espace/testeur/m201/ouverture.py COPIE SORTIE essais=3
```
Toutes les valeurs : `espace/testeur/m201/mesures.json`.

# Et un joueur connecté ? (M202, 30/12)

**Connecté et à jour : pas d'écart notable avec un invité, l'île n'est construite qu'une fois.** Ma première piste était fausse pour ce cas. L'écran de chargement ne revient que si la progression a changé ailleurs **et** que Supabase répond après l'apparition de l'île : environ 1 s de plus en tout.

## De l'ouverture à l'île prête pour de bon, v26, cache plein, en secondes
Médiane (de la plus courte à la plus longue), 3 ouvertures par ligne.

| | île prête pour de bon | île construite | écrans de chargement |
|---|---|---|---|
| invité | 5,83 (5,80 à 6,34) | 1 fois | 1 |
| connecté, à jour | 5,86 (5,80 à 5,95) | 1 fois | 1 |
| connecté, second compte de ce téléphone | 6,04 (5,87 à 6,28) | 2 fois | 1 |
| connecté, un haut fait gagné sur un autre téléphone, Supabase en 0,2 s | 6,24 (6,14 à 6,30) | 2 fois | 1 |
| le même, Supabase en 1 s | 6,92 (6,77 à 7,23) | 2 fois | **2, à chaque essai** |

La mission demandait les deux premières lignes. J'ai ajouté les trois autres parce que la deuxième ne montrait aucune seconde construction.

## Quand l'écran revient
- L'île se montre, reste 0,37 à 0,45 s, puis « Chargement » la recouvre pendant 0,50 à 0,55 s.
- **La cause** : la page lit la progression dans Supabase et la donne au jeu après l'apparition de l'île. Le nombre de hauts faits a changé, donc le jeu reconstruit toute l'île (`_follow_page` puis `_make_again`, `jeu/accueil/accueil.gd`).
- Si la réponse arrive avant, la reconstruction se cache derrière le premier écran : 0,4 s de plus, sans retour.
- Second compte : la page lui donne une autre mémoire que celle ouverte au départ, d'où une seconde construction derrière le même écran, 0,2 s de plus. D'après le code, à chaque ouverture.
- Haut fait gagné ailleurs : une seule fois par nouveauté, d'après le code. Le téléphone la garde ensuite.

## Ce que cette mesure ne dit pas
- **Aucun de ces cas n'explique les 25 à 40 s de l'administrateur.**
- Les délais de Supabase (0,2 et 1 s) sont supposés ; le vrai n'est pas mesuré. Plus il est lent, plus l'écran reviendrait tard, peut-être quand le joueur regarde déjà l'île : pas essayé.
- On ne sait pas dans quel cas est l'utilisateur : premier ou second compte de son téléphone, à jour ou non.
- L'invité met ici 5,83 s contre 5,32 s dans M201. Les réglages des comptes sont servis cette fois, et l'outil n'est pas le même ; la cause n'est pas isolée. Comparer les lignes de ce tableau entre elles, pas avec M201.
- Trois essais : un écart de moins de 0,3 s entre deux lignes reste incertain (un invité a mis 6,34 s).

## Conditions
Celles de M201 : même PC, Chromium visible, 360x614, 20 Mbit/s et 40 ms. Vraie page, vrai serveur, vrai jeu v26, faux Google et faux Supabase. Le joueur revient avec une session à renouveler. Cas alternés, une ouverture à la fois. Les cinq images de fin gardées (une par cas) montrent l'île ; l'écran revenu a été vu sur une image d'un essai à part.

## Refaire (3 min 10 s)
`COPIE` : un dossier de `/tmp` avec `v026` copié de `/publie`.
```
python -m outils.pc xvfb-run -a -s "-screen 0 1280x1024x24" python3 -u espace/testeur/m202/connecte.py COPIE SORTIE essais=3
```
Toutes les valeurs : `espace/testeur/m202/mesures.json`.
