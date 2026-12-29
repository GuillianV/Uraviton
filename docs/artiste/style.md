# Style du jeu

**L'ambiance.** Un jouet bien fait, posé très haut au-dessus de la mer, un matin clair.

**Une règle avant les autres.** Le sol est clair ou moyen, le vide est presque noir, le rouge n'est qu'à la bille.

## Palette, mesurée à l'écran
Clarté de 0 (noir) à 100 (blanc), sur la vitrine, sol au soleil. « Voile » : la même image mêlée à 35 % de blanc, pour imiter le soleil sur la vitre (le 35 % est supposé).

| Quoi | Aspect | Clarté | Sous voile | À quoi ça sert |
|---|---|---|---|---|
| quartz | blanc, dalles de 1 m | 91 | 94 | **les bords**, surtout ceux qui donnent sur le vide |
| plastique | jaune, dalles de 1 m | 80 | 87 | blocs à contourner, passages à remarquer |
| herbe | vert tondu, bandes de 2 m | 69 | 80 | le sol ordinaire |
| bois | planches de 50 cm | 60 | 74 | rampes, passerelles |
| granit | gris bleuté, grain fin | 55 | 71 | murs, gros blocs |
| vide | bleu de nuit | 10 près, 34 loin | 44, 58 | rien d'autre n'est aussi sombre |
| bille | deux rouges et un ruban crème | de 11 à 100 | | son ruban clair et son rouge sombre la détachent de tous les sols |

Herbe, bois et granit se ressemblent en gris : ne pas compter sur leur seule différence pour montrer un bord ou un danger. Mettre un bord de quartz entre les deux, ou une hauteur.

## Matières
- Le dessin est posé en mètres dans le monde : un bloc de n'importe quelle taille montre le même grain, sans réglage. **Seulement pour ce qui ne bouge pas** : sur un objet mobile, le dessin glisserait.
- Bandes, planches et dalles ont une taille fixe : elles font sentir la vitesse.
- La bille est de l'émail brillant. Son ruban tourne comme la couture d'une balle de tennis : quel que soit l'axe, une grande forme claire passe devant nous. Fait pour une `SphereMesh`, de n'importe quel rayon.

## Lumière
- `res://art/ambiance.tres` et `res://art/soleil.tscn` vont ensemble : avec un autre soleil, le quartz redevient blanc pur.
- Le soleil vient de la gauche, derrière la caméra de départ : dessus clair, face moyenne, côté sombre. L'ombre de la bille dit sa hauteur ; ne pas la couper.

## Police
Vegur gras (CC0), une seule graisse, 16 et 17 pixels sur un écran large de 390. Elle a les accents.

## Boutons et panneau
- Papier crème `f7edd6`, encre bleu de nuit `0d1f38`. Jaune `f2b71f` seulement sous le doigt. Plein bleu : le bouton principal, ou un panneau ouvert.
- Ronds de 52 en haut, hors de la zone du pouce : réglages à gauche, son et recommencer à droite.
- Le panneau tient sous la bille arrêtée, même sur 390 x 665.
- Tout ce qui se touche hérite de `TouchZone` (`res://interface/zone.gd`) : le doigt posé dessus ne pousse pas la bille, un geste de conduite qui passe dessus ne l'appuie pas. Pas de `Button` de Godot.

## Chrono et résultat
- Le chrono : chiffres crème bordés de nuit, 38 pixels, sans plaque pour moins cacher la vue. Chaque chiffre a une place fixe. Les dixièmes sont coupés, pas arrondis : `1:59,9`.
- Le résultat : une feuille crème de 200 pixels en bas, sous la bille. La bille, la coupe et les confettis restent visibles au-dessus. Le bouton arrive 0,6 s après le temps, pour que le pouce qui conduisait n'appuie pas dessus.
- Un doigt qui glisse de 24 pixels ou plus n'appuie sur aucun bouton : il conduisait.

## Arrivée
- Damier au sol, un drapeau à damier de chaque côté, une grande coupe jaune au bout. Pas d'arche : en tenant le téléphone debout, elle sort de l'image ou passe dans la caméra.
- `passage_m` : largeur du chemin (4 à 16, 10 par défaut). `court_m` : de la ligne au bout du chemin (12 par défaut), la coupe est juste après, au-dessus du vide.
- La ligne commence à z 0 et fait 3 m vers -z. Rien n'arrête la bille : c'est au niveau ou aux règles de le faire.
- **Sur un sol plat, à 40 m, le chrono cache le haut de la coupe** sur 390x665 et 360x640. Avec une arrivée 3 m plus bas que le chemin qui y mène, tout se voit (regardé). À préférer dans un niveau.
- `celebrate()` : 1,4 s. La coupe saute et fait un tour, 90 confettis s'envolent de ses deux côtés, aux couleurs de la palette, sans rouge.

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

## Ce qu'on ne fait pas
Du rouge ailleurs que sur la bille. Un sol sombre. Un dégradé violet, une lueur, un flou, du brouillard. Une matière sans taille réelle. Plus d'une lumière avec ombre.

## Regarder
```
python espace/artiste/regarder.py /tmp/style              # couleur, gris et voile, en trois tailles : 25 s
# espace/artiste/mesurer.py (les clartés du tableau) attend encore une photo de 390x844 : cadres à recaler
python espace/artiste/regarder.py /tmp/ui res://vitrines/interface.tscn 0.8,1.5,2.4,3.5     # panneau et boutons, avec un doigt
python espace/artiste/regarder.py /tmp/choc res://vitrines/choc.tscn 0.1,1.1,2.14,3.37,4.55  # chocs sur de vrais murs
python espace/artiste/regarder.py /tmp/arrivee res://vitrines/arrivee.tscn 0.1,3,4.4,5 vue=route temps=119.9   # vue : route, loin, large, etroit, haut
python espace/artiste/regarder.py /tmp/partie res://vitrines/partie.tscn 0.4,3,4.3,4.9,5.4,6.5                # la même chose avec la vraie bille et la vraie caméra
python espace/artiste/sons.py /tmp/ondes.png               # refait les sons, montre et mesure les ondes
python espace/artiste/comparer_chocs.py /tmp/chocs.png      # où est l'énergie du choc, avec et sans le petit haut-parleur
PYTHONPATH=. python espace/artiste/ecouter.py               # mesure les sons dans un navigateur : 1 min
```
