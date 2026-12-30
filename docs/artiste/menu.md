# Le menu : feuilles, boutons, carte, chargement, boules (M056, M075)

**Branché depuis la v8, sauf la carte et l'écran de chargement**, qui attendent M077 et M074. Regardé en 390x844, 390x665 et 360x614 (360x640 pour M056) : `menu/attente_*.jpg` pour la carte, le chargement et les textes « Uravi » ; `menu/ecrans_*.jpg` pour le reste, avec les textes d'avant et le niveau derrière les feuilles. Les feuilles suivent la planche validée par l'utilisateur ; ce qui n'y était pas est dit plus bas.

## Brancher
Toutes les scènes sont dans `res://interface/`, cachées au départ. `memory` est la `GameMemory` de `docs/developpeur/memoire.md`.

| Scène | Montrer | Signaux |
|---|---|---|
| `accueil_boutons.tscn` | `show_home("Le jardin")` ; `show_skip()` pendant que la boule roule | `play_pressed`, `skip_pressed` |
| `feuille_niveau.tscn` | `show_level("Le jardin", memory.best_times(1))` | `play_pressed`, `back_pressed` |
| `feuille_atelier.tscn` | `show_balls(memory.balls, memory.ball_id)` | `ball_shown(id)`, `ball_chosen(id)`, `back_pressed` |
| `feuille_arbre.tscn` | `show_feats(memory.feats)` | `back_pressed` |
| `feuille_fin.tscn` | `show_result(time_s, record_s, has_next)` | `restart_pressed`, `next_pressed`, `back_pressed` |
| `carte_niveau.tscn` | `show_level("Le jardin", memory.best_times(1))` | `play_pressed` |
| `chargement.tscn` | `open("Le jardin", memory.ball_id)` | `shown` |

- **Ordre des nœuds** : les feuilles après `AccueilBoutons` dans la scène. Le dernier nœud reçoit le doigt en premier.
- **La caméra** : après `show_...`, `height` donne la hauteur de la feuille, sur un écran large de 390. Ce qu'on montre doit tenir au-dessus. La feuille monte en 0,4 s et redescend en 0,2 s avec `close()`.
- **Une seule réponse** par ouverture : après « Retour » ou le bouton principal, la feuille n'entend plus rien jusqu'au prochain `show_...`. L'atelier reste ouvert après un choix.
- `ball_shown` : la boule touchée, à poser sur le rond. `ball_chosen` : celle à garder, avec `memory.choose_ball(id)`. Sur « Retour » sans choix, remettre `memory.ball_id` sur le rond.
- **`record_s` se lit avant `add_time`** : c'est le record d'avant la partie, 0 s'il n'y en a pas. Sinon « Nouveau record » n'est jamais écrit.
- `has_next` reste faux tant qu'il n'y a qu'un niveau (écran 6 bis) ; vrai donne l'écran 6.
- `feuille_fin` a remplacé `resultat.tscn`, retiré le 29/12 (M071). Son `close()` est immédiat : la partie suivante commence dessous.

