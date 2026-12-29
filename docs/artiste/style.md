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

## Choc et sons
- Le choc est un éclat crème bordé de bleu, derrière la bille, de 0,18 à 0,34 s. Rien sous 1 m/s perdu, le plus grand à 15 m/s (`res://sons/force.gd`, commun au son et à l'image).
- Le poids du choc est mis au-dessus de 250 Hz : un haut-parleur de téléphone ne rend presque rien en dessous (supposé).
- Un navigateur joue les sons 1,4 fois plus fort que leur fichier (mesuré) : le choc le plus fort et le roulement réunis y montent à 0,72 sur 1.

## Ce qu'on ne fait pas
Du rouge ailleurs que sur la bille. Un sol sombre. Un dégradé violet, une lueur, un flou, du brouillard. Une matière sans taille réelle. Plus d'une lumière avec ombre.

## Regarder
```
python espace/artiste/regarder.py /tmp/style              # couleur, gris et voile, en trois tailles : 25 s
# espace/artiste/mesurer.py (les clartés du tableau) attend encore une photo de 390x844 : cadres à recaler
python espace/artiste/regarder.py /tmp/ui res://vitrines/interface.tscn 0.8,1.5,2.4,3.5     # panneau et boutons, avec un doigt
python espace/artiste/regarder.py /tmp/choc res://vitrines/choc.tscn 0.1,1.1,2.14,3.37,4.55  # chocs sur de vrais murs
python espace/artiste/sons.py /tmp/ondes.png               # refait les sons, montre et mesure les ondes
PYTHONPATH=. python espace/artiste/ecouter.py               # mesure les sons dans un navigateur : 1 min
```
