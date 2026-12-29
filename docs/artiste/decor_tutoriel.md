# Le décor du tutoriel
`jeu/art/decor_tutoriel.tscn`, chargé par le niveau. Deux listes en haut de `decor_tutoriel.gd` : les îlots (`ISLETS`) et les objets (`THINGS`), dans les coordonnées du niveau. Seulement des images, aucun contact.

| Passage | Ce qui est posé | Vu en 390x665, caméra du jeu, bille arrêtée |
|---|---|---|
| Poche | trois clôtures derrière le mur du fond, deux touffes de fleurs à gauche ; un sapin, un chêne et un buisson derrière, à droite | lu dès l'approche ; la gauche reste ouverte |
| Sortie de la porte | un rocher, deux clôtures, des fleurs, au-delà du bord ouvert | le côté droit de l'écran, où l'on va, reste libre |
| Petit trou | une clôture cassée de chaque côté, au bord | se lit de 22 à 14 m avant le bord, puis sort de l'écran |
| Choix | trois touffes de fleurs le long de la voie sûre ; derrière son premier virage, une souche, deux clôtures et des fleurs à gauche | la clôture mène l'oeil à gauche . De la voie sûre, la clôture cassée de gauche prolonge cette ligne, derrière le mur ; celle de droite ne se voit pas |
| Trou jaune | une clôture cassée de chaque côté, au bord, en biais comme le raccourci ; plus d'un mètre de vide entre leurs îlots et le tremplin | les deux se voient dès le choix, 25 m avant le bord, et encore à 11 m, coupées par l'écran ; à 7 m il n'en reste qu'un bout, mais le vide et la falaise d'en face se voient |
| Grand trou | une clôture cassée de chaque côté, au bord | se lit du sommet jusqu'à 13 m avant le bord |

Du départ, on voit la clôture d'après la porte, petite, à droite : le chemin tourne à droite, elle ne trompe pas.
Laissés vides, comme demandé dans `docs/niveaux/tutoriel.md` : les trois réceptions de saut. Du sommet, le mât est dégagé ; les clôtures du grand trou l'encadrent.

## Mesuré
`python espace/artiste/decor.py` : 36 objets affichés (11 îlots, 25 modèles), 17 316 triangles, 0 contact. Au plus près, 0,09 m entre un îlot et le dehors d'un mur. Rien entre la caméra et la bille, ni devant les 16 m qui suivent, tous les 2 m, caméra droite ou tournée de 25 degrés. Rien ne dépasse de son îlot. Avec `temoin`, un buisson posé exprès sur le chemin est bien trouvé.

## Faible
- **Petit et grand trou : dans les 13 derniers mètres de la rampe, rien ne dit « trou »** : le chemin remplit l'écran, et le bord cache le vide. Aucun objet posé à côté ne peut le corriger. Il faudrait changer le sol, par exemple la bande du bord.
- En gris, la clôture d'après la porte est proche de la terre de son îlot : c'est le bord blanc et le vide qui préviennent.
- Pas vérifié : un vrai téléphone, et ce que comprend un nouveau joueur.