## La carte d'un îlot
C'est une feuille comme les autres (`Sheet`), sans « Retour » : `show_level`, `close()`, `height`, une seule réponse par ouverture. `height` vaut 118, marge du bas comprise.
- **Elle ne prend que le doigt posé sur elle.** À côté, au-dessus et dessous, il arrive à la bille. C'est à l'accueil de ne plus se bloquer quand elle est ouverte (`_unhandled_input` s'arrête dès que `place` est rempli).
- Rappeler `show_level` quand elle est déjà ouverte change son contenu sans la refermer. Pour deux îlots : la même carte.
- Trois temps de plus de dix minutes ne tiennent pas : elle écrit alors les deux meilleurs.

**Les trois onglets (M188), cachés** : `Accounts.are_shown` (`interface/reglage_amis.gd`) les montre, avec « Compte ». Éteint, la carte est celle d'avant, au pixel près. À régler avant d'ouvrir la carte ou la roue.
```
card.show_level("Le jardin", memory_times)                                     # {time_s, day, ball}
card.show_list(LevelCard.Tab.FRIENDS, LevelCard.State.LIST, rows)              # {rank, name, ball, time_s, me}, trois au plus
```
- **`show_level` d'abord** : pour un autre niveau, ou une carte refermée, il remet « Toi » et les deux listes en « Chargement ». Puis `show_list` pour `FRIENDS` et pour `WORLD`, dans n'importe quel ordre.
- États : `GUEST`, `LOADING`, `LIST`, `NO_FRIEND` (donner la ligne du joueur), `NO_NETWORK`, `NO_ANSWER`.
- `tab_opened(tab)` part pour « Amis » et « Monde », aussi quand l'onglet est déjà ouvert : c'est la façon de réessayer. `sign_in_pressed` et `add_friend_pressed` laissent la carte ouverte ; `play_pressed` ne change pas.
- Sans temps à soi, la petite carte ; si les amis en ont, elle grandit, ouverte sur « Amis ».
- Allumée, seuls ses boutons prennent le doigt, le reste va à la bille (`docs/ux/comptes_amis.md`). Éteinte, tout son papier le prend, comme avant.
- `show_tab(tab)` ouvre un onglet sans signal, au retour de la connexion par exemple.
- Chaque état en image : `menu/onglets_360.jpg` et `menu/onglets_932.jpg`.
- Tout regarder, avec de fausses lignes : vitrine `m188` ; « doigt » essaie les appuis, « roue » montre « Compte ».

## L'écran de chargement
Une seule image, déjà prête : ni 3D, ni shader, ni mouvement. Il reste entier si le jeu se fige.
```
loading.open("Le jardin", memory.ball_id)   # au retour : open("Ton île", memory.ball_id)
await loading.shown                         # l'écran est vraiment affiché : le travail long peut commencer
...                                         # changer de scène, construire
loading.close()                             # le doigt joue tout de suite ; l'image s'efface en 0,25 s
```
- **Le mettre à la racine de l'arbre, en dernier**, pas dans l'accueil ni dans la partie : `SceneSwap` efface la scène remplacée, et l'écran avec elle. Le journal, lui, reste après.
- **Sans `await loading.shown`, le jeu se fige avant d'avoir dessiné l'écran** : c'est le « il se passe rien » de la v9. `shown` arrive après trois images, aussi dans un test sans écran.
- Appeler `close()` quand la scène suivante est prête. Il attend deux images avant de s'effacer, sinon le temps figé compterait dans le fondu.
- Tant qu'il est ouvert, aucun doigt ne passe. Un doigt déjà posé peut se lever.
- `open(title)` seul montre la bille rouge.
- **Deux images** (M086) : `ile.webp` debout, `ile_large.webp` dès que `GameScreen.is_lying()`. Même œil, fenêtre plus large : la bille y a les mêmes pixels, les sept découpes servent aux deux. Seule l'image utile est lue. Couché, Uravi est à gauche et le titre dans le ciel, à 71 % de la largeur ; net jusqu'à 2,2 fois plus large que haut. Vu en 932x516, 844x390 et 1024x768 : `menu/chargement_large.jpg`.
- Images : `jeu/art/chargement/`, 414 Ko. `python espace/artiste/affiche.py` les refait si l'île d'accueil ou une bille change (40 s), et donne les deux places de la bille, `STANDING_BALL` et `LYING_BALL`, à recopier dans `chargement.gd`.

## Le mot « Uravi »
Il est à un seul endroit, `WORD` dans `interface/mot.gd` : singulier, pluriel, féminin ou non. **Le changer = cette ligne.** Tout texte affiché qui le contient passe par `BallWord.fill` : `fill("Choisir {ce} {mot}")` donne « Choisir cet Uravi ». Les petits mots s'accordent seuls : `{ce}`, `{ton}`, `{un}`, et `{e}` pour un adjectif (« Bleu{e} »). Fichiers, code et docs gardent « boule » ou « ball ». Aucun haut fait ne contenait le mot.

## Les noms des lieux
`show_place(place, at, memory.stage)` pour `ilot`, `atelier` ou `arbre`. `at` est le point de l'écran juste au-dessus du lieu (`Camera3D.unproject_position`) ; on peut l'appeler à chaque image. Le nom reste toujours dans l'écran. Une fois le lieu touché : `hide_place(place)` et `memory.touch_place(place)`.

## Le son
La roue ouvre une pastille, « Son » ou « Son coupé », et « Compte » dessous quand `Accounts.are_shown` est allumé (signal `account_pressed`, la roue se referme). Elle garde le choix au même endroit que le bouton du jeu, `user://son.cfg`. **Limite** : `ecran_jeu.gd` ne relit ce fichier qu'à sa création. Si la scène du jeu est créée avant l'accueil, son icône peut être fausse.

## Les boules
`Balls.get_look(id)` (`res://art/boules/boules.gd`) donne la matière, `Balls.NAMES` les noms, à passer par `BallWord.fill`. Sept matières calculées, sans image. Chacune a un trait clair ou des taches qui montrent qu'elle roule : `menu/boules_sols.jpg` (herbe, terre, pierre, sable) et `menu/boules_roulent.jpg` (20 m/s).

## Mes choix, absents de la planche
- Une seule boule : pas de « toutes roulent pareil », qui annoncerait les autres.
- Boule déjà prise : « C'est ton Uravi ! » à la place du bouton.
- Un seul temps : le record, sans tableau. Deux : « Tes meilleurs temps ».
- Mieux que le record mais le même dixième à l'écran : « de justesse ».
- Un nouveau haut fait n'est pas annoncé à la fin d'une partie.
- Sous 760 pixels de haut, l'arbre et la fin sont plus serrés, pour laisser voir le jeu.
- « Ton île » au retour, et « Un instant… » sous le titre du chargement. L'écran montre la bille choisie, à sa place de départ sur l'île.
- La carte ne donne pas les jours des temps, que la feuille donnait : elle est petite.

## Faible
- Le chargement montre l'île d'accueil, même avant le niveau : une image par niveau viendra avec le deuxième.
- La pastèque est verte comme l'herbe : elle tient par ses bandes et son ombre.
- Le galet est la boule la plus discrète sur la pierre.
- Vu seulement ici, sans carte graphique : ni vrai téléphone, ni vrai soleil.

## Regarder et essayer
```
TAILLES=390x844,390x665,360x640 python espace/artiste/regarder.py /tmp/menu res://vitrines/menu.tscn 0.8,1.8,2.8   # un écran par seconde, 15 en tout ; de=6 commence à l'atelier
TAILLES=390x844,390x665,360x614 python espace/artiste/regarder.py /tmp/attente res://vitrines/attente.tscn 0.9,1.9,2.9,3.9,4.9,5.9,6.9,7.9   # carte, chargement, atelier, sur la vraie île
python espace/artiste/regarder.py /tmp/boules res://vitrines/boules.tscn 0.5,1.5,2.5,3.5
```
Avec l'argument `doigt`, les scènes `menu` et `attente` jouent tous les appuis et vérifient les réponses : 1 en sortie si l'une est fausse. `menu` vérifie aussi les dates et les écarts ; `attente`, le doigt autour de la carte, le fondu après 1,5 s figée et les accords avec trois autres mots.
