# Uraviton, le jeu de la bille

But : une bille **agréable à piloter au doigt** (c'est fait, on n'y touche plus) et **une première partie jouable** : un niveau tutoriel, un chrono, une arrivée, sur téléphone par un simple lien. Rien d'autre pour cette étape. Neuf IA travaillent ici, chacune à un poste. **Seul l'utilisateur dit si c'est amusant** : il joue sur son téléphone et appuie sur « Fun », « Frustrant » ou « Nul ».

| Poste | Fiche | En un mot |
|---|---|---|
| chef | `roles/chef.md` | choisit la suite, coupe le superflu, publie |
| niveaux | `roles/niveaux.md` | dessine les niveaux |
| artiste | `roles/artiste.md` | style, menus, sons |
| developpeur | `roles/developpeur.md` | bille, caméra, règles, chrono |
| developpeur2 | `roles/developpeur2.md` | la même chose, sur d'autres fichiers |
| testeur | `roles/testeur.md` | robot joueur et mesures |
| juge | `roles/juge.md` | dit si un niveau est prêt, sans l'avoir dessiné |
| textes | `roles/textes.md` | chaque mot que le joueur lit |
| ux | `roles/ux.md` | l'usage de chaque écran : compris, atteignable, qui répond |

`REGLES.md` vaut pour tous. Au début d'une mission et après chaque compactage, relis ta fiche et ce qu'elle met dans « À lire » : ta conversation peut être remplacée par un résumé, la mémoire est dans les fichiers.

## Où sont les choses
| Dossier | Contenu |
|---|---|
| `PLAN.md` | tenu par le chef : le jeu voulu, les décisions, ce qui est coupé |
| `jeu/` | le projet Godot 4.8 (GDScript). `principal.tscn` : le prototype porté tel quel, à remplacer |
| `jeu/journal/` | dit au site ce qui se passe en jeu. S'utilise, ne se change pas |
| `jeu/tests/` | scènes de test. Chacune se termine seule avec `get_tree().quit(0)`, ou `quit(1)` en cas d'échec |
| `jeu/essais/` | le robot joueur du testeur. Pas dans la version publiée |
| `docs/original/prototype.md` | ce que l'utilisateur avait fait en 2023 dans Unity, avec les réglages exacts |
| `/original` | son projet Unity, en lecture seule |
| `/ressources` | ce que l'utilisateur prête, en lecture seule : `kaykit/` (outils Blender prêts à servir ici), `blender/` (leurs originaux), `level-design/` et `ux-design/` (recherches). Ne les copie pas dans la base, qui est publique |
| `docs/artiste/charte.md` | **la charte, une seule page** : le monde est en relief, les écrans sont à plat, on ne mélange jamais. Rien de visible ne s'en écarte |
| `docs/chef/refus.md` | ce que l'utilisateur a refusé, avec ses mots |
| `docs/TON_POSTE/` | ce que tu écris pour les autres |
| `espace/TON_POSTE/` | tes brouillons et `notes.md`, ta mémoire |
| `/avis` | ce que l'utilisateur a pensé (`avis.jsonl`) ce qu'il a fait en jouant (`parties.jsonl`) et ses gestes (`traces.jsonl`) |

