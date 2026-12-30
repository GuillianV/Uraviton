# Notes du poste textes

## Les mots de l'utilisateur
- Règle : « soit concis, soit précis ». Les textes d'avant sentaient l'IA.
- « si t'as besoin de mettre une description en dessous, c'est que c'est nul ».
- Île au premier jour : « on va rien mettre du tout, on va juste laisser le bouton jouer ».
- « va pour Uravi ».
- Refusés : « Réveiller le phare », « Toute l'île », « On touche un bourgeon, il reste caché », « Ici, ton atelier après une arrivée ».

## M102 (30/12/2026) : premier passage sur tous les textes
Pas encore vu par l'utilisateur. Liste et raisons : `docs/textes/textes.md`.
- Mots convenus : Uravi, niveau, haut fait, saut (pas « vol »), mur, chemin, mât d'arrivée. « Atelier » n'est plus lu par le joueur.
- Doutes : 40 mètres, que rien ne montre à l'écran ; les noms des Uravis en titre, que l'image dit déjà.

## Méthode
- Voir un texte à sa place avant le branchement : copier `jeu` dans un dossier temporaire, appliquer le changement, puis `JEU=copie/jeu TAILLES=360x640 python espace/artiste/regarder.py DOSSIER res://vitrines/menu.tscn 0.8,1.8`. `menu` a les feuilles, `attente` la vraie île, la carte et le chargement. Une taille par commande, lancées ensemble. Découper les images larges avant de les lire.
- Ce qu'un haut fait compte vraiment est dans `jeu/regles/succes.gd` : le lire avant d'écrire.

## M104 (30/12/2026) : relecture de `docs/artiste/hauts_faits/idee_1.jpg`
- « Ton record », « Retour », « Recommencer » : les mots de M102, lisibles à 360 de large. Aucune légende à ajouter.
- Photos de la barrière et de la forêt : le geste ne se voit pas, à refaire en image. Le panneau vu de près n'a pas de « Retour ».
- Si l'idée est prise : revoir `feats_title`, `place_tree` et les six `feat_*`, qui supposent une liste écrite.

