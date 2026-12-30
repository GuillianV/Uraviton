# Notes du testeur

## État
M003, M008 : finies. M023 : `mesurer.py` mesure un niveau et un chemin en une commande, page `docs/testeur/robot.md`.
Premiers chiffres du tutoriel : `docs/testeur/tutoriel.md`. À chaque changement du tracé : `mesurer.py` sur chaque chemin, REGARDER `carte.png`, rendre les passages les plus ratés avec une graine et une image.
Dès que l'utilisateur a joué le tutoriel : comparer ses chutes par endroit à celles de l'habitué. Écart connu : l'habitué fonce moins (6 % du temps au-dessus de 10 m/s, lui 22 %).

M029 : le robot joue avec le mât (`is_finished`, `mat_manque`, `come_back_to_end`). Chiffres refaits sur le tracé figé 98002dc.
Au raccourci, s'il glisse sur la voie sûre, il la prend (`change_de_voie`, corrigé en M042).

M032 : tracé final 34bc55c mesuré, rien n'empêche de publier. Page et images : `docs/testeur/tutoriel.md`, `docs/testeur/tutoriel/`.

M033 : même geste sur tous les écrans, page `docs/testeur/ecrans.md`. À refaire si la conduite, la taille de l'écran du jeu ou le chrono changent.

M042 : joueur « rapide » réglé sur les 3 parties v6 (sessions 8ec68dcbe5ebbe95 et 2b0cbd8e7975c99f), page `docs/testeur/rapide.md`. À faire ensuite : juger l'île avec lui (le décor n'est pas compté dans `bille_cachee`, il faut regarder les images), et le comparer à toute nouvelle partie, surtout par le détour.
Écarts qui restent : vol jaune plus court (46 m contre 52 à 69), presque jamais de coupe au bord du vide.

M050 : l'île habillée et branchée (a1933b1) ne fait pas tomber à tort une bille qui roule ; seule exception, un rebond sur l'arête du bord (graine 1, tir 2972). Page `docs/testeur/ile.md`. À refaire (`ile.gd`, `mesurer.py`) si le terrain, le tracé ou `is_fallen` changent.

M063 : menu de la v8 (75a7261) essayé, page `docs/testeur/menu.md`. Un seul blocage, les appuis sur les boutons absents du Journal (D006), corrigé en 60e0a0f et revérifié. Reste à la relecture : fausse arrivée dès la 2e partie d'une session, film toujours en 390x844.

M070 : conduite de la v9 (0,0162 et 0,0758) : rien n'empêche de publier. Page `docs/testeur/v9.md`. À regarder dans sa première partie en v9 : la planche (il y est tombé en v8, 81,5 s de la session 2f29) et la longueur de ses vols jaunes.

M073 : virages de la caméra mesurés en v9, avant M076. Page `docs/testeur/virages.md`. À refaire quand M076 est faite : `python jeu/essais/virages.py 29bbf20 jeu`, puis ajouter la colonne « après ».

M080 : tremplin du raccourci à 8 m (e282c5b) : rien n'empêche de publier. Page `docs/testeur/tremplin.md`.

M085 : v10 (9bf4c8e) : rien n'empêche de publier. Page `docs/testeur/v10.md`. À regarder dans sa première partie en v10 : la durée du chargement au premier « Jouer », et les images par seconde au retour sur l'île (34 en v9).

M087 : v11 (56d9305), grands écrans : page `docs/testeur/v11.md`. Un défaut à suivre : le doigt resté posé pendant que l'écran change de taille pousse la bille d'un coup (`bille.gd`, `accueil.gd` : place du doigt gardée en pixels du jeu). Corrigé ? Relancer `pliant.py DOSSIER doigt ile_doigt`. Sur son pliant, on ne sait pas si le doigt est levé par le téléphone.

M089 : nouvelle caméra (e0f8fb1) pour la v12 : rien n'empêche, page `docs/testeur/v12_camera.md`. À regarder dans sa première partie en v12 : le bord du vide (rapide, graine 109, 12,1 s : la poussée garde la direction du premier geste pendant que la vue tourne de 115°), et s'il répète ou corrige ses gestes. Si le développeur change la garde de série : refaire rapide ET débutant, 96 parties chacun ; enlever la garde de côté aide l'un (29 -> 15) et perd l'autre (85 -> 166).

