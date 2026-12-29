# Le menu : feuilles, boutons, boules (M056)

**Rien n'est branché.** Regardé en 390x844, 390x665 et 360x640 : `menu/ecrans_*.jpg`. Derrière les feuilles, c'est le niveau : l'île d'accueil n'existe pas encore. Elles suivent la planche validée par l'utilisateur ; ce qui n'y était pas est dit plus bas.

## Brancher
Toutes les scènes sont dans `res://interface/`, cachées au départ. `memory` est la `GameMemory` de `docs/developpeur/memoire.md`.

| Scène | Montrer | Signaux |
|---|---|---|
| `accueil_boutons.tscn` | `show_home("Le jardin")` ; `show_skip()` pendant que la boule roule | `play_pressed`, `skip_pressed` |
| `feuille_niveau.tscn` | `show_level("Le jardin", memory.best_times(1))` | `play_pressed`, `back_pressed` |
| `feuille_atelier.tscn` | `show_balls(memory.balls, memory.ball_id)` | `ball_shown(id)`, `ball_chosen(id)`, `back_pressed` |
| `feuille_arbre.tscn` | `show_feats(memory.feats)` | `back_pressed` |
| `feuille_fin.tscn` | `show_result(time_s, record_s, has_next)` | `restart_pressed`, `next_pressed`, `back_pressed` |

- **Ordre des nœuds** : les feuilles après `AccueilBoutons` dans la scène. Le dernier nœud reçoit le doigt en premier.
- **La caméra** : après `show_...`, `height` donne la hauteur de la feuille, sur un écran large de 390. Ce qu'on montre doit tenir au-dessus. La feuille monte en 0,4 s et redescend en 0,2 s avec `close()`.
- **Une seule réponse** par ouverture : après « Retour » ou le bouton principal, la feuille n'entend plus rien jusqu'au prochain `show_...`. L'atelier reste ouvert après un choix.
- `ball_shown` : la boule touchée, à poser sur le rond. `ball_chosen` : celle à garder, avec `memory.choose_ball(id)`. Sur « Retour » sans choix, remettre `memory.ball_id` sur le rond.
- **`record_s` se lit avant `add_time`** : c'est le record d'avant la partie, 0 s'il n'y en a pas. Sinon « Nouveau record » n'est jamais écrit.
- `has_next` reste faux tant qu'il n'y a qu'un niveau (écran 6 bis) ; vrai donne l'écran 6.
- `feuille_fin` a remplacé `resultat.tscn`, retiré le 29/12 (M071). Son `close()` est immédiat : la partie suivante commence dessous.

## Les noms des lieux
`show_place(place, at, memory.stage)` pour `ilot`, `atelier` ou `arbre`. `at` est le point de l'écran juste au-dessus du lieu (`Camera3D.unproject_position`) ; on peut l'appeler à chaque image. Le nom reste toujours dans l'écran. Une fois le lieu touché : `hide_place(place)` et `memory.touch_place(place)`.

## Le son
La roue ouvre une pastille, « Son » ou « Son coupé », rien d'autre. Elle garde le choix au même endroit que le bouton du jeu, `user://son.cfg`. **Limite** : `ecran_jeu.gd` ne relit ce fichier qu'à sa création. Si la scène du jeu est créée avant l'accueil, son icône peut être fausse.

## Les boules
`Balls.get_look(id)` (`res://art/boules/boules.gd`) donne la matière, `Balls.NAMES` les noms écrits. Sept matières calculées, sans image. Chacune a un trait clair ou des taches qui montrent qu'elle roule : `menu/boules_sols.jpg` (herbe, terre, pierre, sable) et `menu/boules_roulent.jpg` (20 m/s).

## Mes choix, absents de la planche
- Une seule boule : pas de « toutes roulent pareil », qui annoncerait les autres.
- Boule déjà prise : « C'est ta boule » à la place du bouton.
- Un seul temps : le record, sans tableau. Deux : « Tes meilleurs temps ».
- Mieux que le record mais le même dixième à l'écran : « de justesse ».
- Un nouveau haut fait n'est pas annoncé à la fin d'une partie.
- Sous 760 pixels de haut, l'arbre et la fin sont plus serrés, pour laisser voir le jeu.

## Faible
- La pastèque est verte comme l'herbe : elle tient par ses bandes et son ombre. La jaune sur le sable du tremplin tient par son ruban, sa moitié brune et son ombre.
- Le galet est la boule la plus discrète sur la pierre.
- Vu seulement ici, sans carte graphique : ni vrai téléphone, ni vrai soleil.

## Regarder et essayer
```
TAILLES=390x844,390x665,360x640 python espace/artiste/regarder.py /tmp/menu res://vitrines/menu.tscn 0.8,1.8,2.8   # un écran par seconde, 15 en tout ; de=6 commence à l'atelier
python espace/artiste/regarder.py /tmp/boules res://vitrines/boules.tscn 0.5,1.5,2.5,3.5
```
Avec l'argument `doigt`, la scène `menu` joue tous les appuis et vérifie les réponses, les dates et les écarts : 1 en sortie si l'un est faux.
