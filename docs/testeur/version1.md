# Version 1 : pannes avant publication

**Avis : corriger deux pannes avant de publier.** Toutes deux donnent à la bille un mouvement que le joueur n'a pas demandé, et il le prendrait pour la conduite. Le reste peut partir.

Essayé : 300 parties d'une minute d'un robot qui glisse le doigt, 120 parties de gestes énormes (200 à 3000 pixels), et 10 situations dans un navigateur de téléphone. Les 300 parties et 9 situations sur 10 (toutes sauf l'onglet caché) ont été refaites sur la version `596f1f4`, celle où le jeu remplit la page : mêmes résultats, sauf l'écran couché, corrigé ici.

## À corriger avant de publier

**1. Un deuxième doigt qui touche l'écran lance la bille de travers.** Dans le navigateur, 6 essais sur 6 quand le pouce bouge encore après l'arrivée de l'autre doigt. Rien d'anormal (4 essais) si seul le dernier doigt posé bouge, comme avec deux pouces qui se relaient.
- Le pouce monte de 40 pixels, un autre doigt se pose sans bouger, le pouce monte encore de 10. Le jeu reçoit 190 pixels vers la gauche et 50 vers le bas : la bille part à gauche à 11 m/s, et 1 s après la caméra a tourné de 90°.
- Le saut reçu est exactement l'écart entre les deux doigts : le déplacement d'un doigt semble compté depuis la place de l'autre (déduit des chiffres, pas lu dans le moteur).
- Endroit : partout. Sans graine, l'essai est écrit d'avance. Image : `version1/deuxieme_doigt.jpg` (avant, peu après, plus d'1 s après).

**2. La bille saute toute seule là où deux sols plats se touchent.** 221 sauts, dans 138 parties sur 300.
- Endroits : entrée des virages (z = 0, x de -19 à -9) et les deux bouts de la planche (x = 13, z = 0 et z = -12).
- Hauteur : 9 cm au milieu, 49 cm au plus (graine 36, à 34,3 s). Poussée tout droit à 9 ou 11,5 m/s, elle saute 72 fois sur 72 ; jusqu'à 7 m/s, 0 sur 108 ; sur un sol sans jointure, 0 sur 60. Le robot en a vu dès 5 m/s.
- Couper `continuous_cd` n'y change rien.
- 20 chutes sur 228 arrivent moins de 2 s après un saut. Image : `version1/saut_graine219.jpg` (à 4,1 s, 4,33 s et 4,47 s).

## Peut attendre
- **La bille roule vers le joueur plus de 2 s, caméra non tournée** : 43 fois en 300 parties, 5,2 s au plus (graine 185, à 8,9 s, x = -3, z = 15). La caméra attend 0,35 s après chaque geste vers soi : des gestes rapprochés la bloquent. Le plan dit « presque 2 s » : ce peut être bien plus long.
- **Bille cachée derrière un bloc jaune plus de 0,5 s** : 15 fois en 300 parties (graine 157, à 6,5 s, x = 11, z = 12). Image : `version1/cachee_graine157.jpg`.
- **Écran couché** : le jeu reste jouable, dans un carré au milieu, avec une bande noire de chaque côté. On voit bien moins loin devant. Le geste pousse aussi fort que debout.
- **Gestes énormes** : la bille passe parfois par-dessus un mur (65 parties sur 120), tombe et revient au départ. Jamais avec le robot normal.

## Cherché, pas trouvé
Aucun cas en 420 parties : bille qui traverse un mur ou un sol, coincée, sortie sans retour (le plus long retour : 1,9 s), qui repart seule à l'arrêt, caméra dans un mur, caméra qui tourne de plus de 60° pendant un geste.
Dans le navigateur : 600 pixels d'un coup restent sous 12 m/s ; le doigt gardé pendant une chute repousse simplement la bille du départ ; après 8 s de page arrêtée, la partie reprend où elle était.

## Où le robot tombe
0,76 chute par minute ; 132 parties sur 300 sans chute. Image : `version1/carte.jpg`, nord en haut.
- **La planche et ses deux bouts : 166 chutes sur 228.** Le pire endroit est le coin gauche de l'entrée sud (51).
- Les virages entre murs et le plateau : aucune chute. La rampe : 13.
- Ces chiffres sont ceux du robot. Il va d'un repère à l'autre en ligne droite et ne « voit » pas le vide : un humain tombera peut-être moins, ou ailleurs.

## Pas essayé
- Un vrai téléphone : vrais doigts, images par seconde, gestes du système au bord de l'écran, Safari.
- Changer d'onglet ou d'application : le navigateur d'ici n'a pas voulu se croire caché. Seul l'arrêt complet de la page est vérifié.
- Le jeu dans la page du site, avec ses boutons autour.

## Le robot, et refaire
Retard 0,25 s (demandé) ; visée fausse de 12° et longueur de 20 % (écarts types), 3 % de gestes au hasard, gestes de 200 pixels au plus en 0,1 à 0,27 s, pause de 0,1 à 0,33 s, vitesse voulue de 4 à 9 m/s : **valeurs supposées**, à remplacer par celles de `/avis/parties.jsonl`. Une graine redonne la même partie.
```
sh jeu/essais/lancer.sh /tmp/r 50 1            # 300 parties : 45 s        sh jeu/essais/lancer.sh /tmp/f 20 1001 fou=1   # gestes énormes
python jeu/essais/carte.py /tmp/r /tmp/carte.png
godot --headless --path jeu --fixed-fps 60 res://essais/jointures.tscn     # sauts ; -- ccd=0 pour l'autre réglage
xvfb-run -a -s "-screen 0 1600x1600x24" python jeu/essais/navigateur.py /tmp/nav      # deux doigts, pause, écran couché
python -m outils.jeu photo /tmp/a.png --scene res://essais/robot.tscn --instants 4.1,4.33 -- graine=219
```
