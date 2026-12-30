# Le banc d'essai : ce qui coûte du temps sur un téléphone

Une page qui rejoue douze fois les mêmes 6,5 secondes d'une partie de l'utilisateur (version 12, les premiers virages), chaque fois en changeant une chose. Ceci est la deuxième page, `banc2` (M115) : le lissage d'abord. Elle ne fait pas partie du jeu.

## La faire et l'essayer
```
python -m espace.developpeur.banc                                     # 10 à 30 s ici ; refaite depuis le jeu/ du moment
python -m espace.developpeur.navigateur_banc DOSSIER 360x614 dessins=2 # un seul à la fois ; aussi 932x516
python -m espace.developpeur.navigateur_banc DOSSIER 120x204 sans_chrono # avec les dix dessins du téléphone
```
`dessins=2` ne sert qu'ici : sans carte graphique, dix dessins en grand durent plus qu'un essai. Le téléphone en fait toujours dix. L'essai dépend beaucoup de la charge du serveur : à 45 de charge, la page met 80 s à s'ouvrir.

La page sort dans `/base/developpeur/espace/developpeur/banc/export` (40 Mo), que git ignore : elle ne part pas avec `base envoyer`. Le fichier à ouvrir est `index.html`.

## Sur le téléphone
1. Fermer les autres applications, téléphone pas en charge et pas chaud. Pliant ouvert.
2. Quand la phrase s'affiche et que le niveau est là, poser un doigt et le laisser : l'écran peut ralentir quand personne ne touche. Rien ne démarre sans doigt.
3. Moins de 2 min plus tard, les douze résultats s'affichent, sur un seul écran. Durée calculée, pas mesurée sur un téléphone : environ 105 s.

## Lire les résultats
| Mot | Ce que c'est |
|---|---|
| en gros | temps moyen d'une image, en millièmes de seconde : 8,3 pour 120 images par seconde, 16,7 pour 60 |
| médian, 95 %, pire | une image sur deux est plus rapide ; 95 sur 100 sont plus rapides ; la plus lente |
| processeur | la durée du travail du jeu avant de rendre la main au navigateur |
| carte | la durée du dessin, si le navigateur la donne ; sinon « ? » |
| triangles | les vrais, exemplaires compris, en moyenne sur l'essai ; calculés après les mesures par `banc/compte.gd`. Le compteur de Godot 4.8 oublie les exemplaires |
| appels | comptés par Godot, pour un dessin |
| x10 | l'image a été dessinée dix fois ; les temps sont déjà divisés |
| lissages permis | ce que le navigateur dit savoir faire, pour RGBA8 puis pour le format des couleurs du jeu (RGB10_A2) |
| Lissage 2x, vrai | le téléphone a vraiment donné 2 points par pixel. « le téléphone fait 4x » : il en a donné 4, **cet essai est alors un « Tout » de plus et ne dit rien de 2x** |
| doigt levé | le doigt a quitté l'écran pendant cet essai : ne pas s'y fier |
| aucune image | rien n'a été mesuré : cet essai ne compte pas, il est à refaire |

- **Ce qu'une chose coûte** : la ligne « Tout » moins la ligne sans elle, dans les temps en gros.
- **Les trois « Tout »** (1, 7, 12) sont le même essai. Leur écart est le doute : un gain plus petit ne prouve rien. S'ils montent, le téléphone a chauffé ; comparer alors chaque essai au « Tout » le plus proche.
- **Le lissage** : 1 est 4x, puis 2x, FXAA, sans. FXAA moins « sans lissage » est le prix du FXAA. Ce qu'il fait à l'image : `lissage.md`.
- Image longue alors que ni `processeur` ni `carte` ne le sont : le temps part ailleurs, dans le navigateur.
- **Quelle case garder** : comparer « Tout, cases de 24 m », « Cases de 48 m », « Cases de 16 m » et « Paquets d'avant », `carte` et `processeur` ensemble : moins de triangles soulage la carte, plus d'appels charge le processeur. Le réglage est `cell_m` dans `jeu/art/ile_vivante.gd`, un seul nombre.
- Les gains ne s'additionnent pas : « Presque rien » dit ce qu'on gagne en coupant tout à la fois.

