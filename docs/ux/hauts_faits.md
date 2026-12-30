# Hauts faits : les images, avant l'utilisateur (M137)

**Verdict : `a_montrer.jpg` est prête**, avec un seul défaut visible : les temps en désordre dans la liste de 600. **`livre_0` est à retirer.** Le reste est à régler avant de coder, pas avant de montrer.

Inspection sur images et dans le code : aucun joueur observé, rien n'est dans le jeu. Tailles en px d'un écran de 360x614. Gravité : 1 détail, 2 gêne, 3 grave, 4 bloque.

![A le livre vide, B les temps en désordre, C un doigt de 7 mm sur le rail, D la carte de fin](hauts_faits.jpg)

## À corriger, dans l'ordre
1. Retirer le livre vide (artiste).
2. Ranger les temps d'un niveau du plus long au plus court (artiste, puis `a_montrer.jpg`).
3. Écrire pour le développeur : au retour du détail, la liste est à la même ligne.
4. Écrire aussi : la carte de fin ne se touche pas, ne se ferme pas, ne retarde rien.
5. Donner au livre le nom que les autres lieux ont déjà jusqu'au premier appui.

## Le livre sur l'île : à revoir pour l'état vide, prêt pour 1 et 3
| Constat | Preuve | Gravité | Correction |
|---|---|---|---|
| Le livre vide ne peut pas exister (A) | Vu : la première arrivée donne toujours un haut fait (`succes.gd:72`), et avant elle l'utilisateur ne veut que « Jouer » | 3 | Pas de livre avant le premier haut fait ; il arrive avec lui |
| Rien ne dit qu'il s'ouvre | Vu : les autres lieux ont leur nom au-dessus jusqu'au premier appui (`accueil.gd`), pas le livre. Qu'on hésite : supposé, le juge l'a cru touchable | 2 | Même règle pour lui, sans signe nouveau |
| À 3, les deux petites médailles ne se lisent pas | Vu : environ 15 px chacune, contre 30 dans la liste | 1 | Rien d'urgent. Si on simplifie : seulement la dernière, en grand, comme `livre_1` |

Taille bonne : environ 90 x 65 px, pour 48 conseillés.

## La liste : prête à 5, à revoir à 600
| Constat | Preuve | Gravité | Correction |
|---|---|---|---|
| Temps en désordre (B) | Vu : 25 s, 40 s, 1 min 30 s, 50 s, 38 à 39 s, tous avec la même montre. Il faut tout lire pour en trouver un | 2 | Même sorte ensemble, puis du plus facile au plus dur : 1 min 30 s, 50 s, 40 s, 25 s |
| Un appui seul sur le rail tombe à côté (C) | Mesuré : un point tous les 18 px, 14 en écran large ; un doigt de 7 mm en couvre 2 à 3 | 2 | Garder le rail et sa bulle. Toute la bande de droite (environ 44 px) prend le doigt, et on choisit au relâchement, nom affiché |
| Retrouver celui qu'on vient de gagner | Vu : la liste s'ouvre toujours en haut, il faut se rappeler son niveau. Que ce soit fréquent : supposé | 2 | L'ouvrir sur le niveau du dernier gagné, celui que montre le livre |
| Rien ne montre qu'une ligne s'ouvre | Vu : seul l'état appuyé est jaune. Qu'on ne le devine pas : supposé | 1 | Ne rien ajouter ; le regarder quand l'utilisateur jouera |
| Les points du rail sont pâles | Mesuré : contraste 2,5, pour 3 conseillés | 1 | Les foncer un peu |

**Trouver parmi 600 au pouce** : 2,9 gestes en moyenne et 5 au plus avec le rail, 45 et 90 sans lui (`python espace/artiste/m114.py DOSSIER gestes`). Ce compte suppose qu'on connaît le niveau et qu'on vise juste. Les fiches conseillent une recherche au-delà de 50 lignes : inutile ici, le rail suffit.

## Le détail : prêt
| Constat | Preuve | Gravité | Correction |
|---|---|---|---|
| Où revient-on ? | Aucune image ne le montre. Revenir en haut de 600 lignes obligerait à tout refaire : supposé | 3 si c'est raté | La liste revient à la même ligne |
| Sans record ni Uravi, il n'ajoute que le niveau et la date | Vu : `liste_detail_2` | 1 | Le garder : l'utilisateur l'a demandé |

« Retour » est au même endroit que dans la liste, avec son mot.

## La fin de niveau : prête
| Constat | Preuve | Gravité | Correction |
|---|---|---|---|
| Rien ne dit quand la carte arrive ni part | Vu : absent des images. « Recommencer » attend déjà 0,6 s exprès | 3 si elle retarde | Elle arrive avec le résultat, sans attente en plus, et part avec « Recommencer ». Simple dessin, pas une `TouchZone` : dans ce jeu, un dessin ne prend pas le doigt |
| Elle cache le drapeau et le haut du mât (D) | Vu : de 24 à 157 px, au moment de la fête | 1 | La laisser arriver juste après la fête, pendant que « Recommencer » répond déjà |
| Elle ressemble un peu à un bouton | Supposé : plaque crème bordée de bleu, comme les boutons ronds | 1 | Rien : un appui dessus ne fait rien et ne coûte rien |

« Recommencer » n'est pas recouvert et reste à un appui, debout comme en large.

## À garder
La coche : elle se répète, mais elle répond au doute du juge « fait ou à faire ? ». La même icône et la même phrase dans la liste, le détail et la fin. Le titre du niveau qui reste en haut. Lignes de 48 px, lettres d'environ 16 px, texte contrasté à 14.

## Pour le chef, hors de ces images
- **Une arrivée ne donne qu'un haut fait** (`succes.gd`). Si on en réussit deux d'un coup, le second n'est ni gardé ni dit, il faut le refaire : avec un livre qui dit « tes hauts faits », il manquera. À décider avant les 600.
- **« Jouer 7 jours de suite »** (`any_19`, un exemple) punit un jour manqué, ce que les fiches de l'utilisateur déconseillent. « 7 jours, dans n'importe quel ordre » ne punit personne.
- **Le geste « retour » du téléphone** n'est géré nulle part dans `jeu/`. Supposé : il quitte le jeu au lieu de fermer la liste. À essayer sur un téléphone.
