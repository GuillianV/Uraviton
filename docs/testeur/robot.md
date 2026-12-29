# Le robot face à la vraie partie (version 1)

**L'habitué conduit à peu près comme l'utilisateur** : vitesse, rythme, longueur et durée des gestes sont à 12 % près au milieu de chaque série. Deux écarts : il passe la planche moins vite, et ses gestes longs durent un peu plus. Il est réglé sur **une seule partie de 73 s** : il sert à comparer deux terrains ou deux réglages, pas à prédire combien de fois l'utilisateur tombera.

| Mesure | utilisateur | partie 2 | débutant | habitué | bon |
|---|---|---|---|---|---|
| parties ; minutes jouées | 1 ; 1,2 | 1 ; 0,8 | 60 ; 71,9 | 180 ; 215,7 | 60 ; 71,9 |
| vitesse moyenne (m/s) | 7,1 | 7,5 | 7,4 | 7,4 | 8,2 |
| vitesse, quarts (m/s) | 5,0 / 7,1 / 9,4 | 5,3 / 8,5 / 10,4 | 5,6 / 7,7 / 9,6 | 6,0 / 7,5 / 9,1 | 7,2 / 8,4 / 9,6 |
| gestes par seconde | 1,57 | 1,77 | 1,69 | 1,62 | 1,92 |
| longueur d'un geste, quarts (px) | 110 / 162 / 213 | 188 / 242 / 312 | 125 / 161 / 215 | 117 / 145 / 191 | 95 / 120 / 174 |
| durée d'un geste, quarts (s) | 0,15 / 0,20 / 0,30 | 0,14 / 0,15 / 0,20 | 0,13 / 0,17 / 0,23 | 0,15 / 0,22 / 0,38 | 0,12 / 0,17 / 0,28 |
| gestes de plus de 0,5 s | 11 % | 4 % | 3 % | 12 % | 11 % |
| pause entre deux gestes, quarts (s) | 0,20 / 0,25 / 0,34 | 0,19 / 0,25 / 0,36 | 0,27 / 0,37 / 0,48 | 0,22 / 0,28 / 0,38 | 0,18 / 0,23 / 0,32 |
| temps doigt posé | 52 % | 40 % | 34 % | 49 % | 50 % |
| gestes où la caméra tourne de plus de 60°, par minute | 2,5 | 3,9 | 0,7 | 2,3 | 2,7 |
| planche : vitesse moyenne (m/s) | 7,3 | 8,4 | 5,3 | 6,2 | 6,9 |
| planche : temps doigt posé | 83 % | 78 % | 61 % | 86 % | 89 % |
| planche : chutes / traversées | 0 / 3 | 3 / 1 | 42 / 5 | 83 / 257 | 11 / 148 |
| chutes par minute, partout | 0,00 | 6,57 | 1,70 | 0,76 | 0,22 |

« Quarts » : un quart des valeurs est sous le premier nombre, la moitié sous le deuxième, trois quarts sous le troisième. « Partie 2 » : session 4ec1268d16c4c660, 46 s, 5 chutes, sans avis. On ne sait pas qui jouait.

- **Zéro chute chez l'utilisateur ne contredit pas l'habitué** : 70 de ses 180 parties (39 %) n'en ont pas non plus.
- La ligne « caméra » n'a pas servi au réglage : elle tombe juste d'elle-même.
- **Où l'habitué tombe** : 80 chutes sur 164 sur la planche et à ses deux bouts. Carte : `robot/chutes_habitue.png`, nord en haut.

## Les réglages (`jeu/essais/joueur.gd`)
| Réglage | Débutant | Habitué | Bon | D'où il vient |
|---|---|---|---|---|
| vitesse visée (m/s), et son écart | 11,5 ; 2,5 | 11,5 ; 2 | 12,5 ; 1 | mesuré : vitesse tenue |
| vitesse visée sur passage étroit (m/s) | 9,5 | 9,5 | 10 | mesuré, 3 passages seulement |
| durée d'un geste, pause (s) | 0,18 ; 0,3 | 0,2 ; 0,21 | 0,16 ; 0,18 | mesuré |
| geste le plus court (px), hors bord du vide | 100 | 100 | 80 | mesuré : longueur des gestes |
| doigt gardé posé : passage étroit, ailleurs | 40 %, 5 % | 75 %, 14 % | 90 %, 14 % | mesuré : 83 % du temps sur la planche |
| retard (s) | 0,35 | 0,25 | 0,2 | **supposé** (0,25 vient de ma fiche) |
| erreur de visée, de longueur | 18°, 35 % | 10°, 25 % | 6°, 12 % | **supposé** |
| gestes ratés | 5 % | 2 % | 0,5 % | **supposé** |
| part de ce qu'il prévoit pendant le retard | 0,5 | 0,8 | 1 | **supposé** |

« Mesuré » vaut pour l'habitué. **Débutant et bon sont supposés**, placés autour de lui ; la partie 2 laisse penser qu'on tombe en poussant fort, pas en roulant doucement.
**Supposé aussi** : le trajet choisi ; comment un humain s'adapte à une bille plus lourde. À refaire dès qu'une partie de la version 2 arrive.

