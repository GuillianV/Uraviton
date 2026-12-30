# La liste et le détail des hauts faits (M157)

**Verdict : PRÊTE pour la v15.** Rien ne bloque.

Jugé en 360x614, à côté des images validées (`docs/artiste/hauts_faits/a_montrer.jpg`), et essayé une fois au doigt simulé dans le vrai jeu. Aucun joueur observé, pas de vrai téléphone.

![Modèle liste, jeu liste, modèle détail, jeu détail, jeu ancien haut fait, jeu ligne sous le doigt](liste/cote_a_cote.jpg)

De gauche à droite : modèle et jeu pour la liste ; modèle et jeu pour le détail ; un haut fait gagné avant cette version ; une ligne sous le doigt.

## Qu'est-ce qui détonne ?
**Une seule chose, légère : dans la liste, le haut du livre touche le bord de l'écran** (vu). Le modèle montrait l'île sans le livre. Le reste suit le modèle : papier, titre, bandes, traits, icônes, coches, « Retour ». Les écrans sont à plat, le monde en relief ; seul l'Uravi gagné est en relief sur le papier, comme la charte le permet.

## Le trajet, essayé dans le jeu
| Geste | Ce qui se passe (vu) |
|---|---|
| Toucher le livre | la liste s'ouvre, les six hauts faits tiennent sans défiler |
| Tenir une ligne | elle devient jaune ; le détail s'ouvre au relâchement |
| « Retour » (flèche) | la liste revient |
| Toucher un ancien haut fait | son nom et son Uravi ; le niveau et la date, inconnus, ne sont pas écrits |
| « Retour », puis « Retour » (île) | la liste, puis l'île, avec « Jouer » |

« Retour » reste exactement à la même place dans la liste et le détail : 83 x 80 px. Une ligne fait 48 px de haut.

## Corrections
**Bloquant** : aucune.

**Pas bloquant**
1. Développeur, gravité 1 (détail) : dans la liste, reculer ou baisser un peu le livre, pour voir un peu de mer au-dessus. À faire seulement si on retouche cette caméra.

## Pas vérifié
- La même ligne retrouvée au retour quand la liste défile : avec six hauts faits, elle ne défile pas. Le code garde la place (lu, pas essayé). À essayer quand la liste dépassera l'écran.
- La barre de droite au doigt : elle n'apparaît qu'à partir de cinq niveaux, donc pas dans la v15. Regardée sur l'image d'essai seulement.
- Le détail des quatre autres hauts faits, dont la phrase la plus longue.
- Les mots : c'est « textes » qui les relit.
