# Comptes, amis, records avec Supabase : étude (M172 à M179, 30/12/2026)

Réponse à tes mots du 30/12 (`docs/chef/comptes_amis.md`). **Validé par toi le 30/12, tables appliquées le même jour** ; le code suit, étape par étape (`PLAN.md`). La course en direct est gardée tout en bas, « En attente ».

**Déjà décidé par toi** : Supabase, avec ton projet « Uraviton », gratuit, vide, en Irlande ; on joue **avec Google ou en invité** ; amis et « monde » demandent Google, seule connexion possible ; un pseudo choisi à la première connexion, jamais le nom Google ni le mail ; l'adresse `https://uraviton.guillian.net/`, sans ta clé, et un compte Google fait pour le jeu ; une case « 15 ans ou plus, ou un parent est d'accord ».

## En dix lignes
1. **C'est faisable, sans rien payer au départ.** Google sert à se connecter, Supabase garde comptes, amis et records.
2. La première fois : « Continuer avec Google » et un pseudo, ou jouer en invité. **L'invité joue et voit ses records.** Toucher « amis » ou « monde » lui propose Google ; s'il se connecte, il garde sa progression.
3. Les autres voient ton pseudo, ton Uravi et ton record, rien d'autre.
4. Chacun a un code ami de six signes. Tu tapes celui d'un ami : vous êtes amis tous les deux, tout de suite.
5. **Aucune demande ne donne la liste des joueurs, ni celle des codes.** On voit ses amis et, dans « monde », le premier, celui juste devant soi, et soi. Un curieux peut lire plus de pseudos : voir les parties 1 et 2.
6. La carte du niveau a trois listes : mes records, mes amis, monde. Une ligne : Uravi, pseudo, temps. La date, seulement pour ses propres records.
7. Un faux temps possible, comme 15 s, passera dans « monde ». On refuse l'impossible, tu effaces le reste.
8. « Supprimer mon compte » efface tout de suite le compte et la progression. Le mail reste dans le journal des connexions de Supabase, pas encore coupé.
9. **Deux pièges de l'offre gratuite** : une pause après 7 jours presque sans usage, et aucune copie promise. **Aujourd'hui, il n'y a encore aucune copie** (partie 5).
10. Les tables sont écrites et essayées ici avec de faux joueurs, pas encore chez Supabase.

## Ce qui attend ton oui
**1. Une question : où garder ce que fait un invité ?**

| | Dans son téléphone (**notre conseil**) | Un compte invité dans Supabase |
|---|---|---|
| Il change de téléphone ou vide son navigateur | il perd tout. Un iPhone le vide seul après 7 jours sans jouer | **pareil** : rien ne permet de le reconnaître (lu) |
| Ce qu'on garde sur lui | rien chez nous ; pas de case « 15 ans » pour lui | un numéro, ses temps, ses hauts faits : page de confidentialité, suppression et sans doute la case, dès la première partie |
| Ce que ça coûte | rien | des faux comptes faciles, 30 par heure et par adresse Internet (lu), à effacer nous-mêmes ; chacun compte sans doute dans les 50 000 joueurs gratuits |
| Un versus un jour | sur le même téléphone, rien à ajouter ; à distance, il faudra lui donner un numéro ce jour-là | il a déjà ce numéro ; tout le reste du versus est à faire |

Le téléphone, tant que le versus n'existe pas : un compte invité ne protège pas mieux sa progression, et on pourra l'ajouter plus tard sans rien perdre. Si tu préfères Supabase, les tables changent un peu : telles quelles, elles donneraient à l'invité les amis et « monde ».

**2. Les tables** : ce qu'on garde, et qui lit quoi (partie 1 juste dessous). Après ton oui, l'administrateur les applique.

**3. Nos choix, sauf si tu dis non**

