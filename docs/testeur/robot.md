# Mesurer un niveau avec le robot

```
python jeu/essais/mesurer.py jeu/niveaux/tutoriel.json              # chemin principal
python jeu/essais/mesurer.py jeu/niveaux/tutoriel.json raccourci    # l'autre chemin, par son nom
```
24 parties par joueur (débutant, habitué, bon, rapide), les vols et la recherche des creux fermés. Sortie dans `/tmp/mesure_NIVEAU_CHEMIN/` : `mesure.md` (arrivées, temps, chutes par passage, blocages) et `carte.png` (vue de dessus). `--parties 48` pour plus de parties, `--sortie DOSSIER` pour choisir l'endroit.

**Durée du calcul** : 2 à 3 min par chemin du tutoriel (premiers chiffres : `tutoriel.md`). Aucun lot ne démarre après 190 s et tout s'arrête à 270 s : ce qui n'a pas été joué est alors écrit en bas de `mesure.md`.

## Lire le résultat
- **Vols** : où la bille décolle, la longueur, la hauteur, les murs survolés, le chemin gagné, les relais manqués. Des faits, pas des défauts.
- **`change_de_voie`** : il voulait le raccourci, a glissé sur la voie sûre et la prend. Avant, il poussait à travers le mur.
- **« 23 / 82 »** : 23 chutes pour 82 venues de la bille à ce passage, une seule comptée entre deux retours. La chute compte pour le dernier sol touché ; un saut raté compte pour le trou.
- **Le temps** est celui des parties arrivées, chutes comprises. Une partie s'arrête à 180 s.
- **Arrivée** : la règle du jeu elle-même (`is_finished`), lue à chaque pas : la bille touche le mât.
- **Mât manqué** : la bille est venue à moins de 10 m du mât, puis s'en éloigne de 1,5 m sans l'avoir touché. Chaque passage à côté compte, dans tous les sens. En jaune sur la carte, à l'endroit où elle était le plus près. Le robot le voit avec son retard habituel, puis revient vers le mât.
- **Creux fermés** : une bille posée tous les 50 cm, puis poussée dans tous les sens. « Pas de réponse » ne veut pas dire 0.
- `coincee`, `enfermee`, `abandon` : la bille n'avance plus pendant une partie. Les autres alertes n'ont une ligne que si elles ont sonné.
- Une graine redonne la même partie.

## Les chutes sur l'exemple : le robot avait tort
| Habitué, sur l'exemple | Ancien robot, 12 parties | Robot corrigé, 24 parties |
|---|---|---|
| chemin principal : chutes par partie | 5,8 | 0,2 |
| raccourci : chutes par partie ; arrivées | 26 ; 0 sur 12 | 3,3 ; 24 sur 24 |

Il coupait ses gestes à 370 px alors que l'utilisateur va jusqu'à 541 px (9 gestes sur 10 plus courts, v3). Il ne prenait pas d'élan avant un trou, ne freinait pas avant un virage, et comptait mal la poussée que la bille lourde n'a pas encore reçue. **L'utilisateur n'a pas joué l'exemple** : ce tableau montre l'erreur du robot, pas ce que l'utilisateur y ferait.

Face à ses vraies parties, sur le terrain d'essai (robot : 48 parties de 72 s par joueur) :

| Mesure | utilisateur, 3f7a, 290-326 s | utilisateur, v3, 0-71 s | débutant | habitué | bon |
|---|---|---|---|---|---|
| vitesse moyenne (m/s) | 7,0 | 7,2 | 5,4 | 6,4 | 6,7 |
| temps au-dessus de 10 m/s | 23 % | 22 % | 1 % | 6 % | 9 % |
| gestes par seconde | 2,65 | 2,58 | 2,40 | 3,02 | 3,24 |
| longueur d'un geste, quarts (px) | 248/307/373 | 231/344/464 | 267/339/381 | 234/361/421 | 170/307/407 |
| pause, quarts (s) | 0,14/0,17/0,20 | 0,15/0,17/0,20 | 0,18/0,25/0,33 | 0,13/0,17/0,23 | 0,13/0,15/0,20 |
| temps doigt posé | 40 % | 37 % | 35 % | 41 % | 41 % |
| chutes par minute | 1,67 | 5,08 | 1,20 | 1,08 | 0,35 |

