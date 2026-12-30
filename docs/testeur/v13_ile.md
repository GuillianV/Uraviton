# L'île de la v13 au navigateur (M149)

**L'île marche : 12 cas sur 12 passés, aucun défaut du jeu trouvé.** Joué le 30/12 de 12:43 à 12:53 UTC sur 4ef3dfd, dans un Chromium de téléphone avec de vrais touchers. M135 est arrivée avec `base recevoir` juste avant : **les murs refaits étaient donc déjà dans le jeu essayé.**

## Une ligne par cas
Étape 0 : premier jour, atelier et arbre vides. Étape 1 : après une première arrivée. « envoi » : la boule envoyée à l'îlot au doigt, sa carte, le retour. « lieux » : chaque lieu touché, « Jouer », le niveau.

| Écran | Étape | Cas | Résultat | Vérifications |
|---|---|---|---|---|
| 360x614 | 0 | envoi | passé | 14 sur 14 |
| 360x614 | 0 | lieux | passé | 8 sur 8 |
| 360x614 | 1 | envoi | passé | 14 sur 14 |
| 360x614 | 1 | lieux | passé | 7 sur 7 |
| 390x844 | 0 | envoi | passé | 14 sur 14 |
| 390x844 | 0 | lieux (refait depuis M134) | passé | 8 sur 8 |
| 390x844 | 1 | envoi | passé | 14 sur 14 |
| 390x844 | 1 | lieux (refait depuis M134) | passé | 7 sur 7 |
| 932x516 | 0 | envoi | passé | 14 sur 14 |
| 932x516 | 0 | lieux | passé | 8 sur 8 |
| 932x516 | 1 | envoi | passé | 14 sur 14 |
| 932x516 | 1 | lieux | passé | 7 sur 7 |
| 390x665 | 0 puis 1 | `menu.py ile`, joueur pressé | passé au 3e essai | tout oui |

L'outil ne connaît que deux tailles par défaut. J'ai pris 932x516, le pliant ouvert, comme troisième. Aucun délai dépassé à cause du serveur, pourtant chargé (jusqu'à 33 pour 12 cœurs).

![Couché, étape 1 : île, atelier, retour, carte, niveau](v13_ile/couche_etape1.jpg)

![Debout, étape 1, mêmes moments](v13_ile/debout_etape1.jpg)

Les 12 planches ont été regardées : rien de coupé, rien qui manque. Sur les cartes, le temps 0:52,4 en double vient des faux temps de l'essai, pas du jeu.

## « Retour aussitôt, 8 fois », corrigé
L'essai touchait un atelier et un arbre vides, qui n'ouvrent rien le premier jour : il ne vérifiait plus rien. Il vérifie maintenant qu'ils n'ouvrent rien, fait une première arrivée, puis ouvre chaque lieu 4 fois et touche « Retour » dès qu'il apparaît.
- **8 feuilles sur 8 fermées, jamais bloqué** : 7 en deux appuis, 1 en un seul.
- **Pas un défaut.** Essai à part, un seul appui, 20 fois : touché dès l'ouverture, 0 sur 8 ferme ; 0,3 s ou 0,8 s après, 12 sur 12. La feuille monte encore : le bouton se déplace de 130 à 150 px pendant l'appui de 50 ms.
- Les deux premiers essais ont échoué **par la faute de l'essai** : il visait l'atelier pendant que la vue bougeait encore, et touchait l'arbre.

## Pas vérifié
- Un vrai téléphone, Safari, la fluidité.
- Le second îlot (cas « deux »), hors v13.
- Les autres cas de `menu.py` : parcours, jeu, allers, doigts, vrai, attente, lent, singe, relire.
- Les 25 appuis rapides sur « Jouer » n'ont ouvert aucun niveau : ils montrent que rien ne se bloque, pas qu'un seul niveau s'ouvre.
- `open_places` est passée de `pliant.py` à `menu.py` : `pliant.py feuille` rejoué, 31 oui, 0 non ; `pliant.py boutons`, qui s'en sert aussi, pas rejoué.

## Refaire
```
python -m espace.developpeur.navigateur_accueil DOSSIER {360x614,390x844,932x516}:{0,1}:{envoi,lieux}     # 10 minutes, serveur chargé
xvfb-run -a -s "-screen 0 1600x1600x24" python jeu/essais/menu.py DOSSIER ile     # 2 minutes
```
