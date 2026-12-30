# Cartes de fin : une par haut fait gagné (M163)

**Prêt à coder.** Chaque haut fait gagné a sa carte : médaille, « Déverrouillé », titre, image de l'Uravi à droite. Toutes arrivent ensemble. Le temps et les boutons restent visibles avec une, trois ou six cartes.

Croquis posé sur la vraie fin du jeu, avec les vraies icônes, la vraie police et les vrais Uravi. Une, trois et six cartes.

**Son écran, 932x476**

![932x476](cartes_fin/932.jpg)

**Téléphone debout, 360x614**

![360x614](cartes_fin/360.jpg)

**Un haut fait qui ne donne pas d'Uravi** : pas d'image, et le titre peut aller jusqu'au bord. La carte garde sa largeur.

![sans Uravi](cartes_fin/sans_uravi.jpg)

## Où vont les cartes (unités du jeu, 390 de large)
Largeur 354 partout, première carte à 26 du haut.

| Écran | Cartes | Place | Taille |
|---|---|---|---|
| Couché (`GameScreen.is_lying()`) | 1 à 3 | une colonne, à 18 du bord droit, au-dessus du temps | normale |
| Couché | 4 à 6 | les trois premières là ; les suivantes dans une deuxième colonne, à 12 à gauche de la première | normale |
| Debout | 1 à 4 | une colonne, centrée | normale |
| Debout | 5 ou 6 | une colonne, centrée | petite |

**Ordre** : du plus rare au plus courant, de haut en bas, puis colonne de gauche. C'est la rareté dont se sert déjà `Feats.find_rarest`.

## Une carte

| Mesure | Normale | Petite |
|---|---|---|
| Hauteur | 72 | 64 |
| Espace entre deux cartes | 8 | 6 |
| Médaille : rayon, milieu depuis la gauche | 22, à 36 | 20, à 34 |
| Début des mots, depuis la gauche | 70 | 65 |
| « Déverrouillé » | 17 | 17 |
| Titre, et d'une ligne à la suivante | 20, 21 | 17, 18 |
| Image de l'Uravi, carrée | 46 | 44 |
| Uravi au bord droit | 14 | 14 |
| Fin du titre : avant l'Uravi, ou avant le bord sans Uravi | 8, ou 14 | 8, ou 14 |

- Médaille et Uravi au milieu de la hauteur. « Déverrouillé » et le titre forment un seul bloc, centré lui aussi : première ligne de base à `(hauteur - bloc) / 2 + 11,2`, avec `bloc = 11,2 + nombre de lignes du titre x pas`.
- Titre sur deux lignes au plus, coupé par `FeatCard.cut` comme aujourd'hui.
- Papier, bord de 2 et arrondi de 20 : inchangés. Tout est à plat ; seul l'Uravi est en relief, comme la charte le permet.

## Le mouvement
Celui d'aujourd'hui : départ à 1,6 s, 0,3 s, même courbe. **Les cartes descendent en un seul bloc**, sans se suivre une par une : personne n'attend la sixième. Elles ne prennent pas le doigt et partent avec « Recommencer ».

## Pour le développeur
- `partie.gd` ne passe que le plus rare (`Feats.find_rarest(new_feats)`) : passer toute la liste, triée.
- `UraviPicture.show_ball(id)` dessine déjà l'Uravi.
- Les mesures `CARD_BALL_*` de `style.gd` ne servent à rien et peuvent partir.
- « Déverrouillé » vient de `textes.json` (M164).
- `jeu/tests/carte_haut_fait.gd` attend une seule carte : à adapter.
- Le croquis, si un calcul manque : `espace/ux/parcours/cartes.gd`.

## Mesuré
| | Bas des cartes : 1, 3, 6 | Haut de la feuille du temps |
|---|---|---|
| 932x476 | 98, 258, 258 | 279 |
| 360x614 | 98, 258, 440 | 464 |

La ligne la plus longue, « et retomber sur le chemin », fait 214 pour 216 de place en taille normale. **Un titre plus long d'une lettre déborderait** : à mesurer à chaque nouveau haut fait.

## Limites
- Debout, six cartes cachent la bille et le drapeau. Avec trois, la bille se voit et le drapeau est en partie caché. Couché, la bille se voit toujours.
- Plus de six cartes : impossible aujourd'hui, le jeu a six hauts faits. À redessiner au septième.
- Pas vérifié : le mouvement du bloc, et un vrai téléphone. *Supposé* : qu'on a le temps de tout lire quand il y en a six ; elles restent tant qu'on ne recommence pas.

Refaire les images : `python -m outils.pc sh espace/ux/cartes.sh /tmp/m163`, puis `python3 -I espace/ux/cartes_planche.py /tmp/m163 docs/ux/cartes_fin`.