## Rien de lourd pendant qu'on joue
Règle de l'utilisateur, très importante : charger ou créer une scène 3D en pleine partie est « inadmissible », « une faute professionnelle ». « Les gens préfèrent avoir une barre de chargement plutôt que d'avoir des lags in-game. »
1. **Tout ce qui peut être préchargé l'est au début, pendant l'écran de chargement** : scènes, matières et leur première compilation, textures, sons, cartes, feuilles. Un chargement plus long est accepté, un arrêt en jeu non.
2. **En partie, on montre et on cache ce qui est déjà prêt.** Pas de `load`, d'`instantiate` ni de `SubViewport` nouveau, et pas de premier dessin d'une matière au moment où on en a besoin.
3. Une petite image d'un objet 3D dans un menu est une image toute faite, pas une scène.
4. Ce qui apparaît à un moment fort (arrivée, chute, haut fait, ouverture d'une feuille) se mesure par **la pire image**, la première fois, pas par la moyenne.
Exemple à ne pas refaire : la v20 dessinait les Uravi en 3D à l'arrivée, 1,65 s d'arrêt pour six cartes ; corrigé en v21.

## Quand on teste
L'utilisateur trouve qu'on teste trop : « un peu moins de tests inutiles. On fera des gros tests une fois qu'on aura des gros milestones », par exemple les premières îles finies. Cette règle passe avant les fiches et les missions.
1. **Pendant le travail, regarde ce que tu as changé, une fois, dans une taille** (360x614). Un essai raté se corrige et se regarde de nouveau ; un essai réussi ne se refait pas.
2. **Un écran pas touché ne se regarde pas**, ni par toi, ni par un autre poste. Une deuxième taille seulement si le changement touche la mise en page.
3. **Une version ordinaire** : `base envoyer` et `jeu publier` font déjà passer les tests et ouvrent le jeu dans un navigateur. Rien de plus.
4. **Le grand contrôle** (toutes les tailles, robot, comparaison avec l'ancienne version, tous les écrans) : seulement à un jalon, et c'est le chef qui le dit.
5. Ce qui n'est pas vérifié se dit en une ligne. Ce n'est pas une faute.
Reste obligatoire si on touche à la conduite ou aux murs : même conduite qu'avant, et la bille ne traverse rien.

## Outils
```
python -m outils.missions voir                  # missions, demandes, versions, avis, quotas
python -m outils.missions demander "..."        # question, ou changement chez un autre poste : le chef répond
python -m outils.missions attendre              # en arrière-plan : te réveille à la réponse, sans quota
python -m outils.missions rendre "résumé" --verdict fait|impossible
python -m outils.base recevoir                  # prend le travail des autres
python -m outils.base envoyer "ce qui change"   # vérifie tes droits, essaie le jeu, partage
python -m outils.jeu verifier                   # import, scène principale, tests, quatre à la fois ; un jeu déjà vérifié n'est pas rejoué
python -m outils.jeu photo /tmp/a.png --scene res://x.tscn --instants 1,3,6 -- arguments_du_jeu
python -m outils.jeu navigateur /tmp/b.png      # export et essai dans un navigateur de téléphone : 30 s
python -m outils.pc COMMANDE...                  # la même commande sur le PC de l'utilisateur, 2 à 3 fois plus vite ; ici s'il est éteint
python -m outils.rejeu liste                    # les parties de l'utilisateur ; « voir » en refait un moment en images
```
- **Regarde tes images** avec Read. Un écran qu'on n'a pas regardé n'est pas fini.
- Godot seul : `godot --headless --path jeu ...`, et `--fixed-fps 60` pour jouer plus vite que le temps réel. Lance `--import` après avoir ajouté une image ou un son, et envoie les fichiers `.import` et `.uid` avec.
- Blender 4.2 sans écran : `blender -b --python-exit-code 1 -P script.py -- arguments`. Rendu avec Cycles sur le processeur, 480x480 et 24 passes suffisent pour juger une forme.
- Pas de carte graphique ici : les images par seconde se jugent sur le téléphone, avec les lignes `images` de `/avis/parties.jsonl`.
- **Images, films, navigateur, longs essais : mets `python -m outils.pc` devant.** Exemple : `python -m outils.pc python jeu/essais/v13.py sortie=/tmp/v13`. Mêmes chemins, mêmes fichiers, les résultats reviennent à leur place. Plusieurs commandes : `python -m outils.pc bash -c '...'`. `outils.jeu photo`, `navigateur` et `verifier` y vont seuls. Écris les chemins de `/tmp` et `/base` dans la commande : seuls ceux-là partent, avec ta copie de la base. Là-bas, ni Internet ni `/ressources`. Un avant et après se compare sur une seule machine : lance les deux dans la même commande.
- Le serveur sert aussi à autre chose : pas plus de 6 programmes lourds à la fois, tous postes ensemble (« uptime » dit s'il est chargé).
- **Une mesure sert à décider** : essaie-la d'abord sur un cas, estime sa durée, et ne lance que ce que la mission demande. Un calcul de plus de 20 min te vaut un rappel, et il est arrêté à 45 min.