| Sujet | Ce qu'on fera |
|---|---|
| Se connecter | à l'ouverture, sur une page courte avant le chargement ; ou plus tard, depuis l'île, jamais pendant une partie |
| Invité ou Google | demandé une seule fois ; ensuite, le jeu s'ouvre droit sur l'île |
| Ton pseudo | 3 à 12 lettres ou chiffres, sans espace, modifiable ; un seul joueur par pseudo |
| Ton code ami | six signes, sans voyelles, pour qu'aucun code ne forme un mot |
| Ajouter un ami | tout de suite, des deux côtés, sans attendre qu'il accepte ; avec « Retirer » ; 100 amis au plus |
| « Mes amis » et « monde » | trois lignes : le premier, celui juste devant toi, toi. Si tu es dans les trois premiers : 1, 2, 3 |
| La date d'un record | seulement pour les tiens |
| Si le réseau coupe | on joue, avec ou sans compte ; le temps d'un compte part plus tard |
| La progression déjà dans le téléphone | réunie au premier compte ouvert dessus, une seule fois |
| Les faux temps | on refuse l'impossible, tu effaces le reste, et jamais de prix à gagner |
| L'Uravi de tes anciens records | un rond vide : le jeu ne l'a pas noté, on n'invente pas |
| Les parties des joueurs | pas enregistrées, à la différence des tiennes |
| La copie de la base | **aucune aujourd'hui**. Prévu : l'administrateur, chaque semaine, par une tâche automatique. Sans copie, une base perdue ou effacée par erreur ne revient pas |
| Un compte qui ne sert plus | effacé après deux ans sans jouer, dans l'année qui suit ; arrêté avant le pseudo, effacé après 30 jours, une fois par mois (`3_sans_pseudo.sql`, à lancer par l'administrateur) |

## 1. Les tables, et qui lit quoi
**Trois règles pour toutes :**
- **Sans être connecté, donc en invité, on ne lit rien et on n'écrit rien.**
- **Le jeu n'écrit jamais dans une table, même dans ses propres lignes.** Il demande (« ajoute ce temps ») ; la base vérifie, puis écrit elle-même.
- **On ne peut rien demander au nom d'un autre.** La base sait qui parle grâce à la connexion, le jeu ne le dit pas.

| Table | Ce qu'elle garde | Qui la lit | Ce que la règle interdit |
|---|---|---|---|
| **Joueurs** (`players`) | pseudo, Uravi choisi, dernier jour vu, « caché » ou non | moi ; mes amis lisent mon pseudo et mon Uravi | lire un joueur qui n'est pas mon ami ; prendre un pseudo déjà pris |
| **Codes amis** (`friend_codes`) | un code par joueur | moi, le mien seulement | lire le code d'un autre, même d'un ami |
| **Amitiés** (`friendships`) | une ligne pour deux amis | les deux amis | voir qui est ami avec qui chez les autres ; se déclarer ami sans avoir le code |
| **Records** (`records`) | mes trois meilleurs temps par niveau, leur Uravi, leur date | moi | lire les 2e et 3e temps d'un autre ; changer ou effacer un temps |
| **Hauts faits** (`player_feats`) | ceux que j'ai, où et quand | moi | voir ceux d'un autre |
| **Essais** (`tries`, cachée) | combien de fois j'ai envoyé quelque chose récemment | personne | remettre son compteur à zéro |
| **Parcours, hauts faits du jeu** (`courses`, `feats`, cachées) | le temps le plus court accepté, l'Uravi que donne chaque haut fait | personne | ajouter un niveau ou un Uravi depuis le jeu |

**Les listes « mes amis » et « monde »** passent par une seule demande, qui rend : place, pseudo, Uravi, meilleur temps, et la date sur ma ligne seulement. La carte montre trois lignes. La base, elle, donne au jeu tous mes amis, ou dans « monde » les 50 premiers, et si je suis plus loin, celui juste devant moi et moi. **Un curieux peut donc lire les 50 premiers.**

L'administrateur et toi pouvez tout lire dans Supabase, y compris le mail, le nom et la photo que Google donne à Supabase. Le jeu ne les montre pas et ne s'en sert pas. On ne garde ni âge, ni téléphone, ni trajets, ni qui est connecté.

- **Pseudo** : 3 à 12 lettres ou chiffres, un seul joueur par pseudo. Un pseudo grossier se change à la main.
- **Si le parcours change** : chaque temps garde le numéro du parcours. Sinon, un raccourci corrigé laisserait des records imbattables.
- Le jeu demande les listes sur l'île ou au chargement, jamais pendant qu'on roule ; les images d'Uravi sont déjà prêtes.

