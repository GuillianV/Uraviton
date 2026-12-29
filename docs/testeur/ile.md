# L'île fait-elle tomber à tort ?

**Non pour une bille qui roule : sur le chemin, contre un bord ou un mur, aucune n'est comptée tombée. Aucune ne reste bloquée.** Une seule vraie fausse chute en 17 712 lancers, sur un rebond à 35 m/s. Le défaut le plus fréquent est à l'image : la bille s'enfonce dans la paroi d'un trou avant d'être ramenée.

Mesuré sur l'île habillée et branchée (a1933b1), dont le terrain a changé depuis M048. Les deux terrains donnent les mêmes défauts.

## Les défauts, du plus grave au moins grave
**1. La bille s'enfonce dans les parois raides avant la chute.** 20 fois en 192 parties du robot, dont 16 chez le débutant. La règle ne compte que la pelouse assez plate : dans une paroi, la bille continue jusqu'à la hauteur de chute. Aucun effet sur le résultat de la partie.

| Où | Fois | Exemple à rejouer (débutant) |
|---|---|---|
| bout du ravin de la planche, z -84 | 13 | principal, graine 5, 51,6 s, (-1,3 ; -1,5 ; -84,2) |
| paroi du trou jaune, z -145 | 6 | raccourci, graine 23, 60,4 s, (6,1 ; -2,0 ; -145,1) |
| grand trou, z -238 | 1 | principal, graine 6, 80,5 s, (11,0 ; -2,4 ; -237,8) |

Avec les lancers : 28 billes enfoncées plus de 0,1 s. La pire, au grand trou : 0,5 s et 5 m de descente (graine 2, tir 7605, (8,6 ; -6,1 ; -232,0)).

![À gauche graine 5, à moitié dans la paroi ; à droite graine 23, au moment où elle y entre](ile/paroi.jpg)

**2. Un rebond sur l'arête du bord est compté comme une chute.** 1 lancer sur 17 712 : graine 1, tir 2972, 35 m/s depuis le tremplin sûr. La bille passe par-dessus les murs et tape l'arête du bord du vide en (3,23 ; 0,32 ; -57,86), 1 cm dans la pelouse. Sans la règle, elle remontait sur le chemin. C'est là que l'utilisateur coupe l'angle, mais ce n'est arrivé dans aucune de ses parties ni dans celles du robot.

![Blanc : avant. Rouge : comptée tombée. Jaune : la suite sans la règle](ile/rebond.jpg)

**3. À savoir : la chute compte plus tôt**, de 0 à 0,49 s, 0,1 s en moyenne. C'est l'effet voulu de la règle.

## Ce qui a été essayé
| Question | Essai | Résultat |
|---|---|---|
| Bille posée | 574 667 places, tous les 0,1 m : sol, bords, dessus des murs | 0 fausse chute ; marge la plus petite 0,13 m, bord gauche du tremplin jaune (0,07 ; 0,5 ; -138,89). Pelouse levée de 0,2 m exprès : 8 810 alertes |
| Bille lancée | 17 712 lancers de partout, 8 à 35 m/s, 12 directions, la moitié avec le doigt | 0 comptée tombée en roulant ; 11 en touchant un bord, qui tombaient pour de bon ; 1 rebond (défaut 2) |
| Bille bloquée | les mêmes lancers, la recherche de creux et le robot | 0 coincée, 0 creux fermé. 17 billes au repos sur un mur (8) ou au pied d'un bord (9) : toutes repartent avec un geste de 300 pixels |
| Ses parties v4 et v6 | 3 035 places enregistrées, trajet complété tous les 5 cm | ses deux vraies chutes, rien d'autre ; grand vol sans perte |

Une bille passée par-dessus un mur et posée sur la pelouse est une chute : c'est la règle, pas un défaut.

## Le robot, avec et sans l'île
24 parties par joueur et par voie. Toutes arrivent. « Sans » : mêmes chiffres que `rapide.md`.

| avec / sans | débutant, principal | débutant, raccourci | rapide, principal | rapide, raccourci |
|---|---|---|---|---|
| chutes en 24 parties | 30 / 32 | 97 / 90 | 16 / 11 | 14 / 12 |
| parties sans chute | 7 / 7 | 1 / 1 | 15 / 15 | 14 / 14 |
| temps du milieu (s) | 85 / 85 | 94 / 94 | 25 / 25 | 23 / 23 |
| planche ouverte, chutes / venues | 20/50 ; 24/53 | 20/47 ; 23/50 | 5/30 ; 3/27 | 9/34 ; 8/32 |
| trou jaune | – | 71/93 ; 61/82 | – | 0/24 ; 0/23 |

**L'île n'ajoute pas de chute** : dans chaque partie, la première part du même bord avec et sans elle. Ensuite le retour vient plus tôt et la suite n'est plus la même partie ; les écarts viennent de là. L'habitué (2 chutes par voie) et le bon (0) ne changent pas.

## Pas vérifié
- Un vrai téléphone, et la fluidité avec l'île.
- Un vrai doigt : le robot et les lancers poussent par la même porte que lui, sans toucher l'écran.
- Ses parties sont relues place par place, pas rejouées dans le moteur : entre deux places, le trajet est supposé droit.

## Refaire
```
ile="godot --headless --path jeu --fixed-fps 60 res://essais/ile.tscn -- niveau=res://niveaux/tutoriel.json"
$ile quoi=marges sortie=/tmp/m.jsonl                                      # 30 s ; monte=0.2 fait sonner l'alerte
for p in 0 1 2 3 4 5; do $ile quoi=tirs pas=8 graine=1 part=$p/6 sortie=/tmp/t$p.jsonl & done; wait    # 2 min ; puis graine=2
$ile quoi=tirs pas=8 graine=1 tirs=2972 suivi=1 sortie=/tmp/un.jsonl      # un seul lancer, dix places par seconde
$ile quoi=traces session=2b0cbd8e7975c99f sortie=/tmp/v.jsonl             # aussi 8ec68dcbe5ebbe95 et 0fd75a7708d9e458
python jeu/essais/mesurer.py jeu/niveaux/tutoriel.json                    # le robot, 160 s ; ajouter raccourci
```
« Sans » : une copie du niveau où `decor` est vide. Les parties ont été jouées avec l'ancien décor, retiré depuis ; sans décor, mêmes chutes sur 6 parties refaites.
