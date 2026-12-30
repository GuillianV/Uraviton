# La version 12 : la petite carte de l'île peut-elle partir ?

**Oui : rien n'empêche.** Le joueur n'est bloqué nulle part, la carte ne s'ouvre jamais à tort, et elle reste fermée tant que le doigt qui pousse est posé. Un nouveau joueur l'atteint, et « Jouer » est toujours à l'écran. Trois petits défauts, qui peuvent attendre.

Jugé sur la base 4c92d29 (carte M083, et M088 pour l'écran plié), en 360x614, 390x844 et 932x516. La caméra du niveau n'est pas jugée ici.

## Ce qui était demandé
| Question | Réponse | Mesuré sur |
|---|---|---|
| 1. Bloqué quelque part ? | Non. De 6 places de l'îlot, retour sur l'île en 1 ou 2 gestes de 150 px ; du pont, 1 geste dans chaque sens ; de 5 bords de l'île, « Jouer » mène à la carte | navigateur, vrais touchers, 3 tailles, 2 étapes de l'île |
| Après une partie finie | Non. La boule est au rond, sans carte, « Jouer » montré, et la carte se rouvre | 9 retours sur 9, bille posée sur le mât par l'essai |
| 2. Ouverte à tort ? | Jamais. Mât, arbre, rocher, fond, deux bords : une ouverture par choc, une fois la boule arrêtée. Traverser l'îlot et revenir : aucune | navigateur, 5 chocs par endroit et par taille |
| Elle clignote ? | Pas toute seule. Un pouce qui tremble de 9 px ne la ferme pas. Elle se voit trop peu si on repousse juste quand elle monte : défaut 1 | navigateur ; sans navigateur, 48 parties de 40 petits gestes |
| Fermée, doigt posé ? | Oui, 2,5 s sans carte ; elle monte dès qu'il se lève. Avec deux doigts : défaut 2 | navigateur, 3 tailles |
| 3. Un nouveau joueur | Il y arrive : tableau plus bas | 192 parties par sorte de joueur, et 18 joueurs sur 18 au navigateur |
| 4. `menu.py`, `pliant.py` | Rien de cassé. Le doigt posé pendant le pli ne pousse plus : 2 px donnent 2 px dans le niveau (52 à 121 avant M088) | voir « Pas vérifié » pour les cas joués avant M088 |

![Doigt posé, puis levé, puis retour d'une partie](v12_carte/360x614.jpg)
360x614. À gauche, boule arrêtée sur l'îlot, doigt posé depuis 2,5 s : pas de carte. Au milieu, 0,5 s après la carte montée, doigt levé. À droite, 1,5 s après « Retour » : l'île a grandi, la boule est au rond.

![Les mêmes moments, écran couché](v12_carte/932x516.jpg)
932x516 : doigt posé, puis levé.

## Le nouveau joueur, jusqu'à la carte
| Il… | Arrivent, sur 192 | Gestes : milieu, 9 sur 10, pire | Secondes : pareil |
|---|---|---|---|
| pousse n'importe où | 191 | 7 à 8, 21 à 24, 46 | 10 à 12, 28 à 33, 63 |
| pousse vers le haut, à 60° près | 192 | 3, 5, 8 | 5, 7 à 8, 13 |
| vise l'îlot, à 25° près | 192 | 2 à 3, 3 à 4, 6 | 4 à 5, 6 à 7, 9 |
| **touche l'îlot tout de suite** | 192 | **1, 1, 1** | 3, 3 à 4, 4 |
| tape n'importe où, sans glisser | 146 | 5, 41 à 48, 58 | 7, 42 à 53, 68 |

« 7 à 8 » : premier jour, puis île grandie. Au plus 60 gestes. Les secondes comptent 0,8 à 2,5 s à regarder avant le premier geste. Ces joueurs n'appuient pas exprès sur « Jouer » : c'est le cas le plus dur.

## Défauts
| Défaut | Chiffres | |
|---|---|---|
| 1. **La carte passe en un éclair quand on rentre en plusieurs gestes** : elle monte, le geste suivant la referme aussitôt | moins de 0,3 s, 53 fois sur 516 ouvertures en rentrant de l'îlot (10 %). Exemple : joueur `bas`, étape 0, 390x844, graine 1027, à 2,15 s, 0,05 s de carte, boule en (-1,64 ; -8,42) | peut attendre |
| 2. **Deux doigts posés, le premier se lève : la carte monte alors que le second est encore là**, et ce second doigt ne pousse pas | 3 tailles sur 3 ; boule en (-1,0 ; -9,2). Lever et reposer le doigt suffit | peut attendre |
| 3. Pousser n'importe où peut être long sur l'île grandie | 1 joueur sur 96 sans carte après 60 gestes : `hasard`, étape 1, 360x614, graine 24. Pas bloqué : « Jouer » est à l'écran | peut attendre |

Les défauts 1 et 3 viennent du calcul sans image, le 2 du navigateur : pas de photo du moment exact.

## Pas vérifié
- Un vrai téléphone, Safari, la fluidité. L'utilisateur n'a pas encore joué avec cette carte : rien à comparer.
- **Joués avant M088 (1cd2411), pas refaits** : `menu.py` en 932x516 ; en 360x614 `ile`, `jeu`, `parcours` ; en 390x844 tout sauf `parcours` et `singe1` ; `pliant.py` `fin`, `bouton`, `vol`, `roule`, `charge`, `ouvre_vite`, `boutons`. Tout était bon. M088 n'agit que lorsque l'écran change de taille : les cas où le doigt reste posé pendant ce temps ont été refaits.
- Le repli du lissage au navigateur : notre machine est trop lente (7 à 10 images par seconde). Jugé avec l'horloge simulée de `tests/repli.tscn`, qui passe.
- Les secondes du navigateur, ralenties ici, ne sont pas données : celles du tableau sont à 60 images par seconde.

## Refaire
```
python jeu/essais/hasard.py programmes=6    # tous les joueurs, 90 s ; ou un nom de joueur
xvfb-run -a -s "-screen 0 1600x1600x24" python jeu/essais/ilot.py /tmp/n    # places, tremble, doigt, retours, nouveau aux trois tailles, 15 min ; 3d : images avec l'île
xvfb-run -a -s "-screen 0 1600x1600x24" python jeu/essais/menu.py /tmp/n garde plat taille=390x844 parcours singe1
xvfb-run -a -s "-screen 0 1600x1600x24" python jeu/essais/pliant.py /tmp/n garde doigt image ile_doigt feuille
XDG_DATA_HOME=/tmp/h godot --headless --path jeu --fixed-fps 60 res://essais/hasard.tscn -- joueur=bas etape=0 taille=390x844 graine=1027 parties=1 suivi=1    # une partie, geste par geste
```