M091 : carte de l'îlot, v12 (4c92d29) : rien n'empêche. Page `docs/testeur/v12_carte.md`. À regarder dans sa première partie en v12 : touche-t-il l'îlot ou pousse-t-il, et combien de gestes pour rentrer.

M094 : poussée de M093 (2e71f79) : rien n'empêche, en haut de `docs/testeur/v12_camera.md`. `joueur.gd` lit maintenant la direction de sa poussée APRÈS le choix de la bille (`_note_push`). À regarder dans sa première partie en v12 : la planche et le bord du vide.

M116 : lissage 4x, 2x, sans, montrés aux vrais points de ses écrans : page `docs/testeur/lissage/LISEZ-MOI.md`. Ici « 2x demandé » donne du 4x : le 2x est la moyenne de deux dessins décalés dans le point, prouvé sur la mire. Si un lissage moins cher sort de M115 : l'ajouter dans `SETTINGS` et relancer (7 min, charge basse).

M136 : contrôle de la v13 prêt, page `docs/testeur/v13.md`. Au signal du chef : `base recevoir`, `python jeu/essais/v13.py sortie=DOSSIER` (8 à 9 min), regarder `ombres.png`, `apparitions_apres.png` et `herbe.mp4`, rendre. Le NON des murs (977 accrochées) doit disparaître avec M135 ; s'il en reste vers la planche (z = -69 et -87), c'est sans doute le rétrécissement du chemin, pas un raccord. Si les triangles changent, un NON du point 2 peut être normal : regarder où commence l'écart.

M143 : mes outils avec le FXAA, finie. `pliant.py` lit `etat.lissage` (`GameScreen.smoothing`) et passe à 932x516 pour `repli`, `charge`, `boutons`, `feuille` ; les autres cas n'ont pas été relancés. `lissage.gd` coupe le FXAA du jeu au départ, sinon il se pose sur tous les réglages comparés.
- La sonde (`menu_sonde.gd`) coupe aussi le FXAA quand elle coupe la 3D : sinon la page tombe à 11 à 18 images par seconde ici, et le repli part à raison.
- `repli` tourne seul, après les autres cas.
- L'atelier et l'arbre n'ouvrent rien avant une première arrivée (M096) : `open_places` (`menu.py`, aussi pour `pliant.py`) en fait une.

