# L'île vivante (M067)

Tout le tracé, les deux voies, au niveau du passage de M064 que l'utilisateur a aimé. **Rangée dans le jeu depuis M071 (`res://art/ile_vivante.tscn`), pas branchée** : `ile.tscn`, le tracé et les contacts n'ont pas changé. Pour la brancher : `docs/artiste/ile.md`, « L'île vivante dans le jeu ».

- `tour1.jpg` à `tour4.jpg` : le tour, une image tous les 15 m, bille posée, 390x665. `raccourci.jpg` : l'autre voie. `*_gris.jpg` : les mêmes en gris.
- `vivant.mp4` : 27 s sans son, trois morceaux qui partent de 5, 130 et 280 m, avec la caméra du jeu. La bille est poussée par un programme, à 9 m/s au plus : l'utilisateur va environ deux fois plus vite.

## Ce qui change depuis M064
- **Touffes au pied des murs, côté intérieur** : 4 732, au vent. Moins sur la terre et la pierre que sur l'herbe. Milieu dégagé ; aucune à un bord sans mur ni devant un trou. Image seulement : aucun contact.
- **Dehors** : 61 323 touffes d'herbe, dont 4 832 en fleur, et 1 003 objets. Chaque lieu a ses plantes : sapinière, clairière, jardin de pierre, éboulis, bois mort, pré fleuri, lac, montagne, verger. Collines du fond garnies.
- **Départ allégé** : les morceaux plats du chemin sont joints, 13 728 triangles au lieu de 31 198, même forme.
- **Papillons** : 41, 40 % plus grands et un peu plus clairs. **Chênes** écartés de l'entaille ; plus aucun objet ne flotte.

## Terre et bord de l'herbe (M072, M079)
- Plus aucun sable sur le chemin : l'utilisateur l'a refusé, le tremplin du raccourci est en terre, 8 m de large. Avant et après, à côté du petit : `docs/artiste/textures/tremplin.jpg`, faite par `espace/artiste/planche_tremplin.py`.
- La terre (`bois.jpg`) est peinte par `espace/artiste/matieres.py bois`. Avant et après de M072, sable refusé compris : les autres images de `docs/artiste/textures/`.
- **Le bord de l'herbe est dessiné sur la terre**, sans triangle en plus : l'image `bord.webp` donne la forme des brins, et `chemin.res` dit à chaque point sa distance à l'herbe. Le vrai changement de sol n'a pas bougé : les brins mordent sur la terre, en image seulement.
- Contre la pierre d'un tremplin, aucun bord dessiné : le trou se lit comme avant.
- Si le tracé bouge, `vivant.py refaire` refait le tout.

## La lumière sans carte d'ombre (M101)
Même image, moins de travail. Le soleil du jeu perd son ombre quand l'île vivante entre dans une partie (`ile_vivante.gd`, `_enter_game`) ; rien ne change sur l'île d'accueil ni dans l'atelier.
- **Sol, murs, pelouse et mer** ne passent plus par la lumière de Godot : ils font le même calcul eux-mêmes (`lumiere.gdshaderinc`).
- **Ombres de la bille, du mât et du drapeau** : calculées en chaque point du sol, d'après leur place. Elles sont donc justes au sol, sur un mur, en plein saut et au-dessus d'un trou. Celle du mât s'efface de 32 à 40 m, comme avant.
- **La bille, le mât, le drapeau et les confettis** gardent la lumière du jeu, avec un petit ajout, car Godot dessine un soleil sans ombre un peu plus sombre (`au_soleil.gdshaderinc`).
- **Si le mât, le drapeau ou la taille de la bille changent**, leurs mesures sont aussi dans `lumiere.gdshaderinc`. Une matière de sol neuve doit s'appeler comme les autres dans `bake_ground`, sinon elle n'aura pas d'ombre.
- Gain compté : 4 224 triangles et 1 appel de moins partout, 4 808 et 3 près de l'arrivée. L'écart est juste (la bille et le mât ne sont pas des modèles répétés), mais les totaux de Godot sont trop bas, voir `PLAN.md`, version 13. **Le gain en images par seconde ne se mesure que sur le téléphone.**
- Preuve : `m101_360x614.jpg` et `m101_932x516.jpg` (à gauche avant, à droite après, taille réelle), photos et écarts par `espace/artiste/pareil.py`, 19 endroits et sept parties d'affilée, en 360x614 et 932x516. Reste une différence : le bord des ombres, à moins d'un pixel.

