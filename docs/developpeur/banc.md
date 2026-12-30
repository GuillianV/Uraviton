# Le banc d'essai : ce qui coûte du temps sur un téléphone

Une page qui rejoue douze fois les mêmes 6,5 secondes d'une partie de l'utilisateur (version 12, les premiers virages), chaque fois en changeant une chose. Trois essais ne coupent rien : ils groupent autrement les objets du décor. Elle ne fait pas partie du jeu.

## La faire et l'essayer
```
python -m espace.developpeur.banc                                    # 5 s ici ; refaite depuis le jeu/ du moment
python -m espace.developpeur.navigateur_banc DOSSIER 360x614         # 3 à 6 min ici selon la charge, un seul à la fois ; aussi 932x516
```
La page sort dans `/base/developpeur/espace/developpeur/banc/export` (40 Mo), que git ignore : elle ne part pas avec `base envoyer`. Le fichier à ouvrir est `index.html`.

## Sur le téléphone
1. Fermer les autres applications, téléphone pas en charge et pas chaud. Pliant ouvert.
2. Quand la phrase s'affiche et que le niveau est là, poser un doigt et le laisser : l'écran peut ralentir quand personne ne touche. Rien ne démarre sans doigt.
3. Moins de 2 min plus tard, les douze résultats s'affichent, sur un seul écran. Durée calculée, pas mesurée sur un téléphone : 100 s, 116 s au plus sans chrono de la carte.

## Lire les résultats
| Mot | Ce que c'est |
|---|---|
| en gros | temps moyen d'une image, en millièmes de seconde : 8,3 pour 120 images par seconde, 16,7 pour 60 |
| médian, 95 %, pire | une image sur deux est plus rapide ; 95 sur 100 sont plus rapides ; la plus lente |
| processeur | la durée du travail du jeu avant de rendre la main au navigateur |
| carte | la durée du dessin, si le navigateur la donne ; sinon « ? » |
| triangles | les vrais, exemplaires compris, en moyenne sur l'essai ; calculés après les mesures par `banc/compte.gd`. Le compteur de Godot 4.8 oublie les exemplaires |
| appels | comptés par Godot, pour un dessin |
| x2 à x16 | l'image a été dessinée plusieurs fois ; les temps sont déjà divisés |
| doigt levé | le doigt a quitté l'écran pendant cet essai : ne pas s'y fier |
| aucune image | rien n'a été mesuré : cet essai ne compte pas, il est à refaire |

- **Ce qu'une chose coûte** : la ligne « Tout » moins la ligne sans elle. Comparer d'abord `carte` et `processeur` : l'image, elle, attend toujours l'écran et ne descend pas sous 8,3 ou 16,7.
- **« Tout, encore »** est un essai de plus, le premier refait à la fin. S'il est plus lent que « Tout », le téléphone a chauffé ; un gain plus petit que cet écart ne prouve rien.
- Image longue alors que ni `processeur` ni `carte` ne le sont : le temps part ailleurs, dans le navigateur.
- **Quelle case garder** : comparer « Tout, cases de 24 m », « Cases de 48 m », « Cases de 16 m » et « Paquets d'avant », `carte` et `processeur` ensemble : moins de triangles soulage la carte, plus d'appels charge le processeur. Le réglage est `cell_m` dans `jeu/art/ile_vivante.gd`, un seul nombre.
- Les gains ne s'additionnent pas : « Presque rien » dit ce qu'on gagne en coupant tout à la fois.

**Sans chrono de la carte** (`EXT_disjoint_timer_query_webgl2` absent, ou toujours à zéro), chaque image est dessinée 2, 4, 8 ou 16 fois, jusqu'à dépasser 34 ms. Le temps moyen, divisé par ce nombre, donne alors le coût d'un dessin. Le nombre peut changer d'un essai à l'autre.

## Une ligne « banc »
La page en envoie douze, une par essai, toutes à la fin, par le même chemin que le journal du jeu :
```
{"kind":"banc","t":164.75,"essai":1,"largeur":360,"hauteur":614,"doigt":1,"dessins":1,"triangles":108333,"appels":144,"images":9,"moyenne":603.68,"mediane":533.4,"p95":833.3,"pire":833.3,"processeur":601.51,"carte":636.03}
```
Que des nombres, sauf `kind`. Temps en millièmes de seconde. `carte` manque si le navigateur ne la donne pas. **Sans image à mesurer**, `images` vaut 0 et les temps comme `appels` manquent :
```
{"kind":"banc","t":165.55,"essai":7,"largeur":360,"hauteur":614,"doigt":1,"dessins":1,"triangles":89511,"images":0}
```
Les noms sont ceux de M098, aucun ne s'ajoute. **Les numéros `essai`, eux, ont changé de sens** :

| `essai` | | `essai` | |
|---|---|---|---|
| 1 | tout, cases de 24 m (le jeu) | 7 | sans herbe |
| 2 | paquets d'avant M106 | 8 | sans objets |
| 3 | cases de 48 m | 9 | sans lissage |
| 4 | cases de 16 m | 10 | résolution 0,75 |
| 5 | mer unie | 11 | presque rien |
| 6 | ciel uni | 12 | tout, encore |

