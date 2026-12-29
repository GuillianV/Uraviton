# Essayer de casser le menu avant la v8

**Un seul défaut empêche de publier, et le joueur ne le voit pas : les appuis sur les boutons ne sont pas enregistrés.** Une partie v8 ne pourrait donc pas être revue. Demande D006, correction en cours (M066). À part cela, rien trouvé : jamais bloqué, jamais deux niveaux à la fois, conduite de la v7.

Mesuré sur 75a7261, dans un Chromium de téléphone en 390x665. Pas essayé : un vrai téléphone, Safari, la fluidité.

![Île, niveau, fin, île grandie, atelier, fin avec la boule jaune](menu/parcours.jpg)

## Empêche de publier
**1. Une session v8 relue reste sur l'île.** Session de 19 s, trois départs, deux arrivées : la relecture n'en montre aucun. Les boutons prennent l'appui avant que le Journal le voie : 15 appuis notés sur 21. Une session enregistrée ainsi est perdue pour la relecture. Le défaut existait déjà en v4 et v6 pour « Recommencer » ; il devient bloquant parce que tout commence maintenant par un bouton. Les réussites, chutes, départs, abandons et images sont, eux, bien notés.

Essayé dans une copie, avec le Journal branché sur la fenêtre : la relecture passe l'île, la feuille, le niveau et le retour.

![En haut, la v8 d'aujourd'hui relue ; en bas, avec les appuis notés](menu/relecture.jpg)

## Peut attendre (relecture seulement, rien pour le joueur)
**2. Après « Recommencer », la partie relue est cachée par la feuille de fin.** Une fausse arrivée à 10,4 s, la vraie est à 11,9 s ; on lit « 0:00,0, Nouveau record ». D'après le code, la relecture tient encore la bille au mât, à sa dernière place notée, quand la partie recommence. Les lignes du Journal d'origine restent justes : lire les temps là, pas dans le film.

**3. Le film sort toujours en 390x844**, même pour une partie en 390x665 : boutons coupés sur les côtés (images du bas). `window_height_override=844` dans `project.godot` l'emporte sur la taille demandée. Avec 665 à la place, l'image est juste.

## Ce qui a été essayé
| Question | Essai | Résultat |
|---|---|---|
| Tour complet, vrai Le jardin | île, Jouer, mât, Recommencer, mât, Retour, île grandie, boule jaune, rejouer, mât (robot « rapide », graines 1, 5, 6) | trois arrivées, 23,83, 24,58 et 26,69 s ; temps gardés, boule jaune en jeu |
| Joueur impatient | 25 appuis à la même place, Retour aussitôt 12 fois, recommencer 10 fois, glisser sur un bouton, deux doigts, deux boutons ensemble, écran couché, page arrêtée 4 s | jamais bloqué, au plus un niveau et une bille |
| Appuis au hasard | 3 graines, 40 s chacune, 35 à 53 gestes | jamais bloqué |
| Mémoire occupée | 7 allers-retours | stable du 4e au 7e : 64 nœuds, tas de 136,4 Mo, images 69,7 Mo |
| Avant la première poussée | appui long sur « Jouer », autre doigt posé pendant l'ouverture | chrono 0, vitesse 0 |
| Conduite, robot | 3 joueurs, 6 graines, v7 et v8 | sorties identiques |
| Conduite, ses vrais gestes | 4 sessions, niveau ouvert directement, v7 et v8 | trajets identiques, à l'octet près |
| Conduite, en passant par l'île | les mêmes, v8 | 3 sessions : 0,0001 mm d'écart au plus ; la 4e, longue de 120 s, finit par s'écarter, cause non cherchée |

**À savoir.** Après « Retour » puis « Jouer », les mêmes gestes donnent 0 à 3,6 mm d'écart à 3 s, et 1 m entre 8 et 14 s. Cause non trouvée. C'est moins que l'effet d'un geste fait 8 ms plus tard en v7 (0 à 153 mm à 3 s), et les réglages de conduite sont les mêmes.

## Refaire
```
xvfb-run -a -s "-screen 0 1600x1600x24" python jeu/essais/menu.py /tmp/menu              # tout ; ou un nom : parcours, allers, doigts, singe1...
python jeu/essais/menu.py /tmp/menu relire                                             # sous xvfb-run aussi : la session courte
python jeu/essais/relire_menu.py /tmp/menu/relire.jsonl /tmp/relu                      # « joué » et « relu » doivent donner les mêmes moments
godot --headless --path jeu --fixed-fps 60 res://essais/memes_gestes.tscn -- session=2b0cbd8e7975c99f par=ile sortie=/tmp/a.bin
```
