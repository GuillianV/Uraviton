# Le banc d'essai : ce qui coûte du temps sur un téléphone

Une page qui rejoue dix fois les mêmes 8,5 secondes d'une partie de l'utilisateur (version 12, les premiers virages), chaque fois sans une chose. Elle ne fait pas partie du jeu.

## La faire et l'essayer
```
python -m espace.developpeur.banc                                    # 5 s ; refaite depuis le jeu/ du moment
python -m espace.developpeur.navigateur_banc DOSSIER 360x614         # 3 à 6 min ici selon la charge, un seul à la fois ; aussi 932x516
```
La page sort dans `/base/developpeur/espace/developpeur/banc/export` (40 Mo), que git ignore : elle ne part pas avec `base envoyer`. Le fichier à ouvrir est `index.html`.

## Sur le téléphone
1. Fermer les autres applications, téléphone pas en charge et pas chaud. Pliant ouvert.
2. Quand la phrase s'affiche et que le niveau est là, poser un doigt et le laisser : l'écran peut ralentir quand personne ne touche. Rien ne démarre sans doigt.
3. Environ 2 min plus tard, les résultats s'affichent.

## Lire les résultats
| Mot | Ce que c'est |
|---|---|
| en gros | temps moyen d'une image, en millièmes de seconde : 8,3 pour 120 images par seconde, 16,7 pour 60 |
| médian, 95 %, pire | une image sur deux est plus rapide ; 95 sur 100 sont plus rapides ; la plus lente |
| processeur | la durée du travail du jeu avant de rendre la main au navigateur |
| carte | la durée du dessin, si le navigateur la donne ; sinon « ? » |
| triangles, appels | comptés par Godot, pour un dessin |
| x2 à x16 | l'image a été dessinée plusieurs fois ; les temps sont déjà divisés |
| doigt levé | le doigt a quitté l'écran pendant cet essai : ne pas s'y fier |

- **Ce qu'une chose coûte** : la ligne « Tout » moins la ligne sans elle. Comparer d'abord `carte` et `processeur` : l'image, elle, attend toujours l'écran et ne descend pas sous 8,3 ou 16,7.
- **« Tout, encore »** est un essai de plus, le premier refait à la fin. S'il est plus lent que « Tout », le téléphone a chauffé ; un gain plus petit que cet écart ne prouve rien.
- Image longue alors que ni `processeur` ni `carte` ne le sont : le temps part ailleurs, dans le navigateur.
- Les gains ne s'additionnent pas : « Presque rien » dit ce qu'on gagne en coupant tout à la fois.

**Sans chrono de la carte** (`EXT_disjoint_timer_query_webgl2` absent, ou toujours à zéro), chaque image est dessinée 2, 4, 8 ou 16 fois, jusqu'à dépasser 34 ms. Le temps moyen, divisé par ce nombre, donne alors le coût d'un dessin. Le nombre peut changer d'un essai à l'autre.

## Une ligne « banc »
La page en envoie dix, une par essai, toutes à la fin, par le même chemin que le journal du jeu :
```
{"kind":"banc","t":136.01,"essai":1,"largeur":360,"hauteur":614,"doigt":1,"dessins":1,"triangles":84494,"appels":101,"images":8,"moyenne":885.38,"mediane":916.5,"p95":1016.6,"pire":1016.6,"processeur":987.08,"carte":938.68}
```
Que des nombres, sauf `kind`. Temps en millièmes de seconde. `carte` manque si le navigateur ne la donne pas.

| `essai` | | `essai` | |
|---|---|---|---|
| 1 | tout | 6 | sans objets |
| 2 | sans ombre ni second passage | 7 | sans lissage |
| 3 | mer unie | 8 | résolution 0,75 |
| 4 | ciel uni | 9 | presque rien |
| 5 | sans herbe | 10 | tout, encore |

**À ajouter dans `serveur/site/site.py`, par l'utilisateur** :
```
KINDS : "banc"
NUMBER_NAMES : "essai", "images", "moyenne", "mediane", "p95", "pire", "processeur", "carte", "triangles", "appels", "dessins", "doigt"
```
À faire avant d'ouvrir la page par le site : un genre inconnu fait refuser tout le lot de lignes. Même sans cela, les résultats restent à l'écran : une capture suffit. La page envoie aussi un `pret` et un `debut` du jeu qu'elle contient : ce n'est pas une partie.

## Ce que le banc ne dit pas
- La bille y suit un trajet enregistré : le calcul des chocs, de la conduite et de la caméra n'est pas compté. La vraie bille attend au départ.
- 8,5 secondes d'un seul endroit, celui où son téléphone descendait à 46 images par seconde. Pas l'île d'accueil.
- Une carte graphique peu chargée ralentit d'elle-même : le chrono peut alors cacher une partie d'un gain.
- « Sans ombre ni second passage » coupe l'ombre du soleil. Qu'un second passage disparaisse avec elle n'est pas prouvé : Godot ne compte que 2 à 4 appels de moins ici (101 puis 97 en 360x614, 128 puis 126 en 932x516).
- Il n'y a pas de carte graphique ici : les temps de l'exemple ne valent rien, ils montrent seulement que la page marche.
