# Connexion, amis, records à trois listes (M171)

**Prêt à lui montrer. Rien n'est codé.** Croquis posés sur le vrai jeu, avec sa police et ses Uravi. Les noms, les codes et les mots sont des exemples ; « textes » les reprendra.

**Téléphone debout, 360x614, à la vraie taille**

![360x614](comptes_amis_360.jpg)

**Son écran, 932x476, réduit aux trois quarts**

![932x476](comptes_amis_932.jpg)

Dans l'ordre, ligne par ligne : la connexion ; le nom, une seule fois ; la carte sans aucun record ; l'île avec les trois petites boules ; aucun ami ; ajouter par code ; code inconnu ; la liste ; puis la carte du niveau : toi, amis, monde, et sans aucun ami.

## Trois questions pour lui
1. **Quand on entre ton code, est-on amis tout de suite, ou dois-tu accepter ?** Conseil : tout de suite. Donner son code, c'est déjà dire oui.
2. **Quel nom voient les autres ?** Conseil : un nom qu'on choisit à la première connexion. Jamais celui de Google : la liste « Monde » le montrerait à tous.
3. **La date, seulement pour tes records, ou aussi pour les amis et le monde ?** Conseil : seulement pour les tiens, là où il n'y a pas de nom à écrire.

## Ce que je choisis, et pourquoi
- **Trois petites boules, toujours trois**, même avec 600 amis. Elles arrivent avec l'atelier et le livre. Leur nom part au premier appui, comme les deux autres.
- **« Jouer » ne bouge pas** : même place sur l'île, sur la carte vide et sur la carte pleine. Deux appuis au même endroit lancent la partie. La carte grandit vers le haut, de 104 à 240.
- **Trois lignes, pas la liste entière** : le premier, celui juste devant toi, toi. Si tu es dans les trois premiers : 1, 2, 3. La carte garde sa taille avec 5 amis ou 1 204 joueurs. L'autre forme, une longue liste qui défile, cacherait l'île.
- **La carte s'ouvre sur « Toi »** : on ne se compare aux autres que si on le demande.
- **Aucun record** : la carte d'aujourd'hui, sans les listes.
- **La connexion prend la place de « Jouer »** : un bouton, aucune phrase.

## Mesures (unités du jeu, 390 de large)
| Chose | Mesure |
|---|---|
| Petites boules | rayons 0,50, 0,42 et 0,36 m, autour de (2,95 ; 1,20) sur l'île ; zone d'appui de 64 au moins |
| Feuille des amis | « Ton code » 20, le code 36, bande de 36, lignes de 52, image de 36 |
| Champ | 64 de haut, 56 couché ; lettres 36 ; bord de 2, de 4 après une erreur |
| Erreur | 17, sous le champ, avec une croix ; la saisie reste ; elle part à la première lettre tapée |
| Onglets | 114 x 48 chacun ; trait de 4 sous celui qui est ouvert |
| Lignes de la carte | 31 de haut, image de 26, lettres 17 ; ta ligne sur une bande claire |

Clavier **supposé** : 44 % de la hauteur debout, 48 % couché. Le champ, l'erreur et les boutons restent au-dessus dans les deux tailles.

## Les autres états, pas dessinés
- **« C'est ton code », « Déjà ton ami »** : à la place de « Aucun joueur avec ce code ». Ami trouvé : retour à la liste, il y est.
- **Ça charge, pas de réseau** : une ligne à la place des noms, jamais « Personne » pendant que ça charge. « Toi » et « Jouer » marchent toujours.
- **Un ami sans temps** n'est pas dans la liste du niveau. **Pas de temps à toi, mais tes amis en ont** : la carte pleine, ouverte sur « Amis ».
- **Déjà connecté** : on arrive droit sur l'île, « Jouer » est là.

## Pour le développeur et l'artiste
- Le champ doit être un vrai champ de la page, sinon le clavier du téléphone risque de ne pas s'ouvrir (**supposé**). Coller, minuscules, espaces et tirets acceptés. Code sans voyelles ni chiffres, pour ne confondre aucun signe.
- Google impose son dessin de bouton : « G » en couleurs sur blanc, et ses propres couleurs de fond ([règles](https://developers.google.com/identity/branding-guidelines)). Le bouton nuit du croquis ne les suit pas toutes : à ajuster. La connexion se fait hors du cadre du jeu (`docs/developpeur/multijoueur.md`).
- Un record ne garde aujourd'hui que le temps et le jour : il faut aussi garder **l'Uravi utilisé**. Les anciens n'en ont pas : ligne sans image.
- L'image des Uravi dans les listes est une image toute faite, jamais une scène 3D ouverte à ce moment-là.
- Les onglets et « Ajouter un ami » prennent le doigt en plus de « Jouer » ; le reste de la carte le laisse passer.
- Deux touffes de fleurs à déplacer, à (2,6 ; 1,0) et (3,3 ; 1,7) : elles cachent les boules.
- Charte à compléter : l'image d'un Uravi dans une liste, qu'il a demandée, et les onglets.

## Limites
- **Vu** sur images seulement, dans les deux tailles ; rien n'a été essayé au doigt.
- Debout, la carte pleine cache le bas des petites boules. La bille sur l'îlot reste visible.
- Copier son code et retirer un ami : pas demandés, pas dessinés. Il faudra sans doute les deux.
- Refaire les images, 1 min : `python -m outils.pc sh espace/ux/amis.sh /tmp/m171`, puis `python3 -I espace/ux/amis_planche.py /tmp/m171 docs/ux/comptes_amis`.
