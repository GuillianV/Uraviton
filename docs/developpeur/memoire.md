# Ce que le jeu retient, et les succès (M052)

**Rien n'est branché** : le jeu publié ne garde rien et ne reconnaît rien tant que `principal.tscn` n'a pas reçu de mémoire. Aucun écran, aucun envoi.

## Pour l'accueil et les feuilles
```gdscript
var memory := GameMemory.new()                 # lit ce que le téléphone a gardé
memory.best_times(1)                           # [{"time_s": 20.02, "day": "2026-12-29"}, ...], 3 au plus, le plus rapide d'abord
memory.balls                                   # ["rouge", "jaune"], celles que le joueur a
memory.ball_id                                 # "rouge"
memory.choose_ball("jaune")                    # sans effet si le joueur ne l'a pas
memory.feats                                   # ["arrivee"], dans l'ordre où il les a eus
memory.stage                                   # 0 le premier jour, 1 après une première arrivée
memory.touch_place("atelier")                  # puis is_touched("atelier") : le nom du lieu ne s'affiche plus

var game := load("res://principal.tscn").instantiate()
game.level_path = "res://niveaux/tutoriel.json"
game.memory = memory                           # avant add_child
add_child(game)
```
Une seule `GameMemory` pour tout le jeu : deux s'effaceraient l'une l'autre. Chaque changement est écrit tout de suite, dans `user://memoire.json`.

## Un succès au plus par partie finie
Donné au mât, jamais pendant la course ni pour une partie abandonnée. La toute première arrivée donne `arrivee`, seule. Ensuite, parmi ceux réussis dans la partie et pas encore obtenus, le premier de cette liste : `grand_vol`, `mat_en_vol`, `mur`, `sans_chute`, `minute` (`FIRST_GIVEN` dans `jeu/regles/succes.gd`). Rien de nouveau : rien. Un `grand_vol` ou un `mur` réussi avant une chute compte encore à l'arrivée.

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

Avec un succès au plus par partie, et une mémoire neuve au début de chaque session, il aurait reçu : v4, `arrivee`, `mur`, puis `sans_chute` ; dernière session de la v6, `arrivee`, puis `grand_vol`.

## Temps avant de pouvoir jouer
`python -m espace.developpeur.ouverture actuel /publie/v007` compare l'export du moment à une version publiée, à tour de rôle. Page neuve, 390x844, réseau simulé à 20 Mbit/s. Pour le menu : `appuis=x,y;x,y` donne les appuis à faire avant de pousser.

| 5 essais, avant le menu et avant l'île habillée | Taille | Première poussée, au milieu | Du plus court au plus long |
|---|---|---|---|
| export du 29/12 | 12,8 Mo | 18,3 s | 12,9 à 31,0 s |
| version 6 | 12,3 Mo | 21,5 s | 13,7 à 32,5 s |

**Ce ne sont pas les temps de son téléphone** : pas de carte graphique ici, et un serveur chargé. L'écart entre les deux lignes est plus petit que le hasard. Seule compte la comparaison faite dans la même commande.

## Vérifié
- `tests/succes.tscn` : chaque succès réussi, et pas réussi dans les cas du tableau (sauf les blocs, écartés dans le code mais sans essai) ; un seul donné au mât, dans l'ordre ; rien pendant la course ni après un abandon. `tests/memoire.tscn` : relecture, fichier absent, vide, coupé, ou avec des valeurs fausses.
- **Au navigateur** : `python -m espace.developpeur.navigateur_memoire` finit une partie avec de vrais glissés, ferme le navigateur 0,3 s après, le rouvre et retrouve tout ; puis abîme le fichier : le jeu s'ouvre comme pour un nouveau joueur, et garde la partie suivante.

## Limites
- Le navigateur écrit un peu après le jeu : fermer la page à l'instant d'un changement peut le perdre. 0,3 s après une arrivée a suffi à chaque essai ici ; pendant l'ouverture du jeu, il a fallu plusieurs secondes.
- Navigation privée, ou données du site effacées : le joueur repart de zéro. Safari sur iPhone n'est pas essayé.