**Les lignes déjà reçues** (`/avis/bancs.jsonl`, 30/12, page `banc1`, dix par séance) gardent les anciens numéros : 1 tout, 2 sans ombre, 3 mer unie, 4 ciel uni, 5 sans herbe, 6 sans objets, 7 sans lissage, 8 résolution 0,75, 9 presque rien, 10 tout, encore. Leurs `triangles` sont ceux du compteur de Godot, trop bas. Ne pas comparer `essai` ni `triangles` d'une page à l'autre.

Le site accepte déjà ces lignes, rien à y changer pour elles. Pour cette page-ci : la mettre dans un nouveau dossier (`banc2`...) et changer dans `serveur/site/banc.html` l'adresse `../banc1/`, et `VERSION`, qui sert à les distinguer. C'est à l'utilisateur. Même sans le site, les résultats restent à l'écran : une capture suffit. La page envoie aussi un `pret` et un `debut` du jeu qu'elle contient : ce n'est pas une partie.

## Ce que le banc ne dit pas
- La bille y suit un trajet enregistré : le calcul des chocs, de la conduite et de la caméra n'est pas compté. La vraie bille attend au départ.
- 6,5 secondes d'un seul endroit, celui où son téléphone descendait à 46 images par seconde. Pas l'île d'accueil.
- Ses deux téléphones ne donnent pas `carte` : seul le temps moyen compte, et il avance par pas (environ 4 ms sur l'habituel, 1 ms sur le pliant). Sur `banc1`, couper tous les objets gagnait 4 ms sur l'habituel et rien de visible sur le pliant : l'écart entre deux tailles de case sera peut-être trop petit pour être vu.
- Une carte graphique peu chargée ralentit d'elle-même : le chrono peut alors cacher une partie d'un gain.
- Plus d'essai sur l'ombre : depuis M101, le soleil n'a plus de carte d'ombre en partie, il n'y a rien à couper. « Avant M101 » n'y est pas : il faudrait une seconde île entière en mémoire, avec ses anciennes matières, et elle pèserait sur tous les autres essais. Pour comparer, faire une seconde page depuis le `jeu/` d'avant.
- Les paquets d'avant, de 48 et de 16 m sont en mémoire pendant tous les essais, cachés.
- Il n'y a pas de carte graphique ici : les temps de l'exemple ne valent rien, ils montrent seulement que la page marche.

## Ce que chaque essai change vraiment
Part des pixels qui changent par rapport à « Tout », vent et mer figés, à un endroit du trajet (`espace/developpeur/sondes/coupes.gd`, mode d'emploi en tête) :

| Essai | 360 x 614 | 932 x 516 |
|---|---|---|
| paquets d'avant / 48 m / 16 m | 9,1 / 6,4 / 0,2 % | 5,3 / 4,8 / 2,7 % |
| mer unie, ciel uni | 2,4 %, 3,5 % | 5,5 %, 4,0 % |
| sans herbe, sans objets | 4,4 %, 16 % | 12 %, 19 % |
| sans lissage, résolution 0,75 | 5,4 %, 42 % | 9,0 %, 41 % |
| presque rien | 57 % | 63 % |
| tout, encore | 0 % | 0 % |

Les paquets et les cases changent l'image parce qu'ils ne passent pas aux modèles de loin (M110) au même moment : plus le groupe est grand, plus le modèle proche reste.

## Les cases du décor (M106)
Vrais triangles et appels, moyenne des 13 endroits de sa partie, aux vrais pixels de ses téléphones (`sondes/compte.gd`), avec les modèles de loin de M110 :

| Objets groupés | Habituel | Pliant |
|---|---|---|
| paquets d'avant | 546 000 / 75 | 557 000 / 106 |
| 48 m | 259 000 / 99 | 303 000 / 152 |
| **24 m, dans le jeu** | **146 000 / 132** | **224 000 / 226** |
| 16 m | 129 000 / 158 | 206 000 / 280 |

Passer de 24 à 16 m n'enlève plus que 8 à 12 % des triangles, pour 20 à 24 % d'appels en plus. Avant M110, mêmes endroits, sonde de l'utilisateur : 651 000 -> 258 000 et 679 000 -> 393 000 avec les cases de 24 m.

Images avant et après aux 13 endroits : `sondes/cases.py`.
- **Les cases seules** (avant M110) : 0,22 % des pixels au plus changent nettement (plus de 24 sur 255). Seule différence trouvée à l'œil : vers 95 m, quelques touffes de fleurs apparaissent ou disparaissent un peu plus tôt ou plus tard, car la distance se mesure au milieu de la case, plus petite qu'avant.
- **Avec les modèles de M110** : 1,1 % au plus. Ces modèles ne servaient presque pas avec les grands paquets, les cases les font apparaître. Ce sont les arbres, fleurs et fougères au loin ; aux trois endroits où l'écart est le plus grand, aucune différence vue à taille réelle.