## De loin : trois modèles, et les vrais triangles (M110)
**Les anciens comptes étaient faux.** Godot 4.8 annonce les triangles d'un seul exemplaire quand un modèle a des niveaux de détail (preuve : `espace/artiste/compteur.gd`). `compter.py` compte maintenant le niveau choisi x les exemplaires. Le nombre d'appels, lui, était juste.

Les sept objets les plus lourds ont trois modèles faits dans Blender (`docs/artiste/modeles/loin.py`), rangés ensemble dans `jeu/art/ile_vivante/NOM.res`. Le modèle proche est l'ancien, inchangé.

| Objet | Près | Moyen | Loin | Passages, écran habituel |
|---|---|---|---|---|
| `chene` | 1 916 | 516 | 368 | 40 et 90 m |
| `chene_large` | 4 248 | 654 | 362 | 45 et 95 m |
| `sapin` | 648 | 212 | 98 | 40 et 85 m |
| `sapin_touffu` | 2 500 | 496 | 118 | 45 et 90 m |
| `buisson` | 540 | 150 | 102 | 30 et 65 m |
| `fleurs` | 896 | 320 | 81 | 42 et 80 m |
| `fougere` | 792 | 216 | 144 | 34 et 65 m |

Vrais triangles, 13 endroits d'une partie de l'utilisateur (moyenne / au plus / appels). Les cases carrées sont simulées par le compteur, elles ne sont pas dans le jeu :

| Écran | Objets groupés | Avant | Après |
|---|---|---|---|
| Pliant | comme dans le jeu | 678 619 / 763 790 / 100 | **552 348** / 618 231 / 100 |
| Pliant | cases de 48 m | 464 668 / 631 427 / 146 | 298 759 / 436 220 / 146 |
| Pliant | cases de 24 m | 392 547 / 584 383 / 220 | 218 971 / 362 292 / 220 |
| Pliant | cases de 16 m | 374 341 / 557 792 / 274 | 200 777 / 332 660 / 274 |
| Habituel | comme dans le jeu | 650 550 / 742 969 / 70 | **541 727** / 602 520 / 70 |
| Habituel | cases de 48 m | 374 223 / 577 539 / 94 | 254 676 / 386 418 / 94 |
| Habituel | cases de 24 m | 258 012 / 413 925 / 127 | 141 225 / 232 500 / 127 |
| Habituel | cases de 16 m | 235 158 / 372 291 / 153 | 123 974 / 199 167 / 153 |

- **Le vrai gain vient avec les cases** : aujourd'hui un grand groupe qui touche la caméra se dessine en entier avec son modèle proche.
- La distance compte jusqu'à la boîte du groupe, et le passage dépend des vrais pixels de l'écran : le pliant garde le modèle proche un peu moins loin (x 0,74).
- `lod_bias` reste à 1 pour ces sept-là : les distances sont dans les `.res` (`FROM_M` de `espace/artiste/vivant/loin.gd`).
- **Preuves**, prises avec des cases de 16 m simulées, le cas le plus dur, car les modèles de loin y servent le plus. À gauche avant, à droite après :
  - `m110_1080x1842.jpg` et `m110_2451x1357.jpg` : les 13 endroits, réduits. De 1,6 à 6,5 % des points changent, tous au loin ; la couleur moyenne ne bouge pas (0,3 sur 255 au plus).
  - `m110_roule.mp4` : 18 s en roulant, au départ puis vers 150 m. Les images successives où l'écart bouge le plus ont été regardées agrandies : aucun saut vu.
- **Ce qui se voit au zoom, images côte à côte** : moins de branches sous les chênes, fleurs et fougères un peu plus simples au loin. Ces deux dernières gardent leur modèle proche plus longtemps pour cela (2 à 5 % de triangles en plus).
- **Pas mesuré** : le gain en images par seconde, il ne se voit que sur le téléphone.

Refaire : `python espace/artiste/vivant.py loin`, puis `compter.py`. Comparer : `SCENE=pareil_poses TAILLES=1080x1842,2451x1357 CASES=16 python espace/artiste/pareil.py photos JEU DOSSIER`, `comparer AVANT APRES`, et `film JEU_AVANT JEU_APRES FILM.mp4`.

## Ce que ça coûte
**Triangles d'avant M110, trop bas** (voir « De loin »). Les appels sont justes, et les comparaisons d'herbe donnent le sens, pas la valeur.

Caméra du jeu, 390x665, bille posée. **Tableau de M067** ; les comptes à jour, au téléphone et sur un écran large, sont dans `docs/artiste/large/LISEZ-MOI.md`. 110 000 triangles n'est plus une limite, seulement un repère.

