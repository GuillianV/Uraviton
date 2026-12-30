# Ce que le jeu retient, et les succès (M052)

**Branché depuis M061** : l'accueil crée la mémoire et la donne à la partie. `principal.tscn` ouverte seule (tests, robot) ne garde rien. Aucun succès n'est annoncé avant d'être réussi. Pour un invité, rien n'est envoyé ; avec un compte, le jeu parle à la page qui l'entoure, et à elle seule (« Le compte », plus bas).

## Pour l'accueil et les feuilles
```gdscript
var memory := GameMemory.new()                 # lit ce que le téléphone a gardé
memory.best_times(1)                           # [{"time_s": 20.02, "day": "2026-12-29", "ball": "jaune"}, ...], 3 au plus, le plus rapide d'abord ; pas de "ball" pour un temps d'avant M180
memory.balls                                   # ["rouge", "jaune"], celles que le joueur a
memory.ball_id                                 # "rouge"
memory.choose_ball("jaune")                    # sans effet si le joueur ne l'a pas
memory.feats                                   # ["arrivee"], dans l'ordre où il les a eus
memory.feat_info("arrivee")                     # {"level": 1, "day": "2026-12-30"} ; {} si inconnu, comme pour ceux d'avant M152
memory.stage                                   # 0 le premier jour, 1 après une première arrivée
memory.touch_place("atelier")                  # puis is_touched("atelier") : le nom du lieu ne s'affiche plus

var game := load("res://principal.tscn").instantiate()
game.level_path = "res://niveaux/tutoriel.json"
game.memory = memory                           # avant add_child
add_child(game)
```
À l'arrivée, `add_finish(niveau, temps, uravi, hauts_faits)` garde tout en une seule écriture.
**Deux onglets** : avant chaque changement, la mémoire ajoute ce que le fichier a de plus. Au navigateur, chaque onglet a sa copie des fichiers, relue quand le joueur revient dessus (`FILES_CODE` de `page_compte.gd`). Un fichier disparu a été retiré exprès, avec le compte : la mémoire se vide et rien n'en revient. Ne jamais effacer le fichier d'une mémoire qui sert encore, tests compris.
**Une version plus récente** a écrit un haut fait, un Uravi ou un mot inconnu : il n'est pas montré, mais il reste dans le fichier.