M149 : l'île de la v13 au navigateur, page `docs/testeur/v13_ile.md`, sur 4ef3dfd (M135 comprise) : 12 cas sur 12 passés. « Retour » touché dès l'ouverture ne prend pas (le bouton est encore sous l'écran et monte), à 0,3 s il prend : pas un défaut. `pliant.py boutons` pas rejoué depuis que `open_places` a changé de fichier. Ensuite : la v13 complète avec `v13.py`.

M150 : contrôle complet de la v13 (32fca00) : PRÊTE, page `docs/testeur/v13.md`. Outils : `espace/testeur/m150/refaire.py`, après `v13.py garder=1`. À regarder dans sa première partie en v13 : s'arrête-t-il encore vers (16,7 ; -93,4), et le doigt y est-il posé sans bouger ? Pièges :
- J'avais accusé le mur pour son arrêt de 76,6 s sans vérifier que la bille le touche : elle ne le touche jamais. Toujours compter les contacts avant d'accuser un mur.
- Dans `raccords.gd`, l'angle d'un tir est pris sur le sens du chemin, pas sur le mur : devant un nez, « 20° » frappe bien plus de face. « Accrochée » peut donc être un choc normal ; comparer avec un mur lisse.
- Changer l'ordre des triangles de collision suffit à faire diverger une partie : dès que les murs changent, le point 2 dit NON. Preuve à refaire : `refaire.py DOSSIER ordre`.
- Le NON « accrochées » de `v13.py` veut 0 : pour la v14, comparer à la version d'avant, endroit par endroit.

M201 : durée du premier chargement, v22, v24, v26 : pas d'écart notable en invité (0,1 à 0,2 s). Page `docs/testeur/chargement.md`, outil `espace/testeur/m201/ouverture.py` (18 ouvertures en 4 min 20 s sur le PC). Pas essayé : un joueur connecté, pour qui l'île peut être construite deux fois depuis la v25.
- Pour sortir beaucoup de données d'une page : `JSON.stringify` dans la page puis `json.loads`. Et garder les données brutes dès le premier essai : une détection qui ne trouve jamais ressemble à un blocage.

## Outils (`jeu/essais/`)
- `v13.py` : une version entière contre la v12, `seul=murs,gestes,parties,vues`, `panne=1`. Pour la version suivante : changer le 12 de `find_commit(12)`, les moments restent bons si le tracé ne change pas.
- `raccords.gd` : billes rasantes contre chaque bout, soudure et virage de mur ; `ecrire=` fait la liste des tirs, `tirs=` la tire sur une autre version. `vues.gd` : ce que montre le jeu avec SON lissage (apparitions, ombre, film).
- `lissage.py` : un autre lissage = une ligne dans `SETTINGS`. `voir=15,20,25` pour choisir des moments, `sans=video` pour aller vite, `garder=DOSSIER` pour toutes les images entières.
- `sees_view` (`joueur.gd`) : 1, le pouce vise avec ce que montre l'écran, à prendre pour juger une caméra ; 2, il prévoit en plus que la vue tourne ; 0 (par défaut), il connaît le cap de la poussée, ce qu'aucun joueur ne sait. Depuis M082 ce cap saute quand la série change : le débutant à 0 tombe deux fois plus. Donc `mesurer.py ... sees_view=1` à partir de la v12, et ne pas comparer à d'anciens chiffres faits à 0.
- `cote.gd` : sol plat sans mur, de côté puis vers soi, même geste répété ou corrigé. 40 graines.
- `virages.py vue=1` : ses gestes lus dans la vue de la caméra jugée.
- Alerte `demi_tour` (`robot.gd`) : la bille part à l'envers du chemin sans que le pouce l'ait voulu.
- `pliant.py` : plier, déplier, tourner au milieu de tout, et chaque bouton à six tailles (entier, 44 px au moins, rien qui se couvre). Même export que `menu.py`. La sonde donne `pousse.px` : ce que la bille reçoit du doigt, exact même quand la page est lente.
- `memes_gestes.gd` : `taille=360x614`. Choisir une session qui commence dans le niveau (v6 : fdb3, 8ec6) : avec une session v8 ou plus, les premières minutes sont sur l'île, rien ne bouge, et « identique » ne prouve rien (chrono 0).
- `triangles.tscn` compte aussi la pelouse.
- `garde.gd` : parties d'affilée dans un seul programme, quittées de plusieurs façons, et ce qui reste au départ suivant. `panne=relais` doit sonner.
- `cout.gd` : triangles et appels au plus pendant une partie du robot.
- `menu.py` : `plat` (photos sans 3D, quand la machine est chargée), `taille=360x614`, `vrai` (quatre parties jusqu'au mât), `attente_*` (doigts pendant le chargement), `lent_*` (3D dessinée).
- `murs.gd`, options de M080 : `chemin=raccourci de=0 a=30` (un seul chemin, entre ces mètres), `pointe=1` (là où deux murs se rejoignent). Seuil `INSIDE_WALL_M` 0,25 m : sans lui, une bille arrêtée contre le bout d'un mur comptait comme traversée (21 fausses alertes).
- `triangles.tscn` puis `deux_traces.py triangles` : ce qui change dans le sol solide, et où. À faire EN PREMIER quand le tracé change : 5 s, et ça dit où chercher.
- `deux_traces.py gestes` : quand et où deux trajets se séparent.
- Un seul passage à juger : un morceau du niveau (`docs/testeur/tremplin/morceau_apres.json`) donne bien plus de sauts dans le même temps. Lots de 7 à 12 parties, 6 programmes : moins d'une minute.
- `virages.py` (et `virages.gd`) : sa session v9 redonnée à une ou plusieurs caméras, 35 s par version du jeu. `detail=1` : chaque virage, série et rebond.
- `grand_vol.py` : ses six vrais vols jaunes repris 0,7 s avant, avec d'autres réglages ; 25 variations chacun, 35 s. Compare des réglages, ne prédit pas sa distance.
- `murs.gd` : la sonde du développeur, plus un doigt qui pousse vers le mur (`doigt=26`). Six programmes, 5 minutes, dans une copie à un seul fil de physique.
- `thumb_mps_per_pixel=0.01386` (`mesurer.py`, `robot.gd`) : le pouce garde les gestes d'une autre conduite. Quand la poussée change, mesurer les deux : pouce habitué, et pas encore.
- `menu.py` (et `menu_sonde.gd`) : le menu au navigateur, vrais touchers, un cas par nom ; `garde` reprend le dernier export. `relire_menu.py` : relit une de ces sessions comme `outils.rejeu` et compare les moments.
- `memes_gestes.gd` : ses vrais gestes redonnés en vrais touchers, place de la bille à chaque pas ; comparer deux versions octet par octet. Donner un `XDG_DATA_HOME` à part.
- `ile.gd` : l'île et la chute. `marges` (chaque place du chemin), `tirs` (billes lancées partout), `traces` (vraies parties). Un cas se rejoue avec `tirs=2972 suivi=1`, mêmes `graine` et `pas`.
- `vols.gd` : décollage, longueur, hauteur, murs survolés, relais manqués ; sert au robot et à `relire.tscn`, qui relit les vraies parties (`/avis/traces.jsonl`).
- `film.gd` : `tous=0.2` donne une image toutes les 0,2 s. Pour une chute : `tous=T duree=T+1`, sans `part`, ne dessine que 0 et T secondes.
- `ecrans.py` (et `ecrans.gd`) : écarts en % selon la largeur et les images ; avec `navigateur`, le même geste dans six Chromium et la vitesse recalculée.
- `film.gd` : une partie entière en images, puis un vrai appui sur « Recommencer ». Ne dessine que les images gardées : 14 s avec 5 programmes.
- `mat_rate.gd` : 1008 billes lancées à côté du mât. À relancer si la place du mât change.
- `mesurer.py` : la commande pour un niveau. Lance `robot.gd` (`niveau=`, `passe=`) et `enfermee.gd` dans une copie du jeu.
- `robot.gd` : joue et surveille. Compte en pas de physique : même partie à 15, 30 ou 60 images par seconde, donc une photo montre bien la partie de la graine.
- `lancer.sh` : copie le jeu avec un seul fil de physique. Même résultat, deux fois plus vite ou plus.
- `navigateur.py` : coupe le dessin 3D, sinon 2 images par seconde et le jeu tourne au ralenti.

- `joueur.gd` : le pouce et ses trois sortes. `comparer.py` : robot et vraies parties côte à côte. `enfermee.tscn` : les creux fermés.

## Pièges
- M089 : 24 parties disaient débutant 27 -> 40 chutes ; 96 disent 105 -> 85. Pour un joueur, 96 au moins.
- `demi_tour` sonnait à tort dans les virages serrés, où le chemin lui-même revient en arrière : corrigé. Regarder une graine avant de croire une alerte neuve.
- Une moyenne égale peut cacher un endroit nouveau : le rapide fait 28 -> 29 chutes en tout, mais 0 -> 8 au bord du vide 2. Toujours comparer les chutes endroit par endroit.
- Avant d'écrire « ça monte », tester l'écart : la planche à 47 / 103 contre 28 / 83 semble nette et ne l'est pas (z = 1,6).
- Une alerte à 0 ne prouve rien tant qu'on ne l'a pas vue sonner : ajouter la panne exprès dans une copie. Une attente fixe après le geste avait rendu `repart_seule` muette avec la bille lourde.
- `repart_seule` lit `_coming_push` de `bille.gd` : si ce nom change, elle recommence à sonner sans raison.
- Chaque partie a son monde physique neuf (`_begin`). Sans cela, la même graine divergeait après 25 à 37 s selon les parties jouées avant.
- `enfermee.gd` : une case n'est « bonne » que si une bille lente et au sol en revient. Compter les vols cachait un creux sur deux avec les graines 2 et 3.
- Vérifier une graine tirée du MILIEU d'un lot, pas la première : la première marchait toujours.
- D'autres postes changent le jeu pendant une mission : `base recevoir` juste avant d'envoyer, puis refaire les essais si `jeu/` a bougé. En M050 la mission disait « le décor ne change pas la forme », et le terrain avait changé : comparer `git diff HEAD...origin/main --stat` avant d'écrire la page.
- `PLACES` et `WAYS` du robot, `carte.py` et `comparer.py` : terrain d'essai seulement. Sur un niveau : `niveau=` et `passe=`.
- Playwright garde `visibilityState` à « visible » même fenêtre réduite. `Debugger.pause` arrête vraiment la page.
- Première version du robot : il gardait son but après une chute sur deux et coupait par le vide (75 fausses chutes). Toujours regarder la carte avant de croire les chiffres.
- `enfermee.gd` remplace la caméra par `Eye` : si `bille.gd` demande une nouvelle fonction à la caméra, l'ajouter à `Eye`. Sinon chaque poussée échoue et la recherche ne vaut rien (arrivé en version 3 avec `get_push_heading`). Vérifier avec un puits de quatre blocs.
- Débutant au raccourci : 9,2 puis 12,2 chutes par partie, mêmes graines, même tracé, seul le jeu avait changé (mât). Avant d'accuser le robot ou le niveau, rejouer l'ancien robot dans le jeu d'aujourd'hui et comparer les chutes graine par graine.
- Un robot qui tombe toujours au même endroit : regarder d'abord s'il prend l'élan ou freine comme un humain, avant d'accuser le niveau.
- `saute_seule` sonne aussi quand la bille frotte un mur : sur un niveau, `_walls` ne contient que les blocs, pas les murs (`Terrain/Murs` n'existe pas), donc `_is_near_wall` ne l'écarte pas. Les 7 de M032 étaient toutes cela. Avant de la rendre comme un défaut, chercher la distance au mur.
- Au plus 8 pas de physique par image en temps réel : sous 15 images par seconde, jeu et chrono au ralenti. `--fixed-fps` N'A PAS cette limite (361 pas contre 241 à 10 images par seconde) : il cache le ralenti. Mesurer ces cas en temps réel (`rythme=`).
- Une vitesse lue « tant de ms après » dans le navigateur d'ici ne vaut rien : 0,49 à 1,00 m/s pour le même geste. Compter en pas de physique.
- `Time` et une horloge partie de 0 : le premier geste en temps réel arrivait d'un coup. Toujours regarder le témoin régulier.
- Copier la bille des milliers de fois avec `duplicate()` fait parfois planter Godot, même hors d'un pas de physique. Passer par `PackedScene` (`ile.gd`). Et compter les parts rendues : une part plantée laisse un fichier vide, sans bruit.
- Un essai qui s'arrête au premier signe ne dit pas la suite : `contre_le_bord` semblait sans danger, il fallait laisser rouler la bille pour voir qui serait revenu.
- Comparer deux terrains : graine par graine, regarder si la PREMIÈRE chute part du même endroit. Ensuite les parties ne se ressemblent plus, et leur total ne dit rien.
- Une erreur de script se perd derrière les lignes `JOURNAL` : `--check-only --script` avant de lancer un lot.
- Touchers par CDP : `touchEnd` avec un point lève CE doigt-là ; une liste vide les lève tous.
- Après `base recevoir`, `--import` avant tout lot : sinon des erreurs de script à la place des résultats.
- `TouchZone` arrête l'appui (`set_input_as_handled`) : le Journal, premier dans l'arbre, passait en dernier et ne le voyait pas ; chaque scène appelle maintenant `SceneSwap.put_journal_last`. Un nouvel écran à boutons : vérifier qu'une session s'y relit.
- `--write-movie` prend la hauteur de `window_height_override` (844), pas celle de `--resolution`.
- Mémoire occupée : comparer les tours 4 et 7, pas 1 et 5 (les premiers remplissent les caches).
- Après « Retour », mêmes gestes mais trajet un peu différent : comparer à un geste décalé de 8 ms avant de crier au défaut.
- Le pouce du robot connaît la conduite et raccourcit ses gestes : seul, il cache l'effet d'une poussée plus forte.
- Plusieurs reprises sur la même bille : les réglages de la précédente restent. Toujours tous les donner (deux colonnes identiques m'ont alerté).
- Le journal note 390 de large pour tout le monde : c'est le jeu, pas le téléphone.
- « Il n'est jamais tombé là » : relire les lignes `chute` de `/avis/parties.jsonl` avant de l'écrire. C'était faux pour la planche.
- `virages.py` : la bille menée sur ses places doit garder un saut de vitesse aux murs. Avec une vitesse lissée, la caméra suivait une direction qui n'avait jamais existé (40° d'écart).
- `virages.py` lit la garde de direction dans `camera.get_push_heading()`. Si M076 la met ailleurs, les lignes « poussée reçue » sont fausses : les adapter d'abord.
- Une rotation déjà commencée avant un rebond n'est pas la faute du rebond : ne compter que ce qui dépasse la direction d'avant (3 alertes sur 7, puis 1).
- Un arrondi à 0,0001 du temps et du cap invente 280°/s² d'à-coup par pas.
- Tracé changé, même loin : le trajet des mêmes gestes n'est plus identique, et la partie d'une graine non plus. Contrôle : l'ancien tracé avec `decale=0.000001` s'écarte aussi vite. Ne pas demander « identique au bit près » dans ce cas, comparer les triangles.
- 24 parties : le débutant semblait rater plus (57 -> 64 %) ; sur 805 sauts, 62,1 -> 62,4 %. Ne pas conclure sur 24.
- La page est gelée pendant que le niveau se construit : des appuis envoyés un par un n'arrivent pas. `STORM` (`menu.py`) les réserve d'avance.
- `ile.gd traces` : entre deux parties, la ligne droite du mât au départ invente des chutes. Ne garder que celles entre `debut` et `reussite` ; et les vraies chutes, trop brèves, manquent souvent.
- Une variable du même nom dans `robot.gd` empêche une scène fille de s'ouvrir, et le programme attend jusqu'à la fin du délai : essayer 30 images d'abord.
- `tests/passage.tscn` : limite de 4 s au temps réel, trop juste ici (échoue une fois sur deux en M085, base seule comprise). Relancer un test avec les MÊMES options que `outils.jeu verifier` (`--fixed-fps 60`) avant de l'expliquer : sans elles, il passait 6 fois sur 6 et j'avais accusé la charge à tort.
- `find()` et `zones` de `menu.py` sont en pixels de la page, plus en pixels du jeu : l'échelle du jeu va de 0,88 à 1,2.
- Deux fois les mêmes gestes, même version : 0,001 mm d'écart parfois. Comparer avec un seuil (0,1 mm) et un témoin, pas avec `cmp`.
- Machine occupée (charge 30 à 40) : le jeu passe sous 25 images par seconde même sans 3D. Le repli du lissage part alors à raison : le juger avec `tests/repli.tscn` (horloge simulée) ; au navigateur, garder seulement les arrêts de page.
- Sur l'île, attendre `!etat.lieu && etat.calme` avant de lire la place d'un lieu : pendant que la vue bouge, un appui sur l'atelier ouvre l'arbre (M149).
- `navigateur_accueil` n'a que deux tailles par défaut : donner les cas, 932x516 compris.
- Attendre un état (`until`), jamais 150 ms fixes : « le son ne revient pas » en 1280x800 venait de là.
- Carte de l'îlot : pour une boule ENVOYÉE (« Jouer », appui), elle monte 0,4 s avant l'arrivée. Attendre `STILL` avant de lire où est la boule.
- `etat.cartes` n'existe que sur l'île, et la carte se ferme aussi quand le niveau s'ouvre : compter les OUVERTURES, pas les lignes.
- Un appui compte là où le doigt se LÈVE : un petit geste de robot peut finir sur « Jouer » et ouvrir le niveau.
- `pgrep -f` se trouve lui-même : pour attendre un programme, `tail --pid`.
- `hasard.py` (sans navigateur, 90 s) pour les nombres, `ilot.py` (vrais touchers, 15 min) pour les blocages. `ilot.py`, `menu.py` et `pliant.py` ouvrent 5 navigateurs chacun : jamais deux ensemble.
- La boule rouge a un côté presque violet : c'est son dessin, pas une ombre.
- Débutant : 96 parties disaient 85 -> 129 chutes, 132 disaient 130 -> 172, 456 disent 533 -> 517. En dessous de 400 parties, ne rien conclure sur ses chutes. Un morceau de niveau (planche, 50 parties par minute environ) tranche bien plus vite.
- `enfermee` chez le débutant : regarder d'abord `is_panicking`. Après 3 s sans avancer il pousse au hasard ; rejouer avec `PANIC_AFTER_S` à 999 dit si le lieu retient vraiment la bille.
- Un fichier partagé ne passe pas 5 Mo (`outils/config.py`) : vidéos courtes. En dessous de la qualité `-crf 18`, la compression change autant de points que le passage de 4x à 2x.

## M124 : quatre lissages, 4x, 2x, FXAA, sans. Finie le 30/12, page `docs/testeur/lissage/LISEZ-MOI.md`
FXAA : comme 4x sur les murs et les barres, brins d'herbe plus durs ; scintille comme 2x, sauf au pire endroit du Z Fold (5,1 % contre 3,0). L'utilisateur choisit. Journaux : `espace/testeur/m124/`.

**Pièges** :
- `base envoyer` lancé avant une mise à jour de `outils/` garde l'ancien outil : 18 min d'essais refaits en boucle (M136). L'arrêter et le relancer.
- `--import` crée parfois le `.uid` d'un fichier d'un autre poste : l'effacer avant d'envoyer, sinon refus.
- `visibility_range` se mesure de la caméra au milieu de la boîte ; pour comparer deux images, `lod_bias` au maximum dans les deux, sinon le niveau de détail compte pour un changement.
- `unproject_position` répond en unités de l'interface, pas en points d'image.
- `CanvasLayer.visible` vide le filtre et ne le redessine qu'à l'image suivante : FXAA devenait identique à « sans », sans erreur. Corrigé avec `RenderingServer.canvas_item_set_visible` ; l'outil s'arrête si FXAA est identique à « sans ». La recette de `docs/developpeur/lissage.md` a ce défaut.
- `espace/developpeur/sondes/lissage_candidat.py` ne marche plus avec mon outil modifié (elle ajoute les mêmes lignes une seconde fois) : mon outil la remplace.
- Un générateur écrit dans une liste lit sa variable trop tard : quatre vidéos identiques sous quatre noms. Comparer les `md5sum` des fichiers rendus.
- Plusieurs Godot lancés ensemble avec un cache de shaders vide (après un redémarrage) : l'un lit un fichier à moitié écrit par l'autre, « br != variant_size ». Donner à chacun son `XDG_DATA_HOME`.
- `commande > journal; tail journal` rend le code de `tail` : une panne passe pour une réussite.
- Une vidéo trop lourde se raccourcit sans recompresser : `ffmpeg -t 1.5 -i a.mp4 -c copy b.mp4`.

**Pièges du chargement (M202)** :
- `page.route` de Playwright coupe le cache HTTP : pour un cache plein, passer par CDP `Fetch.enable` limité aux faux serveurs (`espace/testeur/m202/connecte.py`).
- Compter les `pret` du jeu dit combien de fois l'île est construite ; l'écran seul ne le dit pas, la seconde construction peut se cacher derrière le premier.
- Un texte avec des accents graves dans `<<E` sans guillemets est exécuté par le shell : une mesure de 10 min lancée par erreur. Écrire `<<'E'`, ou un fichier.
