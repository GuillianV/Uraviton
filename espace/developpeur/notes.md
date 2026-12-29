# Notes du développeur

## État
M001 (version 1) : conduite, caméra, terrain, chute, Journal niveau 0. Mesures et explications : `docs/developpeur/conduite.md`.
M004 : plus de bandes noires, base carrée et caméra à largeur fixe (« Les tailles d'écran » dans `conduite.md`).
Le format des niveaux (`docs/developpeur/niveaux.md`), l'arrivée et le chrono attendent la version 2 (PLAN.md).

## À savoir avant de changer
- Le doigt s'ajoute dans `push()` et sert au pas de physique suivant. Ne pas le lire dans `_process` : la vitesse dépendrait des images par seconde.
- `aim` (bille.gd) = vitesse demandée par le doigt, jamais tournée par un rebond. C'est ce qui permet à la caméra d'ignorer les rebonds.
- `camera_wait_after_pull_s` : à 0,25 s, tirer plusieurs fois vers soi accélère beaucoup moins (0,65 m/s au lieu de 2,4 au troisième geste).
- La caméra garde une direction choisie (`_way`). Sans elle, le demi-tour s'arrêtait à 105° quand la bille ralentissait.
- `jeu/terrain/terrain_essai.tscn` se change à la main ou dans l'éditeur. « Bordures » est dessiné, sans collision.

## Pièges
- Toujours `timeout 60 godot ...` : une erreur de lecture d'un script laisse la scène tourner sans fin.
- Geste simulé sans écran : passer par `event.xformed_by(get_window().get_final_transform())`, sinon les pixels sont multipliés.
- « Jolt Physics job system exceeded... » avec `--fixed-fps` : simple avertissement, déjà là avec le prototype.
- Taille des images de « photo » : `window_*_override` dans project.godot, pas `--taille`. `tailles.sh` le fait pour cinq tailles.
- `espace/artiste/regarder.py` cherche encore `viewport_height=844` : ses trois tailles sortent toutes en 390x844 depuis M004. À corriger par l'artiste.