## 2. Ajouter un ami, sans pouvoir fouiller
Le jeu envoie le code tapé ; la base répond un seul mot : ajouté, déjà ami, inconnu, c'est le tien, liste pleine, trop d'essais.

- **Pas de liste** : aucune demande ne donne tous les joueurs, ni un seul code. Il faut le code exact.
- **Pas de devinette** : 10 essais par heure et par compte. Il y a 387 millions de codes. Avec 1 000 joueurs, un compte qui essaie sans arrêt mettrait en moyenne plus de quatre ans à tomber sur quelqu'un (calculé). Il aurait alors un pseudo et un record, rien d'autre.
- **Le code** : six signes parmi 27, des chiffres et des consonnes. Ni voyelle ni Y, pour qu'aucun code ne forme un mot ; ni 0, 1 et L, qui se confondent.
- **Un ami retiré peut revenir** s'il a gardé ton code. « Nouveau code » l'empêche : l'ancien ne marche plus, tes autres amis restent.
- **Ce qu'on peut savoir quand même** : qu'un pseudo existe, en essayant de le prendre. Et, avec de faux temps de plus en plus courts, on remonte « monde » un joueur à la fois : 180 par heure et par compte au plus (calculé), pseudo, Uravi et record. Jamais un code, un mail ou une date.

## 3. Un record : ce qui est vérifié, ce qui passe
**Le risque** : le temps est calculé par le téléphone. On ne peut pas prouver qu'il est vrai.

| La base refuse | Exemple |
|---|---|
| un temps impossible | moins de **7 s** au jardin : en ligne droite, à la vitesse la plus haute, il faut 7,4 s (calculé) |
| un temps de plus d'une heure, un niveau, un parcours ou un Uravi qui n'existe pas | niveau 9 |
| une date d'avant le jeu, ou après demain | 1er janvier 2020 |
| plus de 30 envois en 10 minutes | quelqu'un qui noie la liste |
| un temps moins bon que mes trois meilleurs | pas gardé, sans message |

Le même temps envoyé deux fois compte une fois : le téléphone peut réessayer sans risque.

**Ce qui passe quand même**, de la part de quelqu'un qui s'y connaît :
- **un faux « 15 s », sans avoir joué** ;
- un haut fait pas gagné, et l'Uravi qui va avec ; un record affiché avec un Uravi qu'il n'a pas ;
- une fausse date, entre le 29 décembre 2026 et demain ;
- recommencer avec un autre compte Google.

**Ce que tu peux faire**, dans Supabase : effacer la ligne du temps, ou cocher « caché » (`hidden`) chez le joueur. Il disparaît alors de « monde », même avec un nouveau temps, et reste visible pour ses amis. Un nouveau compte repart à zéro. « Mes amis » reste la liste sûre : tu connais les gens.

**Plus tard, si la triche arrive** : garder le trajet des dix premiers, pour le regarder (39 à 75 Ko par partie, mesuré).

## 4. Supprimer son compte
- Un bouton et une confirmation. Partent tout de suite : le compte chez Supabase (mail, nom, photo), pseudo, code, temps, hauts faits, amitiés des deux côtés. Le téléphone efface aussi sa copie, sinon elle recréerait tout.
- **On ne peut supprimer que soi.** Une connexion encore ouverte sur un autre téléphone ne peut plus rien lire ni recréer (essayé ici).
- **Restent après** : le journal des connexions de Supabase, avec le mail, tant que tu n'as pas dit oui pour le couper et le vider ; les journaux techniques, un jour ; ce que Claude a déjà lu en administrant. La page de confidentialité (`docs/textes/confidentialite.md`) le dit.
- **Aucune copie de secours aujourd'hui**, donc rien n'y reste. Quand il y en aura : gardées un mois au plus, et si on en remet une en place, les comptes supprimés depuis reviennent, il faut les effacer de nouveau. La page changera ce jour-là.
- **Aucune clé secrète n'est nécessaire** : c'est la base qui efface, pas un programme de plus.
- Un parent peut écrire au mail du jeu : tu effaces le joueur dans « Authentication », « Users », et les mêmes choses partent.
- **Durée** : jusqu'à la suppression, ou deux ans sans jouer (effacé dans l'année qui suit). Celui qui s'arrête avant le pseudo a déjà un compte, avec son mail : effacé après 30 jours, quand l'administrateur lance `3_sans_pseudo.sql`, une fois par mois.
- Ce bouton existe avant le premier joueur.

