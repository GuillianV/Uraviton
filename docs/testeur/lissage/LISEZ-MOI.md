# Le lissage des bords : 4x, 2x, FXAA et sans

- **Pas de différence vue** entre 4x, 2x et FXAA, à taille réelle : murs, clôtures, bordures du chemin, mât, arbres au loin.
- **Différence vue entre 4x et FXAA** : l'herbe et les feuilles fines. Agrandies 2 fois, elles ont en FXAA des points isolés qui changent de place d'une image à la suivante ; en 4x, ils sont presque effacés. À taille réelle, c'est léger.
- **Sans lissage, elle se voit partout** : marches sur les bords clairs, herbe hachée, et les deux bougent en roulant.

Je n'ai pas vu les vidéos bouger, seulement leurs images une par une : **le mouvement, c'est à lui de le juger**. À ouvrir en premier : `cote_a_cote_ECRAN_4x_fxaa.mp4`.

Sa partie v12 sur son téléphone habituel (28,36 s, session `4250011b51c28c83`), redessinée aux vrais points de ses deux écrans. Les mêmes instants, le même vent : seul le lissage change. Rien n'est changé dans le jeu. FXAA est une retouche de l'image finie, écrite par le développeur (`docs/developpeur/lissage.md`).

## Quoi regarder
| Fichier | Ce que c'est |
|---|---|
| `cote_a_cote_ECRAN_4x_fxaa.mp4` | 4x à gauche, FXAA à droite, agrandi 2 fois, **là où FXAA scintille le plus** de toute la partie. 2 s, et 1,5 s pour le Z Fold |
| `video_ECRAN_REGLAGE.mp4` | 2 s en roulant, un endroit ordinaire, même trajet, agrandi 2 fois |
| `planche_ECRAN.png` | six endroits, agrandis 4 fois, points nets, les quatre réglages côte à côte |
| `entiere_ECRAN_REGLAGE.webp` | l'image entière, un point de l'image pour un point de l'écran |
| `mesures.txt` | tous les chiffres |

`habituel` : 1080x1842. `zfold` : 2451x1494. L'image entière n'est à taille réelle que sur l'écran du même nom, affichée à 100 %. Réduite pour tenir dans une fenêtre, elle est lissée par la réduction et ne montre plus rien.

## Ce que je vois
Images fixes, sur un écran qui n'est pas le sien. « Pas vu » : pas de différence vue avec le 4x, à taille réelle.

| Endroit | 2x | FXAA | Sans | Agrandi 4 fois |
|---|---|---|---|---|
| Bord d'un mur | pas vu | pas vu | marches sur le bord blanc | FXAA doux comme 4x, marches fines en 2x |
| Clôture | pas vu | pas vu | marches sur les barres presque plates | pareil |
| Mât et drapeau | pas vu | pas vu | légère, sur les bords | pareil |
| **Herbe** | pas vu | **légère : brins plus durs** | la plus visible : brins hachés, points isolés | FXAA entre 2x et sans : pointes pointillées |
| Arbres sur le ciel | pas vu | pas vu | faible | petites marches sans lissage |
| Chemin au loin | pas vu | pas vu | marches sur les bordures et les clôtures | bordures un peu moins régulières en 2x |

C'est pareil sur les deux écrans.

**Images fixes : part des points nettement différents du 4x** (plus de 25 niveaux sur 255)

| | 2x, habituel | FXAA | sans | 2x, Z Fold | FXAA | sans |
|---|---|---|---|---|---|---|
| Image entière, selon l'endroit | 0,5 à 0,8 % | 0,7 à 1,0 % | 0,9 à 1,4 % | 0,9 à 1,3 % | 1,0 à 1,6 % | 1,5 à 2,3 % |
| Morceau « bord d'un mur » | 5,9 % | 7,6 % | 10,2 % | 6,9 % | 10,1 % | 12,9 % |
| Morceau « herbe » | 2,3 % | 3,9 % | 6,9 % | 2,6 % | 3,8 % | 6,6 % |

## Le scintillement
**Points qui changent nettement d'une image à la suivante, en plus de ce qu'ils changent en 4x.** Plus c'est haut, plus ça scintille que le 4x.

| | 2x, habituel | FXAA | sans | 2x, Z Fold | FXAA | sans |
|---|---|---|---|---|---|---|
| Tout le trajet, image entière (57 moments) | 0,5 % | 0,6 % | 1,0 % | 0,9 % | 1,0 % | 1,8 % |
| Endroit ordinaire (le film), 2 s | 1,5 % | 1,5 % | 2,5 % | 2,0 % | 2,1 % | 3,5 % |
| **Pire endroit du FXAA**, 2 s | 3,2 % | 3,3 % | 5,4 % | 3,0 % | **5,1 %** | 8,0 % |
| Bille arrêtée, le vent seul | 0,1 % | 0,1 % | 0,1 % | 0,5 % | 0,5 % | 0,6 % |

- **FXAA scintille à peu près comme 2x**, et nettement moins que sans. L'exception : au pire endroit du Z Fold (hautes herbes fleuries derrière un mur), plus que 2x.
- Cet endroit est choisi pour être défavorable au FXAA : il ne dit rien du reste de la partie.
- **La part brute ne départage rien** : 23 à 24 % des points changent à chaque image sur l'habituel, 26 à 27 % sur le Z Fold, dans les quatre réglages et même un peu plus en 4x. C'est la caméra qui avance.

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
- Le navigateur peut agrandir ou réduire un peu l'image du jeu, ce qui adoucit les quatre réglages.
- Le Journal ne note pas la rotation de la bille : elle est recalculée, comme si elle roulait sans glisser. Identique dans les quatre réglages.
- Rien ici ne dit combien de temps chaque réglage fait gagner : c'est le travail du banc.

## Refaire
```
python jeu/essais/lissage.py                             # tout le dossier d'un coup
python jeu/essais/lissage.py ecran=zfold programmes=3    # un écran : lancer les deux en même temps. Les chiffres sont montrés, pas gardés
```
Le 30/12, serveur chargé : 18 min pour les deux écrans ensemble sans le trajet entier, et 11 min pour le trajet entier. `mesures.txt` réunit ces deux passages.

## Ajouter un lissage
Une ligne dans `SETTINGS`, en haut de `jeu/essais/lissage.py` : son titre, les réglages de la fenêtre, et ses points (`CENTRE` si le programme sait le faire seul). S'il est écrit dans le jeu et pas dans un réglage de fenêtre, il faut aussi le brancher dans `lissage.gd`, comme FXAA. Les planches s'élargissent seules.
