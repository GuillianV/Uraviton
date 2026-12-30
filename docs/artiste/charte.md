# La charte

Une page, tenue par l'artiste. Elle dit ce qui rend le jeu reconnaissable. Si `style.md`, `menu.md` ou `ecrans_et_sons.md` la contredit, c'est elle qui compte.

**[La planche](planche.jpg)** montre une seule variante de chaque chose, à la taille de son téléphone : le monde en haut, les écrans en bas. L'utilisateur la valide une fois ; ensuite rien de visible ne s'en écarte sans son accord.

## Les règles
1. **Le monde est en relief** : île, objets, Uravi, livre, mât, nuages. Mêmes matières, même lumière.
2. **Les écrans sont à plat** : boutons, listes, icônes, chiffres.
3. **On ne mélange jamais.** Pas d'icône plate sur un objet du monde, pas d'objet en relief comme décor d'un écran. Seule exception : l'image d'un Uravi quand on le gagne ou qu'on le choisit, car c'est lui qu'on montre.
4. **Le vide d'un objet ou d'un écran a le droit de rester vide.** L'île, elle, est remplie.
5. **On ne montre que ce qui existe dans le jeu**, et ça se comprend sans phrase.
6. **Le rouge est à l'Uravi rouge**, le drapeau jaune à étoile bleue est à l'arrivée. Pas d'autre étoile, sauf dans l'icône de ce drapeau.

## Les écrans : un choix, un rôle (unités du jeu, 390 de large)
| Chose | Le seul choix | Son rôle |
|---|---|---|
| Papier | crème, bord nuit de 2, arrondi 26 ; une feuille du bas n'arrondit que le haut | feuille, carte, annonce de fin, bulle du rail |
| Bouton plein | nuit, 64 de haut, un mot en 28, sans icône | l'action de l'écran, une seule, en bas : « Jouer » ou « Recommencer » |
| Bouton rond | crème, 52, une icône ; seul « Retour » garde son mot dessous | tout le reste : son, recommencer en jeu, retour |
| « Retour » | la flèche, partout | revenir d'où l'on vient ; l'icône de l'île s'en va |
| Son | le haut-parleur, en haut à gauche ; coupé, une croix | la roue et la pastille s'en vont |
| Icônes | trait de 3,5, bouts ronds | les boutons ; l'anneau de l'Uravi choisi a le même trait |
| Hauts faits | les 16 dessins validés, coche crème sur vert | la même image dans la liste, le détail et la fin |
| Lettres | 56 temps de fin ; 36 chrono et record ; 28 titre et action ; 20 groupe, temps et haut fait seul ; 17 le reste | aucune autre taille |
| Mots sur l'image | crème, contour nuit | chrono, noms des lieux ; pas de bulle |

| Couleur | Son seul rôle |
|---|---|
| Nuit `0d1f38` | lettres, traits, et le bouton de l'action ; plus jamais un panneau |
| Crème `f7edd6` | papier, et lettres sur le sombre ; remplace le blanc |
| Jaune `f2b71f` | ce que tu touches, et ce que tu as gagné (haut fait, premier rang) |
| Sable `d9c9a3` | ce qui range : bande de groupe, lignes, rangs 2 et 3 ; le seul sable |
| Vert `1f8a3b` | la coche, rien d'autre |

**Police : à choisir** sur [polices.jpg](polices.jpg). A et B : Aileron ; C : Kingsbridge. La planche est écrite en B.

## Pas encore ainsi dans le jeu
Tout ce tableau, sauf les couleurs nuit, crème et jaune. Aussi : les nuages plats du ciel (`ciel.gdshader`), à remplacer par ceux en relief. Refaire les deux images : `espace/artiste/charte.py`.