**Dix dessins par image, pour tous les essais.** Une image attend toujours l'écran, et ses téléphones ne donnent pas `carte`. Avec dix dessins, un dessin se lit par pas de 1,7 ms à 59 Hz et de 0,8 ms à 120 Hz. Revers : ce que le jeu ou le navigateur ne fait qu'**une fois par image** est divisé par dix, donc presque invisible.

**La vraie bille** (essai 11) repart du départ du niveau et reçoit les gestes de sa partie par `push()`, la porte du doigt, avec ses chocs, sa conduite, sa caméra, ses sons et le chrono. L'image dessinée reste celle des autres essais : la différence avec « Tout » est donc le calcul seul. Il suit le temps réel (120 pas par seconde), comme dans le jeu : si un dessin dure 20 ms, il compte 2,4 pas par dessin. Dans les autres essais, les mêmes calculs tournent aussi, avec une bille qui attend.

## Résultats de banc2 (30/12, `/avis/bancs.jsonl`, temps moyen d'un dessin en ms)
| Essai | Habituel, 360 x 666 | Pliant, 932 x 568 |
|---|---|---|
| tout : début, milieu, fin | 15,1 / 15,1 / 15,1 | 7,0 / 9,1 / 10,5 |
| lissage 2x | 10,2 | 5,0 |
| **lissage FXAA** | **8,0** | **4,0** |
| sans lissage | 5,0 | 2,9 |
| résolution 0,75 | 10,4 | 5,8 |
| sans objets | 14,6 | 8,4 |
| paquets d'avant / 48 m / 16 m | 17,8 / 15,7 / 15,0 | 9,8 / 9,1 / 9,4 |
| vraie bille qui roule | 15,1 | 9,4 |

- **Habituel** : aucune dérive. FXAA à la place de 4x gagne 7,0 ms par dessin ; il coûte 3,0 ms de plus que « sans lissage ». Le calcul de la bille ne se voit pas. Les cases de 24 m gagnent 2,8 ms sur les paquets d'avant, 16 m n'apporte rien de visible.
- **Pliant** : « Tout » passe de 7,0 à 10,5 ms, sans doute la chaleur. Seuls les essais 2 à 5, proches du premier « Tout », se lisent : FXAA y gagne 3,0 ms, avant la dérive. Objets, cases et vraie bille : rien à conclure.
- Le doigt était levé pendant les essais 1 à 3 de l'habituel et 3 du pliant ; sur l'habituel, « Tout » donne pourtant le même temps doigt posé (7 et 12).
- 2x est plus rapide que 4x sur les deux : ils n'y sont donc pas le même lissage. Les valeurs permises, elles, ne se lisent qu'à l'écran.

## Une ligne « banc »
La page en envoie douze, une par essai, toutes à la fin, par le même chemin que le journal du jeu :
```
{"kind":"banc","t":164.75,"essai":1,"largeur":360,"hauteur":614,"doigt":1,"dessins":1,"triangles":108333,"appels":144,"images":9,"moyenne":603.68,"mediane":533.4,"p95":833.3,"pire":833.3,"processeur":601.51,"carte":636.03}
```
Que des nombres, sauf `kind`. Temps en millièmes de seconde. `carte` manque si le navigateur ne la donne pas. **Sans image à mesurer**, `images` vaut 0 et les temps comme `appels` manquent :
```
{"kind":"banc","t":165.55,"essai":7,"largeur":360,"hauteur":614,"doigt":1,"dessins":1,"triangles":89511,"images":0}
```
Les noms sont ceux de M098, aucun ne s'ajoute : si 2x est vrai ou non se lit donc **seulement à l'écran**, il faut une capture. **Les numéros `essai`, eux, ont changé de sens** :

