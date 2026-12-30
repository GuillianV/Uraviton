# Style du jeu

**L'ambiance.** Un jardin de jouet sur une petite île, un matin d'été : herbe, terre et pierre, formes rondes, couleurs franches, rien de réaliste. Style KayKit, esprit Super Battle Golf (connu ici par des critiques écrites, pas par ses images).

**Trois règles avant les autres.** Le sol est clair et bordé de blanc. Un trou est une entaille de terre brune, jamais bleue. Le rouge n'est qu'à la bille.

## Palette, mesurée à l'écran
Clarté de 0 (noir) à 100 (blanc), au soleil. « Voile » : la même image mêlée à 35 % de blanc, pour imiter le soleil sur la vitre (35 % est supposé).

Le nom est celui du fichier et du niveau, gardé du prototype ; le dessin est naturel depuis M024.

| Nom | Dessin | Clarté | Voile | À quoi ça sert |
|---|---|---|---|---|
| quartz | **pierre claire**, joints beiges | 100 | 100 | **les bords**, toujours |
| herbe | deux verts, bandes de 2 m | 78 | 85 | le sol ordinaire |
| bois | **terre battue**, grain fin, ombres douces | 64 | 77 | rampes, passerelles, sauts, **les deux tremplins** |
| granit | **dalles de pierre dans l'herbe** | 74 | 83 | sol dur, murs du fond, gros blocs |
| plastique | **sable jaune**, grain fin, creux à peine visibles | 88 | 92 | **plus posé nulle part** : refusé par l'utilisateur, 29/12 (M078). Le nom reste permis dans les niveaux |
| pelouse de l'île | vert sombre, sans bandes | 60 | 73 | autour du chemin : **on ne roule pas dessus** |
| terre | brune, en couches | 49 | 67 | la falaise de la côte, et elle seule |
| entaille | haut net et clair, puis brun de plus en plus sombre, **sans couches** | pas mesurée | | les trous : la profondeur se lit par le noir du fond |
| roche | deux gris-beige chauds, en bandes | pas mesurée | | les petites marches, loin du chemin ; jamais blanche |
| eau | **turquoise à plat**, plus clair au bord | pas mesurée | | le lac, et la mer tout autour, plus foncée au large : jamais dans un trou |
| sable | crème | pas mesurée | | la plage, et elle seule |
| vide | bleu de nuit | 12 près, 39 loin | 45, 61 | la version publiée, sans île ; il disparaît avec elle |
| bille | deux rouges, un ruban crème | de 15 à 100 | | son ruban et son ombre la détachent |

En gris, herbe, terre battue et dalles se ressemblent : un danger se montre par un bord blanc, un signe ou une hauteur, jamais par un changement de sol.

