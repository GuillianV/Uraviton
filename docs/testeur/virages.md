# Les virages de la caméra (M073)

**Avant et après la correction de la caméra (M082, e0f8fb1).** Ce que ça change pour la v12 : `v12_camera.md`. Ses gestes de la session `d2797d47abe12e31` (v9, sept parties finies, une abandonnée). Aucun chiffre ici ne dit si c'est agréable.

```
python jeu/essais/virages.py                 # sa vraie partie, et le jeu actuel : 35 s
python jeu/essais/virages.py 29bbf20 jeu     # avant (v9) et après, côte à côte : 1 min. Un dossier « jeu » ou une version git
```
`detail=1` ajoute chaque virage, chaque série et chaque rebond. `vue=1` lit ce qu'il demande avec la vue de la caméra jugée, et non avec celle de ce jour-là.

## Ce qu'on voyait avant
1. **La caméra est en retard d'environ 1,3 s.** 25 virages à plus de 60° dans ses parties, 16 durent plus d'une seconde, le plus long 1,93 s.
2. **Vers l'avant, la bille va où il demande** (5° d'écart). De côté et vers lui, non : 48° et 59° pour un geste seul, 24° et 31° pour une série.
3. **De côté, la poussée elle-même tourne avec la caméra** : 11° d'écart au milieu pour une série, 35° ou plus une fois sur dix. En série vers lui, la poussée est juste (3°) : l'écart de la bille vient alors de son élan et des murs.
4. **Un rebond sur sept a tourné la caméra**, de 21°, à 215,2 s. Aucun n'était attendu.

## Le tableau
« Vraie partie » : lue dans l'enregistrement. « Jeu v9 rejoué » : ses gestes redonnés au jeu ; c'est la colonne à comparer avec « après ». Deux chiffres en degrés : le milieu, puis la valeur dépassée une fois sur dix.

| | Vraie partie | Jeu v9 rejoué | Après |
|---|---|---|---|
| **1. Virages à plus de 60°** | 25 | 23 | 5 |
| temps pour revenir à moins de 20° : milieu, plus long | 1,32 s, 1,93 s | 1,22 s, 1,93 s | 0,61 s, 1,02 s |
| **2. Trajet de la bille** : geste vers l'avant (455) | 5° / 16° | 4° / 16° | 5° / 20° |
| geste de côté (117) | 48° / 94° | 44° / 90° | 47° / 90° |
| geste vers soi (120) | 59° / 128° | 60° / 128° | 58° / 126° |
| série vers l'avant (53) | 11° / 33° | 11° / 31° | 13° / 34° |
| série de côté (26) | 24° / 65° | 23° / 71° | 33° / 58° |
| série vers soi (17) | 31° / 83° | 18° / 83° | 33° / 83° |
| **Poussée reçue** : geste vers l'avant | pas noté | 1° / 3° | 0° / 12° |
| geste de côté | pas noté | 3° / 58° | 7° / 44° |
| geste vers soi | pas noté | 7° / 111° | 7° / 111° |
| série vers l'avant | pas noté | 6° / 28° | 9° / 40° |
| série de côté | pas noté | 11° / 35° | 6° / 41° |
| série vers soi | pas noté | 3° / 8° | 1° / 25° |
| **3. Rebonds** qui tournent la caméra de plus de 10° | 1 sur 7 | 2 sur 7 | 1 sur 7 |
| petits reculs qui la tournent | aucun petit recul | aucun petit recul | aucun petit recul |
| **4. Vitesse la plus forte de la caméra**, par 0,1 s | 162°/s | 150°/s | 150°/s |
| changement de vitesse le plus fort, par 0,1 s | 607°/s² | 500°/s² | 501°/s² |
| les deux, à chaque pas du jeu | pas noté | 150°/s, 500°/s² | 150°/s, 500°/s² |

| Exemple | Vraie partie : temps, plus grand écart | Jeu v9 rejoué | Après |
|---|---|---|---|
| 49,9 s | 1,52 s, 113° | 1,52 s, 99° | plus de virage à plus de 60° |
| 53,0 s | 1,42 s, 117° | 1,52 s, 120° | plus de virage à plus de 60° |
| 74,7 s | 1,63 s, 123° | 1,63 s, 125° | plus de virage à plus de 60° |
| 77,7 s | 1,93 s, 109° | 1,93 s, 107° | plus de virage à plus de 60° |
| 89,1 s | pas un virage : le mât vient d'être touché (88,87 s) | - | - |
| 184,6 s | 1,22 s, 122° | 1,22 s, 120° | 0,51 s, 63° |
| 223,9 s | 1,53 s, 114° | 1,53 s, 107° | plus de virage à plus de 60° |
| 243,6 s | 1,42 s, 126° | 1,42 s, 126° | plus de virage à plus de 60° |

## Les 31 virages et 1,4 s
- **31 retrouvés** en comptant toute la session, dès 0,3 m/s : 26 finis et 5 jamais finis (65,6 ; 89,1 ; 136,9 ; 234,1 ; 255,2 s). La commande en écrit 32, avec un sixième à 307,5 s, coupé par la fin de l'enregistrement. Ces six suivent l'arrivée au mât, quand le jeu retient la bille : ce ne sont pas des virages.
- **1,4 s pas retrouvé** : 1,27 s sur ce compte, 1,32 s dans ses parties. Je ne sais pas d'où vient l'écart.

## Comment c'est compté
- **Direction demandée** : ce que la caméra montrait quand le doigt s'est posé, plus l'angle du geste à l'écran. **Série** : gestes à moins de 30° du premier, sans pause de 0,5 s ; c'est le premier qui dit la direction. Trajet lu 0,3 s après le dernier geste.
- **Mesures 1, 3 et 4** : la bille est menée sur ses vraies places, seule la caméra est libre. **Mesure 2** : la bille est libre à partir du geste.
- **Rebond jugé** : un choc qui envoie la bille à plus de 60° de ce qu'il demande. Sept dans ses parties. On ne compte que la rotation au-delà de la direction d'avant le choc, pendant 0,5 s.
- **L'outil suit sa partie** : caméra à 2° près neuf fois sur dix, trajet à 5° près.
- **L'alerte sonne** : avec une caméra faussée exprès, 4 rebonds sur 7 au lieu de 2.

## Ce que la mesure ne voit pas
- **Rejoués avec une autre caméra, ses gestes ne sont plus ceux qu'il aurait faits.** Il a visé avec la vue de la v9. La colonne « Après » dit ce que fait la caméra, pas comment il jouera : seule sa prochaine partie le dira.
- **L'élan et les murs** comptent dans l'écart du trajet. Une bille lancée ne tourne pas d'un coup : cet écart ne tombera pas à 0.
- **Un geste seul vers soi, pendant un demi-tour**, garde exprès l'ancienne direction. Cela compte ici comme un écart ; pour ces gestes, lire plutôt la série.
- **Petits reculs** : il n'en a fait aucun. Ce cas n'est vu que par `godot --headless --path jeu --fixed-fps 60 res://tests/demi_tour.tscn` (0° en v9), à relancer après.
- **Le rebond de 188,8 s** : 12° dans le jeu rejoué, 2° dans sa partie. C'est l'imprécision de l'outil, qui part parfois 0,1 à 0,2 s trop tôt ou trop tard : un seul rebond de plus ou de moins ne prouve rien.
- **Ses places sont notées tous les 0,1 s** : les 162°/s et 607°/s² de la vraie partie contiennent ce bruit. Peu de séries vers soi (17) : un petit écart n'y prouve rien.
