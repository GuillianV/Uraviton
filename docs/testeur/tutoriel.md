# Tutoriel : le tracé final (envoi 34bc55c, 29/12)

**Chiffres de la conduite de la version 4.** Ceux de la version 6, avec un joueur rapide en plus : `rapide.md`.

**Rien de ce que j'ai mesuré n'empêche de publier.** L'habitué et le bon arrivent 96 fois sur 96, sans une chute, par les deux voies. C'est un robot : aucune vraie personne n'a encore joué ce niveau.

## Le robot, comparé au tracé d'avant (98002dc, entre parenthèses)
24 parties par joueur et par voie, graines 1 à 24.

| | débutant | habitué | bon |
|---|---|---|---|
| principal : arrivées | 24 / 24 (24) | 24 / 24 (24) | 24 / 24 (24) |
| ... temps du milieu ; chutes par partie | 88 s ; 0,9 (90 ; 1,8) | 47 s ; 0 (50 ; 0,04) | 43 s ; 0 (44 ; 0) |
| ... mât du premier coup ; passages à côté | 17 / 24 ; 8 (15 ; 9) | 24 / 24 ; 0 (22 ; 2) | 24 / 24 ; 0 (24 ; 0) |
| raccourci : arrivées | 22 / 24 (19) | 24 / 24 (24) | 24 / 24 (24) |
| ... temps du milieu ; chutes par partie | 103 s ; 5,5 (110 ; 8,7) | 43 s ; 0 (46 ; 0,2) | 39 s ; 0 (41 ; 0) |
| ... mât du premier coup ; passages à côté | 14 / 22 ; 10 (11 / 19 ; 8) | 22 / 24 ; 2 (24 ; 0) | 24 / 24 ; 0 (24 ; 0) |

- **Creux fermés : 0**, sur 19 090 billes posées. **Billes coincées : 0.**
- **2 parties sur 144 n'arrivent pas**, débutant au raccourci. Graine 14 : limite de 180 s atteinte, après 17 chutes. Graine 1, à 86,5 s : erreur du robot, qui pousse vers le jaune à travers un mur alors que la voie sûre est ouverte.

## Où l'on tombe (débutant seul, chutes / venues, principal puis raccourci)
![Chutes, voie principale à gauche, raccourci à droite](tutoriel/cartes.jpg)

1. **Trou jaune** : 108 / 131 (82 % ; avant 89 %). Risque voulu.
2. **Planche** : 13 / 40 et 15 / 43 (32 et 35 % ; avant 58 et 62 %). Toujours sur les 8 m sans mur, des deux côtés. Graine 16, principal, à 34,6 s.
3. **Grand trou**, le dernier : 2 / 26 et 5 / 28 (avant 2 / 26 et 1 / 20). Trop peu de passages pour dire que c'est pire. Graine 20, raccourci, à 95,3 s.
4. Ailleurs, 1 à 3 chutes par endroit : bord du vide, après la planche, petit tremplin, petit trou.

![Trois défauts, juste avant et pendant](tutoriel/defauts.jpg)

**Sauts sans cause : 7 alertes** (avant 4), toutes chez le débutant. Les 7 rejouées ont le même point commun : la bille est contre un mur, ou à 2,3 cm au plus. Cause supposée : elle le frotte et il la soulève. Elle remonte à 1,0 à 1,3 m/s, soit quelques centimètres (calculé). Deux endroits reviennent : le rétrécissement avant la planche (z -68 à -70 ; graine 2, principal, 38,2 s) et l'entrée du jaune (z -134,8 ; graine 11, raccourci, 68,8 s).

## Une bille qui rate le mât
Elle part à côté du mât, de 1,4 à 7 m, jusqu'à 60° de biais : 1008 lancers. Aucune ne passe par-dessus un mur.

| Chutes, sur 56 lancers | 6 m/s | 12 m/s | 16 m/s |
|---|---|---|---|
| **vers le fond**, avec ou sans doigt (168 lancers par vitesse) | **0** | **0** | **0** |
| vers le grand trou, sans doigt | 0 | 0 | 24 |
| ... le doigt pousse encore 0,5 s | 0 | 33 | 38 |
| ... le doigt insiste 4 s | 52 | 52 | 52 |

**Oui, elle reste sur la place quand elle arrive par le saut** : elle va au plus à 15,3 m derrière le mât, contre le mur du fond. Elle ne tombe que si elle repart vite vers le trou, seul côté ouvert. Ces lancers-là sont forcés : dans les parties du robot, 20 mâts manqués et 0 chute ensuite.

## Une partie entière, vue
Habitué, graine 1, vrai jeu avec son décor. Les secondes sont écrites au-dessus de chaque image.

![Du départ au mât, puis recommencer](tutoriel/partie.jpg)

- **Mât touché, temps affiché 0:47,7**, sans chute. Le drapeau descend, les confettis partent, le temps et « Recommencer » apparaissent.
- **Appui sur « Recommencer »** : bille au départ, chrono à 0:00,0. Il attend, puis repart au premier glissement du doigt.
- Sur ces images, la bille n'est jamais cachée, ni la suite du chemin. Dans les 144 parties, elle l'est 4 fois plus d'une demi-seconde, chez le débutant : 2 fois à côté du mât, 2 fois en tombant dans le grand trou.

## Ce que cela ne dit pas
- Les images par seconde et la lisibilité sur un vrai téléphone.
- Le débutant n'est réglé sur personne, et l'habitué fonce moins que l'utilisateur : ces parts classent les passages, elles ne prédisent pas ses chutes.
- Le hasard pèse chez le débutant : un petit écart ne prouve rien.
- Le robot pousse par la porte du doigt (`push()`). Seuls « Recommencer » et le glissement qui suit sont de vrais appuis.

## Refaire
```
python jeu/essais/mesurer.py jeu/niveaux/tutoriel.json              # 2 min ; ajouter raccourci pour l'autre voie
for i in 1 2 3 4 5 6; do godot --headless --path jeu --fixed-fps 60 res://essais/mat_rate.tscn -- part=$i/6 > /tmp/mat$i.txt & done; wait      # 46 s
mkdir -p /tmp/f; for i in 1 2 3 4 5; do xvfb-run -a godot --path jeu --rendering-method gl_compatibility --resolution 390x844 --fixed-fps 15 res://essais/film.tscn -- niveau=res://niveaux/tutoriel.json joueur=habitue graine=1 sortie=/tmp/f/$i.jsonl photos=/tmp/f part=$i/5 & done; wait      # 14 s
godot --headless --path jeu --fixed-fps 60 res://essais/robot.tscn -- niveau=res://niveaux/tutoriel.json joueur=debutant duree=180 graine=16      # une graine ; passe=raccourci pour l'autre voie
```