## M111 (30/12/2026) : mots du panneau des hauts faits, pour des images
Pas encore vu par l'utilisateur. Tout est dans `docs/textes/hauts_faits.md`.
- Une phrase : 40 lettres et 304 de large au plus, sans le nom du niveau, qui est écrit à côté.
- « N’importe quel niveau », pas « Tous les niveaux » (on croit qu'il faut le refaire dans chacun).
- Images pour l'utilisateur : seulement des exemples, les vrais hauts faits sont cachés.
- Si le panneau est choisi : raccourcir `feat_garden_minute` et `feat_garden_no_fall` dans `textes.json`.

## M123 (30/12/2026) : relecture des images de M114
Pas encore vu par l'utilisateur. Tout est dans `docs/textes/hauts_faits_ecrans.md`.
- Fin de niveau : la phrase seule se lit comme une chose à faire. Une coche sur l'icône suffit ; « Réussi » si un mot est voulu.
- Une image peut dévoiler un haut fait caché sans le dire : l'Uravi bleu avec un chrono dans Le jardin. Comparer les récompenses des exemples à `FEATS` (`jeu/regles/memoire.gd`) ; le jaune ne dévoile rien.
- Une phrase coupée en deux lignes : la regarder, et lier par une insécable ce qui va ensemble (`keep_together` dans `hauts_faits.py`).

## M131 (30/12/2026) : hauts faits, seulement ce qui existe
- L'utilisateur a vu le livre et ne comprend ni la cloche ni la quille : rien de tel dans le jeu. Règle : aucun exemple d'une chose qui n'est pas dans le jeu.
- Sortir du chemin est une chute : jamais de phrase sur un rocher, un arbre, l'herbe à côté. Le chemin est en herbe et il y a des trous à sauter : « sans rouler sur l'herbe » et « sans saut » sont impossibles.
- Chiffres vérifiés dans `/avis` : une arrivée de l'utilisateur fait 66 à 178 poussées. Compter les gestes de genre 1 de `traces.jsonl` entre `debut` et `reussite`.
- `grand_vol` manquait dans mes vrais hauts faits cachés : comparer chaque fois à `FEATS` (`jeu/regles/memoire.gd`).

## M139 (30/12/2026) : ordre des hauts faits, 7 jours, nom du livre
Pas encore vu par l'utilisateur. Raisons dans `docs/textes/hauts_faits.md`.
- L'ordre des lignes de `espace/textes/hauts_faits.py` est l'ordre des listes, et celui que l'artiste affiche (`icones.gd`, `get_feats`). Une phrase nouvelle se met à sa place, pas à la fin.
- « Jouer 7 jours différents » (`any_20`). Rien qui punit un jour manqué : jamais « de suite » pour des jours.
- Livre : « Tes hauts faits », clé `place_book` dans `hauts_faits.json`, pas encore dans `textes.json`.
- Voir les listes sans toucher aux images de l'artiste : `MOTS=$PWD/docs/textes/hauts_faits.json TAILLES=360x640 python espace/artiste/regarder.py DOSSIER res://vitrines/m114.tscn 0.9 vue=600 pas=3` (`pas=3` : Les ruines).

## M144 (30/12/2026) : relecture de la v13 à l'écran
- Textes branchés (M134), rien de coupé aux trois tailles, json inchangé.
- Encore en dur : `panneau.tscn` et `reglages_joueur.gd` (panneau de réglages), et les noms dans `art/boules/boules.gd`, que plus rien n'affiche.
- Largeur d'une phrase sans rendu : `ImageFont.truetype('jeu/interface/vegur_gras.otf', 17).getlength(texte)`, 304 au plus pour un haut fait.

## M158 (30/12/2026) : liste et détail des hauts faits, v15
Prêt. Pas encore vu par l'utilisateur.
- Une phrase coupée en deux (carte de fin, détail) : le jeu coupe pour égaliser les lignes, seulement aux espaces ordinaires. Lier avec `\u00a0` dans `textes.json`, et lire chaque ligne seule : « Faire un saut de plus » voulait dire « encore un saut ».
- Voir la carte de fin : `python -m outils.pc sh espace/ux/fin.sh /tmp/DOSSIER`. Le détail : `espace/developpeur2/ile.gd`, copié dans `prises/` d'une copie du jeu.

## M164 (30/12/2026) : « Déverrouillé »
- Le mot de l'utilisateur, le même partout : « Déverrouillé » (carte de fin), « Uravi déverrouillé » (détail). Plus de « débloqué ».
- Trois titres raccourcis. Pas encore vus par l'utilisateur. Place sur la carte de fin : `docs/ux/cartes_fin.md`, 216 de large en 20. Les voir dedans, 24 s : `python -m outils.pc sh espace/ux/cartes.sh /tmp/DOSSIER`.
- Une clé nouvelle que le code ne lit pas fait échouer `jeu/tests/textes.gd`, donc l'envoi : elle s'ajoute avec le code qui la lit (sauf `bench_*`).
- Voir vite les six cartes seules (6 s) : une scène qui crée six `FeatCard` avec `set_feat`, dans une copie de `jeu`. `outils.pc` n'a pas appliqué mon script de changement rangé dans /tmp : changer la copie avant.

## M183 (30/12/2026) : comptes, amis, confidentialité
Pas encore vu par l'utilisateur. Mots et raisons : `docs/textes/page_connexion.md`. Page : `docs/textes/confidentialite.md`, qui commence par ce qu'il faut remplir et régler avant de l'ouvrir.
- `jeu/textes/amis.json` est à part à cause du test des clés non lues : chaque clé passe dans `textes.json` avec le code qui la lit.
- Voir ces mots à leur place, aux deux tailles : `espace/textes/croquis_mots.py`, dans une copie des croquis d'ux (`espace/ux/parcours/amis.gd`).
- Feuille : 350 de place pour une ligne, à 360 de large comme couché.
- Une phrase de confidentialité se vérifie dans le code et les tables, pas dans l'étude : elle disait « tout part », or le journal de connexion de Supabase garde le mail.
- Un nom de fichier `comptes.json` est refusé par le garde des dossiers privés.

## M190 (30/12/2026) : confidentialité, vrai aujourd'hui
Pas encore vu par l'utilisateur.
- La page ne dit que ce qui est vrai aujourd'hui. Les phrases d'après (journal coupé, copie faite, M189, réglage de Claude) sont dans « Phrases prêtes » : les échanger une fois la chose faite, pas quand elle est promise.
- « Seul » et « tout » sont les mots qui mentent dans une telle page : chercher ce qui reste ailleurs (journal, Anthropic, historique de Claude) avant de les écrire.

## M196 (30/12/2026) : confidentialité, Cloudflare et comptes sans pseudo
Pas encore vu par l'utilisateur.
- Compte sans pseudo : effacé entre 30 jours et deux mois, vrai seulement si l'administrateur lance le SQL chaque mois (première fois fin janvier 2027). Le mail reste dans le journal, la page le dit.
- Le journal des connexions reste comme il est : décision de l'utilisateur (« Pas grave le journal, je veux juste la suite »).
