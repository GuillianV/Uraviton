# Même geste, même vitesse sur tous les téléphones ?

**Oui, si le jeu affiche au moins 15 images par seconde.** Un geste se compte en pixels du téléphone, ceux des pages web, quelle que soit la densité (M041, prévu pour la v7) : le même geste donne la même vitesse sur 360, 390 et 430 de large, à 0,5 % près. Reste un cas : un téléphone qui rame.

Vrais touchers, sol plat, conduite de la version 6 (35 m/s). Cinq cas : petit geste, un geste, dix gestes (les siens : 290 pixels en 0,12 s, un toutes les 0,32 s), virage, demi-tour. Le tableau donne **le plus grand écart des cinq cas**, contre un écran de 390 à 60 images par seconde.

| Le même geste **en pixels** | Vitesse max | Distance | Chrono sur 30 m |
|---|---|---|---|
| 360, 390 et 430 de large ; 30, 60 et 120 images par seconde | 0,4 % au plus | 0,5 % au plus | 0,1 % au plus |
| les mêmes largeurs, 15 images par seconde | -1,0 % au plus | -0,9 % au plus | +0,5 % au plus |

**Avant M041** (versions 4 à 6), le geste comptait en part de la largeur : le même geste en pixels donnait +12 % de vitesse sur 360 et -14 % sur 430. Pour l'utilisateur aussi, la poussée a changé : ses départs, refaits à partir de ses traces, correspondent à un téléphone de 360 de large, qui a perdu environ 8 % de poussée depuis la v7 (360 / 390). Le journal ne dit pas la taille du téléphone : il note 390 pour tout le monde, la largeur du jeu.

**Ce que la règle change** : un geste qui traverse le même quart de l'écran ne donne plus la même vitesse. Sur 360 : -11 % de vitesse, -16 % de distance ; sur 430 : +15 % et +22 %. C'est voulu : un grand écran laisse plus de place au pouce.

| Images irrégulières ou lentes, 390 de large | Vitesse max | Distance | Chrono sur 30 m |
|---|---|---|---|
| témoin : images régulières de 16,7 ms | +2,5 % | +3,3 % | -0,8 % |
| une image de 50 ms sur six, ou au hasard de 8 à 50 ms | -2,0 % au plus | -2,9 % au plus | -1,9 % au plus |
| **un arrêt de 200 ms toutes les 0,7 s** | **+14 %** | +2 % | **-12 %** |
| **10 par seconde** | **+27 %** | +6 % | **-22 %** |

Ce second tableau se mesure en temps réel, et le témoin bouge lui-même de 3 % : seules les deux dernières lignes disent quelque chose. D'un essai à l'autre, elles changent aussi : à 10 images par seconde, +16 et -21 % avec la conduite de la version 4.

## La cause
**Images trop lentes : le jeu passe au ralenti, et son chrono aussi.** Il fait au plus 8 pas de physique par image, soit 67 ms. Au-delà, le temps en trop est perdu, alors que le doigt, lui, continue. À 10 images par seconde, dix gestes font 30 m en **2,47 s au chrono, mais 3,73 s en vrai**. Un téléphone qui rame affiche donc un meilleur temps. Un arrêt isolé retire au chrono sa durée moins 67 ms : 0,13 s pour 200 ms.

**Sur son téléphone, ce ralenti n'a pas été vu** : 96 relevés, de 52 à 60 images par seconde. Ce sont des moyennes : un arrêt court n'y paraît pas.

## Les 0,73 et 0,66 m/s
**Ni les réglages gardés ni le navigateur ne sont nécessaires pour l'expliquer : c'est l'essai lui-même.** Son script attend la réponse de la page après chaque toucher, puis lit la vitesse 0,6 s plus tard. Quand les images sont lentes, le geste dure plus longtemps et la lecture tombe à un autre moment du jeu.
- Même geste, même jeu, 390 de large, 20 navigateurs : de **0,49 à 1,00 m/s**, pour un geste prévu en 0,32 s qui dure de 0,8 à 15,6 s. Les 200 pixels arrivent toujours tous.
- En ne prenant que l'instant des images et des touchers, le calcul retrouve chaque vitesse lue à 0,1 % près, sur les 22 essais du premier lot, toutes tailles comprises.
- Non prouvé : ses deux essais d'origine n'ont pas été enregistrés. J'ai refait le geste d'après son script.

**Une vitesse lue dans le navigateur d'ici ne permet donc pas de comparer deux versions.** Pour cela, compter en pas de physique, comme `ecrans.py`.

## Décidé par le chef
- **Pixels, pas part de la largeur** : fait en M041.
- **Le chrono sur un téléphone qui rame** : le compter en temps réel enlèverait l'avantage. Remis à plus tard, jamais vu chez l'utilisateur. Sans effet au-dessus de 15 images par seconde.

## Refaire
```
python jeu/essais/ecrans.py /tmp/ecrans                                                              # les tableaux (« pixels » : la règle du jeu) : 1 min 15
xvfb-run -a -s "-screen 0 1600x1600x24" python jeu/essais/ecrans.py /tmp/ecrans_nav navigateur       # six navigateurs : 1 min 20
```

## Limites
- Doigt simulé : une place par image, comme sur son téléphone. La lecture des touchers par un vrai écran ne se mesure pas ici.
- Sol plat seulement, sans mur ni saut.
- La partie « 0,73 et 0,66 m/s » date de la version 4 ; ses essais dans le navigateur n'ont pas été refaits. Pour le navigateur depuis M041, voir les mesures du développeur, `docs/developpeur/conduite.md` : 200 pixels en poussent 199,9 à 200,1 sur quatre largeurs.
