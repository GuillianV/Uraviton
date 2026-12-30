# Notes du poste ux

- **M137, 30/12** : hauts faits jugés sur images, `docs/ux/hauts_faits.md`. À vérifier quand ce sera codé : place gardée au retour du détail, carte de fin sans `TouchZone`, nom du livre jusqu'au premier appui, rail pris sur toute la bande de droite.
- **M138, 30/12** : tous les écrans, `docs/ux/ecrans.md`, faite avant la v13 (mots pas jugés). Mon choix : B. À vérifier quand ce sera codé : « Jouer » à la même place sur l'île et la carte, le papier de la carte qui laisse passer le doigt, son en haut à gauche partout, « Recommencer » seul à droite, cinq tailles de lettres (56, 36, 28, 20, 17), phrases longues de la liste des hauts faits en Aileron, écran 932x516 (pas dessiné), geste « retour » sur un vrai téléphone.
- **M142, 30/12** : inventaire pour la charte, `docs/ux/inventaire.md`, fait avant les textes de la v13. Suite : quand la planche de l'artiste existe, la poser à côté des vrais écrans, « qu'est-ce qui détonne ? ».
- **Mesures** : téléphone 360x614 ; le jeu est dessiné en 390 de large, 1 unité = 0,923 px. Les images de 1080 sont en x3, celles de 1864 en x2. Doigt de 7 mm = 44 px à 160 px par pouce.
- **Dans le code** : `TouchZone` (`jeu/interface/zone.gd`) prend le doigt dans `_input` ; un simple dessin ne bloque rien. La feuille de fin est sourde 0,6 s exprès. `accueil.gd` : lieux de 64 unités au moins, nom affiché jusqu'au premier appui.
- **Photographier tous les écrans** : `python espace/ux/parcours.py DOSSIER 360x614,390x844,932x516`, 18 images par taille ; « nu » en plus : chaque écran aussi sans rien par-dessus (environ 10 min par taille). Les étoiles de l'arbre en 3D n'y suivent pas les hauts faits ajoutés : c'est le script, pas le jeu.
- **États rares des boutons** : `python espace/ux/inventaire/etats.py OUT.png`, 6 s, sans copier tout le jeu. **Planches de découpes** à taille réelle : `python -I espace/ux/inventaire/planches.py PHOTOS ETATS.png SORTIE`, 5 s.
- **Dessiner une proposition dessus** : `python -I espace/ux/ecrans.py PHOTOS POLICES SORTIE`, mode d'emploi en tête du fichier. Polices nouvelles dans Godot : rectangles pleins ici, cause pas trouvée.
- `python espace/artiste/m114.py` avec un nom d'image réécrit `docs/artiste/` : n'utiliser que `gestes`.
- Image annotée : `python espace/ux/hauts_faits.py docs/artiste/hauts_faits docs/ux/hauts_faits.jpg`.
- `base recevoir` refuse s'il y a des fichiers pas envoyés : le lancer tout au début d'une mission.