| `essai` | | `essai` | |
|---|---|---|---|
| 1 | tout, cases de 24 m (le jeu, 4x) | 7 | tout, au milieu |
| 2 | lissage 2x | 8 | paquets d'avant M106 |
| 3 | lissage FXAA, sans 4x | 9 | cases de 48 m |
| 4 | sans lissage | 10 | cases de 16 m |
| 5 | résolution 0,75 | 11 | vraie bille qui roule |
| 6 | sans objets | 12 | tout, à la fin |

Enlevés : mer, ciel et herbe, 1 ms au plus chacun sur `banc1`, et « presque rien », déjà connu (3,4 ms et 1,8 ms).

**Les lignes déjà reçues** (`/avis/bancs.jsonl`, 30/12, page `banc1`, dix par séance) gardent les anciens numéros : 1 tout, 2 sans ombre, 3 mer unie, 4 ciel uni, 5 sans herbe, 6 sans objets, 7 sans lissage, 8 résolution 0,75, 9 presque rien, 10 tout, encore. Leurs `triangles` sont ceux du compteur de Godot, trop bas. Ne pas comparer `essai` ni `triangles` d'une page à l'autre.

Le site accepte déjà ces lignes, rien à y changer pour elles. Pour cette page-ci : la mettre dans un nouveau dossier (`banc2`...) et changer dans `serveur/site/banc.html` l'adresse `../banc1/`, et `VERSION`, qui sert à les distinguer. C'est à l'utilisateur. Même sans le site, les résultats restent à l'écran : une capture suffit. La page envoie aussi un `pret` et un `debut` du jeu qu'elle contient : ce n'est pas une partie.

## Ce que le banc ne dit pas
- **Pourquoi sa vraie partie fait 12 à 16 ms par image quand un dessin en prend 7,6** : l'essai 11 dit la part du calcul de la bille, pas celle du travail fait une fois par image. **Supposé** : l'écran y est pour beaucoup. À 120 Hz, une image prête en un peu plus de 8,3 ms attend le tour suivant et en dure 16,7.
- 6,5 secondes d'un seul endroit, celui où son téléphone descendait à 46 images par seconde. Pas l'île d'accueil.
- Couper tous les objets gagnait 4 ms sur l'habituel et rien de visible sur le pliant : l'écart entre deux tailles de case sera peut-être trop petit pour être vu.
- Une carte graphique peu chargée ralentit d'elle-même : le chrono peut alors cacher une partie d'un gain.
- Plus d'essai sur l'ombre : depuis M101, le soleil n'a plus de carte d'ombre en partie, il n'y a rien à couper. « Avant M101 » n'y est pas : il faudrait une seconde île entière en mémoire, avec ses anciennes matières, et elle pèserait sur tous les autres essais. Pour comparer, faire une seconde page depuis le `jeu/` d'avant.
- Les paquets d'avant, de 48 et de 16 m sont en mémoire pendant tous les essais, cachés.
- Le lissage 2x n'a jamais été vu ici : ce navigateur donne 4x quand on demande 2x.
- Il n'y a pas de carte graphique ici : les temps de l'exemple ne valent rien, ils montrent seulement que la page marche.

## Ce que chaque essai change vraiment
Part des pixels qui changent par rapport à « Tout », vent et mer figés, à un endroit du trajet (`espace/developpeur/sondes/coupes.gd`, mode d'emploi en tête) :

| Essai | 360 x 614 | 932 x 516 |
|---|---|---|
| lissage 2x (4x ici) | 0 % | 0 % |
| FXAA, sans lissage | 11 %, 5,4 % | 14 %, 9,0 % |
| résolution 0,75, sans objets | 42 %, 16 % | 41 %, 19 % |
| paquets d'avant / 48 m / 16 m | 9,1 / 6,4 / 0,2 % | 5,3 / 4,8 / 2,7 % |
| tout au milieu et à la fin, vraie bille | 0 % | 0 % |

FXAA change plus de pixels que « sans lissage », car il touche aussi un peu l'intérieur des formes ; pour les écarts nets, c'est l'inverse (`lissage.md`).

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