## Le creux fermé est trouvé
```
godot --headless --path /tmp/v1/jeu --fixed-fps 60 res://essais/enfermee.tscn -- image=/tmp/creux.png     # 25 s ; version 1 : voir « Refaire »
```
**Dans la version 2 reçue le 29/12, les coins sont pleins : 0 creux fermé**, 3 recherches sur 3 (même commande avec `--path jeu`, `graine=1`, `2`, `3`). Dans la version 1 :

**Deux creux, pas un** : x -9, z -19 (celui de l'utilisateur) et **x -19, z -19**, derrière l'autre coin coupé. 0 bille sur 100 en ressort en 20 s, avec des gestes jusqu'à 370 px. Image : `robot/creux.png`, en rouge.
- Une bille est posée tous les 50 cm sur tout ce qui est solide (5162), puis poussée dans tous les sens. Celles qui ne reviennent ni au chemin ni par une chute désignent un creux ; 100 autres le vérifient.
- 12 recherches sur 12 (6 graines, avec le chemin entier ou un chemin court) trouvent ces deux creux et rien d'autre. Sur une copie du terrain sans les deux coins, 3 sur 3 ne trouvent rien.
- Limite : un creux plus étroit que 50 cm pour le centre de la bille peut passer entre deux billes posées.
- En jeu, le robot note aussi `enfermee` après 8 s dans le même coin malgré 5 directions. Parti du creux : 3 fois sur 3. **Parti du départ, il n'y est jamais tombé en 300 parties** : c'est donc la recherche ci-dessus qu'il faut lancer sur chaque niveau.

## Vu en passant
**La bille saute encore, rarement, à l'entrée des virages** (z = 0, x de -19 à -11), toujours à 10 m/s ou plus : 5 fois en 300 parties, de 4 à 7 cm d'après sa vitesse vers le haut. Exemple : graine 41 de l'habitué, à 23,4 s. Avant la correction du développeur : 221 sauts en 300 parties, avec l'ancien robot.

## Avec la bille lourde de la version 2
**À ne pas lire comme une prévision** : personne n'a encore joué cette version, et le robot n'a pas été réglé dessus. Même habitué, 120 parties, 144 minutes :

| Mesure | Version 1 | Version 2 |
|---|---|---|
| chutes par minute | 0,76 | 2,08 |
| parties sans chute | 70 sur 180 | 7 sur 120 |
| planche : chutes / traversées | 83 / 257 | 93 / 37 |
| longueur d'un geste, milieu (px) ; gestes par seconde | 145 ; 1,62 | 321 ; 2,21 |
| temps au-dessus de 10 m/s | 15 % | 27 % |

- 142 chutes sur 299 au bord nord de la plaine, devant le vide (31 sur 164 en version 1) : la bille n'est pas arrêtée ou tournée à temps. Carte : `robot/chutes_habitue_v2.png`.
- Le robot vise toujours les mêmes vitesses, donc il allonge ses gestes, jusqu'au plus long permis (370 px). Un humain ralentira peut-être : c'est la première chose à regarder dans la prochaine partie.
- Sauts à plat : 7 en 120 parties, dont 4 à l'entrée des virages.
- `repart_seule` et `jointures.gd` sont adaptés à cette bille : 0 fausse alerte en 18 parties, 0 saut en 240 passages droits. Une fausse poussée de 1 m/s, ajoutée exprès, est vue 21 fois sur 51 : l'alerte en manque donc une partie.

## Refaire, et jouer un niveau
Les chiffres de la version 1 se refont sur elle :
```
mkdir /tmp/v1 && git archive d6a538b jeu | tar -x -C /tmp/v1 && cp -r jeu/essais /tmp/v1/jeu/
godot --headless --path /tmp/v1/jeu --import
```
Puis, depuis la racine, avec `/tmp/v1/jeu/essais/lancer.sh` pour la version 1 ou `jeu/essais/lancer.sh` pour la version 2 :
```
sh /tmp/v1/jeu/essais/lancer.sh /tmp/hab 30 1 joueur=habitue duree=72 trace=1      # 180 parties : 80 s ; debutant et bon : 10 au lieu de 30
python jeu/essais/comparer.py "utilisateur=d679cb8968b9aaa1:2.9-75.5" "partie 2=4ec1268d16c4c660" "habitué=/tmp/hab"
python jeu/essais/carte.py /tmp/hab /tmp/carte.png
```
- **Niveau** : ajouter `scene=res://niveaux/x.tscn chemin=/tmp/chemin.json`, une liste de points `[[x, y, z], ...]` du départ à l'arrivée, au robot comme à la recherche de creux. Essayé sur un chemin du terrain d'essai : 10 arrivées sur 10. `carte.py` ne dessine encore que le terrain d'essai.
- **Autre bille** : ajouter une valeur de `conduite.tres`, par exemple `push_mps_per_pixel=0.04`.
- **Une graine redonne la même partie, seule ou dans un lot.** Ce n'était plus vrai en cours de mission pour une partie jouée après d'autres : corrigé, et vérifié sur la graine 157.
- **`navigateur.py`** : le total « reçu » est juste avec deux doigts, comme celui du jeu. L'essai levait aussi le mauvais doigt : corrigé.