## 5. Les deux pièges de l'offre gratuite
| | La pause | La copie |
|---|---|---|
| **Le problème** | après 7 jours presque sans usage, Supabase met le projet en pause. On joue encore, mais **personne ne peut se connecter**, « amis » et « monde » sont vides, aucun record ne part | l'offre gratuite n'en promet aucune. Base effacée par erreur = tout perdu |
| **Ce qu'on fait** (la copie : prévu, **pas encore fait**) | notre serveur pose une petite question à la base quelques fois par jour. D'après leur page, cela suffit d'habitude | une copie par semaine, gardée un mois, hors de Supabase |
| **Qui** | **l'administrateur**, une fois, pour installer la tâche | **l'administrateur**. Il faut le mot de passe de la base : il le tient de toi, jamais par nous |
| **Si ça arrive quand même** | Supabase envoie un mail environ une semaine avant. **Toi** : ouvre le projet, « Resume project ». Rien n'est perdu ; possible pendant un an | aujourd'hui, tout est perdu, sauf ce que chaque téléphone garde. Avec la copie, l'administrateur remet la dernière : on perd au pire une semaine, que chaque téléphone a encore en partie |

**La copie contiendra les mails des joueurs** : elle ira dans un dossier fermé, que nos postes d'IA ne peuvent pas lire, jamais dans la base du jeu, qui est publique. Il faut essayer une fois de la remettre, avant le premier joueur.

## 6. Jouer en invité, ou se connecter
**À la première ouverture.** Une page courte : une image, une phrase sur le jeu, « Continuer avec Google » avec la case « 15 ans ou plus, ou un parent est d'accord », jouer en invité, un lien « Confidentialité ». Avec Google : une petite fenêtre, le pseudo, puis le jeu se charge, une seule fois. En invité : il se charge tout de suite. C'est un appui de plus qu'aujourd'hui, la première fois.

**Plus tard, depuis l'île.** L'invité touche les petites boules, « amis » ou « monde » : une invitation courte, la case, le bouton Google. **Depuis l'adresse publique, Google s'ouvre dans une petite fenêtre et le jeu reste là** (M181, essayé avec un faux Google). Depuis ton lien avec clé, la page passe par `/` et le jeu se recharge au retour, environ 7 s jusqu'à l'île (mesuré ici, pas sur un téléphone). Donc :
- jamais pendant une partie : elle serait perdue ;
- avant de partir, le jeu attend que la progression soit bien écrite dans le téléphone ;
- au retour, le pseudo d'abord, puis l'île s'ouvre sur ce qu'il voulait voir ;
- s'il renonce chez Google, il reste invité et n'a rien perdu.

| Ce qui arrive | Ce que voit le joueur |
|---|---|
| Pas de réseau en ouvrant la page | rien ne s'ouvre, comme aujourd'hui |
| Supabase ne répond pas ou est en pause | il joue, invité ou déjà connecté, avec « mes records ». Pour se connecter, ou voir « amis » et « monde » : « Réessaie dans un moment » |
| Le réseau coupe en pleine partie | rien ne change ; le temps d'un compte attend dans le téléphone et part au retour |
| iPhone, 7 jours sans jouer | Safari a tout effacé. Avec un compte, il se reconnecte et retrouve tout, sauf un temps jamais parti. **Un invité a tout perdu** |
| Lien ouvert dans une application (Instagram, Messenger...) | Google peut refuser : la page dit « Ouvre-moi dans ton navigateur ». En invité, on joue, mais la progression reste sans doute dans cette application |

## 7. La progression réunie au compte
- À la première connexion, invité ou non avant : les trois meilleurs temps des deux côtés, tous les hauts faits, les Uravi qu'ils donnent, l'Uravi choisi.
- **Une seule fois, et pour le premier compte.** Si un ami se connecte ensuite sur ton téléphone, il ne reçoit pas tes records. Mais deux invités sur un même téléphone partagent la même progression, et le premier qui se connecte la prend.
- Le téléphone garde sa copie, et l'original n'est effacé qu'une fois le compte relu et complet.
- Tes deux téléphones se réunissent dans le même compte, chacun à sa première connexion.
- **À faire tôt** : le jeu note le temps et le jour, pas l'Uravi. Tant que ce n'est pas ajouté, chaque nouveau record aura aussi un rond vide.

