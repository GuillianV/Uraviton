# Les côtés de l'île sur un écran large (M084)

Même hauteur vue qu'au téléphone (390x665), et 90° de large au lieu de 36 en 932x516 : on découvre des côtés jamais dessinés pour être vus. Images avant et après, 932x516 : `niveau1.jpg` à `niveau3.jpg` (voie sûre, une image tous les 30 m environ), `raccourci_et_vols.jpg`, `accueil.jpg`.

**La caméra large est celle de mes vitrines**, pas celle du jeu (M081). À revoir une fois les deux ensemble.

## Ce qui change
- **Rivages plantés** : arbres, buissons et fleurs jusqu'à la côte, des deux côtés, au départ et derrière l'arrivée. 1 141 objets.
- **Herbe plus loin** : semée jusqu'à 60 m du chemin, dessinée plus loin.
- **Mer** : traits de vagues et taches douces ; ce n'est plus une plaque bleue.
- **Bouquets tournés vers le chemin** (122) : vus par la tranche, ils faisaient un trait violet.
- **Papillon du départ** retiré : collé à la caméra, il mettait un bout de triangle bleu au bord de la première image.
- **Bloc de quartz à 187 m** : plus de pointillés à sa jonction avec le mur.
- **Île d'accueil** : sept nuages de plus à chaque étape ; elle ne flotte plus dans un ciel vide.
- Lumière du sol recuite. Tracé, contacts, caméra du jeu et couloir du grand vol : pas touchés.

## Ce que ça coûte
Bille posée, puis en l'air à 6,8 m ; 117 endroits par taille, les deux voies. Le pire endroit :

| Écran | Triangles | Appels de dessin |
|---|---|---|
| 390x665, avant (M079) | 93 992 | pas relevé |
| 390x665, après | **103 141**, au départ | 124 |
| 932x516, avant | 117 761, à 12 m | 146 |
| 932x516, après | **127 647**, à 12 m | 154 |
| 1280x800, après | **130 287**, à 12 m | 151 |

Île d'accueil, pareil en 390x665 et en 932x516 : 36 836 triangles et 17 appels au premier jour, 78 384 et 31 ensuite.

Les totaux de triangles de cette page datent d'avant M110 : **trop bas**, Godot 4.8 oublie les exemplaires. Les vrais : `vivant/LISEZ-MOI.md`, « De loin ».

110 000 est un repère, plus une limite. En large, l'île le dépassait déjà avant ces ajouts. Pour alléger : `density`, l'herbe d'abord.

## Vérifié
- `ile.py vivante` : bon. 0 contact, 22 543 regards, aucun gêné.
- Regardé en 932x516, les deux voies, les trois grands vols, l'accueil aux deux étapes ; en 390x665, avant et après, cinq endroits du niveau et l'accueil.

## Faible
- La fluidité n'est mesurée sur aucun vrai téléphone.
- Au départ, le pire endroit au téléphone a 9 000 triangles de plus.
- Un pointillé très fin à la lèvre du tremplin, vers 254 m, en plein saut : déjà là avant.

## Refaire
```
TAILLE=932x516 python espace/artiste/compter.py chemins
TAILLES=932x516 python espace/artiste/regarder.py /tmp/large res://vitrines/vivant.tscn 0.2,0.5 a=0,30 pas=0.3
python espace/artiste/planche_large.py DOSSIER_JEU_AVANT DOSSIER_IMAGES
```
