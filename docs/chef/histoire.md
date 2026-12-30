# L'histoire du plan, jusqu'au 30/12/2026 à 16:43 UTC

Copie entière de `PLAN.md` avant qu'il redevienne une page. À ouvrir seulement pour retrouver une raison ou une mesure.

# Plan du jeu

**Le jeu.** On pousse une bille au doigt, vue de derrière, sur un chemin suspendu fait de matières qu'on reconnaît. On va du départ à l'arrivée le plus vite possible, sans tomber. Un pouce, un téléphone tenu debout, un simple lien.

## Le cap (l'utilisateur, 29/12, 22:47 UTC)
« Le but, vraiment, c'est de finir : un menu, un niveau, une sélection des boules. C'est le MVP ultime. »

**Étape 1, le MVP** : menu, un niveau, choix de l'Uravi, le tout solide. Ce qui est en file y suffit, **rien ne s'y ajoute** : v10 (île vivante, chargement, tremplin en terre, Uravi), v11 (grands écrans), v12 (caméra des virages, carte d'îlot). Seul lui dit que le MVP est bon.

**ÉTAPE 1 VALIDÉE** (l'utilisateur, 30/12, 15:00 UTC) : « On est d'accord, on a quand même un bon MVP. » Dit sur les v18 et v19 : conduite de la v18, niveau 1, menus. Les cartes de fin sont publiées (v20), on attend : la suite se décide avec lui, rien de nouveau ne se lance.

**Deux études avant la suite** (l'utilisateur, 30/12, 15:03 UTC ; demande entière dans `docs/chef/etudes.md`) : la **performance** (développeur, `docs/developpeur/performance.md`) et le **multijoueur avec comptes** (deuxième développeur, `docs/developpeur/multijoueur.md`). « Je veux pas partir sur un truc à la va-vite, je veux vraiment que ce soit réfléchi. » Rien ne change dans le jeu, rien n'est publié ; il valide chaque idée avant qu'elle se code. Il aimerait une partie à plusieurs le 31 décembre. Le niveau 2 attend. Comptes et multijoueur étaient exclus par la règle 3 : il les étudie, rien n'est encore décidé.
- **Multijoueur : rendue et relue par le chef** (M167), prête à être montrée. Cinq sources rouvertes, chiffres conformes. Elle recommande la course ensemble, à quatre, sans choc ni compte ; pour le 31 décembre : solide à tour de rôle sur le même téléphone, essai seulement pour la course. Ses huit décisions sont remplacées par sa réponse, ci-dessous.
- **À lui dire** : ne pas envoyer son lien actuel à ses amis, il contient sa clé.
- **Sa réponse au multijoueur** (reçue à 15:44 UTC ; ses mots dans `docs/chef/comptes_amis.md`) : ~~compte obligatoire pour jouer~~ (changé à 16:17 UTC : on peut jouer en invité, voir plus bas), Google cité ; des **petites boules sur l'île** ouvrent mes amis et mon code ami ; la **carte du niveau** montre mes records, mes amis et le monde. La course en direct, le versus et l'essai du 31 décembre attendent : « focus-toi sur ce que je t'ai dit au début ». La règle 3 (pas de compte) ne vaut donc plus pour ceci, par sa décision. En cours, **sans rien coder** : croquis (ux, M171), étude mise à jour (développeur, M172). Ensuite je lui montre les images et une liste courte de décisions, et j'attends son oui. *Mon choix* : on ne dessine pas qui est connecté, il n'y tient pas.
- **Supabase est choisi par l'utilisateur** (15:57 UTC), pour les comptes, les amis, les records et la connexion Google ; il a créé le projet « Uraviton ». Le programme à nous, conseillé par l'étude (M172, M173, relues), est abandonné. *À garder en tête* : l'offre gratuite se met en pause après 7 jours presque sans usage, et la copie de la base est à notre charge. En cours (développeur, M174) : les tables, qui lit et écrit quoi, l'ajout par code ami sans pouvoir lister les joueurs, la vérification d'un record. L'administrateur appliquera les tables, après l'accord de l'utilisateur ; aucun poste ne demande ni ne reçoit de clé secrète. **Rien dans `jeu/` avant son oui.** Il manque aussi les croquis (M171).
- **Quatre questions closes** (l'utilisateur, 16:00 UTC, « d'accord pour les quatre ») : un pseudo choisi, jamais le nom Google ni le mail ; Google seul ; l'adresse publique `https://uraviton.guillian.net/` et un compte Google fait pour le jeu ; une case « 15 ans ou plus, ou un parent est d'accord ». **Attendent encore son oui** : les croquis, les tables, et les lignes « Nos choix, sauf si tu dis non », pas encore vues par lui. Le projet Supabase est vide, en marche, en Irlande.
- **Croquis (M171) et tables (M174) rendus et relus par le chef**, 16:08 UTC : bons. *Essayé ici par le développeur* : 80 vérifications sur 80 avec de faux joueurs ; *pas essayé chez Supabase*. *Mes choix*, là où les deux ne disaient pas la même chose : connexion sur une page avant le chargement (Google fait quitter la page) ; code ami de six signes sans voyelles ; pseudo de 3 à 12 signes sans espace ; « Amis » et « Monde » en trois lignes (le premier, celui juste devant toi, toi) ; la date seulement pour ses propres records. Mis au net dans M175, M177 (ux) et M176 (développeur). *À lui dire* : un faux temps plausible, 15 s par exemple, peut passer dans « Monde » ; on peut l'effacer, pas l'empêcher. **Tables et page prêtes à être montrées** (M176, 84 vérifications sur 84) ; **planches accordées aussi** (M175, regardées par le chef dans les deux tailles, rien essayé au doigt). Il manque un seul dessin : où changer son pseudo et supprimer son compte (M177). *Accepté* : avec de faux temps, un curieux peut lire les pseudos de « Monde » un par un (180 par heure et par compte au plus, calculé), jamais un code, un mail ni une date.
- **On peut jouer en invité** (l'utilisateur, 16:17 UTC), **remplace « compte obligatoire »** : deux choix à l'ouverture ; l'invité joue et voit ses records ; amis et « Monde » demandent Google, au toucher ; il garde sa progression s'il se connecte. *À lui demander* : ses données dans son téléphone, ou un compte invité dans Supabase ? *Conseil du chef* : le téléphone, tant que le versus n'existe pas. Croquis (ux) et étude (développeur) repris ; le versus reste en attente, rien dans `jeu/`.
- **Étude accordée au mode invité** (M179, 16:26 UTC, relue par le chef) : bonne, tables inchangées, une seule question pour lui (l'invité dans son téléphone, conseillé, ou dans Supabase). *Lu* : un compte invité Supabase se perd pareil si on vide le navigateur. *À savoir* : se connecter depuis l'île recharge le jeu, environ 7 s (mesuré ici, pas sur téléphone) ; la connexion anonyme de Supabase doit rester coupée. Reste le croquis (M178) : choix demandé une seule fois à l'ouverture, case 15 ans avec Google seulement.
- **Croquis du mode invité** (M178, 16:28 UTC, regardés par le chef dans les deux tailles, rien essayé au doigt) : bons, d'accord avec l'étude sur le choix demandé une fois, la case 15 ans, les invitations et le retour de Google. **Croquis, tables et étude sont prêts à être montrés ensemble ; tout attend son oui, rien dans `jeu/`.** *Mon choix, sauf s'il dit non* : l'invité reste dans son téléphone. À régler avant de coder, sans le déranger : 1. la phrase qui dit ce qu'est le jeu manque sur la page d'ouverture (l'étude la prévoit, Google demande une page qui décrit le jeu) ; 2. « Tu joues en invité » suivi de « Tu gardes toute ta progression » peut faire croire qu'un invité ne perd jamais rien (textes) ; 3. dessiner l'ouverture pour qui a déjà des records, son cas.
- **État des accès** (l'administrateur, 16:42 UTC) : client Google créé, fournisseur Google activé dans Supabase avec le seul identifiant public, **sans code secret** ; Site URL et adresse de retour `https://uraviton.guillian.net/`. L'utilisateur a reçu les planches et le résumé des tables, **il n'a pas encore validé** ; aucune table créée. **À étudier au début du code** : la connexion par renvoi (OAuth), celle de l'étude, demande ce secret ; le bouton officiel de Google dans la page, dont la preuve passe à Supabase (`signInWithIdToken`, avec un nonce), n'en demande pas d'après la page de réglages de Supabase. *Pas essayé.* *Supposé par le chef* : le jeu n'aurait alors peut-être plus à se recharger ; et notre bouton dessiné (M175) laisserait la place à celui de Google. L'étude (parties 6 et 10, ligne 6) et les croquis seront à accorder à ce moment-là.
- **Deux défauts de la planche 932x476, à corriger en codant** (l'administrateur) : « Choisir ton Uravi » et « Tes hauts faits » se touchent presque ; la liste d'amis s'arrête pile entre deux lignes, on ne voit pas qu'elle continue.
- **Changer son pseudo, supprimer son compte** (M177, 16:21 UTC, regardé par le chef dans les deux tailles, rien essayé au doigt) : derrière la roue de l'île, sous « Son » ; quatre appuis à quatre endroits pour supprimer. *Mon choix* : la roue reste donc sur l'île, contre la planche de la charte qui la remplaçait par le haut-parleur ; en jeu, le haut-parleur seul. *Supposé* : qu'on cherche son compte là.
- **Performance : rendue et relue par le chef** (M169), prête à être montrée. *Lu, et rouvert par le chef dans le code de Chromium* : sur Android, Chrome limite par défaut une page à 60 images par seconde, sauf pendant certains gestes du doigt. *Mesuré sur ses parties, pliant, recompté par le chef* : 60 doigt levé, 90 en moyenne quand le doigt est posé plus de 60 % du temps, 120 au plus. *Supposé* : que cette limite soit bien la cause chez lui ; son navigateur n'est pas connu. Contournement possible sans changer de moteur : 60 -> 118 lu dans un autre projet, sur émulateur seulement ; ici essayé seulement sur l'île d'accueil. Premier pas proposé : une page de cinq secondes à ouvrir sur le pliant. Six décisions, dont la quatrième est déjà prise par sa règle du chargement (tout, pas seulement ce qui dépasse 100 ms) : il en reste cinq. **Rien ne se lance avant son oui.**

**Étape 2 : le jeu le plus beau possible.** « L'objectif, c'est de rendre le jeu le plus beau possible, dans un premier temps. Et une fois qu'on a la beauté du jeu, on va optimiser toutes les performances au maximum. C'est pas pareil. » (22:52 UTC) Avec elle, un premier niveau « un peu fun, un peu intriguant ».

**Étape 3 : optimiser au maximum**, sans enlaidir, jusqu'aux **120 images par seconde obligatoires sur son pliant** (relevé en v9 : 79 et 80 dans le niveau, 60 sur l'île). Et des outils et une méthode réutilisables pour les niveaux suivants : terrain, décor, herbe, cuisson, essais.

**Pendant les étapes 1 et 2, un choix se fait pour la beauté.** Le plafond de 110 000 triangles, une supposition, ne fait plus renoncer à rien ; on compte et on note les coûts, pour savoir quoi optimiser. Seule borne : jouable sur ses deux téléphones. Lissage des bords : le plus beau réglage ; il ne se coupe seul que si le jeu devient injouable. La fréquence de l'écran est notée dès la v11 si le navigateur la donne.

## Version 4 : une première partie jouable, publiée le 29/12 à 15:13 UTC, avis « Fun » à 15:17
**Un seul niveau, le tutoriel.** Le lien s'ouvre sur la bille au départ, chrono à 0. Il part à la première poussée. On touche le mât du drapeau, on voit son temps, un appui et on recommence. Rien d'autre.

**Il montre tout ce que la bille sait faire**, une chose à la fois, sans texte indispensable : pousser, tourner, freiner, prendre de l'élan, rebondir, sauter, tenir sur un passage étroit, revenir vers soi (la caméra se retourne). Chaque chose est d'abord vue sans danger, puis avec un risque ; les dernières se mélangent. 45 à 60 s pour quelqu'un qui le connaît (supposé, à mesurer). Un chemin sûr, et un raccourci risqué par un saut.

**Dans l'ordre**
1. Format du niveau (développeur), plan du niveau (niveaux), écran du temps et arrivée (artiste), en même temps.
2. Parcours en formes simples (niveaux), règles et branchement (développeur), style et objets Blender (artiste).
3. Robot (testeur), puis juge, deux passages au plus.
4. Sols naturels, mât d'arrivée, objets naturels qui guident (artiste, développeur), pendant que le parcours se finit.
5. Publiée : le juge la dit prête, second passage. La forme du sol ne bouge plus sans avis de l'utilisateur.
6. Version 5, publiée : un peu plus d'accélération, plus de maniabilité, un plafond à la poussée totale. **Version 6 : la même à 35 m/s**, publiée à 15:35 UTC : « La cest bien ».
7. **Version 7 : l'île, refaite.** La première (M037, M043) est **refusée par l'utilisateur** sur photos, 16:21 UTC : « on n'avait pas dit que le terrain était sur une île directement? Là, il flotte avec des mini-îles autour, non? ». La règle « un ravin partout où l'on peut tomber » séparait le chemin de l'île : annulée. Ce qu'on fait :
   - **Une seule île, d'un seul morceau, le chemin incrusté dedans** : terre et herbe touchent ses bords des deux côtés, presque partout. Aucun îlot. Les passages hauts sont des buttes et des collines.
   - **Ravins = des entailles**, seulement aux trois trous, à la planche et au bord du vide ; parois et fond de roche ou de terre, jamais de bleu. **Eau** : le lac, et la mer tout autour, au loin.
   - Chaque trou se lit à temps à 30 m/s ; un bord sans mur contre l'herbe se voit clairement ; rien devant la caméra, couloir du grand vol libre.
   - On garde les modèles, le style, le tracé, la conduite, le budget de 110 000 triangles, la pelouse touchée = chute.
   - Terrain nu rendu (M048, `docs/artiste/ile/`), comparé à ses mots en 13 endroits : une île, chemin incrusté, collines, cinq entailles, lac. **Validé par l'utilisateur, 16:41 UTC** : « la topologie de l'île est pas mal, j'aime bien », avec « un chouïa d'aspérité » en plus, car « un tout petit peu trop linéaire ». Faible : de face, un ravin brun ressemble à une marche ; à corriger en habillant.
   - Habillée (M051), branchée (M054), **publiée le 29/12 à 17:35 UTC (v007)**. Mesuré par le testeur (M050, `docs/testeur/ile.md`) : aucune fausse chute en roulant, 0 bille coincée, l'île n'ajoute pas de chute ; 1 rebond compté à tort sur 17 712 lancers à 35 m/s au plus, pas corrigé. Regardé par moi : les deux voies et ses trois grands vols. Pas vérifié : la fluidité sur un vrai téléphone.
   - À corriger avec l'île fournie, sans presser : la bille s'enfonce dans la paroi raide d'un trou avant d'être ramenée (à l'image seulement, 20 fois en 192 parties du robot).

## Une île plus fournie (avis de l'utilisateur sur l'île habillée, 29/12, 17:07 UTC)
« Ouai ca fait grave vide, on pourrait pas bake le niveau sur blender directement une fois fini ? » La forme lui plaît, le décor manque. **La v7 sort quand même telle quelle** ; ceci part avec la v8 si c'est prêt, sinon juste après, sans retarder le menu.
- **Ce qu'on voit du chemin, à hauteur de caméra**, pas d'en haut : petites forêts, buissons, hautes herbes, fleurs, rochers, ruines. Toujours vrais : trous et virages lisibles, bille jamais cachée, couloir du grand vol libre.
- **Essai de cuisson, un seul passage** : lumière et ombres des objets fixes calculées dans Blender (Cycles), la bille seule garde son ombre en direct. Avant et après : image, triangles, appels de dessin, Mo. Pas de gain, ou plus laid : on ne le fait pas. Se refait par une commande si le tracé bouge.
- **Budget** : 110 000 triangles était supposé. La v7 dira si son téléphone tient ; mais à 59 images par seconde, l'écran est au maximum : cela prouve que ça passe, pas combien il reste. *Proposé* : monter par paliers, une version à la fois, en lisant les lignes `images`.
- **Décidé après l'essai (M060, premier virage)** : sol cuit dans Blender, objets non cuits, seule la bille fait une ombre en direct (« version E », `docs/artiste/cuisson/`). 561 objets de plus et pourtant 14 à 35 % de triangles de moins que la v7 : le gain vient des ombres en direct retirées ; la cuisson rend ces ombres au sol. Cuire aussi les objets ne se voit presque pas. La fluidité sur un vrai téléphone n'est pas mesurée. 
- **Son avis sur l'essai, 29/12, 19:33 UTC** : « plus de décor, c'est bien. Il faut vraiment que ce soit rempli avec des textures d'air [sans doute : d'herbe], des choses comme ça. Il faut que ce soit vivant, en fait. N'hésite pas à mettre un mouvement, d'ailleurs, sur les herbes. Et à baker la scène. » **Donc** : encore plus rempli que l'essai, surtout de l'herbe ; un sol avec de la matière ; l'herbe bouge au vent ; densité réglable par un seul nombre si son téléphone ne suit pas. 
- **Dans l'ordre** : un premier passage vivant, en vidéo, à lui montrer (M064) ; puis toute l'île (M067) ; à part, et publiée après la v8.
- **Premier passage rendu (M064), regardé** : `docs/artiste/vivant/vivant.mp4`. Bords pleins, herbe qui penche en vagues, brins dessinés au sol ; en roulant, 103 799 triangles au plus, comme la v7, avec 30 à 40 appels de dessin de plus au départ.
- **Film vu par lui, 20:11 UTC : « Oui vas-y »**, pour toute l'île, avec en plus **de l'herbe au vent sur les bords du chemin, au pied des murs**. Image seulement : la bille passe à travers sans ralentir. Milieu dégagé, bille toujours visible, rien à un bord sans mur ni devant un trou. Remplace mon choix de n'en mettre aucune sur le chemin.
- **Toute l'île rendue (M067, 21:41 UTC), regardée tous les 15 m sur les deux voies** : `docs/artiste/vivant/vivant.mp4`, `tour1.jpg` à `tour4.jpg`, `raccourci.jpg`. Remplie partout, touffes au pied des murs, milieu dégagé, aucune touffe à un bord sans mur ni devant un trou. 96 418 triangles au plus (v7 : 106 508), 117 appels de dessin (v7 : 103), 1,6 Mo. Pas mesuré : la fluidité sur un vrai téléphone ; `density` baisse l'herbe si besoin.
- **Validée par lui, 21:57 UTC** ; rangée dans le jeu (M071) ; elle part dans la version 10.
- Ordre de l'artiste : île d'accueil (M059, elle seule retient le menu), essai de cuisson (M060), île fournie.

## Version 8, publiée le 29/12 à 20:18 UTC : le menu est une île (planche validée par l'utilisateur, 29/12, 16:53 UTC : « impeccable », « Tu peux lancer »)
Référence : `/ressources/menu/` (LISEZ-MOI.md, planche.png). **La v7 sort avant ; la v8 se publie dès qu'elle est prête, sans attendre son avis sur la v7** (17:01 UTC : « Même si je confirme pas la v7 envoie la v8 »). L'île d'accueil reprend le style de l'île de la v7. Un avis sur la v7 entre-temps : pris dans la v8 si c'est court, sinon dans la suivante. 
- **Mesuré avant de publier** (`docs/testeur/menu.md`) : tour complet sur le vrai niveau, jamais bloqué, conduite de la v7 avec ses propres gestes. Chargement pareil (14,7 puis 14,9 s ici) ; première poussée plus tardive, à cause des deux appuis du menu (2,7 s de plus ici avec une image réduite, davantage sans). Pas vérifié : vrai téléphone, Safari, fluidité de l'île d'accueil.
- **Prochaine version** : la grande île vivante (M067), une fois branchée et essayée.
- **Un seul niveau**, un seul îlot, l'île à deux étapes : premier jour ; après une première arrivée (atelier construit, arbre qui a pris).
- « Jouer » : la boule roule 1 à 2 s jusqu'à l'îlot (un appui pour passer), la feuille monte (record, trois meilleurs temps), « Jouer ». Fin : écran 6 bis ; l'écran 6 est prêt pour un deuxième niveau.
- **Tout reste sur le téléphone** : temps, boule choisie, succès, noms déjà touchés. Seul le look des boules change. La roue n'ouvre que le son, coupé ou non.
- Lisible au pouce en 390x844, 390x665, 360x640. Temps avant de pouvoir jouer : mesuré avant et après, pas plus long. *Précisé* : le chargement ne s'allonge pas, le niveau se construit pendant qu'on regarde l'île ; les deux appuis du menu, eux, s'ajoutent.
- **Nom du niveau** : « Le jardin » (*mon choix*, pris sur la planche où les noms sont des exemples).
- **Succès cachés** (*mon choix*, à juger en jouant ; jamais annoncés dans le jeu) : on commence avec la rouge.

- **Un succès au plus par partie finie**, donné au mât (*mon choix*) : sa partie en 20,02 s donnait les six boules d'un coup. La première arrivée donne `arrivee` ; ensuite le plus rare de la partie : `grand_vol`, `mat_en_vol`, `mur`, `sans_chute`, `minute`.

| Identifiant | Texte dans l'arbre, une fois obtenu | Boule gagnée |
|---|---|---|
| `arrivee` | Finir un niveau | `jaune` |
| `minute` | Finir Le jardin en moins d'une minute | `bleue` |
| `sans_chute` | Finir Le jardin sans tomber | `pasteque` |
| `mat_en_vol` | Toucher un mât en plein saut | `ballon` |
| `mur` | Passer par-dessus un mur | `agate` |
| `grand_vol` | Voler plus de 40 mètres | `galet` |

| Fichier | Qui | Ce qu'il offre |
|---|---|---|
| `res://regles/memoire.gd` | développeur | ce qui est gardé : `best_times(level)` (liste de `{time_s, day}`, trois au plus), `ball_id`, `feats`, `balls`, `stage` (0 ou 1) |
| `res://accueil/accueil.tscn` | développeur | lieux touchés, caméra, boule qui roule ; d'abord en formes simples |
| `res://art/accueil/ile_accueil.tscn` | artiste | l'île ; `set_stage(stage: int)`, `show_feats(count: int)` ; repères `Boule`, `Atelier`, `Arbre`, `Ilot1` |
| `res://art/boules/ID.tres` | artiste | la matière de chaque boule, `rouge` comprise |
| `res://interface/feuille_niveau.tscn`, `feuille_atelier.tscn`, `feuille_arbre.tscn`, `accueil_boutons.tscn` | artiste | les feuilles, et `feuille_fin.tscn` (6 bis, 6 avec `has_next`) ; faites, mode d'emploi dans `docs/artiste/menu.md` ; signaux `play_pressed`, `back_pressed`, `ball_chosen(id)` |

Ordre : mémoire et succès, puis l'accueil en formes simples (développeur) ; feuilles et boules (artiste, **après** M051 et les retouches de la v7) ; habillage de l'île d'accueil, dès que l'artiste est libre ; branchement une fois la v7 publiée ; testeur ; mes contrôles ; publication avec une seule question.

## Version 9, publiée le 29/12 à 21:41 UTC : plus d'accélération, et la bille qu'on envoie soi-même (son avis sur la v8, 20:39 UTC)
« Il manque un peu d'acceleration quand meme, améliore ça, depuis l'ile, je ne peux pas envoyer ma boule sur le niveau que je veux ». Sort dès que les deux sont prêtes, **sans attendre l'île vivante**.
- **Accélération** : la v7 l'avait affaiblie d'environ 8 % chez lui. On croyait son téléphone large de 390 ; le journal note 390 pour tous, c'est la largeur du jeu. Ses traces disent plutôt 360. Poussée 0,01386 -> 0,0162 : la moitié lui rend la v6, l'autre est le « un peu » demandé. Visée de la caméra 0,07 -> 0,0758, comme en v6 chez lui. Le même geste reste égal sur tous les téléphones. Rien d'autre ne bouge.
- **Île d'accueil** : pont ouvert au doigt, bille plus vive, arrivée sur l'îlot = la feuille s'ouvre ; toucher l'îlot y envoie la bille. « Jouer » reste. Prévu pour plusieurs îlots, un seul aujourd'hui.
- **Île contrôlée** (M069, `docs/developpeur/accueil.md`) : ses gestes habituels vers le pont arrivent au drapeau, un geste court s'arrête sur le pont et un second finit, jamais à l'eau. Le développeur avait vu deux essais échouer avec la 3D allumée ; refaits par moi dans deux cas, tout passe, cause pas trouvée. Pas vérifié : vrai téléphone, Safari, fluidité.
- La vraie largeur du téléphone sera notée, pour ne plus supposer.
- **Conduite contrôlée** (M070, `docs/testeur/v9.md`) : rien n'empêche de publier. 0 mur traversé sur 55 116 tirs, 384 parties du robot finies sur 384, ses grands vols passent. **À surveiller** : la planche, 12 chutes sur 60 passages pour le robot habitué contre 3 sur 51 en v8 ; lui y est tombé une fois en v8. Le tracé ne bouge pas : il ne s'en plaint pas.

## Version 10, publiée le 30/12 à 00:29 UTC : l'île vivante et ses demandes sur la v9 (29/12, 21:57 UTC)
**Contrôlée** (M085, `docs/testeur/v10.md`) : 8 parties sur 8 finies au toucher sur le vrai niveau, 0 fausse chute en roulant, 10 retours d'affilée propres. **À lire dans sa partie** : images par seconde (herbe, 88 000 à 94 000 triangles au plus), attente au premier « Jouer » (figée 3 à 5 s ici, inconnue sur téléphone), le retour sur l'île sans creux. Peut attendre : 3 rebonds sur 8 928 lancers comptés chutes à tort.
Île vivante validée ; « Le reste me paraît plutôt bien ». Record 18,12 s. L'accélération n'est pas critiquée : on n'y touche plus.
1. **Île vivante branchée et écran de chargement** (M074, développeur ; écran de l'artiste M075). « On clique sur Jouer mais il se passe rien. »
2. **Terre refaite (M072) : elle lui va. Sable jaune : refusé**, 22:16 UTC : « le tremplin jaune, pourquoi tu m'as foutu du sable ici ? […] Continue juste la terre, garde la même forme que le petit tremplin, tu le mets juste en un peu plus gros ». Le tremplin du raccourci passe en terre, fine bande blanche en haut, 6 à environ 8 m de large (niveaux, M078), puis sol recuit et entaille refaite (artiste), puis ses grands vols rejoués (testeur). Pente, lèvre et réception ne bougent pas. Le raccourci s'annonce par la bande blanche, les clôtures cassées et la falaise d'en face, sans autre couleur. **La v10 ne sort pas avec du sable jaune.**
3. **« Boule » devient « Uravi »** dans tout ce que le joueur lit (M075, artiste). Choisi par lui, 22:01 UTC : « va pour Uravi » ; Uraviton = « ton Uravi » à l'envers. Un Uravi, des Uravis, avec majuscule. Un seul endroit : `interface/mot.gd`. Les fichiers et le code gardent leurs noms.
- **Vu dans sa partie** : 59 à 60 images par seconde ; 34, 32 et 35 sur les dix secondes où il revient sur l'île, jamais quand il recommence. **Déduit** : l'image se fige quelques secondes, sans doute le niveau reconstruit. Trois chutes à trois endroits, vers (4 ; -125), (5 ; -130) et (13 ; -234), aucune au bord du vide ; il ne s'en plaint pas.
- **Repoussé** (*mon choix*, il ne s'en est jamais plaint) : la bille qui s'enfonce dans la paroi d'un trou.

## Version 11, publiée le 30/12 à 01:28 UTC : les grands écrans (22:42 UTC)
Son pliant déplié, 932 x 516 : « Ça va pas du tout. […] il faut qu'on voie la même hauteur que le jeu de base, et juste une image plus élargie sur les côtés, quitte à avoir plus de vision. […] Là, c'est injouable. » Vu dans le code : le jeu ne dépasse jamais un carré, d'où les bandes noires.
- **Règle** : téléphone vertical, rien ne change ; écran plus large en proportion que 390 x 665, même hauteur vue et plus de largeur ; plus de bandes noires ; boutons à la taille du pouce, dans les coins ; plier ou tourner ne perd ni partie ni chrono ; même geste, même force.
- **Avantage voulu** : « On doit être limite avantagé sur un écran plus grand. » La physique, elle, reste la même pour tous.
- **Image plus nette** (22:45 UTC : « c'était pas très qualitatif parce que c'était zoomé ») : le zoom du carré disparaît, les bords en escalier sont lissés, le sol reste net au loin, pleine finesse gardée. Le plus beau réglage ; il ne se coupe seul, une fois, que si le jeu devient injouable. *À vérifier sur ses deux téléphones* : le coût ne se mesure pas ici, et la marge du 360 x 614 (plafond 59-60) est inconnue.
- **Rendus** : M081 (plus de bandes noires, bords lissés 4x, repli unique sous 25 images/s pendant 5 s) et M084 (côtés de l'île). Regardé par moi en 932 x 516 et 1280 x 800 : côtés remplis, aucun bord nu, boutons dans les coins. Aussi : chargement couché et sol net au loin (M086).
- **Contrôlée** (M087, `docs/testeur/v11.md`, et mes essais) : 11 parties sur 11 au mât, plier ou tourner garde partie, chrono et feuilles, même geste = même vitesse sur 12 tailles. **Défaut connu, dit à l'utilisateur** : un doigt posé pendant le pli donne une petite poussée, corrigé en v12 (M088). *Pas vérifié* : vrai pliant, Safari, fluidité.
- **Coût noté** (développeur, au départ du niveau, 932 x 516) : 78 351 triangles avant, 121 851 après. *À lire dans sa partie sur le pliant* : images par seconde, repli déclenché ou non, fréquence de l'écran.
- **Hors de nos droits** : la barre « Là, bien / Là, pénible / Mon avis » mange de la hauteur à l'horizontale ; elle est dans la page du site (`serveur/`), à l'utilisateur seul.
- **Ses deux appareils** : l'habituel, 360 x 614, et un pliant, vu déplié en 932 x 516. L'île au premier jour y était normale (réponse de l'utilisateur). Le pliant plié n'a pas été vu : la règle doit tenir pour toute proportion, même plus étroite.

## Version 12, publiée le 30/12 à 05:22 UTC : la caméra dans les virages, la carte d'îlot, le doigt pendant le pli
1. **Caméra** (M082) : deux fois plus prompte dans les virages, et un geste garde la direction demandée pendant qu'elle tourne (**règle abandonnée le 30/12, après la v17**). Rouverte par lui, pour cela seulement : force, vitesse, freinage, rebond ne bougent pas. Avant, mesuré sur ses gestes (`docs/testeur/virages.md`) : 1,32 s pour se remettre derrière la bille, 59° d'écart pour un geste vers soi. **Rendue, mesurée** (`docs/testeur/v12_camera.md`) : retour en 0,61 s, robot jamais coincé, grands vols et passages d'expert faisables. *Un geste seul ne va pas plus droit* : cela viendrait de la force, qu'on ne touche pas. **Défaut nouveau** : un joueur rapide sort au bord du vide 2, 0 -> 8 chutes sur 96 parties ; les gestes de l'utilisateur, non. Un essai de correction (M090) n'a pas suffi : 8 -> 3 chutes ici, mais 17 -> 22 à la planche ouverte. *Mon choix* : on n'y revient pas, et on regarde cet endroit dans sa partie. **Corrigé** (M093) : la poussée sautait de plus de 30° sous un doigt qui va droit, 26 de ses 702 gestes contre 7 en v9 ; maintenant 1. Prix : 82 gestes attendent leur premier effet plus de 20 ms, 66 ms au plus. **Contrôlé** (M094) : robot corrigé, débutant 533 -> 517 chutes sur 456 parties, rapide 62 -> 52 sur 192, bord du vide 2 12 -> 4, aucune bille coincée. *Pas exclu* : une petite hausse chez le débutant ; *pas vérifié* : le retard sous un vrai doigt.
2. **Carte d'îlot** (M083 ; carte de l'artiste faite) : elle monte quand la bille s'arrête une demi-seconde, la bille reste poussable. Essayée à deux îlots, un seul dans le jeu. **Rendue, essayée** (`docs/testeur/v12_carte.md`) : jamais bloqué, 0 ouverture à tort. Peut attendre : en rentrant, elle passe parfois en moins de 0,3 s.
3. **Retouche** (M088) : un doigt posé pendant le pli ne pousse plus la bille. Rendue, île comprise.

**Sa première partie** (30/12, 06:37 UTC, téléphone habituel, pas encore d'avis) : arrivé en 28,36 s, 0 chute, un seul mur touché ; dans les virages refaits en images, la vue revient devant la bille sans demi-tour. **Moins fluide au début** : 46 et 47 images par seconde sur les 20 premières secondes ou presque, puis 55 à 60 ; en v9, ce téléphone tenait presque toujours 59. Son écran en fait 60. Cause pas cherchée (décor, lissage, premier affichage : suppositions) ; à prendre en premier à l'étape 3, ou plus tôt s'il s'en plaint. *Une seule partie : ne dit pas s'il aime.*

**Question posée** : dans les virages, la caméra et l'Uravi vont-ils enfin où il veut ? Mes essais : visite entière au navigateur en 390x844, 360x614 et 932x516, sans erreur. **Les trois versions de l'étape 1 sont en ligne** : on attend son avis, lui seul dit que le MVP est bon. Rien de nouveau dans `jeu/` d'ici là, sauf une retouche qu'il demande.

**Gardé pour l'étape 2** : ravins au fond noir uni, plus visibles en large ; décor de loin trop simplifié (`jeu/art/ile.gd:9`) ; drapeau qui cache presque la bille à l'arrivée.

**Son avis sur la v12** (30/12, 06:46 UTC) : le niveau, « j'aime bien » : on n'y change rien de visible.

## Version 13, publiée le 30/12 à 13:24 UTC : les textes, les raccords des murs, les performances
**Son avis est attendu ; en attendant, seuls les hauts faits se codent** (accord reçu de l'administrateur, 13:24 UTC : suite déjà validée par lui). Question posée : sur tes deux téléphones, est-ce plus fluide qu'avant ? À sa première partie, comparer les lignes `images` et `debut` à la v12.
1. **Île au premier jour** (M096) : « on va rien mettre du tout, on va juste laisser le bouton jouer ». Une chose qui n'existe pas encore ne s'annonce pas. *Mon choix* : la roue du son reste, ce n'est pas un texte ; les noms reviennent quand la chose est débloquée. Fait (M096). *Mon choix* : « Le jardin » dans le bouton « Jouer » et « Un appui pour passer » partent aussi, avec le branchement des textes.
2. **Textes revus** (M102, poste « textes ») : « soit concis, soit précis ». Enlever d'abord, réécrire ensuite, tout ranger dans `jeu/textes/textes.json` ; le développeur branche.
3. **Raccords des murs** (M107) : « c'est pas bien, à tous les endroits où les murs n'ont pas des jonctions qui sont propres ». Tous les raccords, en corrigeant la règle qui construit les murs. Planche avant/après à lui montrer. Le tracé et la conduite ne changent pas : ses deux moments pénibles venaient des murs, pas de la conduite (corrigé le 30/12 : vrai pour celui de 107 s seulement ; à 79 s il ne touchait pas le mur, voir le tableau).
4. **Performances** : 120 images par seconde sur le pliant ouvert, 60 tenues sur le téléphone habituel, **sans enlaidir** : images avant/après aux mêmes endroits, aucune différence visible à taille réelle. Mesuré en v12 : 46 et 47 au début du niveau puis 55 à 60 ; pliant 60 à 85.

**Tous les nombres de triangles écrits plus haut sont trop bas** (l'utilisateur, 30/12, 07:18 UTC). Godot 4.8 oublie le nombre d'exemplaires quand un modèle a des niveaux de détail. Les vrais, mesurés par lui en 13 endroits de sa partie : téléphone habituel 651 000 en moyenne, 743 000 au plus ; pliant 679 000 et 764 000, dont 616 000 pour les objets, 37 000 pour l'herbe, 19 000 pour le chemin, 8 000 pour le terrain. Cause : les objets sont groupés par très grands paquets, et un paquet proche de la caméra se dessine en entier avec son modèle le plus lourd.

| Cases carrées (sa mesure) | Habituel : triangles / appels | Pliant : triangles / appels |
|---|---|---|
| aujourd'hui | 651 000 / 70 | 679 000 / 100 |
| 48 m | 375 000 / 94 | 465 000 / 146 |
| 24 m | 258 000 / 127 | 393 000 / 220 |
| 16 m | 235 000 / 153 | 375 000 / 273 |

Moins de triangles, mais plus d'appels, qui coûtent aussi : le banc départage sur ses téléphones.

**Le banc sur ses deux téléphones** (30/12, 08:36 et 08:50 UTC ; un dessin, en ms) :

| | Tout | sans ombre | mer unie | ciel uni | sans herbe | sans objets | **sans lissage** | résolution 0,75 | presque rien | tout encore |
|---|---|---|---|---|---|---|---|---|---|---|
| Habituel, 360x666 (but : 16,7) | 21,3 | 20,0 | 20,8 | 20,5 | 20,5 | 17,1 | **9,5** | 15,4 | 3,4 | 21,0 |
| Z Fold ouvert, 932x568 (but : 8,3) | 7,6 | 7,2 | 7,6 | 7,7 | 7,6 | 7,7 | **3,1** | 6,1 | 1,8 | 9,6 |

- **Précision** : une image attend toujours l'écran. Mesuré par pas d'environ 1 ms sur le Z Fold, mais de 4 ms sur l'habituel (8 ms pour les deux premiers essais), adoucis par la moyenne de 100 à 200 images.
- **Sûr** : le lissage 4x prend plus de la moitié du dessin, sur les deux. **Probable** : sur l'habituel, les objets coûtent environ 4 ms, soit un seul pas de mesure, et la résolution compte ; sur le Z Fold, les objets ne se voient pas. Mer, ciel, herbe, ombre : environ 1 ms chacun au plus.
- **Le but restant** : sur l'habituel, il faut passer de 21 à moins de 16,7 ms, le reste du jeu compris.
- **Vérifié** : le repli qui coupe le lissage quand le jeu rame ne s'est jamais déclenché, dans aucune partie notée (0 ligne `images` avec `x`). Son seuil est de 25 images par seconde, il est à 60 ou plus : ses parties ont toutes gardé le 4x. Aucune partie notée en v10 et v11.
- **Supposé** : sa partie fait 60 à 85 images par seconde, soit 12 à 16 ms, pour 7,6 de dessin. Une partie du temps serait donc ailleurs que dans le dessin (calculs du jeu, navigateur) : couper le lissage pourrait ne pas suffire.

| Quoi | Qui | Quand |
|---|---|---|
| Banc d'essai (`docs/developpeur/banc.md`) | développeur, M098 | fait, essayé sur ses deux téléphones |
| Décor par cases carrées, au banc : 48, 24 et 16 m | développeur, M106 | fait, cases de 24 m dans le jeu, **gardées** (il tranche, 10:39 UTC). Avec les modèles de loin, vrais triangles : habituel 146 000, Z Fold 224 000 (avant les deux : 651 000 et 679 000) ; appels 132 et 226 (avant : 70 et 100) |
| Modèles de loin (sept objets, trois modèles chacun), compteur corrigé | artiste, M110 | fait : habituel 651 000 → 542 000 triangles, Z Fold 679 000 → 552 000 ; 141 000 et 219 000 attendus avec des cases de 24 m |
| **Lissage : 4x, 2x et sans, montrés aux vrais points de ses écrans** ; on ne coupe rien sans lui montrer (`docs/testeur/lissage/`). 2x : pas de différence vue à taille réelle ; sans : herbe hachée, marches sur les murs et les clôtures. Mouvement non jugé | testeur, M116 | fait ; **il choisit** |
| **Un lissage moins cher, vérifié dans Godot 4.8 sur le web** : trouvé, FXAA (bords doux comme en 4x ; brins d'herbe hachés presque comme sans ; prix inconnu, `docs/developpeur/lissage.md`). Puis banc2 : 2x, FXAA, « Tout » trois fois | développeur, M115 ; planches et vidéos à quatre réglages : testeur, M124 | fait |
| **Le FXAA remplace le 4x** (décidé, 10:39 UTC), repli automatique compris | développeur, M127 | fait, chrono et boutons nets ; une partie entière au navigateur passe aux trois tailles sur la v13 complète, murs compris |
| Soleil sans carte d'ombre, même image | artiste, M101 | fait ; environ 0,4 ms d’écart sur le Z Fold, sous le bruit : gain non prouvé |
| Départ sans saccade. Vu dans le code : les matières du tutoriel étaient déjà dessinées derrière le chargement ; les 12 images par seconde de la v12 sont la tranche 0-10 s, où la partie commence à 9,17 s, donc surtout l'ouverture et le chargement. *Corrigé* : l'écran attend que la carte graphique ait rattrapé son retard. *Supposé* : que cela se sente ; sa première partie en v13 le dira (`images`, `debut`) | développeur, M130 puis M147 | **fait** (a4e2a40), attente bornée à 1 s et testée ; « une chose de chaque sorte » enlevée, sans effet au tutoriel. Navigateur rejoué sur la v13 complète : passe |
| Textes branchés, puis raccords des murs | **deuxième développeur** (en service depuis 10:49 UTC), M134 puis M135 | **textes : faits**, relus à l'écran par « textes » (M144, prêt) ; l'île au navigateur, murs compris : 12 cas sur 12 (M149). **Murs : faits** (4ef3dfd), une seule règle, 88 raccords regardés avant/après (`docs/developpeur/raccords/`) ; reste une légère ondulation côté fleurs aux deux virages. Contrôle complet (M150) : prête ; 0 traversé, 928 accrochées au lieu de 977 |
| Préparer le contrôle de la v13, une seule commande | testeur, M136 | prêt, 8 à 9 min (`docs/testeur/v13.md`). Avant les murs : 18 OK, 1 NON (977 billes accrochées, comme en v12, 0 traversé). *Seuil d'abord décidé* : les 755 du pli des deux virages doivent partir ; les 222 autres ne bloquent pas si elles n'augmentent pas. **Pas atteint, et seuil changé par le chef (30/12, 13:10 UTC), avant de lire M150** : 928 accrochées avec les murs refaits (M135), dont 6 vers (12 ; -171) au lieu de 52, mais 701 vers (15 à 18 ; -93) au lieu de 703. Ce n'est pas un raccord : le tracé y fait un nez plat de 3,9 m entre deux virages (`docs/developpeur/raccords/nez.jpg`). La v13 sort quand même, car rien n'y est pire qu'en v12, et **on le dit**. Elle ne sort pas si une bille traverse, ou si un autre endroit empire |
| **Le nez du mur, vers (16,7 ; -93,4)** : ~~la cause de son moment pénible de 79 s~~, faux, corrigé par le testeur (M150). Avec ses vrais gestes, 25 reprises : son Uravi s'y arrête 25 fois sur 25, **sans jamais toucher le mur** ; son doigt pousse contre l'élan puis reste posé. Un mur lisse n'y change rien. L'arrêt de 107 s, lui, est corrigé (25 sur 25 en v12, 0 en v13) | personne | **le tracé ne bouge pas**. *Inconnu* : ce qui l'a gêné à 79 s ; le lui demander avant d'y toucher |
| L'herbe change de forme d'un coup à 12 m, déjà en v12 | à donner | après la v13 |
| Distance de disparition selon la taille, et tout autre travail sur les objets | personne | **coupé pour la v13** (sa décision, 10:39 UTC) |
| Pourquoi le Z Fold ralentit au fil de l'essai | à donner | après la v13 |
| Chemin en morceaux ; mer, ciel et herbe allégés | personne | **coupé** : 1 ms au plus à gagner d'après le banc |
| Résolution | personne | dernier recours |

**Le banc2 sur ses deux téléphones** (30/12, un dessin, en ms) :

| | Tout, début / milieu / fin | 2x | **FXAA** | sans lissage | résolution 0,75 | sans objets | paquets d'avant | cases 48 m | cases 16 m |
|---|---|---|---|---|---|---|---|---|---|
| Habituel, 360x666 (but : 16,7) | 15,1 / 15,1 / 15,1 | 10,2 | **8,0** | 5,0 | 10,4 | 14,6 | 17,8 | 15,7 | 15,0 |
| Z Fold ouvert, 932x568 (but : 8,3) | 7,0 / 9,1 / 10,5 | 5,0 | **4,0** | 2,9 | 5,8 | 8,4 | 9,8 | 9,1 | 9,4 |

- **Mesuré** : le FXAA divise presque le dessin par deux sur les deux. **Il remplace le 4x dans la v13.** Le calcul de la bille ne coûte rien de mesurable.
- Le Z Fold ralentit pendant l'essai : ses chiffres ne se comparent qu'au « Tout » le plus proche. *Supposé* : la chaleur. À comprendre après la v13.
- **Le FXAA regardé** (M124, `docs/testeur/lissage/`) : murs, clôtures, mât et chemin comme en 4x ; brins d'herbe un peu plus durs, avec des points isolés. Mesuré, points qui scintillent en plus du 4x : 0,6 % sur l'habituel et 1,0 % sur le Z Fold pour tout le trajet, presque comme le 2x ; 5,1 % au pire endroit du Z Fold. **Validé par l'utilisateur sur les deux vidéos** (11:40 UTC) : « je vois aucune différence, je valide ». Définitif, plus aucune mesure de lissage.
- **Avant de publier** : le FXAA vraiment actif, le chrono et les boutons nets, le repli automatique.

**Au plus court vers la publication** : FXAA, murs, textes, démarrage sans saccade. **Si l'un des quatre bloque plus d'une heure, la v13 sort sans lui, et on le dit** (sa décision, 10:49 UTC). Ensuite le testeur : murs rejoués, trajets, chutes et temps pareils, rien qui apparaît d'un coup. Puis mes contrôles et la publication.

**Hauts faits** (sa réponse, 07:28 UTC ; images seulement, rien à coder, après les performances). Photo et trophées un par un écartés : « quand il y en aura 600, comment est-ce que tu vas gérer ? » ; « le problème de la photo, c'est que c'est un peu touchy ». Voulu : « quelque chose qui rappelle les hauts faits et quand on clique dessus, on a une liste. Avec peut-être plus de détails quand on clique sur un haut fait ».
1. **Un seul objet sur l'île**, le même avec 1 ou 600 : trois propositions ; celles que le juge comprend mal ne partent pas. Rendues (M113), jugées (M120) : la **couronne de laurier** dit « mes victoires », bon sens mais peut passer pour une statue ; le **livre** montre une liste, mais lue d'abord comme celle des niveaux ; le **bouclier** se comprend mal, écarté. *Mon choix* : le livre refait avec la couronne sur sa page, puis le livre et la couronne lui sont montrés.
2. **La liste**, par niveau, plus un groupe commun ; icône et phrase exacte ; seulement les gagnés ; dessinée avec 5 puis 600.
3. **Le détail** : phrase, niveau, date, meilleur chiffre, Uravi débloqué. Rien d'autre.
4. **La fin de niveau**, qu'il aime : même icône, même phrase.

**Sa réponse sur le livre (10:30 UTC)** : « pas mal, j'aime bien l'idée », et il aime que les couleurs reprennent celles du jeu. **Le livre est choisi** : forme et couleurs gardées, plus d'autre objet. La montre lui va ; la cloche et la quille, non : elles n'existent pas dans le jeu. **Règle : aucun dessin d'une chose qui n'est pas dans le jeu**, ni sur le livre, ni dans la liste, ni dans le détail. La page de droite avec ses derniers hauts faits, essayée puis refusée (voir plus bas). Exemples refaits par « textes » (M131), puis les images par l'artiste.

2, 3 et 4 sont dessinés (M114, regardés). Le juge (M122, M125) et « textes » (M123) y lisent parfois un défi à faire au lieu d'une réussite. *Mon choix* : une coche sur l'icône, la même partout, aucun mot en plus. Images refaites (M126, M132, M133), seulement avec des choses du jeu, regardées par moi : `docs/artiste/hauts_faits/a_montrer.jpg`. Signalée dans la conversation à 11:02 UTC, avant l'arrivée du poste « ux » : vérifiée par lui (M137, `docs/ux/hauts_faits.md`). **Réponse de l'utilisateur (30/12, 11:14 UTC)** : la liste, les titres, la barre de droite, le détail et la fin de niveau sont **validés**. Le livre : page de droite **blanche**, toujours, la couronne en relief à gauche (« ça n'a pas de sens », « c'est juste remplir pour remplir »). **Règle pour tout le jeu : « des fois, le vide, ça fait du bien »** ; on ne remplit pas une surface parce qu'elle est vide, et pas de dessin plat sur un objet en relief. Seuls les noms des autres niveaux, dans la liste de 600, sont inventés.

Gardé : les îles se suivent en **une seule chaîne** ; « si t'as besoin de mettre une description en dessous, c'est que c'est nul ».

**Le code des hauts faits part juste après la v13**, pas avant (sa décision, 11:14 UTC) :
- Pas de livre avant le premier haut fait : il arrive avec lui, puis ne change plus. Son nom est au-dessus jusqu'au premier appui, comme les autres lieux.
- Tous les hauts faits réussis dans une partie entrent dans le livre ; la fin n'en montre qu'un, le plus rare. Aujourd'hui le second est perdu (`jeu/regles/succes.gd`).
- La liste s'ouvre au niveau du dernier gagné ; au retour du détail, elle est à la même ligne ; toute la bande de droite prend le doigt.
- La carte de fin est un simple dessin : elle ne prend pas le doigt et ne retarde jamais « Recommencer ».
- Même sorte ensemble, temps du plus long au plus court.
- Aucun haut fait ne punit un jour manqué.

**Prochaine version : les hauts faits, rien d'autre** (lancés le 30/12 après la v13). La conduite, le parcours, les murs et les autres écrans ne bougent pas ; la planche de la charte et la police attendent toujours son oui.
| Poste | Ce qu'il fait | Ses fichiers |
|---|---|---|
| artiste | couleurs, tailles et arrondis des hauts faits dans un seul fichier ; les icônes ; puis le livre à la place de l'arbre | `jeu/interface/style.gd`, `jeu/interface/icones_hauts_faits.gd`, `jeu/art/accueil/` |
| developpeur | la table des hauts faits, la mémoire, tous ceux d'une partie gardés ; puis la carte de fin | `jeu/regles/`, `feuille_fin`, `carte_haut_fait` |
| developpeur2 | le livre comme lieu de l'île, le geste retour ; puis la liste, la barre et le détail | `jeu/accueil/`, `noms_lieux`, `feuille_arbre` et son remplaçant, `jeu/textes/textes.json` |

*Mes choix* :
- `style.gd` prend les valeurs des images validées, pas celles de la planche. La charte s'y appliquera ensuite d'un coup.
- Six icônes, une par haut fait, dans le style de la liste validée (regardées, 13:40 UTC). J'avais d'abord demandé cinq dessins, le mât servant à deux : les six de l'artiste se distinguent mieux.
- Les phrases du jardin ne répètent plus son nom : le titre du groupe le dit déjà.
- Au premier jour, rien à la place du livre, la petite pousse part aussi : ce qui n'existe pas encore ne s'annonce pas.
- « Ton record » est lu dans ses meilleurs temps : rien de plus à retenir. Pour un haut fait gagné avant cette version, le niveau et la date sont inconnus : ces lignes ne s'écrivent pas.
- Le geste retour va du détail à la liste, puis à l'île. En pleine partie, rien ne change : la règle proposée par « ux » n'est pas validée.
- Avec six hauts faits et un niveau, la barre de droite ne s'affiche pas encore. Elle est codée et essayée avec 600 exemples, qui restent hors du jeu.

**Deux versions au lieu d'une** (l'utilisateur, 30/12, 13:51 UTC : « Un peu moins de tests inutiles. On fera des gros tests une fois qu'on aura des gros milestones », et une version toutes les 20 à 30 minutes) :
1. **v14 : le livre sur l'île, le geste retour, la carte de fin.** Toucher le livre ouvre la feuille actuelle. **Publiée le 30/12, vers 14:01 UTC.** Carte vue par « ux » (M156, prête) et par moi. Question posée : a-t-il le temps de lire la carte avant de recommencer ? *Pas vérifié* : le geste retour et la carte sur un vrai téléphone. *À surveiller* : le passage entre l'atelier et le livre, environ 25 cm.
2. **v15 : la liste et le détail**, vus par « ux » et « textes ».
   Relevé par « ux » sur la carte de fin, noté, pas encore donné : l'Uravi gagné n'y est pas annoncé (dessiné dans `docs/artiste/hauts_faits/liste_fin_1.jpg`, je ne sais pas si l'utilisateur a vu cette image) ; une ligne finit parfois par un petit mot (« en », « et », « de »).

Pour chacune, une photo de ce qui a changé, puis publication. Pas de testeur : ni la conduite ni les murs ne bougent. **Prochain grand contrôle** (*mon choix*) : quand les premières îles seront finies, son exemple.

**Son avis sur la v14** (30/12, 14:15 UTC, session 7771b3e21d98d882, « pénible » à 152 et 166 s) : « si je continue de tourner sur la droite, la bille ne tourne plus sur la droite, elle continue d'aller tout droit. » *Vu dans sa partie* (relevé de l'administrateur) : la bille tourne d'environ 80 à 90 degrés, puis son cap se bloque alors que le doigt continue. *Cause lue dans le code, à confirmer* : depuis la v12, un geste de côté garde le cap du début. **Retouche donnée tout de suite**, sa propre version : tant que le doigt va d'un côté, la bille tourne de ce côté. La conduite n'est rouverte que pour ce défaut ; ses réglages ne bougent pas.

*Lu dans la même partie, pliant ouvert (932 de large)* : **pas plus fluide qu'en v12**, 71 images par seconde en moyenne en jeu contre 73, de 59 à 87 dans les deux. Le banc donnait pourtant un dessin presque deux fois moins long avec le nouveau lissage. *Déduit* : ce qui limite est ailleurs que dans le dessin (calculs du jeu, navigateur) ; *cause inconnue*, à chercher à l'étape 3, pas avant. Le téléphone habituel n'a pas encore joué la v13 ni la v14. Une seule partie, dit peu.
Aussi : neuf chutes, dont sept entre 96 et 129 s au même endroit, vers (-17 ; -56), avant ses deux « pénible ». *Supposé* : le même défaut de virage. À revoir après la retouche, le tracé ne bouge pas.

**v15, la liste et le détail : publiée le 30/12, vers 14:18 UTC**, dite prête par « ux » (M157) et « textes » (M158). Question posée : dans le livre, trouve-t-il tout de suite ce qu'il cherche ? *Pas vérifié* : un vrai téléphone, la liste qui défile sous un vrai doigt. Peut attendre : dans la liste, le haut du livre touche le bord de l'écran.

**v16, la bille tourne tant que le doigt tourne : publiée le 30/12, vers 14:20 UTC** par le développeur (M159). La règle de la v12 « un geste garde sa direction pendant que la caméra tourne » ne vaut plus que pour le geste vers soi. *Mesuré par lui* : dix gestes de côté sur sol plat, 90° en v14, 377° maintenant, des deux côtés ; demi-tour vers soi inchangé ; force, vitesse et réglages de la bille intacts. Cause retrouvée dans sa partie, à 151 et 164 s. *À surveiller* : dans un virage, continuer les gestes de côté fait tourner plus loin qu'avant ; il faut s'arrêter ou pousser devant pour repartir droit. *Pas vérifié* : sa partie rejouée, les chutes (robot), un vrai téléphone.
**Avis sur la v16** (14:28 UTC) : « c'est déjà mieux ». Reste un cas, en retouche chez le développeur pour la v17 : après un demi-tour, glisser encore vers l'arrière doit refaire demi-tour d'après ce qu'il voit maintenant, et l'arrière en biais doit continuer de tourner. Vu dans sa partie b0e2a1f9f56adf32, à 48 et 131 s, près de ses deux « pénible » (53,8 et 135,1 s). Cause supposée : le cap de départ est gardé tant que les gestes s'enchaînent.
**v17, glisser encore vers soi refait demi-tour : publiée le 30/12, vers 14:34 UTC** par le développeur (M160). Entre deux gestes, dès que la vue est à moins de 10° derrière la bille, « vers l'arrière » reprend la vue du moment ; en biais (plus de 25° du bas), la poussée suit la vue. *Mesuré par lui* : premier demi-tour en 1,53 s comme en v16, second fini à 4,55 s (jamais en v16) ; dix gestes en biais, 464 à 466° des deux côtés (v16 : 135 à 150°). *À surveiller* : qui veut un seul demi-tour mais glisse trop de fois vers soi repart dans l'autre sens ; un biais de 21 à 34° peut être lu droit ou penché. *Pas vérifié* : le vrai niveau avec ses murs, le robot (chutes), un vrai téléphone. Question posée : quand il glisse encore vers lui après un demi-tour, l'Uravi revient-il comme il veut ?
**Avis sur la v17** (14:38 UTC) : « c'est pire, encore moins logique ». « Quand c'est trop vers l'arrière, comme s'il y avait un espèce de délai, ça va dans le sens opposé. » *Déduit* : trois versions ont ajouté des exceptions à la poussée, chacune en a créé une autre. On les enlève toutes (M161, v18) et on revient à la formule de la première version ; la caméra ne change pas.
**v18, la bille va où le doigt glisse : publiée le 30/12, vers 14:43 UTC** par le développeur (M161). Tout cap gardé et tout délai ajouté depuis la v12 sont enlevés ; vérifié par le chef dans `bille.gd`. *Mesuré par le développeur*, freins et renfort de virage neutralisés, huit directions : écart entre le doigt et la vitesse gagnée 0,00° caméra immobile, 0,05° caméra qui tourne (v17 : 47°). *Pas vérifié* : le robot (chutes), une partie en images, un vrai téléphone. Question posée : son Uravi va-t-il tout de suite là où il glisse ?
*S'il sent encore un délai, regarder là d'abord* : la poussée elle-même s'étale (30 % tout de suite, le reste sur environ 0,3 s, dans la direction du moment où il a glissé : `push_direct_part`, `push_spread_s`). C'est dans la bille qu'il a aimée, donc pas touché sans sa demande.
**Avis sur la v18** (14:48 UTC) : conduite validée ; aucun bug vu dans le niveau, « très fluide ». Trois retouches d'écran, en deux versions :
1. **Feuilles de l'île** (atelier, hauts faits, détail) sur toute la hauteur de l'écran : deuxième développeur, qui publie lui-même. La carte d'îlot reste petite : elle ne doit pas bloquer la boule.
2. **Cartes de fin** : une pour chaque haut fait gagné, toutes visibles, avec médaille, « Déverrouillé », titre et image de l'Uravi gagné, sans son nom. « ux » décide la disposition (un, trois, six) et « textes » pose le mot, puis le développeur code et publie.
Il joue en écran large : 932x476 dans sa dernière partie. C'est la taille à regarder, avec 360x614.
**v19, les feuilles sur toute la hauteur : publiée le 30/12, vers 14:55 UTC** par le deuxième développeur (M162) : atelier, hauts faits et détail ; « Retour » en bas ; l'Uravi touché se voit en grand sur la feuille, car debout elle cache le présentoir. *Regardé par lui* en 360x614 et 932x476. *Pas vérifié* : un vrai téléphone, le geste retour sous un vrai doigt, plier l'écran feuille ouverte. Question posée : les feuilles lui vont-elles à cette hauteur ? *En réserve* : en 932x476, son écran, la liste s'arrête pile entre deux lignes, rien ne montre que « Finir sans tomber » est plus bas (déjà ainsi avant).
**v20, une carte par haut fait gagné : publiée le 30/12, vers 15:02 UTC** (M163 ux, M164 textes, M165 développeur ; `docs/ux/cartes_fin.md`). Médaille, « Déverrouillé », titre, image de l'Uravi ; le plus rare d'abord ; de une à six, temps et boutons toujours visibles. *Regardé par le chef* sur les images du développeur, en 932x476 et 360x614, avec une, trois et six. Trois titres raccourcis, pas encore vus par lui ; le jeu compte plus de 40 mètres, le titre dit 40. *Pas vérifié* : un vrai téléphone, un à-coup possible quand six Uravi se dessinent ensemble, tourner l'écran pendant que les cartes descendent. Debout, six cartes cachent la bille : accepté. À redessiner au septième haut fait. Question posée : voit-il d'un coup d'œil tout ce qu'il vient de gagner ?
**Avis sur la v20** (15:09 UTC) : « Les hauts faits, c'est très bien. » Mais « quand je tape le drapeau et que je gagne un haut fait, le jeu, il freeze ». *Vu dans sa partie* (relevé de l'administrateur) : 29 images par seconde sur les dix secondes de l'arrivée avec des hauts faits, 60 sans haut fait nouveau. *Supposé, à mesurer* : les images d'Uravi des cartes, dessinées en 3D au moment du contact. **Retouche donnée tout de suite au développeur, qui publie la v21** (`docs/chef/arrivee_figee.md`) ; son étude est en pause et reprend juste après.
**v21, toucher le drapeau ne fige plus le jeu : publiée le 30/12, vers 15:29 UTC** par le développeur (M168). *Mesuré par lui*, pire image à l'arrivée, avant puis après : sans haut fait 48 -> 36 ms, trois 510 -> 51 ms, six 1653 -> 51 ms (image normale : 17 ms). Cause confirmée : une petite scène 3D par carte ; ce sont maintenant des images toutes faites, et cartes et boutons se préparent un par un pendant la fête. *Limites* : une mesure par cas, ici, sans carte graphique ; pas sur son téléphone. Il reste deux ou trois images de retard, peut-être visibles. Dans le livre, le détail d'un haut fait dessine encore son Uravi en 3D : pas mesuré, pas de mission.
**Rien de lourd pendant qu'on joue** (règle de l'utilisateur, 15:36 UTC, `CLAUDE.md`) : « Tout ce qui peut être préchargé au début du jeu, pendant la scène de chargement, il faut que ce soit. » **Retouche, devenue la v22** (deuxième développeur, M170) : liste de tout ce qui se crée encore après le chargement, avec la pire image de chacun, puis tout passe dans le chargement. *Mon choix* : la liste est faite par lui et non dans l'étude, déjà commencée, pour corriger sans attendre ; elle ira dans `docs/developpeur/performance.md`. Les autres idées de performance et le multijoueur attendent son oui.
**v22, tout se prépare derrière l'écran de chargement : publiée le 30/12, vers 16:15 UTC** par le deuxième développeur (M170). *Mesuré par lui*, pire image avant puis après : retour sur l'île 1331 -> 31 ms, atelier après un retour 552 -> 35, second « Jouer » 448 -> 20, livre 181 -> 30, mât avec six hauts faits 50 -> 25 (image normale : 17 ms). Prix : l'île se montre 1 à 1,5 s plus tard ; le premier « Jouer » dure pareil. *Se voit* : l'écran de chargement vient aussi à l'ouverture, au retour sur l'île (1,3 s) et aux « Jouer » suivants (0,2 s). *Limites* : un passage par cas, sans carte graphique, pas sur un téléphone ; cartes de fin et ligne touchée pas regardées dans le jeu avec les médailles en images. À lire dans sa prochaine partie : images par seconde au retour sur l'île et à l'arrivée.
**Pour après, sans mission** : une caméra qui s'adapte à un virage sans fin. « Pour l'instant fixe le bug, la caméra on verra après. »

## Après les hauts faits : la police et les boutons (appelée « v14 » plus haut)
Poste « ux » en service depuis 11:04 UTC : aucun écran, menu ou bouton nouveau ne part sans lui. Il relit tous les écrans du jeu actuel (M138), en commençant par ce que l'utilisateur n'aime pas : la police du chrono et des réglages, l'usage des boutons. Sa page sert de base. **La v13 ne l'attend pas** et n'y touche pas.

**Rendu (M138, 12:01 UTC), regardé : `docs/ux/ecrans.md`, images `docs/ux/ecrans/b.jpg` et `a.jpg`.** Rien n'est codé, l'utilisateur ne l'a pas encore validé. *Mes choix*, à lui de les refuser :
- **Police B** (Aileron arrondie, libre de droits), cinq tailles de lettres au lieu de 14. A et B se ressemblent beaucoup : un essai vraiment différent s'y ajoute, sur le vrai chrono, avec la planche de la charte.
- **Une chose, une place** : le son en haut à gauche partout, « Recommencer » seul en haut à droite, « Jouer » au même endroit sur l'île et sur la carte d'îlot. Sur la carte, seul « Jouer » prend le doigt.
- **Geste retour du téléphone** : il ferme une feuille ouverte ; en pleine partie ou à la fin, il ramène à l'île, sans question. *Supposé* : ce qu'il fait aujourd'hui, et qu'une page web puisse l'attraper. À essayer sur un vrai téléphone avant de coder.
- Pas de bouton en plus en jeu, rien sur le chargement.
Ordre : après la v13, les hauts faits et le fichier unique ; la planche validée d'abord.

## La charte : plus de dessin qui détonne
Oui de l'utilisateur (30/12, 11:23 UTC). Règles : `docs/artiste/charte.md` ; ses refus : `docs/chef/refus.md`. **Ne retarde pas la v13.** Dans l'ordre :
1. **Inventaire en images** de tout ce qui existe à l'écran, variantes comptées (ux, M142) : **fait**, `docs/ux/inventaire.md`. Ce qui détonne le plus : feuilles à coins droits à côté de cartes et boutons arrondis, trois boutons à deux formes, 14 tailles de lettres.
2. **La planche**, une seule image : le monde en relief d'un côté, les écrans à plat de l'autre, une seule variante de chaque chose ; et `charte.md` complétée, une page (artiste). La police reste « à choisir » : les essais A et B de M138, plus un vraiment différent, sur le vrai chrono, à part.
3. « ux » pose la planche à côté des vrais écrans, « qu'est-ce qui détonne ? ». Puis je la regarde, et l'utilisateur la valide une fois.
4. **Après la v13** (un développeur) : couleurs, tailles et arrondis des écrans dans un seul fichier, nommés par leur rôle, et un test qui échoue si l'un d'eux est écrit ailleurs dans `jeu/interface` ou `jeu/accueil`.

**État (12:42 UTC)** : planche corrigée (M148 : les huit points de « ux » et mes trois erreurs), regardée en entier, **montrée à l'utilisateur, pas encore validée**. Police : *mon choix* est B, il tranche. **Décidé** : la boucle de « Recommencer » et l'île de « Retour » restent ; la flèche va seulement du détail d'un haut fait vers la liste. Rien ne se code d'après la planche avant son oui.

*Mon choix* : la planche validée passe avant tout écran nouveau de la v14. Le fichier unique se fait avant le code des écrans des hauts faits, pour ne pas les écrire deux fois ; s'il n'est pas prêt, les hauts faits ne l'attendent pas.

## Règles du niveau
- **L'effet « waouh » réservé aux experts**, pour tous les niveaux. Mot de l'utilisateur, 15:25 UTC : « C'est le but du level designe l'effet woaw et unique que seul un joueur experimenté peu trouver ». Un niveau garde des passages spectaculaires qu'on trouve par sa vitesse et sa maîtrise ; un raccourci non prévu découvert par un joueur n'est pas un défaut, on le garde ; le débutant finit toujours par la voie normale. *Proposé, pas ses mots* : rien dans le jeu ne signale ces passages ; un raccourci que tout le monde trouve du premier coup lui est signalé, pas bouché.
- **Aucun piège** : partout où la bille peut se poser, on revient au chemin avec des gestes, ou bien c'est une chute. Aucun creux fermé.
- **Chute** : retour au dernier relais passé, le chrono continue. **Recommencer** : départ, chrono à 0.
- **Pas de jointure de sol sur le chemin** : elles font sauter la bille.
- **Le décor sert le niveau** : il guide vers la suite, montre le danger, ne cache jamais la vue et ne touche jamais la bille. Il vit dans son propre fichier, à part du sol.

## Noms convenus
| Fichier | Qui | Ce qu'il offre |
|---|---|---|
| `res://interface/ecran_jeu.tscn` | artiste | `show_time(time_s: float)`, en plus de l'existant |
| `res://interface/chargement.tscn` | artiste | `open(title: String)`, `close()` |
| `res://interface/carte_niveau.tscn` | artiste | `show_level(name, times)`, `close()`, signal `play_pressed` |
| `res://art/ile_vivante.tscn` | artiste | remplace `ile.tscn` en v10 ; `density`, `bake_ground(level)` |
| `res://art/arrivee.tscn` | artiste | le mât : pied à l'origine, rayon 0,25 m, 8 m de haut ; `celebrate()` ; le contact est fait par le développeur |
| `res://art/ile.tscn` | artiste | l'île et son décor, autour du chemin, mêmes coordonnées que le niveau ; chargé s'il existe ; aucun contact |
| `jeu/niveaux/tutoriel.*` | niveaux | le parcours, au format de `docs/developpeur/niveaux.md` |

## Avis reçus
| Version | Avis | Ce qu'on en garde |
|---|---|---|
| v1 | Fun, la caméra | « fluide et bien ». Bille trop légère : corrigé en v2 |
| v2 | Fun, la bille | ses six réglages sont dans `conduite.tres`. La caméra se retourne quand il fonce en arrière : corrigé en v3 |
| v3 | Fun | « Tout est bien sauf le bruit du bonk » |
| v4 | Fun | « il manque de maniabilité et surtout, très légèrement d'accélération », et un plafond à l'accélération maximum : corrigé en v5. Il n'a rien dit du petit trou, du détour ni de la planche : on ne sait pas |
| v6, de vive voix, 15:36 UTC | « La cest bien » | sa conduite est la bonne, on n'y touche plus. Puis deux parties finies : 29,9 s et 20,0 s, 59 images par seconde, « moment bien » marqué après la seconde |
| images du nouveau style, 13:34 UTC | « Le green me plait, le goudron bof et le parquet j'aime pas » ; pas de barrières de chantier, ni drapeaux d'arrivée, ni coupe ; un mât à toucher « comme dans Mario » ; des plateformes « incrustées dans une petite île décorée » | l'herbe reste ; sols naturels et mât en v4, île en v7 |
| v7, pas encore d'avis écrit | une partie, 39,1 s, une chute, 58 à 59 images par seconde | l'île passe sur son téléphone ; la marge n'est pas connue |
| v8 | « Il manque un peu d'acceleration […] depuis l'ile, je ne peux pas envoyer ma boule sur le niveau que je veux » ; 28,4 et 30,8 s, une chute, 58 à 60 images par seconde, deux creux à 54 et 47 | les deux demandes font la v9 |
| v9 | « Le reste me paraît plutôt bien » ; sable et terre « pas jolies », caméra lente dans les virages, rien au clic sur « Jouer », feuille qui bloque la bille | 18,12 s, son record ; téléphone large de 360, noté ; tout part en v10 |

**CONDUITE VALIDÉE, FIGÉE en v18** (l'utilisateur, 30/12, 14:48 UTC) : « Oui, je valide, là, c'est bien, c'est ça que je veux. » On n'y touche plus sans sa demande, l'étalement de 0,3 s compris.

**La bille va où le doigt glisse, tout de suite** (l'utilisateur, 30/12, 14:38 UTC). Une seule règle, sans exception : à chaque instant, poussée = mouvement du doigt, tourné par le cap de la caméra à cet instant. Aucun cap gardé, aucun délai, aucun cas particulier. « Faut pas mettre de délai. » « Il faut que je slide dans une direction et que la bille aille dans cette direction. » Remplace la règle de la v12 (un geste garde sa direction pendant que la caméra tourne) et ses retouches des v16 et v17. Glisser encore vers l'arrière, caméra retournée, fait donc revenir la bille : voulu.

**Le contrôle du joueur passe avant la caméra** (l'utilisateur, 30/12, 14:20 UTC) : « Le contrôle du joueur est primordial. Si le joueur il tourne, faut que ça tourne. C'est aussi simple que ça », « même si la caméra suit moins dès le début ».

**La conduite, la caméra et le rebond ne bougent plus sans sa demande** (rouverte par lui après la v8, pour l'accélération ; après la v9, pour la caméra dans les virages).
Vu dans la partie de la v3 (88 s, 59 images par seconde) : 6 chutes, dont 5 en quittant la rampe par la droite, vers l'herbe d'en face. **Supposé** : il cherche un raccourci en sautant. D'où le raccourci du tutoriel.

Vu dans sa partie de la v4 (222 s, 58 à 60 images par seconde) : trois arrivées, 45,4 s, 40,2 s, 27,1 s, toujours par le raccourci jaune, sans y tomber ; une chute, au bord du vide. La troisième fois, 102 gestes, près de 4 par seconde, et plus de 14 m/s 59 % du temps. **Déduit** : le tutoriel se finit sans aide pour lui, et le robot « habitué » (44 à 50 s) est bien plus lent que lui. **Supposé** : le plafond qu'il demande vise ces gestes enchaînés, qui s'ajoutent ; s'il voulait dire la vitesse, il le dira en essayant. Il n'a jamais pris le détour : cette partie ne le juge pas.

Vu en v6 : **le grand vol**. Du tremplin jaune, à pleine vitesse, il monte à 7,4 m, effleure la grande montée 40 m plus loin et repart, une fois jusqu'au sommet (52, 59 et 69 m comptés par le testeur). C'est un passage d'expert : à garder, l'île lui laisse le couloir libre, caméra comprise (12 m de haut). Sa seule chute est au même endroit qu'en v4 : il passe par-dessus le bloc de pierre, à l'intérieur du virage du bord du vide, et tombe dans le creux. **Supposé** : il tente de couper. Il ne s'en plaint pas, on ne change rien.

Vu en v7 : sa chute est encore **au bord du vide**, comme en v4 et en v6 : trois versions, trois chutes, toutes là. Cette fois un choc l'a fait monter sur le bloc de pierre de droite, puis rouler dehors, sur la pelouse. **Supposé** : ce bloc, juste après la bosse de terre, est ce qui le fait tomber, plus que le vide. Il ne s'en plaint pas : rien ne change, à lui montrer si une gêne revient à cet endroit.

Mesuré à sa vitesse (robot « rapide », 17,9 m/s en moyenne, lui 16,9 à 19,2 ; `docs/testeur/rapide.md`) : 192 parties sur 192 arrivent, 0 bille coincée, la caméra suit en vol. **À surveiller, pas corrigé** : la planche, 45 % de chutes pour le robot débutant (34 % avant, hausse pas prouvée) ; le grand vol passe au-dessus du relais « montée » sans le prendre, donc une chute juste après ramènerait au choix (déduit, jamais vu). Le tracé ne bouge pas : il ne s'en plaint pas, et seule une vraie partie de débutant jugera la planche.

## Décisions
| Décision | Raison |
|---|---|
| Pas de menu jusqu'à la v7 ; un menu île en v8 | Sa décision, 16:53 UTC. Prime sur la règle 5 : « Jouer » deux fois, et recommencer reste en un appui |
| Meilleurs temps gardés sur le téléphone à partir de la v8 | Sa planche. Ses temps d'avant ne sont pas repris : le jeu ne les gardait pas |
| Le panneau de réglages disparaît du jeu publié (v4) ; la conduite vient seulement de `conduite.tres` | Sa décision, 14:10 UTC : « la physique doit être la même pour tout le monde » |
| Le sol est fait dans le jeu, Blender ne fait que les objets | Il a refusé les sols, chemins et falaises faits dans Blender (`style-qualitatif.md`) |
| Style KayKit, esprit Super Battle Golf : coloré, rond, joueur. Le rouge reste à la bille | Sa demande ; la bille doit se voir partout |
| L'arrivée est un mât à toucher, au sol ou en l'air ; le manquer ne finit rien, et la place est fermée pour ne pas tomber | Sa demande. Touché à moins de 0,5 m : supposé juste, à voir quand il joue |
| Sols naturels à la place du gris et des planches, sous les mêmes noms dans les fichiers | Sa demande ; seule l'image change, ni la conduite ni le tracé |
| On guide avec rochers, souches, clôtures de rondins, fleurs | Il refuse barrières et panneaux de chantier |
| L'île attend la v7 | Elle ne doit pas retarder la première partie jouable |
| Vitesse maximum : 35 m/s au lieu de 16 | Sa décision, 15:20 UTC : « passe la à 35 m/s ». Avant de publier, on ne corrige qu'une bille qui traverse un mur (« corrige pas si on passe au dessus ») : ni murs plus hauts, ni murs invisibles, ni tracé changé |
| Le tracé peut encore bouger | À 35 m/s, le niveau sera peut-être trop petit. On attend son avis avant d'y toucher ; le terrain de l'île doit donc suivre le tracé, pas être posé à la main |
| Toucher la pelouse de l'île = une chute ; la survoler et retomber sur le chemin reste permis | Même résultat qu'aujourd'hui, mais sans voir la bille s'enfoncer. Confirmé avec la nouvelle île, 16:21 UTC. Rouler sur l'île serait une nouvelle règle : à lui de la demander |
| L'île se remplit sur le tracé actuel | Il n'a rien reproché au niveau à 35 m/s ; le terrain se refait par script si le tracé bouge |
| Le geste compte en pixels du téléphone, plus en part de la largeur (M041) | « La physique doit être la même pour tout le monde » : le même geste donnait +12 % sur un écran de 360 et -14 % sur 430. **Faux pour lui** : son téléphone fait sans doute 360, il a perdu 8 %, rendus en v9. Fait : 0,4 % d'écart au plus, mesuré ici, pas sur de vrais téléphones ; part avec la v7 |
| Le chrono en temps réel attend l'après v4 | Sous 15 images par seconde, le jeu ralentit et le temps affiché est trop bon ; jamais vu chez l'utilisateur (52 à 60) |
| Le trou du raccourci doit se voir avant le choix ; le petit trou et le détour, plat, attendent son avis | Le juge, premier passage : seul le premier empêche de publier |
| Le bonk reste comme il est | Aucun son avant la toute fin, sa demande |
| La poussée du prototype reste : le doigt qui glisse pousse, doigt immobile = rien | C'est son idée |

## Suppositions à vérifier sur son téléphone
- À 35 m/s, la caméra suit, les sauts et le mât restent jouables, le niveau n'est pas trop court. Mesuré seulement : 0 mur traversé sur 26 118 tirs à 25, 30 et 35 m/s ; 29,2 m/s avec ses gestes de la v4 tout droit, 34,8 avec un doigt plus rapide.
- Ses réglages, choisis sur un terrain d'essai, conviennent aussi dans un niveau.
- Une bille longue à arrêter (8,4 m depuis 8 m/s) ne rend pas le niveau trop dur : chemins larges d'abord.
- Le tutoriel se comprend sans texte, et un nouveau joueur devine qu'il faut glisser le doigt.
- Trois réserves du juge, à regarder d'abord dans sa partie : le petit trou se voit 0,1 à 0,2 s avant ; le détour, le passage le plus plat, prend un cinquième du temps ; rien n'oblige à freiner avant le bord du vide.
- Après un demi-tour de la caméra, une pause de plus de 0,35 s fait qu'un geste vers soi freine. Il ne s'en est pas plaint.

## Coupé
Ligne d'arrivée, damier, porte, coupe, barrières rayées, chevrons, flèches, fanions. Deuxième niveau (pas demandé pour l'instant), scores sur l'accueil, ponton, bateau, réglages de conduite, dessin des relais, sons nouveaux, tonneaux à pousser, grand cylindre penché, boîte à 16 m de haut. Boutique, compte, monnaie, publicité : jamais dans cette étape.
