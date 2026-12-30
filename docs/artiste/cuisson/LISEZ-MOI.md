# Faut-il cuire la lumière dans Blender ? (M060)

**Oui pour le sol, non pour les objets.** Le premier virage reçoit 561 objets de plus et dessine quand même 14 à 35 % de triangles de moins que la v7. Mais ce gain ne vient pas de la cuisson : il vient des ombres en direct du décor, qu'on retire. La cuisson sert à **garder les ombres au sol** une fois celles-ci retirées.

## Ce qu'on a comparé
Six places du premier virage, à hauteur de caméra, en 390x665. Hors du jeu publié.

| | Décor | Lumière | Images |
|---|---|---|---|
| **A** | la v7 | aujourd'hui | `A.jpg` |
| **B** | 561 objets en plus | aujourd'hui | `B.jpg` |
| **C** | comme B | sol et objets cuits, seule la bille fait une ombre | `C.jpg` |
| **D** | comme B | seule la bille fait une ombre, rien de cuit | `D.jpg` |
| **E, conseillée** | comme B | comme D, avec le sol cuit | `E.jpg` |

D et E n'étaient pas demandées : elles disent d'où vient le gain.
- `debut.jpg` (14, 26, 36 m) et `suite.jpg` (44, 54, 64 m) : A en haut, B, C en bas.
- `preuve_debut.jpg` et `preuve_suite.jpg` : D en haut, E, C en bas.

## Mesures
Triangles et appels de dessin par image, ombres comprises (`tableau.md`). **Triangles comptés avant M110, sans doute trop bas** : Godot 4.8 oublie les exemplaires (`vivant/LISEZ-MOI.md`, « De loin »). C, D et E dessinent exactement la même chose.

| Mètres | A | B | C, D, E |
|---|---|---|---|
| 14 | 107 756 / 99 | 148 674 / 134 | 92 158 / 108 |
| 26 | 101 189 / 92 | 139 117 / 117 | 84 849 / 98 |
| 36 | 97 587 / 83 | 131 343 / 111 | 78 793 / 89 |
| 44 | 87 771 / 50 | 118 291 / 76 | 60 129 / 47 |
| 54 | 87 037 / 48 | 109 645 / 67 | 56 963 / 45 |
| 64 | 103 779 / 82 | 122 065 / 99 | 74 941 / 77 |
| **Mo ajoutés** | 0 | 0,035 | C 0,482 ; D 0,035 ; E 0,176 |

B dépasse le budget de 110 000 triangles à cinq places sur six. Les autres restent toujours dessous.

## Ce qu'on voit
- **B, C et E ne font plus vide** : forêt derrière le virage, fleurs et hautes herbes le long du mur. Le chemin prend les deux tiers bas de l'écran : le décor ne remplit que le haut.
- **D** : l'ombre des murs et des arbres disparaît, le sol paraît plat.
- **E** : ces ombres reviennent, même sous les arbres lointains, où la v7 n'en a pas (elle s'arrête à 40 m). Le dessin du sol ne change pas.
- **C** : en plus, des arbres un peu plus modelés et des troncs sombres. Sur un écran de téléphone, l'écart avec E est petit.

## Pourquoi pas les objets
Pour ce petit écart : 0,31 Mo de plus par passage, une matière à part à entretenir, et une lumière rangée point par point, donc fausse dès qu'un modèle change. Le sol cuit est une seule image posée sur le chemin.

## Ce qui reste faible
- **Pas mesuré : les images par seconde sur un téléphone.** Moins de triangles ne prouve pas la fluidité ; il n'y a pas de carte graphique ici.
- Seul ce passage est rempli. Une île remplie partout montrera aussi plus d'objets au loin : à compter à ce moment-là.
- E : au soleil, les troncs sans ombre tirent sur le corail, trop près du rouge de la bille. Foncer leur couleur.
- Le bord de l'ombre du mur est un peu en dents de scie à 54 m : image du sol plus fine sur le chemin (8 pixels par mètre ici).
- De 26 à 36 m, deux chênes cachent une partie de l'entaille lointaine. Elle n'est pas sur le chemin à ce moment, mais ils sont à écarter dans l'île fournie.
- La bille ne s'assombrit pas en passant dans une ombre cuite.
- C et E s'affichent bien dans Chromium réglé comme un téléphone (390x844, à 54 m), pas encore sur un vrai.

## Refaire
```
python espace/artiste/cuisson.py refaire   # si le tracé ou le décor bouge : place, cuit, compare
python espace/artiste/cuisson.py           # compare seulement, 2 min 20
```
La commande entière a pris 7 min 22 ici, sur 8 coeurs, sans D ni E. Pour tout le tracé, environ six fois plus long que ce passage, il faut compter moins de 1 Mo de sol et moins d'une heure : **estimé, pas mesuré**.