## 8. L'adresse sans ta clé
- `https://uraviton.guillian.net/` : la page de connexion et le jeu, sans barre d'avis et sans enregistrement. Ton lien avec clé reste pour toi et nous. **Ne l'envoie à personne.**
- **Pourquoi la même adresse** : le navigateur range la progression par site, pas par page. Essayé : écrite sous `/j/clé/`, elle se relit depuis `/` ; depuis un autre sous-domaine, il n'y a rien.
- Google et Supabase ne connaîtront que l'adresse publique, jamais ta clé. Depuis ton lien, la connexion se fait sur `/`, puis la page revient en arrière, chez toi. Comment : `docs/developpeur/page/CONTRAT.md`.
- `/` est dans `serveur/`, tenu par l'administrateur.

## 9. Confidentialité et moins de 15 ans
Je ne suis pas juriste : voici ce que disent les pages lues.

- **La page de confidentialité** dit : qui tu es et comment te joindre, ce qu'on garde et pourquoi, que le compte sert aux amis et à « monde », pas à jouer, que la progression d'un invité reste dans son téléphone, qui le reçoit (Google et Supabase), où c'est gardé, combien de temps, les droits de chacun, et qu'on peut se plaindre à la CNIL. Nous l'écrivons, tu la valides. Il y faut ton nom : c'est toi le responsable.
- **L'Irlande** : c'est l'Union européenne, mêmes règles qu'à Paris. La page dira « gardé en Irlande », et que Supabase peut traiter ailleurs ses journaux techniques et ses demandes d'aide, avec les clauses types européennes. Pour Google, à lire en écrivant la page.
- **Moins de 15 ans** : la CNIL trouve cohérent qu'un jeune ouvre seul un compte de jeu à partir de 15 ans, si l'information est claire et si un parent peut le faire supprimer ; avant, il faut l'accord d'un parent. En France, Google demande aussi 15 ans, sauf compte géré par un parent. D'où la case, avec Google seulement ; elle ne prouve rien, et ne garde aucun âge.

## 10. Ce qui reste à faire
Le projet Supabase est créé, en Irlande (`eu-west-1`), vide et en marche : rien à y refaire.

Les noms de boutons peuvent avoir un peu changé. **Rien de payant : si on te demande une carte, arrête-toi et dis-le nous.**

