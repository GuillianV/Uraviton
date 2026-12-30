# Notes du deuxième développeur

## M134, brancher les textes (30/12)
Fait : tous les textes passent par `Texts.read` ; mode d'emploi dans `docs/developpeur/accueil.md`, « Les textes (M134) ». Images : `docs/developpeur/textes/`, faites avec `prises.*` d'ici.
Le test du nom de l'arbre (`tests/accueil.gd`) : deux fois plus près du grand arbre que de celui de l'îlot. À l'ancienne hauteur, il échoue (essayé : 47 px contre 60 en 932x516).

### À dire en rendant
- `mot.gd` : le jeu n'en a plus besoin, mais `espace/artiste/vitrines/attente.gd` l'utilise encore ; laissé.
- Ne marchent plus : `espace/artiste/vitrines/menu.gd/.tscn` (feuille_niveau, `show_skip`, `next_pressed`) et `m113.gd` (`show_home` avec un nom). `docs/artiste/menu.md` décrit l'ancien état, `jeu/art/boules/boules.gd` ligne 2 parle encore de `BallWord.fill`.
- `navigateur_partie.py` : déjà corrigé par `developpeur` (8608a5a). Reste à appliquer par lui (ce fichier est à lui, D014) : `git apply espace/developpeur2/deux_ilots.patch`. Sans lui, les cas « deux » de `navigateur_accueil` échouent.

### Au navigateur
`navigateur_accueil`, dans une copie avec `deux_ilots.patch` : `390x844:0:lieux` et `390x844:1:lieux` passent. `390x844:1:envoi` et `390x844:1:deux` coupés à 285 s, serveur à 30 de charge et plus, sans résultat. Les huit autres cas, `navigateur_partie` et `jeu/essais/menu.py` : pas joués.

## M135, les raccords des murs (30/12)
Règle dans `jeu/parcours/niveau.gd`, mode d'emploi dans `docs/developpeur/niveaux.md`, « Les raccords des murs ». Outils : `raccords/` (`raccords.gd` photographie, `planche.py` compare, `chemin.gd` cuit).
- `_get_out` : épaisseur vraie, en onglet. `is_tangled` : morceaux réunis vus de dessus (Geometry2D), `_smooth` comble les marches, `_raise` remonte en relief. `is_turned` : bordure fermée contre le bout d'un mur.
- `_add_piece` : au bord d'un trou, le bout du mur DESSINÉ s'arrête au sol, le solide descend de 1 m. Sinon un fil de pierre pend dans le ravin.
- `chemin.gd` d'ici remplace celui de `espace/artiste/vivant/`, sans sa rustine des joints : avec l'ancien, l'image serait différente.
- Raccords 2 et 66 : le mur couvre un recoin de sol (15 cm x 1 m au plus). 25, 26, 30 : côté pelouse encore un peu ondulé.
- Tirs de `v13.py seul=murs` (32 358) : 0 traversé, accrochées 977 -> 928 (54 parties, 5 nouvelles). Vers (12 ; -171) 52 -> 6 ; vers (15 à 18 ; -93) 703 -> 701, donc pas réglé.
- Pourquoi ce pli reste : entre les deux virages, le tracé dessine un nez plat de 3,9 m, et la face du mur est exactement sur le bord du sol, avant comme après (`docs/developpeur/raccords/nez.jpg`, vu de dessus, traits noirs = deux tirs). Le contrôle vise d'après le sens du chemin, pas d'après la face : un tir « à 20° » y frappe jusqu'à 78°. Sonde `raccords/angle.gd` : le choc le plus rasant des 928 est à 30,9° de la face. Seul le tracé (ou un mur posé sur le sol) y changerait quelque chose.
- Vers (5 à 14 ; -70) : bord d'un trou pris à reculons, pareil en v12.
- La police de PIL n'a pas de « è ».

