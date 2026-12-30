# Le lissage des bords : 4x, 2x et sans

Sa partie v12 sur son téléphone habituel (28,36 s, session `4250011b51c28c83`), redessinée aux vrais points de ses deux écrans. Les mêmes instants, le même vent : seul le lissage change. Rien n'est changé dans le jeu.

```
python jeu/essais/lissage.py      # refait tout ce dossier, 7 min, le double si le serveur est chargé
```

## Quoi regarder
| Fichier | Ce que c'est |
|---|---|
| `planche_habituel.png`, `planche_zfold.png` | six endroits, agrandis 4 fois, points nets, 4x, 2x et sans côte à côte |
| `entiere_ECRAN_REGLAGE.webp` | l'image entière, un point de l'image pour un point de l'écran |
| `video_ECRAN_REGLAGE.mp4` | 2 s en roulant, même trajet, même morceau, agrandi 2 fois |
| `mesures.txt` | tous les chiffres |

`habituel` : 1080x1842. `zfold` : 2451x1494. L'image entière n'est à taille réelle que sur l'écran du même nom, affichée à 100 %. Réduite pour tenir dans une fenêtre, elle est lissée par la réduction et ne montre plus rien.

## Ce que je vois
J'ai regardé des images fixes, sur un écran qui n'est pas le sien, et des images de vidéo une par une. **Je n'ai pas vu les vidéos bouger** : c'est à lui de le faire.

| Endroit | 2x face à 4x, taille réelle | Sans face à 4x, taille réelle | Agrandi 4 fois |
|---|---|---|---|
| Bord d'un mur | pas de différence vue | marches sur le bord blanc | marches fines en 2x, franches sans |
| Clôture | pas de différence vue | marches sur les barres presque plates | pareil |
| Mât et drapeau | pas de différence vue | légère, sur le bord du drapeau et du mât | pareil |
| Herbe | pas de différence vue | la plus visible : brins hachés, points isolés | pointes un peu plus dures en 2x, cassées sans |
| Arbres sur le ciel | pas de différence vue | faible | petites marches sur les pentes sans lissage |
| Chemin au loin | pas de différence vue | marches sur les bordures blanches et les clôtures | bordures un peu moins régulières en 2x |

C'est pareil sur les deux écrans. En roulant, d'une image à la suivante, les marches changent de place le long des barres et des bordures : nettement sans lissage, plus petites en 2x, à peine en 4x. Une image fixe ne montre pas ce mouvement.

**Part des points qui changent nettement** (plus de 25 niveaux sur 255) face au 4x :

| | 2x, habituel | sans, habituel | 2x, Z Fold | sans, Z Fold |
|---|---|---|---|---|
| Image entière, selon l'endroit | 0,5 à 0,8 % | 0,9 à 1,4 % | 0,9 à 1,3 % | 1,5 à 2,3 % |
| Morceau « bord d'un mur » | 5,9 % | 10,2 % | 6,9 % | 12,9 % |
| Morceau « herbe » | 2,3 % | 6,9 % | 2,6 % | 6,6 % |

## Le 2x est-il vraiment du 2x ?
**Demander 2x ici ne suffit pas** : le programme qui dessine sur ce serveur (llvmpipe, sans carte graphique) rend du 4x, au point près. Le 2x montré est donc fabriqué : deux dessins sans lissage, vus de deux endroits du même point de l'écran, puis leur moyenne. Une carte graphique fait la même moyenne sur les bords.

La mire, un carré blanc penché sur noir, le prouve :

| | Teintes sur les bords | Donc |
|---|---|---|
| sans | noir, blanc | 1 mesure par point |
| **2x montré ici** | noir, **un** gris (128), blanc | 2 mesures |
| 4x du jeu | noir, trois gris (64, 128, 191), blanc | 4 mesures |
| 2x demandé au programme | les mêmes trois gris | 4x en réalité |

Et la méthode est juste : un 4x fabriqué de la même façon est identique au vrai 4x sur la mire, et a 0,03 % de points nettement différents, au plus, sur les images entières du jeu.

## Ce qui peut différer sur un vrai téléphone
- **Le téléphone peut aussi donner 4x quand on demande 2x** : la norme (OpenGL ES 3, donc WebGL 2) permet d'en donner plus que demandé. Il n'y aurait alors ni perte ni gain. À lire dans la page du prochain banc : `gl.getInternalformatParameter(gl.RENDERBUFFER, gl.RGBA8, gl.SAMPLES)` donne la liste de ce que la carte sait faire ; s'il manque 2, « 2x » n'existe pas.
- **La place des deux mesures dans le point** est libre. J'ai pris la plus courante. Une autre place change quelles pentes montrent des marches, pas le nombre de gris.
- **Notre 2x adoucit un peu l'intérieur des matières** (herbe peinte, terre), ce qu'un vrai 2x ne fait pas : environ 1 niveau sur 255 d'écart moyen. Sur un téléphone, l'intérieur serait celui du 4x.
- **Les points de l'écran** : plus petits et disposés autrement que sur un ordinateur. Les marches y paraîtront sans doute plus petites que sur un écran de bureau (supposé).
- Le navigateur peut agrandir ou réduire un peu l'image du jeu, ce qui adoucit les trois réglages.
- Le Journal ne note pas la rotation de la bille : elle est recalculée, comme si elle roulait sans glisser. Identique dans les trois réglages.
- Rien ici ne dit combien de temps chaque réglage fait gagner : c'est le travail du banc.

## Ajouter un lissage
Une ligne dans `SETTINGS`, en haut de `jeu/essais/lissage.py` : son titre, les réglages de la fenêtre, et ses points (`CENTRE` si le programme sait le faire seul). S'il est écrit dans le jeu et pas dans un réglage de fenêtre, il faudra aussi le brancher dans `lissage.gd`. Les planches s'élargissent seules.
