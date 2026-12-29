# Essayer de casser le menu avant la v8

**Rien n'empêche plus de publier la v8.** Le seul blocage trouvé, les appuis sur les boutons absents des enregistrements (demande D006), est corrigé (60e0a0f) et revérifié. Pour le joueur, aucun défaut trouvé : jamais bloqué, jamais deux niveaux à la fois, conduite de la v7. Restent deux défauts de la relecture, qui peuvent attendre.

Mesuré dans un Chromium de téléphone en 390x665, sur 75a7261, puis refait sur 60e0a0f sauf mention contraire. Pas essayé : un vrai téléphone, Safari, la fluidité.

![Île, niveau, fin, île grandie, atelier, fin avec la boule jaune](menu/parcours.jpg)

## Empêchait de publier, corrigé
**1. Une session v8 relue restait sur l'île.** Les boutons prenaient l'appui avant que le Journal le voie. Une session de 19 s, avec trois départs et deux arrivées, n'en montrait aucun. Avec la correction, une nouvelle session passe l'île, la feuille, le niveau et le retour ; les trois départs relus tombent au même moment (4,7, 11,0 et 20,5 s). Les sessions v4 à v7 gardent le défaut : leurs « Recommencer » n'ont pas été enregistrés.

![En haut, avant la correction : la relecture reste sur l'île. En bas, une session faite après](menu/relecture.jpg)

## Peut attendre (relecture seulement, rien pour le joueur)
**2. Dès la deuxième partie d'une session, la feuille de fin cache la partie relue.** Vu après « Recommencer » (arrivée relue à 11,1 s, la vraie à 13,4 s) et après « Retour » puis « Jouer » (20,6 s, alors que cette partie n'était pas finie). On lit « 0:00,0 ». D'après le code, la relecture tient encore la bille au mât, à sa dernière place notée, quand la partie commence. Les lignes du Journal d'origine restent justes : lire les temps là, pas dans le film.

**3. Le film sort toujours en 390x844**, même pour une partie en 390x665 : boutons coupés sur les côtés. `window_height_override=844` dans `project.godot` l'emporte sur la taille demandée. Avec 665 à la place, l'image est juste.

## Ce qui a été essayé
| Question | Essai | Résultat |
|---|---|---|
| Tour complet, vrai Le jardin | île, Jouer, mât, Recommencer, mât, Retour, île grandie, boule jaune, rejouer, mât (robot « rapide », graines 1, 5, 6) | trois arrivées, 25,92, 28,49 et 26,48 s ; temps gardés, boule jaune en jeu ; Journal : 3 départs, 3 réussites, 2 chutes, 10 lignes d'images |
| Joueur impatient | 25 appuis à la même place, Retour aussitôt 12 fois, recommencer 10 fois, glisser sur un bouton, deux doigts, deux boutons ensemble, écran couché, page arrêtée 4 s | jamais bloqué, au plus un niveau et une bille |
| Appuis au hasard | 3 graines, 40 s chacune, 35 à 53 gestes | jamais bloqué |
| Mémoire occupée | 7 allers-retours | stable du 4e au 7e : 64 nœuds, tas de 136,4 Mo, images 69,7 Mo |
| Avant la première poussée | appui long sur « Jouer », autre doigt posé pendant l'ouverture | chrono 0, vitesse 0 |
| Conduite, robot | 3 joueurs, 6 graines, v7 et v8 (75a7261 seulement) | sorties identiques |
| Conduite, ses vrais gestes | 4 sessions, niveau ouvert directement, v7 et v8 ; après la correction, 12 s de 3 sessions | trajets identiques, à l'octet près |
| Conduite, en passant par l'île | les mêmes ; après la correction, 12 s de 3 sessions, « Recommencer » compris : moins de 0,1 mm | 3 sessions : 0,0001 mm d'écart au plus ; la 4e, longue de 120 s, finit par s'écarter, cause non cherchée |

**À savoir** (75a7261). Après « Retour » puis « Jouer », les mêmes gestes donnent 0 à 3,6 mm d'écart à 3 s, et 1 m entre 8 et 14 s. Cause non trouvée. C'est moins que l'effet d'un geste fait 8 ms plus tard en v7 (0 à 153 mm à 3 s), et les réglages de conduite sont les mêmes.

## Refaire
```
xvfb-run -a -s "-screen 0 1600x1600x24" python jeu/essais/menu.py /tmp/menu              # tout ; ou un nom : parcours, allers, doigts, singe1...
python jeu/essais/menu.py /tmp/menu relire                                             # sous xvfb-run aussi : la session courte
python jeu/essais/relire_menu.py /tmp/menu/relire.jsonl /tmp/relu                      # les « debut » joués et relus doivent être aux mêmes moments (arrivées en trop : défaut 2)
godot --headless --path jeu --fixed-fps 60 res://essais/memes_gestes.tscn -- session=2b0cbd8e7975c99f par=ile sortie=/tmp/a.bin
```
