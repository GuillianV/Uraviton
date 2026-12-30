# Tous les écrans du jeu, base de la v14 (M138)

**Verdict : à revoir.** Tout s'atteint et répond, mais on ne peut pas quitter une partie en cours, un haut fait gagné ne se dit nulle part, et les boutons changent de place et de forme d'un écran à l'autre. **Mon choix pour la v14 : la proposition B.**

Inspection sur images et dans le code : aucun joueur observé. Les vrais écrans, parcourus au doigt en 360x614, 390x844 et 932x516 (`python espace/ux/parcours.py DOSSIER 360x614,390x844,932x516`). **La v13 n'est pas reçue : je ne juge aucun mot.** Tailles en px de son téléphone, 360x614. Gravité : 1 détail, 2 gêne, 3 grave, 4 bloque.

## La police et les boutons : la proposition
**B, mon choix.** Une police plus large, aux coins doux, comme les formes du jeu.
![B : île, carte d'îlot, en jeu, fin](ecrans/b.jpg)
**A.** Les mêmes boutons, la même police plus grasse et aux coins nets. Plus simple à poser.
![A : les mêmes écrans](ecrans/a.jpg)

À ouvrir en plein écran sur son téléphone, vraie taille : B [île](ecrans/b_ile.jpg), [carte](ecrans/b_carte.jpg), [jeu](ecrans/b_jeu.jpg), [fin](ecrans/b_fin.jpg) ; A [jeu](ecrans/a_jeu.jpg), [fin](ecrans/a_fin.jpg).

**La règle des boutons, la même dans A et B**
1. **Bleu nuit plein = l'action de l'écran.** Un seul, en bas, mot au milieu. La carte d'îlot met « Jouer » à la place exacte de celui de l'île : le pouce ne bouge pas entre les deux appuis.
2. **Rond crème = le reste.** Une chose, une icône, une place : le son en haut à gauche, sur l'île et en jeu ; « Recommencer » seul en haut à droite ; « Retour » en bas à gauche.
3. **Cinq tailles de lettres** au lieu de 14 : 56, 36, 28, 20 et 17 (en 390 de large). La plus petite fait 16 px sur son téléphone, au lieu de 12.

**La carte d'îlot ne doit pas retenir le doigt** (il l'a refusé une fois). Vu dans le code : aujourd'hui tout son papier le prend (`feuille.gd`, `_paper`). La mienne est plus haute, environ 157 px au lieu de 96 : seul « Jouer » doit le prendre, un geste sur le papier pousse l'Uravi. À essayer dans le jeu.

