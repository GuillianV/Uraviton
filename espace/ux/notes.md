# Notes du poste ux

- **M137, 30/12** : hauts faits jugés sur images, `docs/ux/hauts_faits.md`. À vérifier quand ce sera codé : place gardée au retour du détail, carte de fin sans `TouchZone`, nom du livre jusqu'au premier appui, rail pris sur toute la bande de droite.
- **Mesures** : téléphone 360x614 ; le jeu est dessiné en 390 de large, 1 unité = 0,923 px. Les images de 1080 sont en x3, celles de 1864 en x2. Doigt de 7 mm = 44 px à 160 px par pouce.
- **Dans le code** : `TouchZone` (`jeu/interface/zone.gd`) prend le doigt dans `_input` ; un simple dessin ne bloque rien. La feuille de fin est sourde 0,6 s exprès. `accueil.gd` : lieux de 64 unités au moins, nom affiché jusqu'au premier appui.
- `python espace/artiste/m114.py` avec un nom d'image réécrit `docs/artiste/` : n'utiliser que `gestes`.
- Image annotée : `python espace/ux/hauts_faits.py docs/artiste/hauts_faits docs/ux/hauts_faits.jpg`.
- Premier vrai sujet qui reste : police du chrono et des réglages, usage des boutons (v14).
