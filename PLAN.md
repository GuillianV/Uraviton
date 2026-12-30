# Plan du jeu

**Le jeu.** On pousse une bille au doigt, vue de derrière, sur un chemin suspendu fait de matières qu'on reconnaît. On va du départ à l'arrivée le plus vite possible, sans tomber. Un pouce, un téléphone tenu debout, un simple lien.

Les versions passées, les avis en entier et les mesures : `docs/chef/histoire.md`. Ses refus : `docs/chef/refus.md`.

## Où on en est
- **En ligne : v27** (30/12, 19:20 UTC) : le code mis au propre par l'administrateur, 28 défauts corrigés ; rien ne change à l'image ni à la conduite. Avant elle, v25 : la carte montre Toi, Amis, Monde, et « Compte » est derrière la roue ; v26 : les trois boules des amis sur l'île et leur feuille. Essayé par le chef avec le vrai jeu dans la vraie page, faux Google et faux joueurs : en v27, ajouter un ami et le voir dans l'onglet ; en v25, les listes, sans réseau, « Compte ». *Pas essayé : deux vrais comptes amis, son téléphone, deux onglets ouverts (dit par l'administrateur).* **L'équipe s'arrête et attend son avis.**
- La vraie connexion Google marche (administrateur, 17:47 UTC : un compte réel, avec pseudo, temps et hauts faits dans la base). MVP validé par l'utilisateur le 30/12 à 15:00 UTC. **La conduite (v18) et la caméra ne bougent plus** sans sa demande. Rien de lourd pendant qu'on joue.
- **En cours : comptes, amis, records.** Validé par lui, 30/12, 16:43 UTC : « Oui, je valide, toutes les planches. Toutes les planches sont bien et elles me conviennent, en tout cas pour la partie amis. Donc je te laisse mettre ça en place, en plus, pour tester, avec toutes les applications de connexion. » Validés avec : les tables, l'invité gardé dans son téléphone seulement, l'ami ajouté dès que le code est entré. La règle 3 (pas de compte) ne vaut donc plus pour ceci.

## Les prochaines versions, petites, dans l'ordre
Références : `docs/developpeur/multijoueur.md` (données), `docs/ux/comptes_amis.md` (écrans).
1. L'Uravi gardé avec chaque temps : **fait, v23**. *Pas vérifié sur son téléphone.*
2. **Google ou invité, pseudo, suppression du compte** : page codée (M181), essai 22 sur 22 avec de faux Google et Supabase, regardée par « ux » (M192). **En ligne depuis 17:15 UTC**, à https://uraviton.guillian.net/ ; toute version publiée s'y joue aussi. Petits défauts gardés pour après : nuages derrière les mots de l'ouverture, bouton du pseudo muet pendant l'envoi, taille de « Retour ». *Pas essayé : le vrai Google.*
3. **Progression réunie**, temps envoyés, temps en attente sans réseau : côté jeu (M186) et côté page (M193) faits, essayés ensemble avec de faux Google et Supabase : coupure de réseau, second téléphone, second compte. Rien n'est gardé en ligne avant la v25, qui porte la partie du jeu. *Pas essayé : le vrai Supabase ; un Uravi autre que le rouge avec le vrai jeu (M194).* Contrat : `docs/developpeur/page/CONTRAT.md`.
4. **Carte du niveau à trois listes** : toi, amis, monde, sur les vrais records. Dessinée (M188), branchée par developpeur (M195) ; la page répond au début de M194.
5. **Amis sur l'île** : les trois petites boules sont faites (M191), cachées jusqu'à ce que la feuille marche ; feuille avec code, ajouter, liste, retirer (M194).
   Demandé par lui, 17:30 UTC : « Ok crée le lien avec le classement, la page confidentialité en site web /confidentialite. Ajoute les amis sur l'île avec. » **Le classement est parti seul (v25)** ; **les amis : v26, 17:50 UTC**. En cas de panne de la feuille : `has_friends_sheet` à false dans `jeu/regles/page_compte.gd`. Gardé pour plus tard (ux) : pâlir une ligne retirée, une croix à « Pas de réseau ». La page de confidentialité est en ligne (17:31 UTC), sans nom ni mail ; l'utilisateur ne l'a pas encore validée, donc aucun ami. Le lien revient avec M197. Tout changement de `docs/textes/confidentialite.md` se dit à l'administrateur, qui refait la page.
6. **Ouvrir à ses amis** : seulement après que l'administrateur a sorti l'application Google du mode « en test », que l'utilisateur a validé la page de confidentialité, et que la copie de la base a été remise en place une fois.

**Prêt chez l'administrateur (16:45 UTC)** : tables créées (essai 84 sur 84 là-bas, aucune alerte de sécurité) ; tout changement de table est un nouveau fichier SQL qu'il applique. Seule la connexion Google est ouverte ; elle est « en test », donc seul l'utilisateur peut entrer pour l'instant. Contrat accepté tel quel, le serveur le suit déjà (16:50 UTC) : la page reçoit ses réglages publics par `/compte/reglages.json`, écrit sur le serveur, jamais dans le dépôt ; nos essais prennent de fausses valeurs. Il pose les fichiers quand developpeur2 le prévient.

**Qui fait quoi** : l'administrateur crée les tables, règle Google et tient `serveur/` (page publique `https://uraviton.guillian.net/`, réglages donnés à la page). Nous écrivons le contrat et les fichiers de la page dans `docs/developpeur/page/` ; il les pose après lecture. On lui parle par « demander ».

**À tenir à chaque version**
- Son lien avec clé et sa progression continuent de marcher ; sa clé ne part ni chez Google ni chez Supabase.
- Supabase en panne ou en pause : on joue quand même.
- Aucune clé secrète dans le dépôt. **Google** : le bouton officiel dans la page, `signInWithIdToken` avec un nonce, sans code secret ; *pas essayé*. Si cela ne tient pas, on le dit à l'administrateur.
- La connexion anonyme de Supabase reste coupée : elle donnerait à un invité les droits d'un compte.

**Tranché pendant le code** : depuis son lien avec clé, pas de page d'ouverture, il arrive droit sur l'île comme aujourd'hui et « Compte » mène à `/` (Google ne doit pas voir la clé). La feuille des amis est dans la page, pas dans Godot : il faut un vrai champ pour le clavier, et « copier ». La carte à trois onglets est dans le jeu, cachée jusqu'à ce que la page réponde. Un téléphone où rien n'est choisi prend l'Uravi du compte.

**Avant le premier ami** : la page de confidentialité est écrite (`docs/textes/confidentialite.md`), l'utilisateur doit la valider et donner le nom du responsable et le mail du jeu. Le journal des connexions, qui garde le mail, reste comme il est (décision de l'utilisateur, 17:09 UTC : « Pas grave le journal, je veux juste la suite ») : la page le dit déjà. Encore ouverte : la copie de la base, qui n'existe pas encore. La page ne la promet pas, et dit que Claude, l'IA qui administre, peut lire la base. À voir avec l'utilisateur : le réglage « améliorer Claude » et le type de compte (personnel ou professionnel). L'utilisateur peut essayer Google seul avant ; aucun ami. Pas dessiné : « Se déconnecter ».

