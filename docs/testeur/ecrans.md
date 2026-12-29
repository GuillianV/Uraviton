# Même geste, même vitesse sur tous les téléphones ?

**Oui, tant que le jeu affiche au moins 15 images par seconde et que le geste se compte en part de la largeur de l'écran** : moins de 1 % d'écart. Deux cas dépassent 3 % : le même geste en pixels, et un téléphone qui rame.

Vrais touchers, sol plat, conduite de la version 4. Cinq cas : petit geste, un geste, dix gestes (les siens : 290 pixels en 0,12 s, un toutes les 0,32 s), virage, demi-tour. Le tableau donne **le plus grand écart des cinq cas**, contre un écran de 390 à 60 images par seconde.

| Même geste, à 30, 60 et 120 images par seconde | Vitesse max | Distance | Chrono sur 30 m |
|---|---|---|---|
| **en part de la largeur** : 360, 390 et 430 | 0,3 % au plus | 0,5 % au plus | 0,1 % au plus |
| **en pixels**, 360 de large | **+12 %** | **+18 %** | **-5,7 %** |
| **en pixels**, 430 de large | **-14 %** | **-20 %** | **+8,5 %** |

| Images irrégulières ou lentes, 390 de large | Vitesse max | Distance | Chrono sur 30 m |
|---|---|---|---|
| 15 par seconde | -0,8 % | -0,8 % | +0,5 % |
| une image de 50 ms sur six, ou au hasard de 8 à 50 ms | 1,8 % au plus | 2,6 % au plus | 0,4 % au plus |
| **un arrêt de 200 ms toutes les 0,7 s** | **+14 %** | +4 et -3 % (deux essais) | **-12 %** |
| **10 par seconde** | **+16 %** | **-10 %** | **-21 %** |

Ce second tableau, sauf la ligne « 15 par seconde », se mesure en temps réel : son témoin (images régulières) bouge lui-même de 2,2 % d'un essai à l'autre.

## Les causes
1. **En pixels : l'écran du jeu fait toujours 390 de large.** Un glissement de 200 pixels de page en vaut 217 sur 360, et 181 sur 430 (reçus dans le navigateur, écran simple ou triple densité). Les petits gestes souffrent le plus, car le freinage au sol est fixe ; avec dix gestes, la distance change de +9 et -10 %.
2. **Images trop lentes : le jeu passe au ralenti, et son chrono aussi.** Il fait au plus 8 pas de physique par image, soit 67 ms. Au-delà, le temps en trop est perdu, alors que le doigt, lui, continue. À 10 images par seconde, dix gestes font 30 m en **2,72 s au chrono, mais 4,14 s en vrai**. Un téléphone qui rame affiche donc un meilleur temps. Un arrêt isolé retire au chrono sa durée moins 67 ms : 0,13 s pour 200 ms.

**Sur son téléphone, ce ralenti n'a pas été vu** : 64 relevés, de 52 à 60 images par seconde. Ce sont des moyennes : un arrêt court n'y paraît pas.

## Les 0,73 et 0,66 m/s
**Ni les réglages gardés ni le navigateur ne sont nécessaires pour l'expliquer : c'est l'essai lui-même.** Son script attend la réponse de la page après chaque toucher, puis lit la vitesse 0,6 s plus tard. Quand les images sont lentes, le geste dure plus longtemps et la lecture tombe à un autre moment du jeu.
- Même geste, même jeu, 390 de large, 20 navigateurs : de **0,49 à 1,00 m/s**, pour un geste prévu en 0,32 s qui dure de 0,8 à 15,6 s. Les 200 pixels arrivent toujours tous.
- En ne prenant que l'instant des images et des touchers, le calcul retrouve chaque vitesse lue à 0,1 % près, sur les 22 essais du premier lot, toutes tailles comprises.
- Non prouvé : ses deux essais d'origine n'ont pas été enregistrés. J'ai refait le geste d'après son script.

**Une vitesse lue dans le navigateur d'ici ne permet donc pas de comparer deux versions.** Pour cela, compter en pas de physique, comme `ecrans.py`.

## À décider (chef)
- **Part de la largeur ou pixels ?** Aujourd'hui, c'est la part de la largeur. Un pouce qui glisse d'autant de centimètres pousse donc moins sur un grand téléphone (supposé : un pixel de page a à peu près la même taille partout). Aucun choix ne rend égaux à la fois le geste en part et le geste en centimètres.
- **Le chrono sur un téléphone qui rame** : le compter en temps réel enlèverait l'avantage. Sans effet au-dessus de 15 images par seconde.

## Refaire
```
python jeu/essais/ecrans.py /tmp/ecrans                                                              # les deux tableaux : 1 min 15
xvfb-run -a -s "-screen 0 1600x1600x24" python jeu/essais/ecrans.py /tmp/ecrans_nav navigateur       # six navigateurs : 1 min 20
```

## Limites
- Doigt simulé : une place par image, comme sur son téléphone. La lecture des touchers par un vrai écran ne se mesure pas ici.
- Sol plat seulement, sans mur ni saut.