## M153, le livre et le geste retour (30/12)
Fait : le livre est le lieu « arbre » (le nom de code reste), `jeu/accueil/retour.gd` pour le geste. Tout est dans `docs/developpeur/accueil.md` (« Le geste retour du téléphone », `SOLIDS`, `HIDDEN`).
- Pour la liste et le détail (M154) : `depth` et `go_back()` de `jeu/interface/feuille.gd`.
- Place du livre : (2,85 ; -3,9), celle de l'arbre. À (3,0 ; -2,9), son buisson le touchait. Entre l'atelier et le livre, le milieu de la boule n'a qu'environ 25 cm : `envoi` et `accueil` passent. Si cela gêne en jouant, écarter le livre à x = 3,0 et remettre d'accord `espace/developpeur/deux_ilots.py`.
- Images : la boule contre le livre : `res://accueil/photo.tscn` avec `boule=2.9,-1.72`, `0.17,-3.6` et `0.97,-5.6`.
- Au navigateur, le geste se joue par `Page.navigateToHistoryEntry` ; `page.go_back()` attend une nouvelle page. `sans_3d`, sinon c'est trop lent.

## M154, la liste et le détail (30/12)
Fait : `jeu/interface/feuille_hauts_faits.*`, avec `zone_glissee.gd`, `jour.gd`, `image_uravi.gd`. Tout est dans `docs/developpeur/accueil.md`, « Les hauts faits ». Test : `tests/hauts_faits` (3 s).
- Images : `ile.*` d'ici (liste, détail, barre avec 31 niveaux), à copier dans `prises/` d'une copie du jeu, puis `JEU=... TAILLES=360x614,932x516 python espace/artiste/regarder.py DOSSIER res://prises/ile.tscn 2.7,4.7,6.6`.
- Le nœud s'appelle encore `FeuilleArbre` dans `accueil.tscn`, et le lieu « arbre » : les sondes les cherchent sous ces noms.
- Nomment encore l'ancienne feuille, chez d'autres postes : `docs/artiste/menu.md`, `docs/ux/inventaire.md`, `docs/textes/textes.md`, `espace/ux/parcours/parcours.gd`, `espace/artiste/vitrines/menu.*`.

## M162, les feuilles sur toute la hauteur (30/12)
Fait : `_open_full()` et `_arrange()` dans `jeu/interface/feuille.gd`, employés par l'atelier et les hauts faits ; la carte d'îlot et la fin gardent `_open`. Détails : `docs/developpeur/accueil.md`.
- Écran debout, la feuille cache le présentoir : l'Uravi touché se voit donc en grand sur la feuille.
- Images : `hauteur.*` d'ici, dans `prises/` d'une copie du jeu, instants `2.7,4.7,6.6`.
- En 932x476, la liste s'arrête juste entre deux lignes : rien ne dit que « Finir sans tomber » est plus bas. Déjà ainsi avant M162.

## M167, étude du multijoueur et des comptes (30/12)
Rendue : `docs/developpeur/multijoueur.md`. Rien de codé, tout attend l'utilisateur.
- `fantomes.py` d'ici (2 s) : de combien une bille lointaine serait mal placée, d'après `/avis/traces.jsonl`. 5 positions par seconde suffisent si on la dessine en retard ; ne pas la deviner en avance.
- `jeu/journal/journal.gd` montre déjà comment lire la place de la bille et parler à la page ; page et jeu ont la même adresse.
- Pour coder : le relais, la route et le lien invité sont dans `serveur/`, hors de nos droits. Python d'ici n'a pas de bibliothèque WebSocket.
- Chez un joueur qui change d'application, le jeu s'arrête : le compter absent.

## M170, rien de lourd en jeu (30/12)
Fait : tableau dans `docs/developpeur/performance.md`, « Ce qui se crée encore en jeu » ; mode d'emploi dans `accueil.md`, « L'écran de chargement ».
- `lourd.py` d'ici : la pire image de chaque moment, au navigateur, 1 min par version. Lire d'abord « rien » et « choc » : au-dessus de 40 ms, le PC est chargé, refaire. `sans=rejouer` enlève aussi la seconde arrivée.
- `images.sh boules` ou `medailles` : refait les images toutes faites. Remplace `espace/developpeur/sondes/images_uravis.sh`.
- `FeatIcons.draw` montre l'image pour les couleurs ordinaires ; la ligne sous le doigt (couleurs inversées) dessine encore les formes, une médaille à la fois.
- Cherche encore l'ancien nœud `Vue` : `espace/artiste/vitrines/m114/uravi.gd`.
- `outils.jeu photo` coupe les bords des écrans (roue, « Jouer ») : ce n'est pas le jeu, regarder au navigateur.