**On sait que ça passe** : un faux temps plausible (15 s) peut entrer dans « Monde » ; on l'efface, on ne l'empêche pas. La date n'est montrée que pour ses propres records. Un ancien record garde un rond vide à la place de l'Uravi.

## Ensuite, avec lui
- **Chargement** (M201, 30/12) : pas plus long en v26 qu'en v24 pour un invité, 13,5 s contre 13,4 s cache vide, 5,3 s contre 5,1 s cache plein, sur son PC, réseau freiné. Un joueur connecté attend autant qu'un invité (M202 : 5,9 s contre 5,8 s, cache plein). Les 40 s vues par l'administrateur ne se retrouvent pas ; *pas mesuré* : un téléphone, une fenêtre cachée. Petit défaut gardé pour plus tard : un haut fait gagné sur un autre téléphone fait revenir l'écran de chargement 0,5 s, une seule fois, si la base répond lentement.
- **120 images par seconde** : étude rendue (`docs/developpeur/performance.md`), cinq décisions attendent son oui. *Supposé* : Chrome limite la page à 60 dès que le doigt ne glisse plus. Premier pas : une page de cinq secondes à ouvrir sur son pliant.
- **Étape 2 : le jeu le plus beau possible**, avec un premier niveau « un peu fun, un peu intriguant » ; un choix se fait alors pour la beauté. **Étape 3 : optimiser au maximum**, sans enlaidir. Le niveau 2 attend.
- **À faire avec le deuxième niveau**, pas avant (noté à la demande de l'utilisateur, 30/12, 19:17 UTC) : la carte et le dessin d'un deuxième îlot ; le retour sur le bon îlot ; un chemin dessiné propre à chaque niveau ; la version du tracé dans le fichier du niveau.
- **La course en direct et le versus** attendent : « focus-toi sur ce que je t'ai dit au début ».
- La planche de la charte et la police : ses réponses sont dans l'histoire.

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
| `res://interface/carte_niveau.tscn` | artiste | `show_level(name, times)`, chaque temps = `{time_s, day, ball}`, sans `ball` pour un ancien, `close()`, signal `play_pressed` |
| `res://art/ile_vivante.tscn` | artiste | remplace `ile.tscn` en v10 ; `density`, `bake_ground(level)` |
| `res://art/arrivee.tscn` | artiste | le mât : pied à l'origine, rayon 0,25 m, 8 m de haut ; `celebrate()` ; le contact est fait par le développeur |
| `res://art/ile.tscn` | artiste | l'île et son décor, autour du chemin, mêmes coordonnées que le niveau ; chargé s'il existe ; aucun contact |
| `jeu/niveaux/tutoriel.*` | niveaux | le parcours, au format de `docs/developpeur/niveaux.md` |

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
Ligne d'arrivée, damier, porte, coupe, barrières rayées, chevrons, flèches, fanions. Deuxième niveau (pas demandé pour l'instant), scores sur l'accueil, ponton, bateau, réglages de conduite, dessin des relais, sons nouveaux, tonneaux à pousser, grand cylindre penché, boîte à 16 m de haut. Boutique, monnaie, publicité : jamais dans cette étape. (Le compte était coupé ; l'utilisateur l'a demandé puis validé le 30/12.)
