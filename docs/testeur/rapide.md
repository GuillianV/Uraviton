# Le robot à sa vitesse (version 6, 35 m/s)

**Le joueur « rapide » joue à la vitesse de l'utilisateur, et tout le monde arrive : 192 parties sur 192, aucune bille coincée.** Le passage obligatoire le plus raté est la planche, surtout chez le débutant : 45 % de chutes. C'était 32 à 35 % avec l'ancienne conduite, mais cet écart peut encore venir du hasard.

## Lui et le robot, par le raccourci
| Mesure | Lui, 3 parties v6 | Robot rapide, 12 parties |
|---|---|---|
| vitesse moyenne ; la plus haute (m/s) | 17,7 / 16,9 / 19,2 ; 30,0 / 28,5 / 30,8 | 17,9 ; 28,7 |
| temps au-dessus de 10 ; de 16 m/s | 90 / 88 / 94 % ; 59 / 58 / 69 % | 91 % ; 67 % |
| gestes par seconde | 3,9 / 3,8 / 4,2 | 4,0 |
| longueur d'un geste, au milieu (px) | 363 / 348 / 361 | 384 |
| temps à l'arrivée | pas finie / 29,9 s, 1 chute / 20,0 s | 20 à 40 s, milieu 22 s |

**Écarts qui restent.** Le vol jaune du robot est plus court (46 m au plus, lui 52 à 69). Le robot ne coupe presque jamais au bord du vide, lui à chaque fois. Sa visée s'écarte plus en ligne droite.

## Le tutoriel, 24 parties par joueur et par voie
| | débutant | habitué | bon | rapide |
|---|---|---|---|---|
| **principal** : arrivées | 24 | 24 | 24 | 24 |
| temps court / milieu / long (s) | 74 / 85 / 111 | 46 / 48 / 51 | 42 / 42 / 43 | 24 / 25 / 33 |
| chutes par partie ; parties sans chute | 1,3 ; 7 | 0,1 ; 22 | 0 ; 24 | 0,5 ; 15 |
| mât du premier coup ; passages à côté | 16 ; 9 | 24 ; 0 | 24 ; 0 | 23 ; 1 |
| **raccourci** : arrivées | 24 | 24 | 24 | 24 |
| temps court / milieu / long (s) | 71 / 94 / 154 | 42 / 44 / 51 | 38 / 39 / 40 | 20 / 23 / 40 |
| chutes par partie ; parties sans chute | 3,8 ; 1 | 0,1 ; 22 | 0 ; 24 | 0,5 ; 14 |
| mât du premier coup ; passages à côté | 16 ; 15 | 20 ; 4 | 24 ; 0 | 24 ; 0 |

Billes coincées ou enfermées, abandons, creux fermés : 0. Avec l'ancienne conduite, voie principale : débutant 88 s, habitué 47 s.

## Où l'on tombe (chutes / venues, principal puis raccourci)
1. **Planche, les 8 m sans mur** : débutant 24 / 53 et 23 / 50 (45 et 46 %). Rapide 3 / 27 et 8 / 32. Habitué 2 / 26 et 1 / 25. Graine 18, débutant, principal, 36,7 s ; graine 14, rapide, raccourci, 14,6 s.
2. **Trou jaune** : débutant 61 / 82 (74 %), risque voulu. Rapide 0 / 23.
3. **Du tremplin sûr à la sortie de la porte** : rapide, 8 chutes en 24 parties, puis 4. Le débutant n'y tombe jamais.

![Deux chutes sur la planche](rapide/planche.jpg)

## Où il s'envole, survole un mur ou coupe : des faits, à garder
| Endroit | Lui | Robot rapide (parties sur 24, raccourci) |
|---|---|---|
| Tremplin sûr | 9 à 10 m, par-dessus le mur de la réception, à chaque partie | 24 ; 17 m au plus ; ce mur survolé 9 fois |
| Porte, vers le bord du vide | coupe l'angle par-dessus les murs à chaque partie : 8 m de vol pour 19 m de chemin au mieux | 1 |
| Bord du vide, par l'intérieur | 1 fois, par-dessus le bloc de pierre ; il touche le bord d'en face et tombe | jamais |
| Petit trou | 21 à 26 m | 24 ; 23 m |
| **Vol jaune** | **52, 59 et 69 m, 6 à 7 m de haut** ; le plus long finit au sommet | 23 ; 46 m, 7,2 m de haut |
| Grande montée, sommet, plongeon | 15 à 18 m | 14, 14 et 4 parties ; 34 m au plus |
| Grand trou | 18 m, ou jusqu'au mât | 23 ; 19 m |
| Mât | touché en plein vol, 2 fois sur 2, à 25-26 m/s | 24 fois sur 24 |

**À savoir** : le vol jaune passe au-dessus du relais « montée » sans le prendre (lui 3 fois sur 3, robot 13 parties sur 24). Une chute juste après ramènerait donc au relais « choix » (déduit, jamais vu).

## Une partie rapide, regardée
![Du tremplin jaune au mât](rapide/partie.jpg)

Raccourci, graine 4, 21,7 s, une image toutes les 0,2 s :
- **La bille n'est cachée sur aucune image regardée**, et l'ombre dit où elle va se poser. Sur les 48 parties rapides, un mur la cache 0,3 s au plus par partie (le décor n'est pas compté).
- **La caméra suit en vol**, sans traverser de mur. La suite du chemin reste à l'écran.
- Son vrai vol de 69 m, refait en images : même constat.

## Ce qui repose sur trop peu de parties
- Le rapide est réglé sur **3 parties d'une seule personne**, 72 s en tout, toutes par le raccourci. L'utilisateur n'a jamais joué le détour en v6 : la voie principale du rapide est une supposition.
- Retard et précision de la visée : supposés. Le débutant n'est réglé sur personne.
- Une à trois chutes à un endroit ne prouvent rien.
- **La hausse de la planche n'est pas prouvée** : 47 / 103 contre 28 / 83, les deux voies réunies. Un tel écart arrive par hasard environ une fois sur dix.
- Images par seconde et netteté à cette vitesse : à juger sur son téléphone.

## Refaire
```
python jeu/essais/mesurer.py jeu/niveaux/tutoriel.json              # 160 s ; ajouter raccourci pour l'autre voie
sh jeu/essais/lancer.sh /tmp/rap 2 1 niveau=res://niveaux/tutoriel.json passe=raccourci joueur=rapide trace=1 duree=90
python jeu/essais/comparer.py "a=8ec68dcbe5ebbe95:1.2-23" "b=2b0cbd8e7975c99f:4.2-34.2" "c=2b0cbd8e7975c99f:36.8-56.8" "robot=/tmp/rap"
godot --headless --path jeu res://essais/relire.tscn -- passe=raccourci session=2b0cbd8e7975c99f      # ses vols
mkdir -p /tmp/f; for i in 1 2 3 4 5; do xvfb-run -a godot --path jeu --rendering-method gl_compatibility --resolution 390x844 --fixed-fps 15 res://essais/film.tscn -- niveau=res://niveaux/tutoriel.json passe=raccourci joueur=rapide graine=4 tous=0.2 sortie=/tmp/f/$i.jsonl photos=/tmp/f part=$i/5 & done; wait
```
Cartes des chutes, principal puis raccourci : `rapide/cartes.jpg`.
