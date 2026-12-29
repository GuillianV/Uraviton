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
Aucun texte en version 1. À choisir (CC0) avec les menus.

## Ce qu'on ne fait pas
Du rouge ailleurs que sur la bille. Un sol sombre. Un dégradé violet, une lueur, un flou, du brouillard. Une matière sans taille réelle. Plus d'une lumière avec ombre.

## Regarder
```
python espace/artiste/regarder.py /tmp/style              # couleur, gris et voile, en trois tailles : 25 s
python espace/artiste/mesurer.py /tmp/style/390x844.png   # les clartés du tableau
```