Chaque changement est écrit tout de suite, dans `user://memoire.json` (l'invité et le premier compte) ou dans le fichier que la page nomme pour un autre compte, `user://memoire_xxx.json`.

## Le compte (M186)
Ce que le jeu et la page se disent : `docs/developpeur/page/CONTRAT.md`, parties 3, 4, 4 bis et 4 ter. Côté jeu, tout passe par `AccountPage` (`jeu/regles/page_compte.gd`).
- **Sans réponse de la page, rien ne change** : le joueur est un invité, sa progression reste dans son téléphone.
- Les messages attendent dans une liste. L'île les lit quand la boule est arrêtée, jamais pendant un trajet ni une partie. Seule l'arrivée au mât envoie la progression, comme elle écrit déjà la mémoire.
- **Réunir** (`GameMemory.merge`) ajoute ce qui manque et garde les trois meilleurs temps. Rien n'est enlevé, et rien n'est écrit s'il n'y a rien de nouveau. Un message faux est oublié en entier ; dans une liste, seulement ses lignes fausses.
- L'Uravi du compte n'est pris que si rien n'est choisi sur ce téléphone (`memory.is_ball_chosen`). Un ancien fichier avec un autre Uravi que le rouge compte comme un choix. Tant que rien n'est choisi, le jeu envoie `boule: null`.
- Un autre compte, ou de nouveaux hauts faits, refont l'île derrière l'écran de chargement. De nouveaux temps ou un autre Uravi se montrent sans elle.

**Pour les boutons et les écrans de l'île** (artiste) :
```gdscript
AccountPage.is_there                  # la page a répondu : montrer « Amis », « Monde », « Compte ». Faux : ne rien montrer
AccountPage.player                    # le pseudo, "" pour un invité
home.open_account("amis")             # ou "liste_amis", "monde", "compte" : demande à la page d'ouvrir sa feuille ; faux si elle n'est pas là
AccountPage.has_friends_sheet         # le réglage des amis, allumé : voir dessous
```

**Le réglage des amis** : `has_friends_sheet` dans `jeu/regles/page_compte.gd`, allumé depuis M199 (v26). Image : `amis_ile.png`. À `false`, les trois boules, « Tes amis » et « Ajouter un ami » restent cachés même quand la page répond : à remettre si la feuille des amis tombe en panne. L'onglet « Amis » n'en dépend pas : sans ami, il montre alors la seule ligne du joueur.

**Les listes de la carte (M195)**, dans `accueil.gd`. Image : `onglets.png`, faux joueurs.
- Les onglets et « Compte » viennent dès que la page a répondu, même carte ouverte. Sans réponse, la petite carte de la v24.
- Une liste se demande quand on touche son onglet, jamais hors de l'île. Un invité n'en demande aucune. Un joueur sans temps demande « amis » à l'ouverture : la carte s'ouvre sur eux s'ils ont un temps.
- À `ferme`, « Amis » est redemandé s'il est ouvert. L'ancienne liste reste montrée jusqu'à la nouvelle.
- `apres` « liste_amis » ou « monde » ouvre la carte sur cet onglet, en y envoyant la boule s'il le faut ; « amis » ou « compte » redemande la feuille à la page.
- Une réponse pour un autre niveau, ou quand la carte est partie, est oubliée. Si la page ne répond jamais, « Chargement » reste, et « Jouer » marche.

## Tous les nouveaux d'une arrivée (M152)
Donnés au mât, jamais pendant la course ni pour une partie abandonnée : tous ceux réussis dans la partie et pas encore obtenus, `arrivee` comprise dès la toute première fois. Un `grand_vol` ou un `mur` réussi avant une chute compte encore à l'arrivée.

**La table** : `Feats.ALL` dans `jeu/regles/hauts_faits.gd`, la seule. Un haut fait = une ligne : clé du texte, dessin (`FeatIcons`, un par haut fait), niveau ou `ANY_LEVEL`, Uravi gagné, rareté.

**Les cartes de fin** (M165, mesures de `docs/ux/cartes_fin.md`) : une `FeatCard` (`jeu/interface/carte_haut_fait.gd`) par nouveau haut fait, de la plus rare à la plus courante (`Feats.sort_by_rarity`), créées et placées par `feuille_fin.gd` dans son nœud `HautsFaits` : `show_result(temps, record, hauts_faits)`, `[]` pour aucune. Tailles et places : `CARD_*` de `style.gd`. Simples dessins, sans doigt. Elles descendent en un seul bloc, en 0,3 s, à la fin de la fête (1,6 s, lu dans `art/arrivee.gd`) ; « Recommencer » répond dès 0,6 s, comme avant, et les emporte. Qui recommence avant 1,6 s ne les voit pas : les hauts faits sont gardés quand même. L'image de l'Uravi est toute faite (`FeatCard.PICTURES`) : un nouvel Uravi y ajoute sa ligne et refait les images, voir `performance.md`.

## Ce qui compte pour chaque succès
| Succès | Réussi | Pas réussi |
|---|---|---|
| `arrivee` | le mât est touché | |
| `minute` | Le jardin, moins de 60,00 s | 60,00 s, un autre niveau |
| `sans_chute` | Le jardin, aucune chute depuis le départ | une chute, même tout au début ; « recommencer » remet à zéro |
| `mat_en_vol` | le mât touché après au moins 0,3 s en l'air | en roulant, ou après un petit saut |
| `mur` | passer d'un côté à l'autre d'un bord « mur », par-dessus, puis revenir sur le chemin ou au mât | monter dessus et redescendre du même côté ; tomber ensuite ; les blocs et les bordures basses |
| `grand_vol` | plus de 40 m à plat entre le départ du sol et le retour au sol ou au mât | 40 m ou moins ; un vol qui finit en chute |

En l'air : au moins 0,25 m de vide sous la bille. Ces seuils sont mes choix, en tête de `jeu/regles/succes.gd`.

## Ses parties
Rejouées dans la même règle, d'après les places notées tous les 0,1 s : `godot --headless --path jeu --script /base/developpeur/espace/developpeur/sondes/succes_parties.gd`. Les versions 1 à 3 étaient un terrain d'essai, sans niveau.

| Partie | `mur` | `grand_vol` | Autres |
|---|---|---|---|
| `0fd75a7708d9e458` (v4) | à 83,5 et 206,7 s | non (18,9 m au plus en v4 et v5) | `minute` trois fois, `sans_chute` deux fois |
| `585dc4909310ec37` (v5) | à 14,1 s | non | |
| `8ec68dcbe5ebbe95` (v6) | à 13,5 et 20,9 s | à 20,9 s | |
| `2b0cbd8e7975c99f` (v6) | à 24,0, 31,3 et 54,9 s | à 31,3 et 54,9 s | `mat_en_vol` et `minute` deux fois, `sans_chute` une fois |

Avec la règle d'avant M152, un succès au plus par partie, et une mémoire neuve au début de chaque session, il aurait reçu : v4, `arrivee`, `mur`, puis `sans_chute` ; dernière session de la v6, `arrivee`, puis `grand_vol`.

## Temps avant de pouvoir jouer
`python -m espace.developpeur.ouverture essais=8 "appuis=195,785" /publie/v007 actuel` ouvre à tour de rôle la version publiée et l'export du moment. Page neuve, 390x844, réseau simulé à 20 Mbit/s. `appuis` : où toucher tant que le niveau n'est pas là ; cette place tombe sur les deux « Jouer » et passe le trajet de la boule.

| 29/12, au milieu (du plus court au plus long) | Taille | Jeu prêt | Première poussée, appuis compris |
|---|---|---|---|
| version 7, 8 essais | 12,9 Mo | 14,7 s (12,0 à 22,2) | 21,9 s (16,3 à 34,6) |
| avec le menu île, 8 essais | 13,2 Mo | 14,9 s (11,9 à 20,5) | 32,8 s (22,4 à 43,6) |
| version 7, image 3D réduite à 0,2, 5 essais | 12,9 Mo | 13,2 s (12,4 à 15,7) | 15,1 s (13,9 à 18,2) |
| avec le menu île, image réduite pareil, 5 essais | 13,2 Mo | 12,1 s (10,7 à 13,4) | 17,8 s (16,6 à 20,0) |

Version 10 (île vivante, écran de chargement) contre version 9, image entière, 4 essais, serveur chargé (8 à 12) : jeu prêt 13,4 s (12,2), niveau en place 25,9 s (19,1), première poussée 38,0 s (23,6). Sans carte graphique, l'île vivante se dessine plus lentement et l'écran reste environ 2 s après la première image du niveau (0,05 s sans dessin 3D) : à juger sur son téléphone, avec `density` à baisser au besoin.

- **Charger n'est pas plus long** : l'écart est plus petit que le hasard.
- **Pousser vient plus tard**, même en touchant sans attendre : il y a les deux « Jouer », le trajet passé, et la fin de la construction du niveau. 2,7 s de plus à image réduite, 10,9 s à image entière.
- **Ce ne sont pas les temps de son téléphone** : pas de carte graphique ici, et un serveur chargé. À image entière le jeu tourne à quelques images par seconde et le menu passe au ralenti. *Supposé* : son téléphone, à 59 images par seconde, est plus proche de l'image réduite.

## Vérifié
- `tests/succes.tscn` : chaque succès réussi, et pas réussi dans les cas du tableau (sauf les blocs, écartés dans le code mais sans essai) ; tous les nouveaux donnés au mât, le plus rare sur la carte ; rien pendant la course ni après un abandon. `tests/memoire.tscn` : relecture, fichier absent, vide, coupé, ou avec des valeurs fausses ; un fichier de la v13, sans rien perdre. `tests/carte_haut_fait.tscn`, avec un vrai doigt, en 360x614 et 932x516 : « Recommencer » avant la carte et à travers elle, pas de carte sans nouveau.
- `tests/compte.tscn`, avec une fausse page : sans réponse, réunir, messages faux ou abîmés, second compte, île arrêtée ou boule qui roule, arrivée au mât.
- **Le compte au navigateur** : `python -m outils.pc python -m espace.developpeur.navigateur_compte /tmp/compte.png` (16 s). Une page du même site est entendue et reçoit la progression ; celle d'une autre origine n'est pas entendue et ne reçoit rien.
- **Au navigateur** : `python -m espace.developpeur.navigateur_memoire` finit une partie avec de vrais glissés, ferme le navigateur 0,3 s après, le rouvre et retrouve tout ; puis abîme le fichier : le jeu s'ouvre comme pour un nouveau joueur, et garde la partie suivante.
- **Deux onglets au navigateur** : `python -m outils.pc python -m espace.developpeur.navigateur_onglets` (30 s) : un temps fait dans chacun, les deux sont gardés.

## Limites
- Deux fenêtres du jeu visibles côte à côte : aucune ne sait que l'autre a écrit, la dernière peut encore effacer le temps de l'autre.
- Le navigateur écrit un peu après le jeu : fermer la page à l'instant d'un changement peut le perdre. 0,3 s après une arrivée a suffi à chaque essai ici ; pendant l'ouverture du jeu, il a fallu plusieurs secondes.
- Navigation privée, ou données du site effacées : le joueur repart de zéro. Safari sur iPhone n'est pas essayé.
