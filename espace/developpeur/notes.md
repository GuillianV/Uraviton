# Notes du développeur

## État
M001 (version 1) : conduite, caméra, terrain, chute, Journal niveau 0. Mesures et explications : `docs/developpeur/conduite.md`.
M004 : plus de bandes noires, base carrée et caméra à largeur fixe (« Les tailles d'écran » dans `conduite.md`).
M005 : deuxième doigt et sauts aux jointures corrigés (« Les doigts » et « Les morceaux de sol qui se touchent » dans `conduite.md`).
M009 (version 2) : bille lourde (poussée étalée), rebond des murs dans `bille.gd`, coins pleins, réglages du joueur (`jeu/regles/reglages_joueur.gd`).
M011 : sons, choc, boutons et panneau branchés dans `jeu/regles/partie.gd` (« Les sons et l'éclat du choc » dans `conduite.md`). Le 404 du navigateur était `favicon.ico` : la page exportée déclare maintenant une icône vide.
M012 (version 3) : sa bille dans `conduite.tres`, demi-tour de la caméra quand il fonce en arrière (« Le demi-tour de la caméra » dans `conduite.md`), barres élargies.
M017 : format des niveaux (`docs/developpeur/niveaux.md`), `jeu/parcours/` : `chemin.gd` (points -> tranches), `niveau.gd` (tranches -> sol, murs, blocs), `photo` et `points`. Test : `tests/niveau.tscn`.
M018 : la partie entière dans `jeu/regles/partie.gd` (chrono, arrivée, résultat, recommencer). Test : `tests/partie.tscn`. Au navigateur : voir M061.
M026 : la partie finit en touchant le mât (`Level.is_finished`, `hold`, `_build_mast`), plus à une ligne. Le dessin est à l'artiste, le contact au niveau.
M030 : plus de panneau ni de réglages gardés dans le jeu publié ; `has_panel` (`partie.gd`) les remet pour un essai.
M038 : poussée +10 %, `turn_strength` +20 %, plafond `max_push_mps` (« La retouche après la version 4 » dans `conduite.md`).
M040 : `max_speed_mps` 35. Sonde des murs : `sondes/murs.*` (à une fourche il n'y a pas de mur : `_is_on_other_floor`).
M041 : le doigt compte en pixels du téléphone (`_get_phone_scale` dans `bille.gd`). `push()` reçoit déjà des pixels du téléphone. Sonde du plafond : `sondes/plafond.py`.
M044 : toucher la pelouse de l'île est une chute (`is_in_lawn`, `_find_lawn` dans `niveau.gd`), lue dans les triangles dessinés avec `ile.tres`. Sondes, dans une copie dont le décor est `ile.tscn` : `sondes/pelouse.gd` (vols), `sondes/pelouse_partie.gd` (ses parties, bords, image).
M052 : `regles/memoire.gd` (`GameMemory`) et `regles/succes.gd` (`FeatWatcher`), branchés en M061 ; `memory` de `partie.gd` reste nul dans les tests et avec le robot. Tout est dans `docs/developpeur/memoire.md`.

M053 : l'île d'accueil, `jeu/accueil/`, branchée en M061 (mode d'emploi : `docs/developpeur/accueil.md`). `Level.begin()` puis `build_step()` construit un niveau par étapes. Au navigateur : `python -m espace.developpeur.navigateur_accueil DOSSIER`. À l'étape 1 la route passe jusqu'à 0,41 m dans la zone cachée derrière l'atelier et 5 cm dans son cercle : accepté pour le trajet (`ROAD_GAP_M`), pas pour la boule libre.

M061 (version 8) : le jeu s'ouvre sur l'accueil, `feuille_fin.tscn` à la fin, `SceneSwap` (`regles/remplacement.gd`) échange l'accueil et la partie. `ISLAND` est dans `accueil.gd`, pas dans `reperes.gd` : l'île contient `reperes.tscn`, un preload tournerait en rond ; `partie.gd` charge l'accueil avec `load()` pour la même raison.
Essais au navigateur, tous sur `copie_page.py` (copie du jeu, image réduite, `sondes/page.gd` qui montre l'état dans `window.accueil`) : `navigateur_accueil DOSSIER` (les lieux), `navigateur_partie DOSSIER` (la partie entière sur un niveau court, trois tailles), `navigateur_partie DOSSIER vrai` (le vrai niveau s'ouvre). Le mât du vrai niveau n'y est jamais atteint. Il l'est par le robot, hors navigateur : `jeu/essais/film.gd`, qui appuie ensuite sur « Recommencer ».
Ouverture contre la v7 : chiffres dans `docs/developpeur/memoire.md`, « Temps avant de pouvoir jouer ».

M066 : `Journal` passe dernier sous la racine (`SceneSwap.put_journal_last`, appelé dans `_ready` de `accueil.gd` et `partie.gd`), sinon `zone.gd` prend les appuis avant lui. Une nouvelle scène plein écran doit l'appeler aussi. Essai : `python -m espace.developpeur.navigateur_rejeu DOSSIER` (45 s) joue au navigateur, puis rejoue l'enregistrement.

M068 (version 9) : poussée 0,0162, visée de la caméra 0,0758. Une fois par ouverture, `accueil.gd` envoie un second `pret` avec le téléphone : `largeur` et `hauteur` en pixels du téléphone, `x` = échelle, `y` = densité (le site n'accepte pas d'autres noms). `largeur` = 390 x `x` / `y`.

M069 (version 9) : pont de l'accueil ouvert au doigt, îlot touché = boule envoyée, niveaux par îlot (`LEVELS`). Tout est dans `docs/developpeur/accueil.md`. Tests : `envoi.tscn` (gestes sur la boule seule) et `accueil.tscn`. Au navigateur : `navigateur_accueil`, parties `envoi`, `lieux` et `deux`.

M074 (version 10) : île vivante branchée, `regles/passage.gd` (écran de chargement), `GameLoader` voyage entre l'île et la partie avec le niveau. Tout est dans `docs/developpeur/accueil.md`. Chrono au navigateur : `chrono_echanges` (y mettre une copie de `jeu/` d'avant le changement). `navigateur_partie` coupe le dessin 3D pendant les poussées, sinon trop peu d'images ici ; son niveau court doit avoir quatre matières, `bake_ground` y pose l'image du vrai chemin.

M081 (version 11) : grands écrans, lissage, repli, fréquence de l'écran, dans `regles/ecran.gd` (`GameScreen`). Tout est dans `conduite.md`, « Les tailles d'écran » et « La qualité de l'image ». Remplace M004 et la note du téléphone de M068. Au navigateur : `navigateur_tourner`. Demandes : D010 (filtre du sol, artiste), M086 (image de chargement large, artiste).

M082 : caméra deux fois plus prompte et série de gestes qui garde sa direction (« Comment la caméra choisit » dans `conduite.md`). Films avant et après sur ses vraies places : `sondes/film_camera.py` (mode d'emploi en tête).

M083 : petite carte à l'arrêt sur un îlot, boule jamais bloquée. Tout est dans `docs/developpeur/accueil.md`. `place` d'`accueil.gd` = lieu dont la feuille ou la carte est ouverte ou en route ; vide sur l'île. Deux îlots : `deux_ilots.py` fait la copie, `navigateur_accueil DOSSIER 390x844:0:deux` la joue. Quel îlot un geste atteint : `sondes/fourche.gd`. L'aide choisit le chemin d'après `_wanted` (`boule.gd`), le geste, pas d'après la vitesse déjà déviée par un bord. Ses remplacements (`deux_ilots.py`) s'arrêtent si le texte d'`accueil.gd` ou `reperes.gd` change : les remettre d'accord.

M088 (part avec la version 12) : un pli sous un doigt posé ne pousse plus (`_follow_screen` dans `bille.gd` et `accueil.gd`, « Les doigts » dans `conduite.md`).

M093 (version 12) : sous un doigt droit, la poussée ne saute plus (`_follow_gesture` dans `camera.gd`, `is_holding` dans `bille.gd`, « Comment la caméra choisit » dans `conduite.md`). Robot débutant : 113 chutes pour 95 demandées, voir plus bas.

M096 (part avec la version 13) : plus de texte sur l'île au premier jour, atelier et arbre fermés tant que `memory.stage` vaut 0 (`_is_unlocked` dans `accueil.gd`). `show_place` n'a plus d'étape et ne connaît plus `ilot`.

M098 : banc d'essai des performances, hors du jeu : `banc.py` (fait la page), `banc/`, `navigateur_banc.py` (l'essaie, un seul à la fois). Tout est dans `docs/developpeur/banc.md`. `banc.gd` cherche `Terrain`, `Herbe*`, `Papillons*`, `Bille/Dessin`, `Camera` par leur nom : à remettre d'accord s'ils changent.

M106 : décor groupé par cases carrées, un seul réglage, `cell_m` dans `jeu/art/ile_vivante.gd` ; le banc compare 48, 24, 16 m et les paquets d'avant, et donne les vrais triangles (`banc/compte.gd`). Tout est dans `docs/developpeur/banc.md`. Sondes, mode d'emploi en tête : `cases.py` (images avant et après aux 13 endroits), `coupes.gd` (ce que chaque essai change, feuille de résultats), `compte.gd` (le compte contre celui de Godot). `banc.gd` reconnaît les objets à leur nom : tout MultiMesh de `Terrain` sauf `Herbe*` et `Papillons*`.

M115 : lissage FXAA (`banc/fxaa.gd`, `docs/developpeur/lissage.md`), pas dans le jeu ; banc2 : dix dessins par image pour tous, 2x vérifié à l'écran, vraie bille poussée par `push()` avec les gestes de la partie. Ici le navigateur donne 4x quand on demande 2x. Un essai au navigateur avec le serveur à 45 de charge ne finit pas en 285 s : attendre sous 14 (`/proc/loadavg`).

M127 (version 13) : FXAA dans le jeu, à la place du 4x. `SMOOTHING` dans `regles/ecran.gd`, une ligne ; `regles/fxaa.gd`, couche -1. Tout est dans `conduite.md` (« La qualité de l'image ») et `lissage.md`. Au navigateur : `LISSAGE=MSAA_4X` devant une commande change le réglage de la copie ; `window.lissage`, `window.fige`, `window.lent` (`sondes/page.gd`) forcent un réglage, arrêtent le temps, ralentissent assez pour le repli. `nettete.py` : chrono et boutons aux trois tailles. Jamais finis d'un trait (serveur chargé, capture d'image trop longue) : `navigateur_partie`, et `navigateur_tourner`, arrêté au quatrième pli du niveau (932x516), donc sans son repli ni la feuille de fin tournée. Pas joués : ces deux essais en 4x, `navigateur_banc` après le changement de `banc.gd`.

M152 : hauts faits. `Feats.ALL` (`regles/hauts_faits.gd`) est la seule table ; `finish` rend tous les nouveaux ; carte de fin dans `interface/carte_haut_fait.gd`. Tout est dans `memoire.md`. Six dessins, un par haut fait (M155, qui annule D016).

M165 : une carte de fin par haut fait gagné, avec l'Uravi. Tout est dans `memoire.md`. Images 1, 3, 6 et pendant la descente : `python -m outils.pc sh espace/developpeur/sondes/cartes.sh /tmp/m165` (40 s). Pas mesuré : l'à-coup possible de six petites vues 3D dessinées à l'arrivée.

M159 : les gestes de côté poussent selon la vue, en continu (`_is_sideways` dans `camera.gd`) ; seul le geste vers soi garde son cap (« Comment la caméra choisit » dans `conduite.md`). Le robot n'a pas été rejoué en lots.

M160 : après un demi-tour, la série vers soi finit sans repos (`TURNED_DEG`) ; en biais, la poussée suit la vue (`_is_leaning`). Voir `conduite.md`. `recul.py` joue sur le terrain d'essai, pas sur le niveau : ses parties récentes y tombent ou touchent des murs qui n'existent pas. Robot pas rejoué.

M161 : la poussée = doigt tourné par `camera.heading`, rien d'autre. Séries, retenue des premiers pixels et `get_push_heading` enlevés (avis v17) : ne pas les remettre. La caméra lit `aim`. Ce qui parle de série dans ces notes (M082, M093, M159, M160, M090) est de l'histoire. `jeu/essais/` remis d'accord ; robot pas rejoué.

M169 (étude, rien dans le jeu) : le pliant est limité à 60 par Chrome dès que le doigt ne glisse plus. Tout est dans `docs/developpeur/performance.md` ; sondes dans `sondes/images120/`. `par_seconde` des lignes `images` mélange 60 et 120 : ne pas comparer deux versions du pliant avec lui. Attendre l'accord de l'utilisateur, idée par idée.

M172 (étude, rien dans le jeu) : comptes, codes amis, records, dans `docs/developpeur/multijoueur.md`. La progression suit le site, pas le chemin : `sondes/meme_adresse.py`. `memoire.gd` ne note pas l'Uravi d'un temps : première étape de code, après son oui. M173 : comparaison, abandonnée : il a choisi Supabase.
M174 (étude, rien dans le jeu) : les tables et leurs règles, dans `docs/developpeur/supabase/` (`1_tables.sql`, `2_essai.sql`, `LISEZMOI.md` pour l'administrateur), **pas appliquées**. Essai ici : `sh espace/developpeur/sondes/supabase/essai.sh DOSSIER_NEUF` (PostgreSQL téléchargé dans ce dossier). Une règle changée se change aussi dans `2_essai.sql`. Dans ces fonctions, un refus est un mot rendu, pas une erreur : une erreur annulerait aussi le compte des essais. Aucune clé secrète nulle part : la suppression du compte se fait dans la base. M176 : quatre réponses et cinq choix du chef mis dedans (codes sans voyelles, celui juste devant moi, date sur ma ligne seulement). Attendre son oui aux tables et à « Nos choix ».
M179 (étude, rien dans le jeu) : on joue en invité ou avec Google. SQL inchangé : sans compte, seule `ping()` répond (`essai.sh DOSSIER_NEUF espace/developpeur/sondes/supabase/invite.sql`). Un compte **anonyme** de Supabase a les droits d'un vrai compte : s'il choisit cette option, changer `1_tables.sql` avant de l'appliquer. Avant de partir chez Google, attendre que `user://` soit écrit.

M189 : tables posées chez Supabase, `1_tables.sql` ne se change plus : tout changement est un nouveau fichier SQL, que l'administrateur applique. `3_sans_pseudo.sql` efface les comptes sans pseudo de plus de 30 jours, à la main, chaque mois. Essai : `essai.sh DOSSIER_NEUF espace/developpeur/sondes/supabase/sans_pseudo.sql`.

M186 : le compte côté jeu, `regles/page_compte.gd` (`AccountPage`), `GameMemory.merge`, `open_account` dans `accueil.gd`. Tout est dans `memoire.md`, « Le compte ». Au navigateur : `navigateur_compte`. La vraie page n'a pas été essayée.

M090, impossible : la caméra reste celle de e0f8fb1. Voir « Finir la série » juste dessous.

M130, allégé en M147 (réponse D015) : l'écran de chargement attend la carte graphique, `_wait_for_card` dans `regles/passage.gd` (relire un point bloque jusqu'à ce que la carte ait fini), 1 s au plus après la première image. Le dessin d'avance d'une chose de chaque sorte est enlevé, avec sa sonde. Commande de mesure `depart.py` et chiffres de M130 (pas remesuré depuis) : `docs/developpeur/depart.md`. Au tutoriel, aucune matière n'était neuve après l'écran, déjà avant. Pas essayé sur une vraie carte graphique. `navigateur_partie DOSSIER 932x516` : une seule taille.

M191 : les amis sur l'île, cachés tant que la page ne répond pas (« Les amis » dans `docs/developpeur/accueil.md`). `outils.jeu photo --taille` rogne l'accueil : le film garde 390x844. Pour une vraie taille, une scène jetable qui met `get_window().size` et enregistre l'image de la fenêtre.

M195 : la carte à trois onglets et « Compte », branchés (`memoire.md`, « Le compte »). `accueil.gd` lit `_card._tab`, privé : la carte n'offre rien d'autre. `AccountPage` garde son état d'un essai à l'autre : `_forget_page` dans `tests/compte.gd`. Après `_free_ball`, l'île ne lit les messages que 0,4 s plus tard : attendre `has_news`. Pas essayé avec la vraie page, qui répond aux listes en M194. Photo avec `outils.pc` : seuls les dossiers écrits dans la commande partent, pas ceux nommés dans un script.

M199 (part avec la v26) : `has_friends_sheet` allumé. Images de l'île et de l'onglet « Amis » : `python -m outils.pc sh espace/developpeur/sondes/amis.sh /tmp/m199` (15 s). Pas essayé avec la vraie page.

## À savoir avant de changer
- Une vitesse qui change de plus de 5 m/s en un pas est un mur (le doigt donne 4,3 au plus). La caméra le lit ainsi et non par `wall_hit`, car `virages.py` mène la bille sans chocs. À revoir si `max_push_mps`, `push_direct_part` ou `turn_strength` monte.
- Attendre après chaque choc rend la caméra aussi lente qu'avant : ses demi-tours passent par les murs. N'attendre que si le mur écarte la bille de `aim`.
- Finir la série entre deux gestes, hors tirage vers soi, quand `_way` est à plus de 100° de `_series_heading` : essayé (M090), pas assez. Robot, graines 101 à 196, 96 parties par joueur : rapide, bord du vide 2 8 -> 3 chutes (111, 148, et 155 qui est nouvelle ; 2 au plus demandées), planche ouverte 17 -> 22, en tout 29 -> 30 ; débutant, 85 -> 91 chutes, demi-tours 51 -> 47.
- Débutant, bruit du robot (M093) : le même jeu d'avant M093 fait de 85 à 118 chutes par lot de 96 parties (graines 101 à 696) ; comparer sur 500 parties, pas sur 96. En tout, 576 parties : 631 avant, 716 après. Essayé sans gain net : finir la série dès le mur (329 sur 288 parties, contre 338), comparer aussi au premier geste de la série (357), les deux (335), choisir à 20 px (347), ne rien retenir (321). Choisir à 20 px sans rien retenir : 277, comme avant (288), mais 21 à 23 sauts restent. Dans une copie où `joueur.gd` note la poussée vraiment donnée : 304 avant, 331 après, et une bille « enfermée » sur 288 (graine 224) : le robot hésite sur place, la poussée suit la vue.
- Avant M093, la direction de la poussée sautait sous un doigt qui glisse, avec la caméra de la version 12 : sauts de plus de 30° en un pas, 601 chez le rapide et 4463 chez le débutant (mêmes 192 parties). Supposé, pas vérifié : le doigt du robot change de sens de plus de `SAME_WAY_DEG` sans se lever, la série finit et la poussée prend la vue du moment. Chez lui (M092, `sondes/sauts_poussee.py`, 1 min, session v9, 702 gestes) : 12 gestes en v9, 34 maintenant ; doigt droit (moins de 35°) 7 puis 26, dont 1 puis 7 en plein geste (20 px ou plus de chaque côté), les 19 autres dans les 20 premiers pixels. Le compte change avec le seuil : à 30°, 6 en plein geste.
- Série tolérée à 60° partout : un geste sur dix part 25 à 54° à côté. À 35° partout : les séries vers soi cassent.
- `turn_strength` à 1 quand on pousse en arrière : essayé, pire (106° puis 121° pour un premier geste vers soi).
- Le moteur arrondit la surface du jeu au pixel : 0,3 % d'écart de vitesse d'une taille à l'autre est normal (`LARGEST_GAP` de `tests/tailles.gd`).
- Le plafond porte sur la poussée en attente (`_coming_push`), pas sur l'accélération d'un pas : à 60 images par seconde, tout le geste d'une image arrive dans un seul pas, et un plafond par pas dépendrait des images par seconde.
- `partie.gd` ouvre `niveaux/tutoriel.json` seulement si elle est la scène lancée. Tenue par un test ou le robot, elle garde le terrain d'essai, sauf si `level_path` est donné.
- Après le mât, `level.hold` freine la bille avant que `bille.gd` lise la vitesse : le parent passe avant l'enfant dans un pas. Un test qui déplace la bille après l'arrivée doit d'abord faire `_game.set_physics_process(false)`.
- Le doigt s'ajoute dans `push()` et sert au pas de physique suivant. Ne pas le lire dans `_process` : la vitesse dépendrait des images par seconde.
- `aim` (bille.gd) = vitesse demandée par le doigt, jamais tournée par un rebond. C'est ce qui permet à la caméra d'ignorer les rebonds.
- `camera_wait_after_pull_s` : à 0,25 s, tirer plusieurs fois vers soi accélère beaucoup moins (0,65 m/s au lieu de 2,4 au troisième geste).
- La caméra garde une direction choisie (`_way`). Sans elle, le demi-tour s'arrêtait à 105° quand la bille ralentissait.
- `jeu/terrain/terrain_essai.tscn` se change à la main ou dans l'éditeur. « Bordures » est dessiné, sans collision.

- `speculative_contact_distance` et `penetration_slop` (project.godot) à 0,1 mm ensemble. À 0 et 0, il reste 11 mm ; seuil de rebond à 3 m/s : 33 mm, et il change les rebonds sur les murs ; `use_enhanced_internal_edge_removal` est déjà actif par défaut et ne suffit pas.
- `continuous_cd` n'agit pas à nos vitesses (seuil de Jolt : 0,75 du rayon par pas, soit 45 m/s).

- `_sent` (bille.gd) = vitesse d'avant le pas : au contact, le moteur a déjà freiné la bille.
- Le remplissage des coins est fait de boîtes, pas de prismes : `essais/robot.gd` lit `shape.size`.
- `camera_aim_mps_per_pixel` ne suit pas la poussée, sinon la caméra répond autrement. 0,0758 depuis M068 (choix du chef).

- Sol d'un niveau : virage en pente = bandes de 0,25 m (sinon quads tordus, 67 mm de saut) ; arrondi de pente = tranches de 0,25 m (à 0,5 m : 6,4 mm à 12 m/s) ; plaque d'une fourche = garder les coins des bouts ouverts, même alignés (sinon face cachée en travers, 99 mm).

## Pièges
- Après `base recevoir`, `godot --headless --path jeu --import` avant tout test : sinon une image neuve manque, son script ne se compile pas, et le test finit bien avec une erreur « draw » trompeuse (`carte_haut_fait.gd:78`, M186).
- Playwright : une page donnée par `route.fulfill` passe pour publique, Chrome lui interdit d'ouvrir un jeu local d'une autre origine. La servir par un vrai petit serveur (`navigateur_compte.py`).
- `CanvasLayer.visible` remis à vrai ne redessine la couche qu'à l'image suivante : avec `force_draw`, le FXAA manque sans erreur. `RenderingServer.canvas_item_set_visible` sur ses enfants (`sondes/lissage_candidat.py`).
- L'atelier et l'arbre sont fermés au premier jour (M096) : un essai au navigateur qui les ouvre met `?1` dans l'adresse.
- Avec `--headless`, Godot ne rend pas les places des exemplaires d'un MultiMesh : tout compte de triangles passe par `xvfb-run` et `--rendering-method gl_compatibility`. Les niveaux de détail dépendent des vrais pixels : comparer les images en 1080x1842 et 2451x1357.
- Comparer deux images : `Engine.time_scale = 0`, sinon le vent et la mer changent 5 à 14 % des pixels.
- Un essai au navigateur : 5 min d'attente au plus (`timeout 285`), sinon plus petit ou plus court (demandé le 30/12 : un comptage de 30 min prenait 6 processeurs sur 8 et ralentissait tous les postes). Pour un seul point : une copie avec deux essais courts, 40 s.
- Après un changement de lissage ou de résolution, une des premières images peut durer 1 à 2 s ici : ne rien décider sur elle.
- `outils.jeu verifier` joue les tests l'un après l'autre : 3 min quand le serveur est chargé. Pendant le travail, lancer soi-même les scènes utiles côte à côte.
- `--check-only` sur un script qui nomme `Journal` échoue toujours (pas d'autoload) : lire seulement les autres erreurs.
- `niveau`, `partie` et `succes` affichent 76, 2 et 4 objets non libérés à la fin : déjà le cas en 9e7c5a9, pas une panne nouvelle.
- `ouverture.py` avec `appuis` : une seule place, 195,785, touchée jusqu'à ce que le niveau soit là. Elle tombe sur les deux « Jouer » et passe le trajet. Des appuis comptés d'avance se perdent quand la page n'écoute pas encore.
- Sans carte graphique et serveur chargé, le jeu au navigateur tourne à 4 images par seconde, donc au ralenti : attendre des messages du journal, pas des durées. `scaling_3d/scale` baissé dans la copie : sans lui, l'essai dépasse 2 min.
- `Skin` est une classe de Godot ; `bsearch_custom` refuse un nombre sur un tableau typé.
- Un rayon peut passer pile entre deux triangles du sol : en lancer un second à 1 mm avant de croire à un trou.
- Quand la poussée baisse, des gestes de test trop courts font échouer `branchement`, `doigts` et `tailles` : allonger les gestes à la taille des siens, pas baisser les seuils.
- `sondes/recul.py` rejoue ses gestes sur deux copies de `jeu/`. Partir avec le vrai temps depuis la dernière tirée, sinon la caméra tourne trop tôt.
- Avec `--fixed-fps`, le son avance en temps réel : ne pas compter les sons par leur place de lecture. `tests/branchement.gd` regarde l'ordre des lecteurs.
- `tests/branchement.tscn` efface `user://reglages.cfg`.
- Dans le navigateur d'ici, attendre deux nouvelles `trace` avant de lire la place de la bille, pas une durée.
- Une vitesse lue juste après un geste est trop basse : attendre 0,3 s (poussée étalée).
- Sonde : `espace/developpeur/sondes/`. Copier dans une copie de `jeu/tests/`, avec une scène comme `chute.tscn`. `recharge.*` : scène principale d'une copie exportée, puis `recharge.py DOSSIER`.
- Avant de comparer des réglages en parallèle : `godot --check-only -s script.gd`, sinon une erreur de lecture fait attendre chaque `timeout`.
- Beaucoup d'essais : copie de `jeu/` avec `override.cfg` et `[threading] worker_pool/max_threads=1`, deux fois plus rapide (`jointures` avec 6 départs : 5 s au lieu de 13).
- Les totaux « reçu » de `essais/navigateur.py` et les glissés de `traces.jsonl` viennent de `event.relative` : faux avec deux doigts. Se fier aux vitesses et aux places.
- Toujours `timeout 60 godot ...` : une erreur de lecture d'un script laisse la scène tourner sans fin.
- Sans écran, la fenêtre fait 64 x 64, même avec `--resolution` : un essai qui pose un vrai doigt doit d'abord faire `get_window().size = Vector2i(390, 844)`, sinon ses gestes comptent six fois moins. `push()` n'est pas concerné.
- Geste simulé sans écran : passer par `event.xformed_by(get_window().get_final_transform())`, sinon les pixels sont multipliés.
- « Jolt Physics job system exceeded... » avec `--fixed-fps` : simple avertissement, déjà là avec le prototype.
- Taille des images de « photo » : `window_*_override` dans project.godot, pas `--taille`. `tailles.sh` le fait pour cinq tailles.
- `espace/artiste/regarder.py` cherche encore `viewport_height=844` : ses trois tailles sortent toutes en 390x844 depuis M004. À corriger par l'artiste.
- `get_floor_material()` garde le contact d'avant pendant un pas après `go_to` : attendre 0,1 s avant de croire à un atterrissage.
- Même suite de gestes, même trajet au bit près seulement avec `worker_pool/max_threads=1`. Sans lui, deux passages du même jeu diffèrent parfois (vu aussi en v6, 2 min au hasard) : pour comparer deux versions, toujours l'`override.cfg`.
- `user://` est le même dossier pour tous les postes d'ici : deux `verifier` en même temps peuvent se gêner. Un échec isolé de `tests/reglages` (« reste après un rechargement », 1 fois sur 8 pendant M044) en vient sans doute : relancer. Un nouveau test met `OS.get_process_id()` dans ses noms de fichiers.
- `user://` au navigateur passe dans IndexedDB (`/userfs`, `FILE_DATA`) quelques images après l'écriture : plusieurs secondes ici pendant l'ouverture. Un essai qui ferme la page doit lire la base, pas attendre une durée.
- Playwright : `wait_for_function` avec `polling=` prend une promesse pour un oui. Boucler sur `evaluate`.
- `FeatWatcher` compte les places : une bille déplacée par un test ou une sonde passe pour un vol. Appeler `begin()` ou `fall()` au déplacement, comme `partie.gd`.
- Au navigateur, ne pas attendre `accueil.is_loading` : l'écran peut passer entre deux regards, et l'essai attend pour rien (M130, 932x516). Lire `images.some(image => image[3])`, le journal de chaque image.
- `choc.tscn` a déjà la plus grande marge de dessin (`extra_cull_margin`), pour de bon.
- Arrivée figée (M168) : `arrivee.py`, leçon et tableau dans `docs/developpeur/performance.md`. Une sonde qui coupe la physique et la remet laisse la vraie arrivée se jouer : vérifier d'abord un témoin où rien ne se passe. Un trou après le dernier appel WebGL est du travail de la carte graphique : `trace=1` le montre.
