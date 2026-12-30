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

## Ce que ça coûte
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
SCENE=res://vitrines/vivant.tscn python espace/artiste/compter.py
```
Une étape seule : `objets`, `lumiere`, `sol` ou `herbe` à la place de `refaire`. La scène : `espace/artiste/vitrines/vivant.tscn`. `mur=1` ou `mur=-1` met la bille contre un mur. Les plantes de chaque lieu : `PLANTS` et `PARTS` de `espace/artiste/vivant/fournir.gd`. Le vent : `jeu/art/ile_vivante/vent.gdshaderinc`.
