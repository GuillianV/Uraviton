# Premier passage vivant (M064)

Le premier virage, rempli d'herbe qui bouge au vent. C'est un essai, à part : rien n'est branché dans le jeu, et `ile.tscn` n'a pas changé. Il remplit un rectangle de 104 sur 142 m autour du premier virage ; au-delà, l'île n'est ni cuite ni semée.

- `vivant.mp4` : 11 s, la bille roule de 5 à 69 m, avec la caméra du jeu, en 390x665, sans son. Elle est poussée par un programme, à 9 m/s au plus : l'utilisateur va environ deux fois plus vite.
- `roule.jpg` : huit moments de ce film. `arrets.jpg` et `arrets_gris.jpg` : six endroits, bille posée.

## Ce qui change depuis l'essai M060
- **Herbe** : 26 686 touffes dans ce passage, serrées et hautes près du mur, plus rares et plus larges au loin. Quand la pelouse est plus basse que le chemin, l'herbe est plus haute, pour dépasser du mur.
- **Vent** : une vague penche l'herbe et l'éclaircit, tous les 17 m environ, à 5 m/s. Fleurs, buissons et feuillages suivent, moins fort ; pierre et bois non. Tout se fait dans les shaders, rien par objet.
- **Sol** : brins dessinés sur le chemin et la pelouse, à la place des aplats. Le chemin garde ses bandes, et le vent ne le touche pas.
- **Papillons** : onze, au-dessus de la pelouse.
- **Corrigés** : troncs bruns, plus corail ; ombre lisse au pied des murs, sans dents de scie.
- **Gardé** : lumière du sol cuite dans Blender ; seule la bille fait une ombre en direct.

## Ce que ça coûte
Triangles et appels de dessin, caméra du jeu, 390x665. Limite : 110 000 triangles.

| Endroit | Toute l'herbe | La moitié | Sans |
|---|---|---|---|
| 2 m | 109197 triangles, 136 appels | 97883 triangles, 136 appels | 86482 triangles, 107 appels |
| 8 m | 102935 triangles, 134 appels | 94898 triangles, 133 appels | 86978 triangles, 104 appels |
| 14 m | 103739 triangles, 137 appels | 95766 triangles, 136 appels | 87830 triangles, 104 appels |
| 26 m | 88795 triangles, 115 appels | 84773 triangles, 115 appels | 80705 triangles, 96 appels |
| 36 m | 84595 triangles, 108 appels | 81154 triangles, 107 appels | 76773 triangles, 87 appels |
| 44 m | 74509 triangles, 75 appels | 66553 triangles, 75 appels | 58529 triangles, 46 appels |
| 54 m | 66493 triangles, 65 appels | 61392 triangles, 64 appels | 56321 triangles, 44 appels |
| 64 m | 87373 triangles, 100 appels | 79671 triangles, 99 appels | 72185 triangles, 75 appels |

- En roulant : 103 799 triangles et 134 appels au plus. Compté quatre fois par seconde, de 5 à 69 m.
- L'île de la v7, au même endroit : 106 508 et 103 appels à 2 m, 107 756 et 99 appels à 14 m. Donc **autant de triangles, mais 30 à 40 appels de plus** au départ.
- La fluidité sur un vrai téléphone n'est pas mesurée.

**Baisser l'herbe** : un seul nombre, `density` dans `ile_vivante.gd`, de 0 à 1. Il retire des touffes partout à la fois. Pour l'essayer : `densite=0.5`.

## Vérifié, caméra immobile
Six images en 3 s, à 26 et à 64 m : l'herbe, les fleurs et le bord des feuillages changent ; dans la moitié basse de l'image, donc le chemin et la bille, aucun point ne change. Aucune touffe ne peut passer au-dessus du chemin, même au plus fort du vent : sa hauteur est limitée par sa distance au mur.

## Ce qui reste faible
- Tenu debout, l'écran est surtout rempli par le chemin : l'herbe n'est qu'une bande derrière les murs. En mettre plus demanderait de l'herbe sur les bords du chemin lui-même, ou des murs moins hauts : pas à moi de le décider.
- La colline au loin, vers 64 m, reste une pelouse sans touffes.
- Le départ (2 m) est à 109 197 triangles : aucune marge. Pour toute l'île, il faudra alléger là.
- Les papillons sont petits : on les remarque à peine.
- La cuisson couvre ce passage seulement ; elle prend 6 minutes.

## Refaire
```
python espace/artiste/vivant.py lumiere   # cuit la lumière du sol, 6 min
python espace/artiste/vivant.py sol       # l'image des brins
python espace/artiste/vivant.py herbe     # sème ; à refaire si le tracé bouge
python espace/artiste/vivant.py images    # les arrêts, et le tableau dans tableau.md
python espace/artiste/vivant.py film      # le film et roule.jpg
```
La scène : `espace/artiste/vitrines/vivant.tscn`. Le vent est réglé dans `vitrines/vivant/vent.gdshaderinc`.
