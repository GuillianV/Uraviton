# D'où vient chaque fichier

## Images de 2023 : CC0, plus dans le jeu
Rangées dans `espace/artiste/textures_2023/`. Le jeu ne s'en sert plus depuis M021 : ses matières sont dessinées.

Site 3dtextures.me. Page de licence lue le 29/12/2026, https://3dtextures.me/about/ : « All textures on this site are licensed as CC0. »

| Fichier | Page |
|---|---|
| `grass_005_basecolor.jpg` | https://3dtextures.me/2020/08/28/grass-005/ |
| `granite_001_color.jpg` | https://3dtextures.me/2018/03/07/granite-001/ |
| `quartz_003_basecolor.jpg` | https://3dtextures.me/2019/06/05/quartz-003/ |
| `wood_026_basecolor.jpg` | https://3dtextures.me/2022/01/23/wood-026/ |
| `plastic_003_basecolor.jpg` | https://3dtextures.me/2022/02/06/plastic-003/ |

Comment on le sait : même nom et même numéro, et l'aperçu de chaque page, comparé à l'œil, montre la même matière. Les fichiers eux-mêmes n'ont pas été retéléchargés pour les comparer octet par octet.

## Police : CC0
`jeu/interface/vegur_gras.otf` : « Vegur » gras, version 0.701, https://dotcolon.net/fonts/vegur (`Vegur-Bold.otf` de `vegur_0701.zip`). Page lue le 29/12/2026 : licence CC0 1.0.

Essayées pour `docs/artiste/polices.jpg`, pas dans le jeu, lues le 30/12/2026 :
- A et B : « Aileron », de dotcolon, CC0 1.0, https://registry.npmjs.org/@fontsource/aileron/-/aileron-6.0.0.tgz
- C : « Kingsbridge Sc Bd », de Typodermic (Raymond Larabie), CC0 1.0 d'après le `License.txt` du paquet, https://typodermicfonts.com/assets/downloads/typodermic-public-domain-2024-12.zip, page https://typodermicfonts.com/downloads/

## Fait ici
| Fichier | Comment |
|---|---|
| `jeu/art/matieres/{herbe,granit,quartz,bois,plastique}.jpg` | `espace/artiste/matieres.py`, dessinées par programme, sans photo |
| `jeu/art/objets/*.glb` | `docs/artiste/modeles/objets.py`, avec Blender. Arbres : fonctions de l'utilisateur, lues dans `/ressources/kaykit/foret_ruines/`, pas copiées |
| `jeu/art/objets/couleurs.png` | le même script : quelques cases de couleurs de `kaykit_atlas.png` (voir `arrivee.glb`) |
| `jeu/art/accueil/*.glb` | `docs/artiste/modeles/accueil_objets.py`, avec Blender, mêmes outils et mêmes couleurs que les objets |
| `jeu/sons/*.wav` | `espace/artiste/sons.py` |
| `jeu/art/arrivee.glb` | `docs/artiste/modeles/arrivee.py`, avec Blender et les outils de `/ressources/kaykit`. Le fichier contient leur image de couleurs (`kaykit_atlas.png`), faite de cases des packs KayKit : CC0 d'après leur `SKILL.md`, page de licence non relue |
| confettis, toile du drapeau, bille, ciel, soleil, choc, dessins des boutons | par programme, sans image |

## Pas repris
Le ciel de montagne (« Alps ») et les rampes du projet Unity : origine non cherchée, donc à ne pas utiliser.
