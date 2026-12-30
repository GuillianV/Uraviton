# La charte

Une page, tenue par l'artiste. Elle dit ce qui rend le jeu reconnaissable. Si `style.md`, `menu.md` ou `ecrans_et_sons.md` la contredit, c'est elle qui compte.

**[La planche](planche.jpg)** montre une seule variante de chaque chose, à la taille de son téléphone : le monde en haut, avec ce qui s'écrit dessus, puis les écrans. Un papier, un écran ; le bleu les sépare. Seul le détail d'un haut fait, à la fin, est réduit. L'utilisateur la valide une fois ; ensuite rien de visible ne s'en écarte sans son accord.

## Les règles
1. **Le monde est en relief** : île, objets, Uravi, livre, mât, nuages. Mêmes matières, même lumière.
2. **Les écrans sont à plat** : boutons, listes, icônes, chiffres.
3. **On ne mélange jamais.** Pas d'icône plate sur un objet du monde, pas d'objet en relief comme décor d'un écran. Seule exception : l'image d'un Uravi, toute faite, quand on le gagne, qu'on le choisit, ou qu'il dit qui a joué (amis, rangs).
4. **Le vide d'un objet ou d'un écran a le droit de rester vide.** L'île, elle, est remplie.
5. **On ne montre que ce qui existe dans le jeu**, et ça se comprend sans phrase.
6. **Le rouge est à l'Uravi rouge**, le drapeau jaune à étoile bleue est à l'arrivée. Pas d'autre étoile, sauf dans l'icône de ce drapeau.

## Les écrans : un choix, un rôle (unités du jeu, 390 de large)
| Chose | Le seul choix | Son rôle |
|---|---|---|
| Papier | crème, bord nuit de 2, arrondi 26 : la carte est arrondie partout, la feuille du bas en haut seulement | carte : le niveau et ses rangs, le haut fait gagné ; feuille : la fin, le choix de l'Uravi, les hauts faits, les amis, le compte |
| Bulle du rail | nuit, arrondi 26, trois noms | le niveau sous le doigt ; en crème, elle se fondrait dans la liste |
| Bouton plein | nuit, 64 de haut, bord crème de 2, un mot en 28 | l'action de l'écran, une seule : « Jouer », sans icône ; « Recommencer », avec sa boucle. |
| Bouton clair | crème, bord nuit de 2, 48 de haut, un mot en 20 | une action à côté de la principale : « Se connecter » sur la carte. « Supprimer » aussi, mais aussi grand que « Garder », qui est nuit |
| Bouton rond | crème, 52, une icône ; seul « Retour » garde son mot dessous | tout le reste : son, recommencer en jeu, retour |
| « Retour » | l'île quand on va à l'île, la flèche du détail vers la liste | une icône, une destination |
| Roue | sur l'île seulement, en haut à gauche ; ouverte, elle est nuit | ouvre « Son » et « Compte » : crème, 160 x 52, icône et mot en 17 |
| Haut-parleur | en jeu, seul en haut à gauche, le chrono juste à sa droite ; coupé, une croix | le son |
| Onglets | trois mots en 17, zones de 114 x 48, un filet sable de 1 dessous ; un trait nuit de 4 sous celui qui est ouvert | « Toi », « Amis », « Monde », sur la carte du niveau |
| Uravi dans une liste | 36 chez les amis, lignes de 52 ; 26 dans les rangs, lignes de 31, la tienne sur bande claire | qui a joué, avec quoi ; un ancien record sans Uravi : un rond vide |
| Case à cocher | 28, bord nuit de 2, de 4 si on l'oublie, arrondi 7 ; toute la ligne se touche, 60 de haut | un accord à donner ; jamais cochée d'avance |
| Mot souligné | 17, trait de 1,5, zone de 48 ; sur l'image, crème à contour nuit | ce qu'on cherche rarement : « Confidentialité », « Supprimer mon compte » |
| Icônes | trait de 3,5, bouts ronds | les boutons ; copier, crayon et coche nuit (« Copié ») à droite du code ou du pseudo ; l'anneau de l'Uravi choisi a le même trait |
| Hauts faits | les 16 dessins validés, coche crème sur vert | la même image dans la liste, le détail et la fin |
| Lettres | 56 temps de fin ; 36 chrono, record du détail, code et pseudo ; 28 titre, action, nom dans la bulle ; 20 groupe, temps, haut fait seul, « Choisi » ; 17 le reste | aucune autre taille |
| Mots sur l'image | crème, contour nuit | chrono, noms des lieux ; pas de bulle |

| Couleur | Son seul rôle |
|---|---|
| Nuit `0d1f38` | lettres, traits, et le bouton de l'action ; plus jamais un panneau, sauf la bulle du rail |
| Crème `f7edd6` | papier, et lettres sur le sombre ; remplace le blanc |
| Jaune `f2b71f` | ce que tu touches, et ce que tu as gagné (haut fait, premier rang) |
| Sable `d9c9a3` | ce qui range : rangs 2 et 3, rail, noms voisins dans la bulle. Clair `e6d8b6` : bande de groupe et traits fins de 1. Foncé `91876d` : les points du rail |
| Vert `1f8a3b` | la coche d'un haut fait, rien d'autre |

**Seule exception à la police et aux couleurs** : le bouton de Google, dont Google fixe le dessin (`docs/ux/comptes_amis.md`). Il n'est pas sur la planche.

**Police : à choisir** sur [polices.jpg](polices.jpg). A et B : Aileron ; C : Kingsbridge. La planche est écrite en B.

## Pas encore ainsi dans le jeu
Tout ce tableau, sauf les couleurs nuit, crème et jaune, la boucle de « Recommencer », l'île de « Retour » et la roue, qui n'ouvre encore que « Son ». Comptes et amis ne se voient pas encore : les trois onglets et « Compte » sont dans le jeu, cachés ; leurs quatre icônes sont prêtes (`jeu/art/icones/`), et les trois petites boules de l'île aussi, cachées, donc absentes de la planche. Sur la planche, les niveaux de la liste (« La forêt »…) et ses phrases sont les exemples déjà validés : seul « Le jardin » existe. Aussi : les nuages plats du ciel (`ciel.gdshader`), à remplacer par ceux en relief. Refaire les deux images : `espace/artiste/charte.py`.
