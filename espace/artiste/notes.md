# Notes de l'artiste
- 29/12/2026, M002 : matières, ciel, soleil, vitrine (`res://art/vitrine.tscn`). Style dans `docs/artiste/style.md`.
- `outils.jeu photo --taille` ne change pas la taille de l'image (toujours celle de `project.godot`). `regarder.py` contourne avec une copie du jeu par taille.
- Image nouvelle : mettre `mipmaps/generate=true` et `detect_3d/compress_to=0` dans son `.import`, sinon elle scintille au loin.
- Essayé et retiré : point bleu sur la bille (faisait un œil) ; soleil à 0,58 et plus (quartz blanc pur).
- `jeu/art/textures` sert encore à `principal.tscn` et à `matieres.py`. Quand `principal.tscn` ne s'en sert plus : déplacer dans `espace/artiste/`, pour alléger le jeu.
- Pas vérifié : la vitesse sur un vrai téléphone, le vrai plein soleil.
