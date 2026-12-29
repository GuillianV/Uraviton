# Version 10 : le tremplin du raccourci à 8 m

**Rien n'empêche de publier ce changement.** Au robot, le raccourci se joue comme avant : même part de sauts ratés, toutes les parties arrivent, aucune bille coincée, aucun mur traversé.

**Un point de la mission n'est pas tenu au sens strict** : avec les mêmes gestes, la bille ne refait pas exactement le même trajet. Ce n'est pas la forme du chemin, qui n'a changé qu'à la fourche (voir plus bas).

Avant : `d66f437^`. Après : `e282c5b`.

## Le raccourci, au robot
| Avant -> après | Débutant | Habitué | Rapide |
|---|---|---|---|
| Niveau entier, 24 parties : arrivées | 24 -> 24 | 24 -> 24 | 24 -> 24 |
| billes coincées, enfermées, abandons | 0 -> 0 | 0 -> 0 | 0 -> 0 |
| temps du milieu | 84 -> 84 s | 43 -> 43 s | 20 -> 21 s |
| chutes, partout dans le niveau | 54 -> 70 | 2 -> 4 | 8 -> 10 |
| dont chutes / sauts au trou de 6 m | 25 / 44 -> 41 / 64 | 0 / 24 -> 2 / 26 | 0 / 24 -> 1 / 25 |
| **Fourche et trou seuls : chutes / sauts** | **242 / 390 (62,1 %) -> 259 / 415 (62,4 %)** | 1 / 71 -> 1 / 71 | 0 / 58 -> 0 / 55 |

Le « bon » : 24 arrivées, 0 chute, avant comme après.

Sur 24 parties, le débutant semblait tomber plus. Sur un morceau du niveau qui part 28 m avant le choix, avec bien plus de sauts, l'écart disparaît. Il sort moins souvent par les côtés (34 chutes -> 18), mais il saute toujours trop court : la largeur n'y change rien.

![La fourche, avant à gauche, après à droite : débutant, 24 parties](tremplin/fourche.png)

## Les murs
**0 traversé en 35 000 tirs**, à 25, 30 et 35 m/s, la moitié avec un doigt qui pousse vers le mur : tout le raccourci jusqu'à 46 m, la voie sûre de 255 à 290 m, et les cinq pointes où deux murs se rejoignent. La sonde sonne bien : murs retirés exprès, elle le voit.

On peut passer **par-dessus** une pointe, comme avant et comme le plan le permet. Au raccord élargi, à 35 m/s doigt poussé : 199 fois sur 361 avant, 195 sur 354 après.

## Hors du raccourci
- **La forme est la même.** 27 181 triangles solides sont identiques. Les autres (1 241 avant, 1 265 après) sont tous à la fourche, z de -117 à -141.
- **À la fourche**, le mur droit de la voie sûre commence 1 m plus loin (x -2,56, z -136,44). Voie sûre jouée par le robot à cet endroit, 24 parties par joueur, avant et après : 144 arrivées sur 144, 0 chute, 0 bille coincée.
- **Le trajet diffère quand même.** Sur 8 de ses parties rejouées, l'écart commence entre 2 et 15 s, loin de la fourche, par moins d'un millimètre, puis grandit : 10 cm atteints entre 4 et 75 s.
- **Une différence de rien fait pareil** : l'ancien tracé, bille décalée d'un millième de millimètre au départ, donne 10 cm d'écart entre 6 et 75 s. Rejouer deux fois la même version donne le même trajet, au bit près. Cause supposée : la liste des triangles a changé, donc l'ordre des calculs aussi.
- **Conséquence** : à graine égale, deux tracés ne donnent pas la même partie. Un total sur 24 parties contient du hasard.

## Défauts, tous là avant
| Défaut | Chiffres | |
|---|---|---|
| Le débutant rate le saut du raccourci | 62 % des sauts, presque toujours trop courts. Le risque est voulu, et la voie sûre existe | peut attendre |
| La planche | débutant : 19 chutes sur 49 passages, avant et après | peut attendre |
| Le rapide sort à la « lèvre sûre » | 4 sur 28 avant, 6 sur 31 après ; le chemin y est identique | peut attendre |

## Pas vérifié
Un vrai téléphone. L'île autour, la vue et les triangles affichés : autre mission. Ses vrais grands vols : refaits par le poste niveaux.

## Refaire
COPIE : le jeu copié avec un seul fil de physique, comme dans `lancer.sh`. Pour « avant », y mettre le `tutoriel.json` de `d66f437^`. Les morceaux sont dans `docs/testeur/tremplin/`, à copier dans `COPIE/niveaux/`.
```
python jeu/essais/mesurer.py jeu/niveaux/tutoriel.json raccourci --sortie /tmp/m
godot --headless --path COPIE --fixed-fps 60 res://essais/robot.tscn -- niveau=res://niveaux/morceau_apres.json passe=raccourci joueur=debutant graine=101 parties=12 duree=120 sortie=/tmp/a.jsonl   # sans passe= : la voie sûre
godot --headless --path COPIE --fixed-fps 60 res://essais/murs.tscn -- chemin=raccourci de=0 a=11.4 pas=0.5 phases=4 vitesse=35 doigt=26   # ou pointe=1
godot --headless --path COPIE --fixed-fps 60 res://essais/triangles.tscn -- /tmp/apres.txt
godot --headless --path COPIE --fixed-fps 60 res://essais/memes_gestes.tscn -- session=8ec68dcbe5ebbe95 par=partie sortie=/tmp/apres.bin   # decale=0.000001 : le contrôle
python jeu/essais/deux_traces.py triangles|gestes AVANT APRES
```