Ce tableau date de la version 3. **Pour la version 6, lire `rapide.md`** : le joueur « rapide » est réglé sur ses parties à 35 m/s.

## Ce qu'il ne faut pas lui faire dire
- **Le rapide est réglé sur 3 parties d'une seule personne**, toutes par le raccourci. Il coupe et vole un peu moins loin que l'utilisateur.
- **L'habitué fonce moins que l'utilisateur** (6 % du temps au-dessus de 10 m/s, contre 22 %) et tombe moins. Le vrai nombre de chutes sera sans doute plus haut (supposé). Il ne tente pas non plus de saut hors du chemin, comme l'utilisateur depuis la rampe.
- **Le débutant n'est réglé sur personne.** Il sert à classer les passages d'un niveau, pas à prédire une part d'arrivées.
- Un creux plus étroit que 50 cm peut échapper à la recherche.

## Réglages (`PROFILES` dans `jeu/essais/joueur.gd`)
| Réglage : débutant / habitué / bon | Raison |
|---|---|
| vitesse visée 11 / 13 / 14 m/s, écart 3 / 2,5 / 1,5 | mesuré : vitesse et longueur des gestes |
| geste de 120 / 120 / 80 à 380 / 480 / 520 px | mesuré : longueur des gestes |
| geste 0,15 / 0,14 / 0,13 s, pause 0,24 / 0,16 / 0,15 s | mesuré |
| passage étroit 7 / 8 / 9 m/s | peu sûr : 6 passages de l'utilisateur sur la planche |
| élan avant un trou 14 / 17 / 17 m/s | v3 : il quitte la rampe à 16-17 m/s |
| virage 8 / 8 / 9 m/s² | **supposé** |
| retard 0,35 / 0,25 / 0,2 s, prévu à 50 / 80 / 100 % | **supposé** (0,25 vient de ma fiche) |
| visée à 15 / 10 / 6° près, longueur à 35 / 25 / 12 % près, gestes ratés 5 / 2 / 0,5 % | **supposé** |
| vers un mât manqué, 6 m/s au plus, petits gestes permis | **supposé** : on revient doucement pour ne pas le manquer encore |
| après une chute, 20 % moins vite à cet endroit, au plus 55 % | **supposé** : on se méfie là où on est tombé |

« Mesuré » vaut pour l'habitué ; débutant et bon sont placés autour de lui.

| Réglage du rapide | Raison |
|---|---|
| vitesse visée 35 m/s, partout, planche et trous compris | mesuré : il ne ralentit presque jamais |
| geste de 150 à 370 px, 460 quand rien ne tourne devant ; 0,12 s ; pause 0,14 s | mesuré : ses gestes de la v6 |
| un mur au bout du virage le dispense de freiner | vu : les murs tournent la bille à sa place |
| il regarde 32 m devant, vise à 0,8 s | **supposé**, réglé pour retrouver ses temps par endroit |
| dans les 50 derniers mètres, il vise le mât et corrige moins de côté (0,54) | calculé : la bille prend 1,862 fois plus fort une poussée de côté |
| retard 0,25 s, visée à 6° près, longueur à 12 % près, 0,5 % de gestes ratés | **supposé** |

## Alertes vérifiées
- **Mât** : sur une ligne droite de 30 m, 48 parties, dont 24 avec une visée exprès mauvaise (30°) : 48 arrivées, et le jeu s'était déclaré fini à chaque fois. 11 passages à côté, tous chez le débutant, tous suivis d'un retour au mât.
- `saut_de_place` compare avec le relais, `trop_bas` avec la `chute` du niveau : 0 sur l'exemple. Pannes ajoutées exprès dans des copies : retour décalé de 1 m, vu ; chute vue 1 m trop bas, vue 18 fois.
- **La recherche de creux ne marchait plus depuis la version 3** : ses poussées échouaient. Réparée : elle trouve un puits ajouté exprès, 0 sur l'exemple et sur le terrain d'essai. Sur le tutoriel, trop large, elle dépassait la limite du moteur (10 240 billes) : elle les pose maintenant par 1500 au plus.

## Refaire la comparaison avec l'utilisateur
```
sh jeu/essais/lancer.sh /tmp/hab 8 1 joueur=habitue duree=72 trace=1
python jeu/essais/comparer.py "v3=594c391d018fe748:0-71" "3f7a=3f7a985d64a6d92c:290-326" "habitué=/tmp/hab"
```
