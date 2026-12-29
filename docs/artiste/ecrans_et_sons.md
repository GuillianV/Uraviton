# Écrans, arrivée et sons

Le style général est dans `style.md`.

## Police
Vegur gras (CC0), une seule graisse, 16 et 17 pixels sur un écran large de 390. Elle a les accents.

## Boutons et panneau
- Papier crème `f7edd6`, encre bleu de nuit `0d1f38`. Jaune `f2b71f` seulement sous le doigt. Plein bleu : le bouton principal, ou un panneau ouvert.
- Ronds de 52 en haut, hors de la zone du pouce : réglages à gauche, son et recommencer à droite.
- Le panneau tient sous la bille arrêtée, même sur 390 x 665.
- Tout ce qui se touche hérite de `TouchZone` (`res://interface/zone.gd`) : le doigt posé dessus ne pousse pas la bille, un geste de conduite qui passe dessus ne l'appuie pas. Pas de `Button` de Godot.

## Chrono et résultat
- Le chrono est en haut à gauche, contre le bouton des réglages : le milieu reste libre, car le mât de l'arrivée y est quand on va droit dessus (au milieu, il cachait le drapeau sur 390x665). Chiffres crème bordés de nuit, 38 pixels, sans plaque pour moins cacher la vue. Chaque chiffre a une place fixe. Les dixièmes sont coupés, pas arrondis : `1:59,9`.
- Le résultat : une feuille crème de 200 pixels en bas, sous la bille. La bille, le drapeau et les confettis restent visibles au-dessus. Le bouton arrive 0,6 s après le temps, pour que le pouce qui conduisait n'appuie pas dessus.
- Un doigt qui glisse de 24 pixels ou plus n'appuie sur aucun bouton : il conduisait.

## Arrivée
- Un seul mât crème, pied à l'origine, rayon 0,25 m, 8,5 m de haut avec sa boule jaune. Un fanion jaune à étoile bleue de 3 m, qui ondule. 584 triangles, 60 Ko.
- Aucun contact ici : le toucher est fait par les règles du jeu. La bille doit s'arrêter devant : si elle traverse le mât, il passe entre elle et la caméra et cache tout.
- `celebrate()` : 1,6 s. Le drapeau glisse en 0,7 s jusqu'au-dessus de la bille, rebondit une fois et y reste ; 90 confettis partent du pied, sans rouge.
- `raise_flag()` : le drapeau revient en haut. **À appeler à chaque nouvelle partie.**
- `passage_m` et `court_m` n'ont plus d'effet ; à ôter quand les règles du jeu ne s'en servent plus.
- **Sur un sol plat, en 390x665, le haut du drapeau sort de l'image** dès 45 m. Avec une arrivée plus basse que le chemin qui y mène, comme dans le tutoriel, on le voit en entier.

## Choc et sons
- Le choc est un éclat crème bordé de bleu, derrière la bille, de 0,18 à 0,34 s. Rien sous 1 m/s perdu, le plus grand à 15 m/s (`res://sons/force.gd`, commun au son et à l'image).
- Le son du choc est un « bonk » : une tête creuse, une note qui tombe aussitôt, une bouche qui se referme. Trois variantes, jamais deux fois la même de suite. Plus on tape vite, plus il est fort et grave.
- Un haut-parleur de téléphone perd les graves sous 850 Hz environ (lu dans des brevets, pas mesuré sur son téléphone). Le bonk garde donc 84 à 87 % de son énergie entre 500 et 2000 Hz ; l'ancien choc en avait 4 à 19 %.
- Un navigateur joue les sons 1,4 fois plus fort que leur fichier (mesuré). Le choc le plus fort y monte à 0,72 sur 1, avec le roulement et deux chocs rapprochés à 0,82 : un nouveau choc baisse la fin du précédent.

**Changer le bonk** : les trois lignes `BONKS` de `espace/artiste/sons.py`, puis relancer ce fichier.

| Pour le rendre | Changer |
|---|---|
| plus aigu, plus petit | la 1re valeur, sa note (330) : monter. Au-dessus de 450 il devient un « bink » (supposé) |
| plus long | la 2e, le temps de s'éteindre (0,075 s) : monter. Au-delà de 0,12 il sonne comme une cloche (supposé) |
| plus drôle | la 3e, la chute de départ (0,7) : monter vers 1,5. Il glisse plus, comme dans un dessin animé (supposé) |
| plus clair ou plus bouché | les deux dernières, la bouche ouverte puis fermée (1500, 800) |

## Regarder
```
python espace/artiste/regarder.py /tmp/ui res://vitrines/interface.tscn 0.8,1.5,2.4,3.5     # panneau et boutons, avec un doigt
python espace/artiste/regarder.py /tmp/choc res://vitrines/choc.tscn 0.1,1.1,2.14,3.37,4.55  # chocs sur de vrais murs
python espace/artiste/regarder.py /tmp/partie res://vitrines/partie.tscn 0.4,3,4.3,4.9,5.4,6.5                # l'arrivée, avec la vraie bille et la vraie caméra
python espace/artiste/sons.py /tmp/ondes.png               # refait les sons, montre et mesure les ondes
python espace/artiste/comparer_chocs.py /tmp/chocs.png      # où est l'énergie du choc, avec et sans le petit haut-parleur
PYTHONPATH=. python espace/artiste/ecouter.py               # mesure les sons dans un navigateur : 1 min
```
