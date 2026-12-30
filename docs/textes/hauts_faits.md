# Hauts faits : les mots du prochain panneau (M111)

Pour des images seulement : rien n'est dans le jeu. Tout est aussi dans `hauts_faits.json`, à lire par programme.

**Images montrées à l'utilisateur : prendre seulement les exemples.** Les vrais hauts faits (`real_secret`) sont cachés, et il joue aussi.

## 1. Les mots
| Où | Clé | Texte | Pourquoi |
|---|---|---|---|
| Liste, titre | `feats_title` | Tes hauts faits | sans lui, « Finir en moins de 40 s » se lit comme une chose à faire |
| Liste, groupe commun, en premier | `group_anywhere` | N’importe quel niveau | voir plus bas |
| Liste, autres groupes | `levels` | Le jardin | le nom du niveau, seul |
| Détail, en haut | | la phrase, avec son icône | la même que dans la liste |
| Détail | | Le jardin | le niveau où il a été gagné, sans « Niveau : » |
| Détail | `days` | 28 décembre | sans « Obtenu le ». « Aujourd’hui », « Hier », et l'année si ce n'est pas celle-ci |
| Détail | `detail_best` | Ton record, puis 0:23,8 | les mots de l'arrivée |
| Détail | `detail_ball` | Uravi débloqué, puis son image | sans les mots, on croit voir l'Uravi avec lequel on a joué. Pas son nom : l'image le montre |
| Liste et détail | `back` | Retour | comme partout |
| Fin de niveau | | l'icône avec une coche, et la phrase, rien d'autre | sans la coche, la phrase se lit comme une chose à faire (M123, `hauts_faits_ecrans.md`). S'il gagne un Uravi : « Uravi débloqué » et son image |

Une ligne sans contenu ne s'écrit pas : pas de record pour « Passer sous le pont », pas d'Uravi si aucun n'est gagné. `details` donne quatre cas ; `level_2` a toutes les lignes, `level_19` presque aucune.

Pas de texte pour une liste vide (l'objet n'ouvre rien avant le premier haut fait), ni « 12 sur 20 » : on ne montre que les gagnés. Un niveau sans haut fait gagné n'est pas dans la liste.

Le groupe commun, trois versions :
1. « N’importe quel niveau » **Gardée** : on comprend qu'un seul niveau suffit, celui qu'on veut.
2. « Tous les niveaux » : on croit qu'il faut le refaire dans chacun.
3. « Partout » : plus court, mais on ne sait pas de quoi on parle.

