# La nouvelle caméra peut-elle partir dans la version 12 ?

**Rien n'empêche.** Le robot arrive toujours, ne reste jamais coincé et ne tombe pas plus qu'avant ; grand vol et passages d'expert restent faisables. **Mais un défaut nouveau est à revoir : au « bord du vide 2 », le joueur rapide sort dans le virage, 0 -> 8 chutes sur 96 parties.** Dans ses propres gestes, l'utilisateur n'y tombe pas.

**Moment exact à revoir : joueur rapide, voie principale, graine 109, de 10,4 à 12,1 s.** Avec l'ancienne caméra, la même graine passe.

![En haut l'ancienne caméra, en bas la nouvelle : à 12,1 s la bille est dans l'herbe, dehors](v12_camera/bord_du_vide.jpg)

Jugé : e0f8fb1 (après) contre la version juste avant (avant). Les temps sont ceux du robot ; le chrono de l'image a 0,4 s de moins.

## Ce qui était demandé
| Question | Réponse | Mesuré |
|---|---|---|
| 1. Colonne « Après » | Remplie dans `virages.md` | virages en retard 23 -> 5, retour 1,22 -> 0,61 s |
| 2. Séries vers soi (18 -> 33°) et de côté (23 -> 33°) | **Surtout l'effet de gestes faits pour l'ancienne vue.** Un petit recul est vrai : quand le pouce corrige chaque geste pendant que la caméra tourne et que la bille roule vite | Robot qui voit la nouvelle vue, tableau dessous |
| 3. Rebond à 78,8 s | **Oui, la caméra a raison de tourner** : la bille repart à 0°, dans le sens du chemin | 0,5 s après le mur, elle a 14° de retard, contre 63° avant. Elle dépasse de 9 à 16° pendant 0,3 s |
| 4. Robot de masse, 336 parties de chaque côté | Toutes arrivées, 0 bille coincée. Chutes 171 -> 148, écart dans le hasard. **Demi-tours non voulus du débutant 17 -> 51** (défaut 2) | Débutant 105 -> 85 chutes ; rapide 28 -> 29, et 36 -> 29 au raccourci ; habitué au raccourci 2 -> 5 |
| 5. Grand vol, passages d'expert | **Toujours faisables** | Ses vrais vols jaunes : 44, 43, 46 m avant et après. Rapide au raccourci, sur 24 parties : tremplin 24 -> 24, vol jaune 24 -> 23, grand trou 18 -> 22, mât touché en plein vol 23 -> 24 |

Écart entre la bille et ce que le pouce demande, au milieu / une fois sur dix, 40 graines sur un sol plat :

| | Sans élan | Élan moyen | Lancée vite |
|---|---|---|---|
| Même geste de côté répété | 92 / 108° -> 2 / 5° | 73 / 85° -> 3 / 7° | 40 / 51° -> 8 / 10° |
| De côté, corrigé à chaque geste | 22 / 29° -> 3 / 10° | 17 / 21° -> 4 / 9° | **10 / 16° -> 12 / 21°** |
| Vers soi, corrigé à chaque geste | 5 / 20° -> 7 / 29° | 8 / 16° -> 10 / 19° | **3 / 12° -> 10 / 24°** |
| De côté puis vers soi, corrigé | 13 / 20° -> 6 / 26° | 11 / 15° -> 7 / 19° | **3 / 8° -> 10 / 26°** |

Vers soi, le même geste répété reste juste (2°, avant et après). C'est ce que fait l'utilisateur dans ses vraies parties : vers lui, il répète plus qu'il ne corrige.

## Défauts
**1. Bord du vide 2 (à revoir d'abord).** La bille sort par l'extérieur du virage, x -9,7, z -51 à -58, à 12 à 22 m/s.
- **Cause** : tant que les gestes se ressemblent à l'écran (moins de 35°), la poussée garde la direction du premier. Ici la vue tourne de 177° à 62° pendant la série : la poussée part jusqu'à 115° à côté de ce que vise le pouce.
- **Il faut les deux ensemble** : même garde avec l'ancienne vitesse de rotation, 0 chute ici sur 96.
- **Au pire** : un pouce qui prévoit la rotation de la vue y tombe 64 fois en 96 parties (0 avant). C'est un joueur supposé, pas observé.
- **Lui** : ses 8 passages, repris 3 fois chacun avec la nouvelle caméra, restent sur le chemin (x -8,5 au plus loin).
- **Fausse piste** : enlever la garde pour les gestes de côté aide le rapide (29 -> 15 chutes en tout) mais perd le débutant (85 -> 166). À essayer par le développeur : finir la série quand la vue a trop tourné. Je ne l'ai pas essayé.

**2. Demi-tours non voulus du débutant : 17 -> 51 sur 96 parties.** Après un mur, la caméra part parfois du mauvais côté puis revient (graine 108, 11,1 à 13,3 s). Ils sont brefs : temps à l'envers 1,82 -> 1,26 s par partie, chute dans les 5 s 2 -> 3 fois. Avec l'ancienne vitesse de rotation : 7.

**3. Début d'un geste vers l'avant lu avec l'ancienne direction : 4 -> 8 gestes sur ses 702.** Juste après une série de côté ou vers soi, les premiers pixels suivent encore la série. Le plus net : 46,4 s de sa session d2797d47abe12e31, 47 % du geste.

## Pas vérifié
- Comment l'utilisateur jouera avec cette vue : ses gestes ont été faits pour l'ancienne. À regarder dans sa première partie : le bord du vide.
- Un vrai téléphone. La carte d'îlot et le pli (M083, M088), pas encore rendus.
- **Un robot qui devine la poussée sans regarder l'écran** va bien plus mal (débutant, 123 -> 240 chutes, une partie sur 96 pas finie). Son cap saute quand la série change ; je ne le crois pas proche d'un vrai joueur et ne le compte pas dans le verdict.

## Refaire
```
python jeu/essais/virages.py 29bbf20 jeu                                                   # point 1 ; vue=1 : gestes lus dans la nouvelle vue
godot --headless --path jeu --fixed-fps 60 res://essais/cote.tscn -- graines=40           # point 2, caméra du dossier « jeu »
mkdir /tmp/avant && git archive e0f8fb1~1 jeu | tar -x -C /tmp/avant && rm -r /tmp/avant/jeu/essais && cp -r jeu/essais /tmp/avant/jeu/ && godot --headless --path /tmp/avant/jeu --import
sh jeu/essais/lancer.sh /tmp/m 8 101 niveau=res://niveaux/tutoriel.json joueur=rapide duree=240 sees_view=1    # point 4 : puis 149 au lieu de 101, joueur=debutant, passe=raccourci ; avant : /tmp/avant/jeu/essais/lancer.sh
python jeu/essais/grand_vol.py                                                            # point 5
xvfb-run -a godot --path jeu --rendering-method gl_compatibility --resolution 390x844 --fixed-fps 15 res://essais/film.tscn -- niveau=res://niveaux/tutoriel.json joueur=rapide graine=109 sees_view=1 tous=0.4 duree=13 photos=/tmp/f sortie=/tmp/f.jsonl    # l'image
```
`sees_view` : 1, le pouce vise avec ce que montre l'écran (tous les chiffres ci-dessus) ; 2, il prévoit la rotation ; 0, il devine la poussée.
