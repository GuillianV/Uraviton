# Performance : vers 120 images par seconde

Étude M169, 30 décembre. Rien n'a changé dans le jeu.

## Résumé
1. **Sur le pliant, le jeu n'est pas trop lent : c'est presque sûrement le navigateur qui le retient.** Chrome sur Android donne 60 images par seconde à une page, même sur un écran à 120, sauf pendant que le doigt glisse.
2. Ses parties montrent exactement cela : 60 doigt levé, environ 120 pendant la plupart des glissés. Le chiffre de 70 à 85 mélange les deux.
3. C'est aussi pourquoi le FXAA n'a « rien donné » sur le pliant. Il a bien allégé le dessin, mais le navigateur gardait la même limite.
4. Un dessin prend 4 ms sur le pliant, et 120 images par seconde en laissent 8,3. Il y a de la place.
5. **La meilleure idée : contourner cette limite.** Ailleurs, elle a fait passer de 60 à 118. Essayée hors du jeu : Godot l'accepte, l'image est la même et le doigt répond.
6. La vitesse sur son téléphone n'est pas prouvée. Une page de cinq secondes, déjà écrite, le dirait.
7. Sur l'autre téléphone, le FXAA a rendu les 60. Rien à faire de plus, sauf les chargements.
8. Cacher les objets, les images plates au loin, les fils d'exécution : presque rien à gagner ici.

## Décisions à prendre
**1. Vérifier la cause sur le pliant.**
a) il ouvre une petite page, cinq secondes sans toucher ; b) on s'en passe.
**Recommandé : a.** Si la page dit « page 60, ouvrier 120 », la cause et le gain sont prouvés ensemble.

**2. Contourner la limite de 60** (idée 1), seulement si la décision 1 le confirme.
a) dans la page du jeu, essayé d'abord sur une version à part ; b) faire une application Android ; c) rester ainsi.
**Recommandé : a.** L'application n'aurait pas cette limite ([lu](https://chromium.googlesource.com/chromium/src/+/refs/heads/main/cc/base/features.cc)), mais elle demande une installation, alors que le jeu s'ouvre par un simple lien.

**3. Mesurer la durée des images dans ses parties** (idée 2).
a) la noter, avec le nom du navigateur ; b) garder le chiffre actuel.
**Recommandé : a, avant la décision 2**, sinon on ne pourra pas dire si elle a marché. `jeu/journal/` appartient à l'utilisateur.

**4. Finir d'appliquer la règle « rien de lourd pendant qu'on joue »** (idée 3).
a) l'atelier, le livre et le retour sur l'île ; b) seulement ce qui se voit ; c) rien.
**Recommandé : b.** Mesurer les trois, puis corriger ceux qui dépassent 100 ms.

**5. Si le pliant chauffe à 120.**
a) alléger l'image toute seule quand elle ralentit (idée 4) ; b) redescendre à 60 ; c) attendre une mesure.
**Recommandé : c**, une partie de dix minutes après la décision 2.

**6. Compresser les textures** (idée 5).
a) maintenant ; b) quand un niveau de plus pèsera sur la mémoire ; c) jamais.
**Recommandé : b.**

## Où part le temps
Temps disponible par image : 8,3 ms à 120, 16,7 ms à 60.

| | Pliant | Autre téléphone | D'où vient le chiffre |
|---|---|---|---|
| **Carte graphique**, un dessin complet | 4,0 ms | 8,0 ms | mesuré, `banc.md` |
| dont le FXAA | 1,1 ms | 3,0 ms | mesuré, même tableau |
| **Processeur**, calcul de la bille | pas lisible | ne se voit pas | mesuré, `banc.md` |
| **Travail fait une fois par image** | pas isolé | pas isolé | pas trouvé |
| **Attente de l'écran** | une image sur deux perdue doigt levé | aucune, l'écran est à 60 | mesuré et lu, plus bas |
| **Chaleur** | dessin 1,5 fois plus long en fin d'essai | aucune dérive | mesuré ; la chaleur est supposée |

- Le travail fait une fois par image n'est pas isolé, mais il est borné sur le pliant : pendant un glissé, environ trois images sur quatre tiennent déjà en 11 ms ou moins, **tout compris**.
- Avec la même dérive de 1,5, le dessin du pliant passerait de 4 à 6 ms (calculé). Il resterait 2,3 ms pour tout le reste : c'est juste, d'où la décision 5.
- Le banc a tourné en 932 x 568, le jeu en 932 x 476 : le vrai dessin est sans doute un peu plus court.