## 2. La règle d'une phrase
1. Elle commence par un verbe : Finir, Passer, Monter, Toucher.
2. On sait sans hésiter si c'est réussi : un chiffre, ou un objet qu'on reconnaît. Jamais « vite », « bien », « presque ».
3. Elle ne répète pas le nom du niveau : il est juste au-dessus dans la liste, et juste dessous dans le détail.
4. Les mots du jeu : Uravi, niveau, haut fait, saut, mur, chemin, mât d'arrivée. Secondes : « 25 s ». Pas de point à la fin.
5. **Une ligne, 40 lettres au plus, espaces compris, et 304 de large** dans la taille de la liste actuelle (17, avec l'icône à gauche). Le jeu fait toujours 390 de large sur un téléphone debout, donc 360 donne la même coupe, en plus petit. La plus large ici fait 286. Dans le fichier, une espace insécable lie un chiffre à son unité, pour ne jamais couper « 50 / s ». Une flèche à droite de la ligne ne doit pas prendre plus de 18, marge comprise.

Mesure : `godot --headless --path jeu --script "$PWD/espace/textes/mesurer.gd" -- "$PWD/docs/textes/hauts_faits.json"`

## 3. Cinq vrais hauts faits, cachés
| Nom dans le code | Groupe | Phrase | Record |
|---|---|---|---|
| `arrivee` | N’importe quel niveau | Finir un niveau | – |
| `mat_en_vol` | N’importe quel niveau | Toucher le mât d’arrivée en plein saut | – |
| `mur` | N’importe quel niveau | Sauter un mur et retomber sur le chemin | – |
| `minute` | Le jardin | Finir en moins d’une minute | 0:51,8 |
| `sans_chute` | Le jardin | Finir sans tomber | – |

Deux sont plus courts que dans `textes.json`, où ils contiennent « Le jardin » (règle 3). À changer là-bas seulement si le panneau est choisi. Les records et les dates sont inventés.

## 4. Exemples, tous inventés
### Dans un niveau
| Exemple | Phrase | Record |
|---|---|---|
| `level_1` | Finir en moins de 25 s | 0:23,8 |
| `level_2` | Finir en moins de 40 s | 0:23,8 |
| `level_3` | Finir en moins de 1 min 30 s | 0:23,8 |
| `level_4` | Finir en moins de 50 s malgré une chute | 0:23,8 |
| `level_5` | Finir sans toucher un seul mur | – |
| `level_6` | Finir sans faire de saut | – |
| `level_7` | Finir en poussant moins de 10 fois | 8 poussées |
| `level_8` | Finir sans rouler sur l’herbe | – |
| `level_9` | Finir sans rouler sur le sable | – |
| `level_10` | Finir avec l’Uravi rouge | – |
| `level_11` | Traverser le pont sans toucher les bords | – |
| `level_12` | Sauter par-dessus la rivière | – |
| `level_13` | Traverser le lac en un seul saut | – |
| `level_14` | Sauter de la falaise jusqu’au pont | – |
| `level_15` | Passer sous le pont | – |
| `level_16` | Passer entre les deux grands sapins | – |
| `level_17` | Passer dans les 4 anneaux | – |
| `level_18` | Passer derrière la cascade | – |
| `level_19` | Monter sur le plus haut rocher | – |
| `level_20` | Monter sur le toit de la cabane | – |
| `level_21` | Rester 5 s sur le toit du moulin | 7,2 s |
| `level_22` | Rouler 10 s sur le haut d’un mur | 11,4 s |
| `level_23` | Descendre l’escalier sans toucher un mur | – |
| `level_24` | Faire 3 fois le tour du puits | 4 tours |
| `level_25` | Faire tomber les 6 quilles | – |
| `level_26` | Renverser 10 tonneaux avant l’arrivée | 12 tonneaux |
| `level_27` | Pousser un tonneau jusqu’à l’arrivée | – |
| `level_28` | Toucher les 3 cloches avant l’arrivée | – |
| `level_29` | Rouler sur les 8 dalles rouges | – |

### N’importe quel niveau
| Exemple | Phrase | Record |
|---|---|---|
| `any_1` | Finir 10 niveaux | – |
| `any_2` | Finir 5 niveaux de suite sans tomber | 6 niveaux |
| `any_3` | Finir 100 parties | – |
| `any_4` | Finir deux fois avec le même temps | – |
| `any_5` | Finir avec 5 Uravis différents | – |
| `any_6` | Battre ton record de moins de 0,1 s | – |
| `any_7` | Battre ton record dans 5 niveaux | – |
| `any_8` | Recommencer 10 fois le même niveau | – |
| `any_9` | Faire 3 sauts en moins de 10 s | 5 sauts |
| `any_10` | Toucher 4 murs pendant un seul saut | 5 murs |
| `any_11` | Renverser 100 tonneaux en tout | – |
| `any_12` | Tomber 100 fois en tout | – |
| `any_13` | Rouler 10 km en tout | – |
| `any_14` | Jouer un 29 février | – |

Un total (« Tomber 100 fois en tout ») n'a pas de record.

### Noms de niveaux
« Le jardin » est le vrai. Les 29 autres sont des exemples : La plage, Le port, Le phare, La forêt, La rivière, Le moulin, La carrière, Le village, Le marais, La falaise, Le verger, Le volcan, La grotte, Le désert, La cascade, Le château, La ferme, Le glacier, Les dunes, Le canyon, La mine, Le vignoble, Les rizières, Le barrage, La bambouseraie, Les ruines, Le col enneigé, La baie, Le sommet.

## 5. Les deux listes, prêtes
- `list_5` : cinq lignes, deux groupes, que des exemples.
- `list_600` : 600 lignes, le groupe commun puis 30 niveaux, de 8 à 29 lignes chacun. Une phrase ne revient jamais deux fois dans un groupe, mais elle revient d'un niveau à l'autre.

Chaque ligne est un `id` à chercher dans `examples_level` ou `examples_anywhere`. Pour refaire le fichier : `python espace/textes/hauts_faits.py`.

## Regardé
Une copie du jeu avec la feuille actuelle, en 360x640 et 932x516 : liste à deux groupes et détail complet, avec des textes parmi les plus larges. Rien de coupé.

## À savoir
- **Artiste** : « Retour » porte aujourd'hui le dessin de l'île. Depuis le détail, il ramène à la liste : ce dessin y serait faux.
- **Si le panneau est choisi** : le jeu ne garde aujourd'hui que l'ordre des hauts faits. Il faudra garder aussi le niveau, la date et le record de chacun (`jeu/regles/memoire.gd`).