| Endroit | Toute l'herbe | La moitié | Sans |
|---|---|---|---|
| 0 m | 96418 triangles, 117 appels | 81795 triangles, 117 appels | 67286 triangles, 89 appels |
| 60 m | 72522 triangles, 78 appels | 62647 triangles, 78 appels | 52823 triangles, 54 appels |
| 120 m | 79274 triangles, 94 appels | 69659 triangles, 94 appels | 60112 triangles, 71 appels |
| 188 m | 66812 triangles, 78 appels | 61983 triangles, 78 appels | 57204 triangles, 60 appels |
| 263 m | 75052 triangles, 88 appels | 66038 triangles, 88 appels | 57100 triangles, 69 appels |
| 320 m | 66998 triangles, 75 appels | 58349 triangles, 75 appels | 49751 triangles, 54 appels |
| 381 m | 65517 triangles, 75 appels | 55591 triangles, 75 appels | 45746 triangles, 57 appels |
| 435 m | 55706 triangles, 65 appels | 48318 triangles, 65 appels | 40993 triangles, 48 appels |

- Partout, compté à 117 places : **96 418 triangles et 117 appels au plus**, au départ. L'île de la v7 : 106 508 et 103 appels ; M064 : 109 197 et 136 appels. Donc moins de triangles que la v7, mais encore 14 appels de plus.
- Depuis M079 (tremplin en terre élargi), mêmes 117 places : 93 992 triangles au plus. Le tableau ci-dessus date de M067.
- En roulant, pendant le film : 91 097 triangles et 112 appels au plus. Dans le couloir du grand vol : 90 466 triangles au plus.
- Fichiers : 1,6 Mo (`jeu/art/ile_vivante/`). Limite : 5 Mo.

**Baisser l'herbe** : un seul nombre, `density` dans `ile_vivante.gd`, de 0 à 1. Pour l'essayer : `densite=0.5`.

## Vérifié
- `ile.py vivante` : bon. Aucun contact, aucun pied en l'air, couloir du grand vol libre (sauf les deux clôtures cassées du trou jaune, voulues). `outils.jeu verifier` passe, pelouse comprise.
- Ses trois grands vols de la v6 et son dernier passage de la v8, rejoués avec sa bille et sa caméra : rien devant la bille, chemin et trous visibles.
- Bille collée au mur, à gauche et à droite, 16 places : toujours entière.
- Sept endroits comparés à la v7, à la même distance : trous et virages se voient d'aussi loin.
- Vent, caméra immobile à 64 m : l'herbe, les touffes au pied des murs et les feuillages bougent ; le chemin et la bille non.

## Ce qui reste faible
- **La fluidité sur un vrai téléphone n'est pas mesurée.** L'export, lui, est essayé dans Chromium (M071).
- La grande colline du couloir du grand vol est dessinée, pas plantée : on n'y pose rien. De près, elle a de l'herbe ; de loin, elle paraît plus lisse que le reste.
- Sous le bout de quelques murs, au bord des trous, un fin trait clair : il était déjà dans la v7.
- **Bille dans les parois des trous** (`docs/testeur/ile.md`, défaut 1) : pas corrigé, le terrain seul ne suffit pas. `jeu/parcours/niveau.gd` ne compte que les faces presque plates (normale y > 0,6), donc pas une paroi raide. Supposé : compter aussi les parois une fois la bille sous le sol du chemin. C'est au développeur.

## Refaire
```
python espace/artiste/vivant.py refaire   # tout, 16 min ; à lancer si le tracé bouge
python espace/artiste/vivant.py images    # le tour et le tableau, 6 min
python espace/artiste/vivant.py film
python espace/artiste/ile.py vivante      # contacts, vue, pieds, couloir du vol
python espace/artiste/vivant.py loin      # les trois modèles des sept objets, 18 s ; compris dans « refaire »
python espace/artiste/compter.py          # vrais triangles, 13 endroits, ses deux écrans, 20 s ; CASES=0,48,24,16
python espace/artiste/compter.py chemins  # les deux voies entières
```
Une étape seule : `objets`, `lumiere`, `sol` ou `herbe` à la place de `refaire`. La scène : `espace/artiste/vitrines/vivant.tscn`. `mur=1` ou `mur=-1` met la bille contre un mur. Les plantes de chaque lieu : `PLANTS` et `PARTS` de `espace/artiste/vivant/fournir.gd`. Le vent : `jeu/art/ile_vivante/vent.gdshaderinc`.
