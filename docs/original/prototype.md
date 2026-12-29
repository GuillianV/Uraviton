# Le prototype de l'utilisateur (Unity 2022, mars à juillet 2023)

Une bille en 3D sur un terrain d'essai, faite pour le téléphone. Pas de but, pas d'arrivée, pas de chute, pas de score, pas de son, un menu vide. Projet entier : `/original`.

| Élément | Réglage exact |
|---|---|
| Bille | masse 1, frottement de l'air 1 (déplacement et rotation), gravité 9,81 |
| Matière de la bille | rebond 0,3, frottement 0,1 |
| Conduite | à chaque image, le déplacement du doigt (pixels) x 3 x durée de l'image x 120 est une force, tournée selon la caméra. Soit environ 0,06 m/s par pixel réel du téléphone, quelle que soit la durée d'appui. Doigt immobile : aucune poussée |
| Caméra | vise un point à 7 m derrière la direction de la **vitesse** et 3,5 m au-dessus ; s'en approche de 3,5 x durée par pas ; regarde la bille. Immobile si la bille va à moins de 0,1 m/s |
| Terrain | sol d'herbe de 100 x 100 m, murs de 2,5 m, rampes de skate, tonneaux à pousser, blocs, un grand cylindre penché, une boîte à 16 m de haut |
| Matières | herbe, granit, quartz, bois, plastique (images de 2023) ; ciel de montagne |
| Images par seconde visées | 120 |

`jeu/principal.tscn` en est le portage dans Godot : même bille, même conduite (0,18 m/s par pixel d'un écran large de 390), même caméra, un terrain plus simple.

**Défaut vu en lisant le code, pas encore senti sur un téléphone** : la caméra suit la vitesse. Quand la bille rebondit en arrière, la caméra fait demi-tour, et le même geste pousse dans l'autre sens.

**Droits** : les noms des images de matières (« Grass_005 », « Wood_026 »...) ressemblent à ceux d'un site de matières libres. À vérifier par l'artiste avant de les garder. Même chose pour le ciel et les rampes.