Écran large : même règle, dans les coins ; pas dessiné ici. **La police** : Aileron, de dotcolon (l'auteur de l'actuelle), CC0 1.0, [paquet 6.0.0](https://registry.npmjs.org/@fontsource/aileron/-/aileron-6.0.0.tgz). A : graisse 800. B : graisse 600 et contour de la même encre, 3 % de la taille, qui arrondit les coins ; en dessous de 28, graisse 700 sans contour, sinon les « e » se bouchent (essayé). **A et B se ressemblent** : l'écart se voit surtout sur le chrono et le temps de fin.

## Ce qui gêne, du plus au moins
| Écran | Constat et preuve | Gravité | Correction |
|---|---|---|---|
| En jeu | **Aucune sortie.** Vu : l'île ne s'ouvre que depuis la fin (`partie.gd:54`). Il faut finir pour changer d'Uravi | 3 | Le geste « retour » ramène à l'île (plus bas). Pas de bouton en plus |
| Fin, arbre | **Le haut fait gagné ne se dit pas.** Vu : la fin montre le temps et rien d'autre ; `_end()` le range en silence (`partie.gd:128`). L'Uravi gagné non plus. L'arbre ne montre pas lequel est nouveau | 3 | La carte de fin déjà validée |
| Fin | **Un second haut fait est perdu.** Vu : un seul rendu par partie (`succes.gd:62`) | 3 | Déjà décidé : tous entrent, un seul se montre |
| Tous | **Le geste « retour » n'est géré nulle part.** Vu dans le code. Qu'il quitte la page et perde la partie : supposé | 3 | Tableau plus bas |
| En jeu | **« Recommencer » est collé au son.** Mesuré : 11 px entre eux, centres à 9 mm ; dans un coin, le doigt se trompe de 12 mm (fiche 15). Le toucher efface la partie, sans retour. Ses parties n'en notent qu'un, en v9 : le risque est vu, l'accident non | 2 | Un coin chacun |
| Île, carte | **Deux « Jouer », deux places, deux tailles.** Mesuré : 316x63 px en bas, puis 92x59 à droite. Le reste de la carte ne répond pas | 2 | Même place, même taille |
| Île, jeu | **Le son a deux icônes et deux chemins.** Vu : une roue puis une pastille sur l'île, un haut-parleur en jeu. Un panneau pour un seul réglage | 2 | Le haut-parleur partout, un appui |
| Tous | **La police est étroite, les lettres petites.** Mesuré : 14 tailles, 12 px pour les rangs de la carte ; lettres basses 10 % moins hautes que celles d'Aileron. Le contraste, lui, est bon (14 pour 1) | 2 | B |
| Île après une arrivée | **« Tes hauts faits » est posé sur le mauvais arbre**, le petit de l'îlot ; « Ton atelier » coupe le toit. Vu | 2 | Chaque nom juste au-dessus de sa chose |
| En jeu | **Un trou à gauche du chrono.** Vu : la place d'un bouton de réglages qui n'existe plus | 1 | Le son s'y met |
| Atelier, arbre | Toucher à côté ne ferme rien ; seul « Retour » le fait. Vu | 1 | Toucher l'île ferme la feuille |
| Chargement | Image fixe : rien ne dit que ça avance. Vu. Durée sur son téléphone inconnue | 1 | Rien, sauf s'il s'en plaint |

La feuille du niveau n'est plus jamais ouverte : la carte d'îlot l'a remplacée. Rien à juger.

## Le geste « retour » du téléphone
| Où | Ce qu'il devrait faire |
|---|---|
| Atelier, arbre, carte d'îlot | Fermer la feuille, l'île reste |
| En jeu, fin | Revenir à l'île. En jeu, la partie en cours est perdue |
| Chargement | Rien |
| Île, rien d'ouvert | Quitter, comme aujourd'hui |

**Supposé** : ce qu'il fait aujourd'hui, et qu'une page web puisse l'attraper sur ses deux téléphones (piste : `history.pushState`). La page du site autour du jeu, hors de nos droits, peut le gêner. À essayer avant de coder le reste.

## Ce qui s'enlève
- La roue de l'île et sa pastille.
- Le trou à gauche du chrono.
- Neuf tailles de lettres.
- La phrase sous le titre de l'atelier : une description, ce que l'utilisateur refuse. À « textes ».
- `feuille_niveau`, jamais ouverte (développeur, après vérification).
- Déjà décidé : « Le jardin » dans « Jouer » et « Un appui pour passer ».

## À garder
Le milieu de l'écran vide en jeu. La fin : le temps en grand, « Recommencer » en un appui et sourd 0,6 s. Le jaune sous le doigt. Les chiffres qui ne tremblent pas. L'île du premier jour, avec seulement « Jouer » et le son.

## Dans l'ordre
1. Essayer le geste « retour » sur un téléphone, puis le brancher (développeur).
2. Hauts faits : tous gardés, un dit à la fin (déjà prévu après la v13).
3. Boutons : le son à gauche partout, « Recommencer » seul, « Jouer » à une seule place (artiste, développeur).
4. Police B et cinq tailles (artiste).
5. Les deux noms de l'île sur leur chose (développeur).

## Pour le chef
- **À trancher** : le geste « retour » en pleine partie. Je propose l'île, sans question : ses parties durent 20 à 40 s, et le tutoriel un peu plus pour un débutant.
- **À montrer à l'utilisateur** : B d'abord. Lui seul dit si ça ne le « chafouine » plus.
- **Supposé** : « la police des réglages » est celle de la pastille du son, seul réglage du jeu publié.
- **Pas vérifié** : la police dans Godot. Mes images sont dessinées par-dessus de vraies photos du jeu (`espace/ux/ecrans.py`).
- **Aileron est plus large** : dans la liste des hauts faits, « Finir Le jardin en moins d'une minute » prend 296 sur environ 304. L'artiste doit revoir les phrases longues.