## Sol, bords, vide
- Tout se fait dans Godot (`jeu/art/matieres/sol.gdshader`). Dessin fin et peint, dégradés doux ; aucune photo.
- Le dessin est en mètres dans le monde, donc seulement pour ce qui ne bouge pas. Les bandes, les brins et les dalles font sentir la vitesse.
- **Net au loin** (M086) : une image de sol se lit avec `filter_linear_mipmap_anisotropic`, sinon elle devient une bouillie à dix mètres. Avant et après : `textures/net_au_loin.jpg`.
- **Terre** (M072) : ni tache à bord net, ni rayure, ni caillou dessiné ; l'utilisateur les a trouvés laids. Son bord avec l'herbe est irrégulier et des brins en débordent (`bord.webp`, dans l'île vivante seulement). Contre la pierre, le bord reste droit : c'est lui qui annonce le trou.
- Le ciel (`ciel.gdshader`) : deux rangs de nuages ronds et plats sur l'horizon, le vide dessous.

## Lumière
Un soleil chaud, une ombre bleutée. `ambiance.tres` et `soleil.tscn` vont ensemble. Quand on roule vers le soleil, les objets sont vus du côté de l'ombre : `objets.tres` y ajoute un peu de couleur chaude, sinon le jaune tourne à l'olive. Pas plus : au soleil il deviendrait citron.

## Les neuf objets
`jeu/art/objets/*.glb`, faits par `docs/artiste/modeles/objets.py`, avec les fonctions d'arbres de l'utilisateur. Un seul matériau, une image de 4 Ko. **5 958 triangles et 206 Ko en tout.**

| Objet | Triangles | Ko | Large x haut (m) | Usage |
|---|---|---|---|---|
| `sapin` | 648 | 19 | 4,0 x 5,1 | décor ; seul à finir en doré |
| `chene` | 1 916 | 62 | 4,8 x 4,4 | décor ; le plus lourd, peu à la fois |
| `buisson` | 540 | 13 | 3,1 x 1,3 | décor bas |
| `rocher` | 640 | 21 | 3,1 x 1,7 | décor bas |
| `cloture` | 416 | 16 | 3,2 x 1,6 | **le chemin tourne ici** ; se répète tous les 3,2 m |
| `cloture_cassee` | 452 | 18 | 3,7 x 1,7 | **un trou ici** ; bout cassé du côté x+ |
| `fleurs` | 896 | 38 | 2,1 x 1,3 | **on va par là** ; blanches et violettes, visibles à 20 m |
| `touffe` | 210 | 7 | 1,3 x 1,0 | pas posée |
| `pierres` | 240 | 11 | 2,2 x 0,5 | pas posées |

## Placer le décor
- **Un raccourci s'annonce sans autre couleur** : bande blanche en haut du tremplin, clôtures cassées des deux côtés, falaise d'en face (M079).
- **Trois signes, toujours les mêmes** : une clôture entière là où le chemin tourne, une clôture en travers et cassée au bord d'un trou, des fleurs du côté où il faut aller. Pas de panneau.
- Bois des clôtures : `wood_dark`, patiné. Le bois des troncs devient corail au soleil, trop près de la bille ; le miel devient orange de chantier.
- **Le drapeau jaune à étoile bleue n'est qu'à l'arrivée** : c'est le but, on le voit de loin.
- Aucun objet n'arrête la bille : il se pose au-delà du bord ou derrière un mur, jamais sur le chemin.
- Rien ne flotte : tout est posé sur l'île. **Aucun îlot** : l'utilisateur les a refusés.
- Sur l'île, des grappes (un grand objet, 2 à 4 petits), et **de l'herbe partout entre elles** : l'utilisateur veut que ce soit rempli et vivant. Haute près des murs, basse au bord des trous.
- **Le vent** passe en vagues sur l'herbe, les fleurs et les feuillages. Jamais sur la pierre ni le bois.
- **Sur le chemin, des touffes au pied des murs seulement**, côté intérieur : son accord, 29/12. Moins sur la terre et la pierre que sur l'herbe. Milieu dégagé ; aucune à un bord sans mur ni devant un trou ; la bille reste visible collée au mur.
- **Chaque lieu a ses plantes** : sapinière, clairière, jardin de pierre, éboulis, bois mort, pré fleuri, lac, montagne, verger (`PLANTS` et `PARTS` de `espace/artiste/vivant/fournir.gd`).
- Autour d'un trou, rien ne cache les deux côtés de l'entaille : c'est par eux qu'on le voit venir.
- **Écran large** (M084) : on voit 90° de large au lieu de 36. Forêt et herbe vont jusqu'au rivage, des deux côtés et aux deux bouts ; les fleurs regardent le chemin, sinon leur tranche fait un trait violet.
- Trois signes de suite au plus. Arbres et rochers derrière eux, et jamais dans l'intérieur d'un virage : ils cacheraient la suite.

## Ce qu'on ne fait pas
**On ne remplit pas une surface parce qu'elle est vide. Pas de dessin plat sur un objet en relief.** Le livre des hauts faits : couronne en relief à gauche, page de droite blanche, toujours (l'utilisateur, 30/12, M140).

Rouge ailleurs que sur la bille. Sol sombre. Dégradé violet, lueur, flou, brouillard. Plus d'une lumière avec ombre. Petits objets semés partout (l'herbe, elle, est voulue). **Refusé par l'utilisateur** : la terre à taches et cailloux, le sable jaune sur le chemin (« Continue juste la terre »), le chemin qui flotte entre des mini-îles, statues, saule pleureur, sols, chemins, bordures ou falaises faits dans Blender, parquet, sol gris « goudron », barrières de chantier, drapeaux d'arrivée par deux, coupe, panneaux à chevrons, jaune et noir.

Boutons, police, chrono, arrivée et sons : `ecrans_et_sons.md`. Le menu, la carte, le chargement et les sept boules : `menu.md`. L'île, son terrain et ses neuf modèles : `ile.md`. L'île d'accueil : `accueil.md`. L'essai de lumière cuite : `cuisson/LISEZ-MOI.md`. L'île vivante : `vivant/LISEZ-MOI.md`. Les écrans larges : `large/LISEZ-MOI.md`.

## Regarder
```
python espace/artiste/regarder.py /tmp/style                 # la vitrine : couleur, gris et voile, en quatre tailles
python espace/artiste/mesurer.py /tmp/style/390x844.png      # les clartés du tableau
blender -b --python-exit-code 1 -P docs/artiste/modeles/objets.py   # refait les neuf objets
python espace/artiste/ile.py                                # l'île : contacts, vue cachée, sol ; « refaire » si le tracé a bougé
python espace/artiste/compter.py                            # l'île : vrais triangles et appels, 13 endroits, ses deux écrans ; « chemins » : les deux voies entières
python espace/artiste/vivant.py loin                        # les modèles de loin des sept objets les plus lourds
python espace/artiste/ile.py vivante                        # les mêmes mesures sur l'île vivante
```