## M181, la page de connexion (30/12)
Contrat et liste des fichiers : `docs/developpeur/page/CONTRAT.md`. Essai : `compte/essai.py` d'ici, 14 parcours, 22 passages en tout ; un seul cas : ajouter son nom. Avec un vrai jeu : `outils.pc bash -c "VERSION=/tmp/x/v023 python3 espace/developpeur2/compte/essai.py /tmp/y real_game"` (70 s, copier la version de `/publie` avant).
- Le fichier de la mémoire est sous `/userfs/godot/app_userdata/Uraviton/`, pas `/userfs/`.
- La clé de son lien : `navigation.entries()` de Chrome la montre à `/` si on y arrive par `replace`. `location.assign`, et `window.navigation` retiré avant de charger Google.
- `navigator.onLine` est faux sur le PC d'essai : ne décide que des mots.
- Le clavier d'un téléphone ne change que `visualViewport`, pas la page. Sa taille reste supposée.
- Essayé avec un export du jeu après M186 : « pret », puis la progression arrive à la page (qui l'ignore encore).
- Le vrai Google et le vrai Supabase ne sont pas essayés.

## M185, la suite (30/12)
Mots, croquis, lien avec clé et images avec l'atelier étaient déjà dans M181. Ajouté : `no_settings` de `essai.py` joue dix réglages absents, illisibles ou faux ; `boule: null` dans le contrat. `1_tables.sql` : seul l'en-tête a changé.

## M193, la progression dans la page (30/12)
Fait : `docs/developpeur/page/progression.js`, contrat en parties 4, 4 bis (listes) et 4 ter (amis). La réponse à « liste » est au début de M194.
- `essai.py` : cas `progress` (faux jeu, 13 s), dans l'essai entier (23 passages). Cas `real_progress` (vrai jeu exporté de `jeu/`, 85 s), seulement si on le nomme : `python -m outils.pc python3 espace/developpeur2/compte/essai.py /tmp/x real_progress`.
- Dans `real_progress`, la boule est posée au mât par la sonde (`window.au_mat`) : le trajet n'est pas joué, le temps et l'arrivée sont ceux du jeu.
- `Phone.join()` : un autre téléphone, même faux Supabase. `Phone.cut(True)` : Supabase ne répond plus.
- Un temps sous 7 s est refusé par la base (`too_fast`) : attendre avant de poser la boule au mât.

## M194, les listes et la feuille des amis (30/12)
Fait : réponse à « liste » (`findList`), puis la feuille (`openFriends` dans `compte.js` et `ecrans.js`), contrat en partie 4 ter. Au premier pseudo, « Retour » a la flèche ; Google bloqué : plus de case, une croix devant « Pas de réponse ».
- `essai.py` : cas `lists` et `friends` (deux joueurs, clavier supposé), 26 passages en 50 s. `real_progress` part maintenant avec un Uravi jaune : le compte et le second téléphone le prennent.
- Un nouvel Uravi dans le jeu : relancer `compte/uravis.py` et ajouter son nom à `BALLS` (`ecrans.js`). Sans cela, un rond vide.
- Pas essayés : le vrai Supabase, un vrai clavier, « copier » sur un vrai téléphone.

## M197, le lien « Confidentialité » (30/12)
Fait : `HAS_PRIVACY = true`, lien vers `/confidentialite`, dans un autre onglet. La page est à l'administrateur (`serveur/confidentialite.py`). L'essai ne suit pas le lien.

## Relecture du code de la page (30/12)
Fait : onze défauts de la page (compte abandonné, fichiers des comptes supprimés, attentes sans fin, double « Retour »). Six cas de plus dans `essai.py` : `left_naming`, `two_taps`, `removals`, `next_account`, `stalled`, `nothing_answers`.
- Un script bloqué ne se redemande pas à la même adresse : le navigateur attend la première demande. D'où le `?1` dans `loadScript`.
- Une feuille peut se fermer pendant une réponse : vérifier `isAbove(sheet)` avant de fermer.

## À savoir
- `TAILLES=360x614,390x844,932x516 python espace/artiste/regarder.py DOSSIER SCENE INSTANTS arguments` donne les images par taille. Serveur chargé (plus de 30) : 10 s de jeu prennent plusieurs minutes, le lancer en arrière-plan.
