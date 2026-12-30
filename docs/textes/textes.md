# Tous les textes du jeu

Les textes sont dans `jeu/textes/textes.json` : une clé, un texte. Le code ne le lit pas encore ; tant que ce n'est pas branché, le jeu montre les anciens. Relevé sur la base 738a6eb, avant M096.

## À enlever de l'écran
Aucune clé dans le fichier : le texte s'en va du code.

| Écran | Texte enlevé | Pourquoi | Où |
|---|---|---|---|
| Île, bouton « Jouer » | Le jardin (à droite) | un seul niveau, et la carte le nomme juste après | `accueil_boutons.gd`, `side_text` |
| Île, premier jour | Ici, ton atelier / après une arrivée ; Tes hauts faits | M096 | `noms_lieux.gd` |
| Île | Touche un îlot pour y jouer | « Jouer » y mène | `noms_lieux.gd`, la bulle entière |
| Île, l'Uravi roule vers l'îlot | Un appui pour passer | le trajet dure 0,5 à 1,9 s ; l'appui marche toujours | `accueil_boutons.gd` |
| Carte du niveau | Pas encore de temps. | pas de temps écrit, on le voit | `carte_niveau.gd` |
| Atelier | Seul le look change : tes Uravis roulent pareil. | on le voit en jouant | `feuille_atelier.gd` |
| Hauts faits | Rien pour l’instant. / Ils se découvrent en jouant. | la première arrivée donne un haut fait : la feuille ne peut être vide qu'au premier jour | `feuille_arbre.gd` |
| Chargement | Le jardin | on vient de le lire sur la carte | `chargement.gd` |
| Arrivée | Ton premier temps | le temps est écrit en grand | `feuille_fin.gd` |
| Arrivée, même dixième que le record | de justesse | ne donne pas l'écart ; « Nouveau record » reste seul | `feuille_fin.gd` |
| Arrivée | Niveau suivant | jamais affiché, il n'y a qu'un niveau | `feuille_fin.gd` |
| Grande feuille du niveau | tous, dates comprises | la carte l'a remplacée, le jeu ne l'ouvre plus | `feuille_niveau.gd` et `.tscn` |

## Ce qui reste

| Écran | Clé | Ancien | Nouveau |
|---|---|---|---|
| Île, carte | `play` | Jouer | *pareil* |
| Île, roue | `sound` | Son / Son coupé | **Son** (le haut-parleur barré dit « coupé ») |
| Île, atelier construit | `place_workshop` | Ton atelier | **Choisir ton Uravi** |
| Île, arbre poussé | `place_tree` | Tes hauts faits | *pareil* |
| Feuilles | `back` | Retour | *pareil* |
| Carte | `level_garden` | Le jardin | *pareil* |
| Chargement | `loading` | Un instant… | **Chargement** (à la place du titre) |
| Atelier, bouton | `ball_choose` | Choisir cet Uravi | **Choisir** |
| Atelier, Uravi déjà pris | `ball_chosen` | C’est ton Uravi ! | **Choisi** |
| Atelier, titre | `ball_red` `ball_yellow` `ball_blue` `ball_watermelon` `ball_beach` `ball_agate` `ball_pebble` | Rouge, Jaune, Bleu, Pastèque, Ballon de plage, Agate, Galet | *pareil* |
| Hauts faits, titre | `feats_title` | Tes hauts faits | *pareil* |
| `arrivee` | `feat_first_finish` | Finir un niveau | *pareil* |
| `minute` | `feat_garden_minute` | Finir Le jardin en moins d’une minute | *pareil* |
| `sans_chute` | `feat_garden_no_fall` | Finir Le jardin sans tomber | *pareil* |
| `mat_en_vol` | `feat_mast_in_air` | Toucher un mât en plein saut | **Toucher le mât d’arrivée en plein saut** |
| `mur` | `feat_over_wall` | Passer par-dessus un mur | **Sauter un mur et retomber sur le chemin** (sinon il n'est pas compté) |
| `grand_vol` | `feat_long_jump` | Voler plus de 40 mètres | **Faire un saut de plus de 40 mètres** |
| Arrivée | `restart` | Recommencer | *pareil* |
| Arrivée, record pas battu | `finish_record` | Ton record, puis le temps | *pareil* |
| Arrivée, record battu | `finish_new_record` | Nouveau record | *pareil* |
| Arrivée, record battu | `finish_better_by` | 0,6 s de mieux | *pareil* ; `{seconds}` reçoit « 0,6 » |

En partie : aucun mot, le chrono et deux icônes. Pas publiés, pas revus : le panneau de réglages et les textes du robot.

## Banc d'essai
| Moment | Clé | Texte |
|---|---|---|
| avant et pendant | `bench_hold` | Garde un doigt posé sur l’écran pendant 2 minutes. L’Uravi roule tout seul. |
| à la fin | `bench_done` | Fini, tu peux lever le doigt. |

Les trois versions de la première :
1. « Garde un doigt posé sur l’écran pendant 2 minutes. L’Uravi roule tout seul. » **Gardée** : elle dit quoi faire, combien de temps, et qu'il n'y a rien à piloter.
2. « Ne lève pas le doigt pendant 2 minutes. » Plus courte, mais on essaie de piloter.
3. « Test de 2 minutes : un doigt sur l’écran, sans bouger. » On ne sait pas pourquoi le jeu avance.

## Pour brancher
- `espace/textes/branchement_essai.patch` : l'essai qui a servi aux images, sur une copie. À reprendre ou non.
- Les textes sont écrits en entier : plus besoin de `mot.gd`, sauf si on veut garder le mot changeable.
- Carte sans temps : le nom seul en haut laisse un vide ; dans l'essai il est au milieu de la hauteur, à côté de « Jouer ».
- Essais qui attendent « Ton premier temps » : `jeu/tests/accueil.gd`, `jeu/essais/menu.py`, `espace/developpeur/navigateur_partie.py`, `espace/artiste/vitrines/menu.gd` (aussi « de justesse »).

## Regardé
Copie du jeu avec les nouveaux textes, 360x640 et 932x516 : île, carte, atelier, hauts faits, chargement, arrivée. Rien de coupé. Pas regardés à leur place : `finish_record`, inchangé, et les deux phrases du banc, dont la page n'existe pas encore.
Défaut déjà là avant : « Tes hauts faits » se pose à côté du petit arbre de l'îlot, pas du grand arbre qu'il nomme.
