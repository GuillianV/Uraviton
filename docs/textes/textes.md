# Tous les textes du jeu

Les textes sont dans `jeu/textes/textes.json` : une clé, un texte. Le code le lit depuis M134 (669d9df).

Comptes, amis et classement (M183) : `page_connexion.md` pour la page web, `jeu/textes/amis.json` pour le jeu, `confidentialite.md` pour la page de confidentialité. Rien n'est encore affiché.

## À enlever de l'écran
Aucune clé dans le fichier : le texte s'en va du code.

| Écran | Texte enlevé | Pourquoi | Où |
|---|---|---|---|
| Île, bouton « Jouer » | Le jardin (à droite) | un seul niveau, et la carte le nomme juste après | `accueil_boutons.gd`, `side_text` |
| Île, premier jour | Ici, ton atelier / après une arrivée ; Tes hauts faits | M096 | déjà fait |
| Île | Touche un îlot pour y jouer | « Jouer » y mène | déjà fait, M096 |
| Île, l'Uravi roule vers l'îlot | Un appui pour passer | le trajet dure 0,5 à 1,9 s ; l'appui marche toujours | `accueil_boutons.gd` |
| Carte du niveau | Pas encore de temps. | pas de temps écrit, on le voit | déjà fait, M096 |
| Atelier | Seul le look change : tes Uravis roulent pareil. | on le voit en jouant | `feuille_atelier.gd` |
| Hauts faits | Rien pour l’instant. / Ils se découvrent en jouant. | la première arrivée donne un haut fait : et au premier jour l'arbre n'ouvre rien (M096) : la feuille n'est plus jamais vide | déjà fait, feuille supprimée (M154) |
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
| Île, livre (la clé date de l'arbre) | `place_tree` | Tes hauts faits | *pareil* |
| Feuilles | `back` | Retour | *pareil* |
| Carte | `level_garden` | Le jardin | *pareil* |
| Chargement | `loading` | Un instant… | **Chargement** (à la place du titre) |
| Atelier, bouton | `ball_choose` | Choisir cet Uravi | **Choisir** |
| Atelier, Uravi déjà pris | `ball_chosen` | C’est ton Uravi ! | **Choisi** |
| Atelier, titre | `ball_red` `ball_yellow` `ball_blue` `ball_watermelon` `ball_beach` `ball_agate` `ball_pebble` | Rouge, Jaune, Bleu, Pastèque, Ballon de plage, Agate, Galet | *pareil* |
| Hauts faits, titre de la liste | `feats_title` | Tes hauts faits | *pareil* |
| Liste, titre du groupe commun | `group_anywhere` | | **N’importe quel niveau** |
| Détail, avec le temps (`minute` seulement) | `detail_best` | | **Ton record** |
| Détail, avec l'image de l'Uravi | `detail_ball` | Uravi débloqué | **Uravi déverrouillé** (M164 : le mot de la carte de fin) |
| Carte de fin, au-dessus de chaque titre | `card_unlocked` | | **Déverrouillé** (M164, son mot). **Pas encore dans `textes.json`** : le test `textes` refuse une clé que le code ne lit pas. La ligne `"card_unlocked": "Déverrouillé",` s'ajoute avec le code |
| Détail, le jour | `day_today` `day_yesterday` | | **Aujourd’hui**, **Hier** |
| Détail, un autre jour | `day_first`, `month_1` à `month_12` | | **28 décembre**, **1er décembre**, et l'année si ce n'est pas celle-ci |
| `arrivee` | `feat_first_finish` | Finir un niveau | *pareil* |
| `minute` | `feat_garden_minute` | Finir Le jardin en moins d’une minute | **Finir en moins d’une minute** (M154) |
| `sans_chute` | `feat_garden_no_fall` | Finir Le jardin sans tomber | **Finir sans tomber** (M154) |
| `mat_en_vol` | `feat_mast_in_air` | Toucher le mât d’arrivée en plein saut | **Toucher le mât en plein saut** (M164 : il n'y a qu'un mât) |
| `mur` | `feat_over_wall` | Sauter un mur et retomber sur le chemin | **Sauter un mur sans tomber** (M164 : retomber hors du chemin est une chute, donc la même règle) |
| `grand_vol` | `feat_long_jump` | Faire un saut de plus de 40 mètres | **Faire un saut de 40 mètres** (M164) |
| Arrivée | `restart` | Recommencer | *pareil* |
| Arrivée, record pas battu | `finish_record` | Ton record, puis le temps | *pareil* |
| Arrivée, record battu | `finish_new_record` | Nouveau record | *pareil* |
| Arrivée, record battu | `finish_better_by` | 0,6 s de mieux | *pareil* ; `{seconds}` reçoit « 0,6 » |

Les six phrases se lisent à trois endroits : la liste, le détail et la carte de fin. Les deux du jardin ne le nomment plus : dans la liste et le détail, son nom est à côté ; sur la carte de fin, on vient de le finir.
`\u00a0` dans `textes.json` est une espace insécable : elle choisit où la phrase se coupe en deux lignes (« Faire un saut / de 40 mètres »). À garder. Avec la carte de `docs/ux/cartes_fin.md`, un titre trop long se coupe ainsi : « Faire un saut / de 40 mètres », « Toucher le mât / en plein saut », « Sauter un mur / sans tomber ».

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

## Regardé
M164, 360x614 : la liste, le détail de `minute`, les six titres sur la carte de fin. « Déverrouillé » et les six titres vus sur le croquis de « ux » (M163), en 360x614 et 932x476, pas dans le jeu.
M158, 360x614 : la liste, le détail de `minute`, `mur` et `grand_vol`, la carte de fin des six. Rien de coupé. Pas vus à l'écran : « Hier » et les dates.
M144, sur `docs/developpeur/textes/` (360x614, 390x844, 932x516) : île, carte, atelier, hauts faits, chargement, arrivée. Rien de coupé, « Tes hauts faits » est sur le grand arbre.
Pas sur ces images : `sound`, `ball_choose`, quatre hauts faits et les noms des six autres Uravis. Largeur calculée avec la police : le haut fait le plus long fait 285 sur 304.
Pas encore lues par le jeu : `bench_hold` et `bench_done`.