**Toi seul**
| | Quoi |
|---|---|
| 1 | Un compte Google pour le jeu, avec la double vérification |
| 2 | Dans Supabase, « Authentication », fournisseur Google : copier l'adresse de retour, `https://….supabase.co/auth/v1/callback`, et laisser la page ouverte |
| 3 | Sur console.cloud.google.com, avec le compte du jeu : un projet `Uraviton`, puis « Google Auth Platform ». Nom : Uraviton. Mail d'aide : celui du jeu. Public : **External** |
| 4 | Accès aux données : seulement `openid`, mail et profil. Rien d'autre, sinon Google demande un long contrôle |
| 5 | « Clients », nouveau client, **Web application**. Origine JavaScript : `https://uraviton.guillian.net`. Adresse de retour : celle copiée en 2 |
| 6 | Google donne un **identifiant** et un **secret** : les coller dans la page Supabase laissée ouverte, activer, enregistrer. Depuis M181, le jeu ne se sert ni du secret ni de l'adresse de retour |
| 7 | Dans Supabase : couper la connexion par mail, laisser coupées celles par téléphone et **anonyme** (sinon un invité aurait les droits d'un compte) ; « URL Configuration », Site URL et Redirect URL : `https://uraviton.guillian.net/` |
| 8 | Plus tard, quand la page de confidentialité est en ligne : donner à Google son adresse et celle du jeu, puis **« In production »** |
| 9 | Plus tard, si tu veux : faire vérifier le nom. Sans cela, Google montre l'adresse de Supabase au lieu de « Uraviton ». Il faut prouver que le domaine est à toi |

**Les autres, après ton oui**
| Quoi | Qui |
|---|---|
| Appliquer les tables, puis lancer l'essai (`docs/developpeur/supabase/LISEZMOI.md`) | administrateur |
| Ensuite, la tâche contre la pause, la copie, et l'essai de la remettre | administrateur |
| L'adresse publique | administrateur |
| Écrire la page de confidentialité ; tu la valides | nous |

| Ce que le jeu utilisera | Ce que tu gardes, même si un poste te le demande |
|---|---|
| l'adresse du projet, `https://….supabase.co` | le **secret** Google : seulement dans Supabase |
| la clé **publishable**, `sb_publishable_…` | la clé **secret**, `sb_secret_…`, et `service_role` : nous ne nous en servons pas |
| | le mot de passe de la base, les mots de passe des comptes |

La clé « publishable » est faite pour être vue dans une page web : ce sont les règles des tables qui protègent. L'administrateur la met dans les réglages du serveur, pas dans la base du jeu.

## Les étapes de code, dans l'ordre
Rien ne commence sans ton oui. Chaque étape s'essaie sur tes deux téléphones avant la suivante.
1. **Noter l'Uravi avec chaque temps** dans le téléphone. Ne dépend de rien.
2. **Les tables appliquées** et essayées chez Supabase (administrateur) : fait le 30/12.
3. **L'adresse publique** et la page de confidentialité (administrateur, textes).
4. **Invité ou Google, pseudo, suppression du compte**, dans la page autour du jeu.
5. **Progression réunie**, temps envoyés, temps en attente quand le réseau manque.
6. **La carte du niveau** : mes records, mes amis, monde.
7. **Les amis sur l'île** : mon code, ajouter, la liste, retirer, nouveau code.
8. **Ouvrir à tes amis.**

Les écrans suivent les croquis de ux, une fois validés (`docs/ux/comptes_amis.md`).

## D'où ça vient
**Lu**
- Supabase gratuit : 50 000 joueurs par mois, 500 Mo, 5 Go envoyés, 2 projets ; ensuite 25 $ par mois ([prix](https://supabase.com/pricing)).
- Pause après 7 jours de faible usage, mail environ une semaine avant, un an pour relancer, données gardées ; quelques demandes par jour à la base suffisent d'habitude ([pause](https://supabase.com/docs/guides/platform/free-project-pausing)).
- Copies de chaque jour : offres payantes seulement ; aux projets gratuits d'en faire eux-mêmes ([copies](https://supabase.com/docs/guides/platform/backups), [comment](https://supabase.com/docs/guides/platform/migrating-within-supabase/backup-restore)). `eu-west-1` est l'Irlande ([régions](https://supabase.com/docs/guides/platform/regions)). Ce qui peut être traité ailleurs : [contrat](https://supabase.com/legal/dpa), articles 6.1 et 12.
- Clés : la « publishable » peut être vue, la « secret » jamais ([clés](https://supabase.com/docs/guides/api/api-keys)). Table fermée tant qu'aucune règle ne l'ouvre ([règles](https://supabase.com/docs/guides/database/postgres/row-level-security)) ; fonction nouvelle ouverte à tous tant qu'on ne la ferme pas ([protection](https://supabase.com/docs/guides/api/securing-your-api), [fonctions](https://supabase.com/docs/guides/database/functions)).
- Connexion Google par Supabase ([guide](https://supabase.com/docs/guides/auth/social-login/auth-google)), adresses de retour exactes ([retour](https://supabase.com/docs/guides/auth/redirect-urls)), connexion sans date de fin ([sessions](https://supabase.com/docs/guides/auth/sessions)).
- Compte invité : perdu si on change d'appareil ou vide le navigateur, mêmes droits de base qu'un vrai compte, 30 créations par heure et par adresse, jamais effacé tout seul ([invités](https://supabase.com/docs/guides/auth/auth-anonymous)).
- Compte supprimé : tout ce qui y est lié peut partir avec lui, mais une connexion ouverte reste valable jusqu'à la fin de son jeton ([comptes](https://supabase.com/docs/guides/auth/managing-user-data)).
- Google : pas de connexion dans la page intégrée d'une application ([erreurs](https://developers.google.com/identity/protocols/oauth2/web-server)). Page d'accueil qui décrit le jeu, nom visible après vérification ([marque](https://support.google.com/cloud/answer/15549049)). « En test » : 100 personnes, limite levée si on ne demande que nom, mail et profil ([public](https://support.google.com/cloud/answer/15549945)).
- 15 ans : [accord d'un parent](https://www.cnil.fr/fr/node/319), [compte ouvert seul](https://www.cnil.fr/fr/recommandation-1-encadrer-la-capacite-dagir-des-mineurs-en-ligne), [âge chez Google](https://support.google.com/accounts/answer/1350409?hl=fr). [Ce que la page doit dire](https://www.cnil.fr/fr/conformite-rgpd-information-des-personnes-et-transparence).
- Safari efface tout après 7 jours sans toucher au site, sauf si le jeu est sur l'écran d'accueil ([WebKit](https://webkit.org/tracking-prevention/)).
- Dans notre code : `/` ne répond rien (`serveur/site/site.py`) ; un temps gardé = secondes et jour, sans Uravi (`jeu/regles/memoire.gd`).

**Mesuré**
- **Les tables et leurs règles : 84 vérifications sur 84**, avec trois faux joueurs, sur une base PostgreSQL 18 d'ici et une imitation de ce que Supabase met autour : `sh espace/developpeur/sondes/supabase/essai.sh DOSSIER_NEUF`. Une règle cassée exprès, l'essai le voit.
- **Un invité n'a droit qu'à la petite question contre la pause** : les 9 autres demandes et 4 écritures directes, toutes refusées, avec les tables telles quelles. Un compte invité de Supabase, lui, prend un pseudo et entre dans « monde » : même commande, suivie de `espace/developpeur/sondes/supabase/invite.sql`.
- L'île revient en 6,6 à 7,4 s (v22, M170), dans un navigateur sans carte graphique.
- Avec 10 000 faux joueurs et 30 000 temps, au même endroit : la liste « monde » en 0,04 s et moins de 5 Ko pour le 3 322e ; la base entière 16 Mo (M174).
- La page de connexion de Google refuse de s'ouvrir dans un cadre (M167) : le bouton va dans la page autour du jeu.
- Progression relue depuis une autre page du même site, absente depuis un autre sous-domaine : `python espace/developpeur/sondes/meme_adresse.py`, dans Chromium, avec de petites pages à la place du jeu.
- Jardin : 264 m en ligne droite du départ au mât, vitesse la plus haute vue 35,5 m/s, ton record 18,12 s.

**Supposé, à vérifier**
- Qu'un compte invité compte dans les 50 000 : dit sur leur forum, pas dans leur page de prix. Que le jeu ne se retélécharge pas au retour de Google. Que rien d'autre ne soit exigé pour un invité gardé dans son téléphone.
- **Que les tables marchent pareil chez Supabase** : pas essayé là-bas. Surtout la suppression du compte par la base : des développeurs le font, je n'ai pas trouvé de page officielle qui le promet. L'essai de l'administrateur le dira.
- Qu'une petite question de notre serveur compte bien comme un usage contre la pause.
- Que la copie contienne aussi les comptes, pas seulement nos tables : l'essai de la remettre le dira.
- Le retour de Google sur iPhone et dans ton pliant. Quelles applications ouvrent les liens dans leur propre page.
- Que Google vérifie le nom alors que l'adresse de retour est chez Supabase, un domaine qui n'est pas à toi. Sinon le jeu marche, avec l'adresse Supabase affichée.
- Qu'on ne puisse pas empêcher Supabase de garder le mail Google : pas trouvé comment.
- La case des 15 ans : aucune page lue ne dit qu'elle suffit.

---

# En attente : jouer ensemble en direct (étude M167)
Tu as dit « je sais pas encore trop » : personne n'y travaille. L'essai du 31 décembre attend aussi. L'essentiel est gardé ici ; les détails, les coûts et les étapes d'alors sont dans l'ancienne version (565779c).

**À décider ce jour-là**, avec le conseil d'alors : à quoi on joue (course ensemble), combien au début (quatre), par où passent les positions (notre programme sur ton serveur). Les comptes, le pseudo et la liste d'amis serviront aussi à s'inviter.

### Les façons de jouer
**A. La course ensemble.** On ouvre une salle, on envoie le lien, on voit qui est là. « 3, 2, 1 », tout le monde part. Les autres Uravi sont transparents, avec leur nom. À la fin, le classement et « Rejouer » pour tous.
- Deux à quatre joueurs, huit plus tard. Le chrono part au signal, pas à la première poussée.
- Quelqu'un coupe : son Uravi s'efface, les autres continuent. En retard : on attend la course suivante.

**B. Les billes qui se cognent.** La plus risquée : à cause du délai, les deux téléphones ne voient pas le choc au même endroit, et il change ta conduite. À n'essayer qu'à part, plus tard.

**C. Chacun son tour.** On se passe le même téléphone, de deux à huit ; le jeu garde le classement de la soirée. Aucun réseau après le chargement. Plus tard, par lien : « bats mon temps ».

**D. La course avec coups bas.** A, plus des objets à ramasser qui gênent les autres, dans l'esprit de [Super Battle Golf](https://store.steampowered.com/app/4069520/Super_Battle_Golf/). Se construit sur A sans rien jeter.

**Se rejoindre** : « Inviter » partage un lien avec le code de la salle.

### La technique
#### Par où passent les positions
| | Notre programme (WebSocket, dans Docker) | Supabase Realtime, gratuit | De téléphone à téléphone (WebRTC) |
|---|---|---|---|
| Limite | celle du serveur ; huit joueurs ne sont rien pour lui (supposé) | 200 connexions et **100 messages par seconde**, toutes salles réunies ([lu](https://supabase.com/docs/guides/realtime/limits)) ; 2 millions par mois ([lu](https://supabase.com/docs/guides/realtime/pricing)) | aucune entre téléphones |
| Faiblesse | un paquet perdu retarde les suivants ([lu](https://docs.godotengine.org/en/stable/tutorials/networking/webrtc.html)) | la même, et la limite est vite atteinte | 22 % des appels avaient besoin du relais ([lu](https://webrtchacks.com/usage-stats/), 2015-2016 ; rien de récent trouvé) |

**Supabase compte chaque message envoyé, plus un par personne qui le reçoit** ([lu](https://supabase.com/docs/guides/platform/manage-your-usage/realtime-messages)) : à quatre et 5 positions par seconde, 80 messages par seconde, et les 2 millions partent en 7 h de jeu par mois (calculé). Un dépannage pour une salle, pas une base.

Le WebRTC est le plus rapide sur un mauvais réseau, mais il demande deux programmes. À garder pour B.

#### Le délai
Mesuré sur tes parties enregistrées (v12 à v19), avec `python espace/developpeur2/fantomes.py` :

| | Moitié des cas | 95 cas sur 100 | Au pire |
|---|---|---|---|
| Ta vitesse en roulant | 11,5 m/s | 26,8 m/s | 35,5 m/s |
| Bille dessinée **un peu en retard**, 5 positions par seconde : écart avec son vrai trajet | 7 cm | 20 cm | 1,4 m |
| Bille **devinée** 0,2 s en avance : écart | 38 cm | 1,1 m | 7 m |

- **5 positions par seconde suffisent** pour un joli mouvement, si on dessine les autres un peu en retard. Deviner les ferait passer à travers les murs.
- Prix du retard : avec environ 0,3 s en tout (supposé), l'autre est en vérité 3,5 m plus loin que ce que tu vois, 8 m quand il va vite (calculé). **Sans choc, cela ne gêne pas** ; avec des chocs, c'est ce qui rend B difficile.

#### Qui a raison, et la triche
- Chaque téléphone a raison pour sa propre bille et son propre temps. Le classement se fait sur les temps, pas sur ce qu'on voit : le délai n'avantage personne.
- Un tricheur peut envoyer un faux temps. Entre amis, on l'accepte.

### Ce qu'on ne sait pas
- Le vrai délai entre deux téléphones, chez toi et en 4G, et le jeu à plusieurs dans Safari.
- Combien de salles notre programme tient, et le coût de trois Uravi de plus à l'écran.
- Si c'est amusant : toi seul le diras.