### La limite de 60, ce qu'on sait
**Mesuré** dans ses parties, pliant, version 14 et après (`python espace/developpeur/sondes/images120/doigt.py`) :

| Part de la dernière seconde, doigt posé | Relevés | Images par seconde, moyenne |
|---|---|---|
| 0 % | 23 | 60 |
| 1 à 20 % | 18 | 67 |
| 20 à 40 % | 16 | 70 |
| 40 à 50 % | 18 | 76 |
| 50 à 60 % | 23 | 79 |
| plus de 60 % | 5 | 90, dont un relevé à 120 |

**Mesuré** aussi, d'après l'écart entre deux points d'un glissé (`durees.py`, même dossier). De la v9 à la v20, 68 à 87 % des images du pliant durent 11 ms ou moins. Le reste est une image en retard ou un doigt lent : on ne sait pas les séparer.

**Lu** dans le code de Chromium :
- la page est limitée à 60 sur un écran de 120 ou plus, réglage actif par défaut sur Android ([réglage](https://chromium.googlesource.com/chromium/src/+/refs/heads/main/cc/base/features.cc), [calcul](https://chromium.googlesource.com/chromium/src/+/refs/heads/main/cc/scheduler/scheduler_state_machine.cc)) ;
- une image demandée par un geste y échappe ([code](https://chromium.googlesource.com/chromium/src/+/refs/heads/main/third_party/blink/renderer/platform/widget/input/main_thread_event_queue.cc)). Un doigt posé mais immobile n'envoie rien, donc 60.

**Pas prouvé** : que son navigateur soit bien Chrome avec ce réglage. Le journal ne note pas le navigateur.

**Pourquoi 70,9 en v13 contre 72,6 en v12** : très probablement la part de temps où le doigt glissait. En plus, le dessin en 4x prenait déjà 7,0 ms à froid, moins que 8,3 : l'alléger ne pouvait pas se voir. Sur l'autre téléphone, le gain est net : 29 % d'images à l'heure en v12, 95 % en v19 (mesuré).

## Les idées, par gain pour l'effort
Le temps de travail est celui de l'IA développeur, essais compris. Il est supposé.

### 1. Contourner la limite de 60
- **C'est quoi** : un petit programme à côté de la page, un « ouvrier », demande les images à sa place, car lui n'est pas limité. Godot dessine comme avant, sans être recompilé.
- **Gain** : pliant, doigt levé, de 60 vers 120. **Lu** : 60 -> 118 chez [un autre projet](https://github.com/AFK-surf/invar/pull/2508), sur un émulateur à 120 Hz, pas un vrai téléphone. Rien à gagner sur l'autre téléphone.
- **Mesuré ici** : la copie du jeu démarre, répond au doigt et suit un pli, avec la même image à l'œil que sans contournement. Sur l'île d'accueil seulement, Chromium 156, sans carte graphique. Pas essayés : le niveau, l'iframe du site, la vitesse.
- **À l'écran** : la bille et la caméra plus fluides quand le doigt est levé, et plus de changement de rythme à chaque geste.
- **Risque : moyen.** Plus de chaleur et de batterie. Chrome peut fermer ce passage un jour : il faut revenir seul aux images normales si l'ouvrier se tait. Le retard du doigt est à vérifier. La physique garde ses 120 pas par seconde, donc la conduite ne devrait pas changer, mais il faut le contrôler.
- **Travail** : environ 30 minutes, puis un essai de l'utilisateur.
- **Vérifier** : les durées de l'idée 2, avant et après ; conduite pareille ; son avis.

### 2. Noter la durée des images
- **C'est quoi** : garder la médiane et la pire image de chaque tranche de dix secondes, doigt levé et doigt qui glisse à part, avec le navigateur. Aujourd'hui, on ne garde que la dernière seconde sur dix.
- **Gain** : aucun à l'écran. Il évite de travailler sur une fausse piste, comme avec le FXAA.
- **À l'écran** : rien. **Risque** : très faible. **Travail** : 10 minutes, plus le côté site.
- **Vérifier** : une partie courte, puis lire la ligne.

### 3. Rien de lourd pendant qu'on joue
- **C'est quoi** : préparer à l'avance ce qui se crée encore sur le moment (liste plus bas).
- **Gain** : **mesuré** à l'arrivée, sans carte graphique : 1653 -> 51 ms. Pour les endroits qui restent : **supposé**, moins.
- **À l'écran** : moins d'arrêts d'un instant à l'ouverture d'une feuille ou au retour sur l'île.
- **Risque : faible.** Des images toutes faites sont à refaire si une boule change.
- **Travail** : 10 minutes pour mesurer, 15 à 30 pour corriger. **Vérifier** : la pire image, comme pour l'arrivée.

### 4. Alléger l'image quand elle ralentit
- **C'est quoi** : dessiner la 3D un peu plus petite, ou couper le lissage, seulement pendant un ralentissement. Godot sait changer la taille [pendant le jeu](https://docs.godotengine.org/en/4.8/tutorials/3d/resolution_scaling.html).
- **Gain** : **mesuré**, à 0,75 de la taille et en 4x : 7,0 -> 5,8 ms sur le pliant, 15,1 -> 10,4 sur l'autre. FXAA coupé : 4,0 -> 2,9 et 8,0 -> 5,0. Taille réduite avec FXAA : pas mesuré.
- **À l'écran** : image plus floue ou bords en escalier. **Cela enlaidit** : à garder comme secours.
- **Risque : moyen.** L'image peut changer sous ses yeux, et une saccade au changement est possible (pas trouvé). Le jeu a déjà un repli, sous 25 images par seconde pendant 5 secondes.
- **Travail** : 20 minutes. **Vérifier** : dix minutes de partie sur le pliant chaud.

### 5. Textures compressées
- **C'est quoi** : garder les images serrées dans la mémoire de la carte graphique. Aujourd'hui, elles y sont dépliées.
- **Gain** : surtout la mémoire. **Calculé** : nos 26 images dépliées font 73 Mo si toutes sont chargées ; 4 fois moins en ASTC 4x4. Vitesse : **lu**, 31 -> 60 images par seconde dans [un jeu 2D](https://forum.godotengine.org/t/godot-4-web-export-stutters-on-mobile-its-probably-your-art-pipeline-not-your-code-31fps-to-60fps-benchmarks-inside/143268), mais avec trois autres changements faits en même temps. Ici, elle n'est pas connue.
- **À l'écran** : petits carrés possibles dans les dégradés, surtout sur la lumière du sol. C'est la plus grosse image, 18 Mo.
- **Risque : moyen**, et le téléchargement peut grossir. **Travail** : 20 minutes. **Vérifier** : images avant et après, taille du jeu.

### 6. Matières plus simples
- **C'est quoi** : moins de calculs par point pour le sol, la mer et le ciel.
- **Gain** : **mesuré**, mer, ciel et herbe coûtent chacun 1 ms au plus. Tout le dessin sans lissage prend 2,9 ms sur le pliant.
- **À l'écran** : la mer et la lumière perdraient des détails. **Risque : moyen**, cela enlaidit vite.
- **Travail** : 30 minutes par matière. **Vérifier** : banc et images côte à côte. Seulement si l'idée 1 laisse le pliant trop juste.

## Ce qui ne sert à rien ici, ou presque

| Idée | Pourquoi | À l'écran, risque, travail |
|---|---|---|
| **Cacher ce qu'un objet cache** (occlusion) | Enlever **tous** les objets ne gagne que 0,5 ms sur l'autre téléphone (mesuré) ; illisible sur le pliant. Godot la dit utile [surtout en intérieur](https://docs.godotengine.org/en/4.8/tutorials/3d/occlusion_culling.html), et elle occupe le processeur. Absente de l'export web : moteur à recompiler (lu) | Objets qui surgissent ; risque élevé ; plusieurs heures. Se vérifierait au banc |
| **Images plates au loin** (impostors) | Même plafond de 0,5 ms. Aucun chiffre trouvé sur téléphone avec Godot | Objets qui changent d'aspect en tournant ; risque moyen ; 1 h. Banc et images |
| **Modèles de loin** | Déjà fait, trois niveaux de détail | Rien de plus à prendre |
| **Regrouper davantage** | Déjà fait. Des cases de 16 m au lieu de 24 : 15,0 contre 15,1 ms (mesuré, autre téléphone) | Rien à voir ; 10 min. Banc |
| **Herbe : tri et surdessin** | 1 ms au plus (mesuré). Elle est pleine, sans trous : la carte cache déjà seule ce qui est derrière, et Godot trie [du plus près au plus loin](https://github.com/godotengine/godot/blob/4.8-stable/drivers/gles3/rasterizer_scene_gles3.cpp) (lu) | Herbe moins fournie ; risque de l'enlaidir ; 20 min. Banc |
| **Calcul de la bille à part** | Il ne se voit pas au banc (mesuré, autre téléphone) | Conduite figée : risque élevé ; plusieurs heures. Trajets à comparer |
| **Fils d'exécution** | Le processeur ne paraît pas être la limite. Il faut changer l'export et [les réglages du site](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_web.html) (lu) | Le jeu peut ne plus s'ouvrir ; risque élevé ; 1 h sans compter le site. Banc et ouverture |
| **Préparer toutes les matières d'avance** | Godot ne sait pas le faire dans ce rendu : il faut [les montrer une fois au chargement](https://docs.godotengine.org/en/4.8/tutorials/performance/pipeline_compilations.html) (lu). Le tutoriel le fait déjà (`depart.md`) | À refaire pour chaque nouveau niveau ; risque faible. `depart.py` |

## La règle
**Rien de lourd ne se crée pendant qu'on joue.** Une matière 3D, une petite scène 3D, une image : prêtes avant la partie, pendant le chargement ou toutes faites dans le jeu. Ce qui se dessine pour la première fois se dessine **une chose à la fois**, avant d'entrer dans l'écran.

### Où elle n'est pas encore respectée
Relevé en lisant le code. **Aucun de ces endroits n'a été mesuré.**

| Endroit | Ce qui se crée sur le moment |
|---|---|
| Détail d'un haut fait (`interface/feuille_hauts_faits.gd`) | son Uravi, dessiné en 3D à l'ouverture |
| Atelier (`interface/feuille_atelier.gd`) | toutes les boules en 3D, à l'ouverture puis à chaque boule montrée en grand |
| Retour sur l'île (`_open_home` dans `regles/partie.gd`) | l'île entière, d'un coup, sans écran de chargement |
| Île, pendant que le niveau se prépare (`accueil/chargeur.gd`) | des étapes de chargement ; l'une peut être longue |
| Entrée directe dans le niveau (`_open_level` dans `accueil/accueil.gd`) | si le niveau a déjà été montré : échange sans écran de chargement |

- Le retour sur l'île passe avant les autres : en v9, l'autre téléphone y a noté 32 à 35 images par seconde. Le lien est supposé.
- En v19, le même téléphone a eu une tranche à 4 et une à 23 images par seconde. Cause pas cherchée.
- **Déjà bon** : l'éclat du choc, le drapeau, les confettis, les sons et l'entrée dans le niveau derrière l'écran de chargement.

## Ce qui se crée encore en jeu
**Plus rien, depuis M170**, aux moments ci-dessous. La liste « Où elle n'est pas encore respectée », plus haut, est d'avant : ses cinq endroits sont corrigés.

Pire image de chaque moment, la première fois, en millisecondes. Une image normale en prend 17.

| Moment | v21 | après |
|---|---|---|
| Île montrée, pendant que le niveau se construit | 195 | 16 (il est déjà construit) |
| Atelier ouvert | 137 | 31 |
| Uravi touché | 38 | 27 |
| Livre ouvert | 181 | 30 |
| Détail d'un haut fait | 78 | 20 |
| Livre fermé | 68 | 26 |
| Carte d'îlot | 32 | 22 |
| « Jouer », avant que l'écran de chargement vienne | 86 | 24 |
| Premier choc | 21 | 29 |
| Premier relais | 19 | 22 |
| Première chute | 22 | 34 |
| « Recommencer » en jeu | 22 | 21 |
| Mât, six hauts faits d'un coup | 50 | 25 |
| « Recommencer » après l'arrivée | 21 | 21 |
| Mât, seconde arrivée | 85 | 24 |
| Retour sur l'île | **1331**, sans écran | 31, derrière un écran de chargement de 1,3 s |
| Atelier après un retour | **552** | 35 |
| Livre après un retour | 288 | 27 |
| Détail après un retour | 109 | 23 |
| Second « Jouer » | **448**, sans écran | 20, derrière un écran de chargement de 0,2 s |

Programmes (matières) construits hors de l'écran de chargement : jusqu'à 18 d'un coup avant, 0 après.

**Temps de chargement.** L'île se montre à 5,4-5,9 s avant, à 6,6-7,4 s après : environ 1,5 s de plus. Le niveau, lui, est prêt au même moment (7,1-7,5 s avant, 6,6-7,2 s après). L'écran du premier « Jouer » dure pareil : 8,4-8,6 s avant, 8,7 s après.

`python -m outils.pc python -u -m espace.developpeur2.lourd /tmp/lourd jeu` (1 min par version ; `sans=habitué` ou `sans=neuf` pour un seul joueur)

- **Ce que ça vaut** : un passage par case, 360x614, image 3D réduite, dans un navigateur sans carte graphique : **pas le téléphone de l'utilisateur**. Un moment non touché (choc, chute) varie de 19 à 34 ms d'un passage à l'autre. Les deux versions n'ont pas été mesurées dans la même minute : lancées ensemble, le PC s'est chargé pendant la seconde (tout y montait à 45-60 ms, même les moments non touchés), et je l'ai refaite seule. Chargé, il a aussi montré l'île à 11,3 s et gardé l'écran de « Jouer » 9,9 à 16,5 s.
- **Corrigé** : écran de chargement à l'ouverture, à chaque « Jouer » et à chaque retour ; feuilles et cartes de fin dessinées une fois derrière lui (`prepare()`) ; Uravi et médailles en images toutes faites ; boules de l'île créées une fois, puis montrées ou cachées.
- **Le plus caché** : les médailles. Leur dessin, des dizaines de petites formes, était refait à chaque ouverture du livre et coûtait environ 200 ms, même préparé d'avance.
- **Pour la suite** : `accueil.md`, « L'écran de chargement », dit où ajouter une feuille, une carte, un Uravi ou un dessin.

## L'arrivée qui se figeait (v20, M168)
Pire image au moment où l'on touche le mât, en millisecondes. Une image normale en prend 17.

| Hauts faits gagnés | v20 | après |
|---|---|---|
| 0 | 48 | 36 |
| 3 | 510 | 51 |
| 6 | 1653 | 51 |

Mesuré une fois par case, page neuve et mémoire vide, 932x476, dans un navigateur sans carte graphique : **ce n'est pas le téléphone de l'utilisateur**. D'un passage à l'autre, le cas zéro, avant l'étalement des formes, a donné 44 à 91 ms : seul l'ordre de grandeur compte.

`python -m outils.pc python -m espace.developpeur.arrivee /tmp/arrivee jeu` (80 s)

- **Le plus lourd** : chaque carte ouvrait une petite scène 3D pour dessiner son Uravi, et ses matières se préparaient à cet instant (25 programmes pour six cartes). Les cartes montrent maintenant des images toutes faites, `jeu/art/boules/images/`. **Une boule change ou s'ajoute : `sh espace/developpeur/sondes/images_uravis.sh`.**
- **Ensuite** : les formes des cartes et des boutons, environ 50 petits envois à la carte graphique par carte, tous à la même image. Elles se dessinent une par une, hors de l'écran, pendant la fête du mât (`feuille_fin.gd`).
- **Sans effet mesurable** : la fête du mât (18 ms, comme une image normale) et l'écriture de la mémoire (toute l'arrivée prend 4 ms de calcul avec six hauts faits).
- **Pas touché** : le détail d'un haut fait, dans le livre, dessine encore son Uravi en 3D à l'ouverture. Pas mesuré.

## Pas trouvé
- Les découvertes de M166 : elles n'étaient écrites nulle part, l'étude est repartie de zéro.
- Le prix du travail fait une fois par image, seul.
- Le prix d'une image plein écran de plus sur une puce de téléphone. Qualcomm dit seulement que chaque passage [n'est pas gratuit](https://developer.qualcomm.com/sites/default/files/docs/adreno-gpu/snapdragon-game-toolkit/gdg/gpu/best_practices_tiling.html).
- Ce que 120 images par seconde consomment en plus de 60 sur un même téléphone.

## Refaire les essais
Tout est dans `espace/developpeur/sondes/images120/`, rien n'est dans le jeu.
- `cadence.html` : la page de la décision 1, à mettre en ligne si l'utilisateur est d'accord. Essayée ici une fois : elle répond, son chiffre ne vaut que sur son téléphone.
- `python -m outils.pc python -m espace.developpeur.sondes.images120.essai /tmp/m169/a` : la copie du jeu avec le contournement (30 s). Ajouter `temoin` pour la même sans lui.
