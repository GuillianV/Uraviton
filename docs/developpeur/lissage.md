# Un lissage moins cher que 4x

**Candidat : FXAA**, une retouche de l'image finie. Il marche dans une page exportée. **Pas dans le jeu** : rien ne change sans que l'utilisateur l'ait vu. Son prix sur les téléphones n'est pas connu : c'est `banc2` qui le dira.

Fichiers : `espace/developpeur/banc/fxaa.gdshader` et `fxaa.gd` (le pose sur l'écran, sous le chrono et les boutons, qui restent nets).

## Pourquoi 4x coûte tant sur ses téléphones
- **Mesuré chez lui** (`/avis/bancs.jsonl`, un dessin) : 21,3 ms avec, 9,5 sans sur l'habituel ; 7,6 et 3,1 sur le Z Fold.
- **Lu dans la source de Godot 4.8**. Une puce de téléphone dessine par petits carreaux dans une mémoire rapide. Un jeu Android peut y fondre les 4 mesures avant de sortir l'image (`GL_EXT_multisampled_render_to_texture`), mais Godot ne l'essaie que sous Android, jamais sur le web (`drivers/gles3/storage/config.cpp`, `rt_msaa_supported`). Sur le web, il dessine dans deux grandes surfaces à 4 mesures, couleur et profondeur, puis les recopie en une (`rasterizer_scene_gles3.cpp`, `glBlitFramebuffer`).
- **Vu dans une page exportée** : une copie « couleur et profondeur » en plein écran à chaque dessin en 4x, aucune sans lissage. Les surfaces font 4 octets par mesure pour la couleur, 4 pour la profondeur : 32 octets par point au lieu de 8.
- **Supposé, pas mesuré** : c'est la sortie de ces 4 mesures vers la mémoire lente, puis leur relecture, qui prend le temps. La profondeur est recopiée alors que notre jeu n'en a pas besoin, et aucun réglage de Godot ne l'évite (déduit de la source).

## Ce qui ne marche pas
- **Le FXAA et le SMAA de Godot** : refusés en Compatibility, avec un simple avertissement (`renderer_viewport.cpp`, `viewport_set_screen_space_aa`).
- **2x** : moins de mémoire, même chemin. Et la carte peut donner 4x quand on demande 2x : c'est ce qui se passe ici (« demande 2, donne 4 »). `banc2` montre ce que le téléphone donne vraiment.

## Ce que fait le candidat
Il cherche les marches d'un bord penché, mesure leur longueur, et mélange chaque point avec son voisin. Deux passages plein écran de plus par dessin (une copie faite par Godot, puis la retouche), et aucune surface à 4 mesures.

Points qui changent de plus de 25 niveaux sur 255 face au vrai 4x, images entières, comptés par l'outil du testeur :

| | 2x | **FXAA** | sans lissage |
|---|---|---|---|
| Habituel | 0,5 à 0,8 % | **0,7 à 1,0 %** | 0,9 à 1,4 % |
| Z Fold | 0,9 à 1,3 % | **1,0 à 1,6 %** | 1,5 à 2,3 % |

Vu sur les morceaux agrandis 4 fois :
- **Aussi doux que 4x** sur les longs bords : murs, barres de clôture, bordures.
- **Moins bien que 4x** sur ce qui est plus fin qu'un point : brins d'herbe et feuilles fines restent hachés, presque comme sans lissage. Le lissage ne peut pas inventer ce qui n'a pas été dessiné.
- L'intérieur des matières s'adoucit un peu (0,5 à 1,0 niveau d'écart moyen sur l'image entière).
- **Pas regardé en mouvement** : ces brins peuvent scintiller plus qu'en 4x.

Un seul réglage, `SMALL_THINGS` (0,35), dit combien on adoucit les détails fins. Essayés sur l'habituel : 0 (0,7 à 1,1 %) et 0,75 (0,7 à 1,0 %, mais des matières plus floues).

## L'ajouter aux planches du testeur
Une ligne dans `SETTINGS` de `jeu/essais/lissage.py` :
```python
"fxaa": {"titre": "FXAA", "fenetre": {"msaa_3d": 0}, "points": CENTRE, "fxaa": True},
```
Dans `open_game`, copier aussi `fxaa.gd` et `fxaa.gdshader` depuis `espace/developpeur/banc/` vers `essais/` de la copie, avant l'import. Et dans `jeu/essais/lissage.gd`, trois ajouts :
```gdscript
var _fxaa: CanvasLayer = load("res://essais/fxaa.gd").new()   # avec les autres variables
add_child(_fxaa)                                              # dans _ready, après add_child(_camera)
_fxaa.visible = "fxaa" in setting                             # dans _draw_all, avant la boucle sur setting.points
```
Tout cela est déjà fait, sans toucher à ses fichiers, par `sondes/lissage_candidat.py`, qui prend les mêmes mots que son outil, vidéo comprise. Le film à 60 images par seconde est ce qui manque pour juger les brins d'herbe.

## Refaire
```
python espace/developpeur/sondes/lissage_candidat.py sortie=DOSSIER sans=video   # 1 min : planches et chiffres sur les deux écrans
python espace/developpeur/sondes/lissage_page.py DOSSIER                         # 15 s : la mire dans une page exportée, les appels et les mesures données
```
