# Le tutoriel : second passage du juge

Niveau jugé : `jeu/niveaux/tutoriel.json`, envoi fb984b5, avec son décor et les clôtures abaissées (17060cb).

**Verdict : prêt à être joué par l'utilisateur.** Le trou jaune, seule raison du « à revoir » au premier passage, s'annonce maintenant à temps. Aucun étage n'échoue. Trois réserves attendent son avis. S'il est amusant, lui seul le dira.

![Le robot habitué va vers le trou jaune, une image toutes les 0,5 s ; il quitte le bord vers 0:30,2](trou_jaune.png)

## Les étages

| Étage | Résultat | Ce qui le montre |
|---|---|---|
| Finissable | **passe** | Premier passage : 72 arrivées sur 72 sur la voie sûre, bille jamais coincée. Voie sûre inchangée |
| À la bonne taille | **passe**, la planche de peu | Premier passage. Le débutant du robot tombe 13 fois sur 40 à la planche |
| Lisible | **passe** | Trou jaune : tableau suivant. Petit trou : réserve 1 |
| Il enseigne | **passe**, réserve sur le freinage | Tourner, monter, passer à l'étroit et sauter viennent d'abord sans danger, puis avec du vide. Tout se mêle à la fin. Aucun texte d'aide |
| Il a un rythme | **passe**, réserve sur le détour | Temps forts : bord du vide, planche et petit trou, puis le plongeon et le grand saut à la fin. Entre eux, le détour et la montée sont calmes |
| Il surprend et laisse choisir | **passe** | Au sommet, le mât, l'île et le tremplin apparaissent ensemble. Choix : un détour entre des murs, ou un saut de 6 m |

**Le trou jaune.** Temps restant avant le bord, valeur du milieu (il faut 1 s) :

| Distance du bord | Ce que je vois | Débutant | Habitué |
|---|---|---|---|
| 24 m, au choix | la falaise d'en face, une clôture cassée de chaque côté | 3,4 s | 2,4 s |
| 17 m | la mer des deux côtés du tremplin | 2,4 s | 1,7 s |
| 9 m | la bande de vide au milieu commence | 1,2 s | 0,9 s |

Pour l'habitué, le vide du milieu arrive donc un peu tard. Ce sont la falaise, les clôtures et la mer sur les côtés qui préviennent à temps. **Je suppose** qu'une personne les comprend.

## Trois réserves, du plus utile au moins utile
Aucune n'empêche de finir ni de comprendre la partie.

1. **Le petit trou (passage 7).** On voit le vide 0,1 à 0,2 s avant, en étant dessus. Celui qui le rate doit refaire la planche. Il devrait voir ce qu'il saute, et recommencer ce saut seul. Peu fréquent : 1 chute sur 25 chez le débutant (premier passage).
2. **Le détour (passage 8), le passage le plus plat.** 10 s pour l'habitué, 17 s pour le débutant, soit un cinquième de la partie, sans geste nouveau. Il devrait être plus court à vivre : enlever plutôt qu'ajouter.
3. **Freiner.** Au demi-tour (4), rien n'y oblige : un mur peut arrêter la bille à la place du joueur (choc fort dans 3 parties sur 8 chez le débutant, 1 sur 8 chez l'habitué). Ne pas freiner coûte pour la première fois au bord du vide (6). Le joueur devrait l'avoir compris avant. Le relais est tout près.

**À savoir aussi** : on ne peut pas tomber avant le bord du vide, soit environ 20 s pour l'habitué et 32 s pour le débutant. C'est long pour quelqu'un qui connaît déjà la bille.

## Écarts avec le plan
- Raccourci « 7 s de moins » : le robot en gagne environ 4 (habitué 47 et 43 à 44 s, bon 43 et 39 s). Le débutant y perd du temps, 99 s contre 88.
- La mer des deux côtés du jaune se voit dès 17 m, et non 10 : mieux que prévu.

## Ce que je n'ai pas vérifié
- Aucune personne n'a joué ce niveau. Le robot connaît le tracé : il ne peut pas dire si un signe se comprend.
- Qu'un nouveau joueur comprenne que les deux voies mènent à l'arrivée.
- Qu'un nouveau joueur devine qu'il faut glisser le doigt : l'écran de départ ne le montre pas. L'utilisateur, lui, connaît déjà le geste.
- Les photos à l'arrêt et les temps datent d'avant les clôtures abaissées de 0,6 m. Les images en mouvement sont d'après : le trou s'y voit autant.

## Refaire les mesures
- Temps et chocs : `sh espace/juge/annonce.sh /tmp/annonce` (8 parties par joueur et par voie).
- Images en mouvement : `sh espace/juge/film.sh /tmp/film.png 28 31.5 passe=raccourci`.
- Images à l'arrêt : `sh espace/niveaux/banc/photos_telephone.sh /tmp/photos`, en changeant les mètres (raccourci 0, 8, 14, 16, 18).
- Chutes, arrivées et temps de partie : chiffres du testeur et du plan (`docs/testeur/tutoriel.md`, `docs/niveaux/tutoriel.md`), pas refaits.
