# Comptes, amis, records : étude (M172 et M173, 30/12/2026)

Réponse à tes mots du 30/12 (`docs/chef/comptes_amis.md`). Rien n'est codé, rien n'est créé : tu valides d'abord. La course en direct est gardée tout en bas, « En attente ».

## En dix lignes
1. **C'est faisable, sans rien payer au départ.** Google sert à se connecter ; comptes, amis et records sont gardés sur un serveur.
2. **Lequel ? Mon conseil : le tien**, avec un petit programme à nous. L'autre façon est Supabase (« Où garder les comptes », juste après les choix).
3. La première fois : « Continuer avec Google », un pseudo, et on joue. Ensuite, le jeu s'ouvre comme aujourd'hui.
4. **Les autres voient ton pseudo, jamais ton nom Google ni ton mail.**
5. Chacun a un code ami de six signes. Tu tapes celui d'un ami : vous êtes amis tous les deux, tout de suite.
6. La carte du niveau a trois listes : mes records, mes amis, monde. Une ligne : Uravi, pseudo, temps, date.
7. Le réseau coupe en pleine partie : on continue, le temps part plus tard.
8. **Tes records et tes hauts faits sont gardés**, si le jeu reste sur le même site. N'envoie pas ton lien actuel : il contient ta clé.
9. Un tricheur pourra mettre un faux temps dans « monde ». On refuse l'impossible, tu effaces le reste.
10. Toi seul peux créer l'accès Google : la liste est plus bas, pas à pas.

## Cinq questions pour toi
| | Question | Choix | Mon conseil |
|---|---|---|---|
| **1** | Où garder comptes, amis et records ? | a) Supabase, ton idée du début ; b) notre programme, sur ton serveur | **b**, si l'administrateur accepte de l'installer et d'en garder une copie ailleurs. Sinon **a** |
| **2** | Que voient les autres joueurs de toi ? | pseudo, Uravi, record et date ; la même chose avec le nom Google | **le pseudo**, choisi à la première connexion, modifiable |
| **3** | Se connecter avec quoi ? | Google seul ; Google et mail | **Google seul**. Le mail demande un service d'envoi en plus. Sans compte Google, on ne jouera pas |
| **4** | Que voit-on de toi, le créateur ? | l'adresse `uraviton.guillian.net` et un mail fait pour le jeu ; un nouveau nom de site, payant ; ton propre mail | **l'adresse actuelle et un mail fait pour le jeu**. L'adresse est gratuite et garde ta progression, mais on y lit « guillian ». Google montre le mail à tous. Ton nom sera sur la page de confidentialité |
| **5** | Les moins de 15 ans ? | une case « 15 ans ou plus, ou un parent est d'accord » ; interdit ; rien | **la case**, sans demander l'âge |

### Nos choix, sauf si tu dis non
| Sujet | Ce qu'on fera |
|---|---|
| Ajouter un ami | tout de suite, des deux côtés, sans attendre qu'il accepte ; avec « Retirer » |
| Sans réseau | on joue si on s'est déjà connecté sur ce téléphone ; le temps part plus tard |
| Ta progression actuelle | réunie au premier compte ouvert sur le téléphone, une seule fois |
| Les faux temps | on refuse l'impossible, tu effaces le reste, et jamais de prix à gagner |
| L'Uravi de tes anciens records | un rond vide : le jeu ne l'a pas noté, on n'invente pas |
| Les parties des joueurs | pas enregistrées, à la différence des tiennes |

## Où garder les comptes : deux façons
Pour le joueur, tout est pareil : même bouton Google, mêmes écrans, mêmes listes.

| | a) Supabase gratuit | b) Notre programme, sur ton serveur |
|---|---|---|
| **Ce que TOI tu crées** | un compte Google pour le jeu, un projet Supabase, l'accès Google, puis deux fichiers à coller | un compte Google pour le jeu et l'accès Google. Aucun secret à donner ni à coller |
| **Ce que fait l'administrateur** | l'adresse publique, et la copie de la base | l'adresse publique, installer le programme, le tenir à jour, la copie |
| **Sauvegardes** | aucune promise par l'offre gratuite : une copie à faire nous-mêmes, avec le mot de passe de la base | une copie chaque nuit, faite par le programme sans s'arrêter. **Il en faut une aussi hors du serveur** : si son disque meurt, tout part avec lui |
| **Pause** | oui, après 7 jours presque sans usage ; plus aucun nouveau joueur n'entre avant que tu relances | aucune |
| **Panne** | deux choses peuvent tomber : ton serveur (le jeu ne s'ouvre plus) ou Supabase (on ne peut plus se connecter) | une seule machine : ton serveur, dont le jeu dépend déjà. Si notre programme tombe seul, ceux qui sont déjà connectés jouent encore. C'est à l'administrateur de réparer |
| **Faux temps** | refuser l'impossible, limiter les envois, effacer dans Supabase | **pareil** : le temps vient toujours du téléphone. On efface sur une petite page à toi |
| **Ce qui est gardé de Google** | mail, nom et photo, chez Supabase | un numéro qui ne dit rien de la personne ; ni mail, ni nom, ni photo |
| **Ce que nous écrivons** | les tables, leurs règles, la suppression | la même chose, plus la connexion gardée et les protections : **plus de code, et ses erreurs seraient les nôtres** |
| **Prix** | gratuit jusqu'à une limite, puis 25 $ par mois | rien de plus que ton serveur |

**Mon conseil : b.** Le jeu est déjà sur ce serveur : pas de deuxième service qui peut tomber ou se mettre en pause, moins de choses à créer pour toi, et moins de données sur les joueurs. C'est aussi là que passerait un jour la course en direct.

**Trois conditions**, avant le premier invité :
1. l'administrateur dit oui pour l'installer et le tenir à jour ;
2. une copie part chaque nuit ailleurs que sur ce serveur, et on a essayé une fois de la remettre ;
3. le programme et ses données sont à part du site actuel, dans un dossier que nos postes d'IA ne peuvent pas lire.

Si l'une des trois manque, prends a.

## 1. Ce qu'on garde, et qui peut le lire
| Quoi | Moi | Mes amis | Tous les joueurs connectés |
|---|---|---|---|
| Pseudo, Uravi choisi | oui | oui | oui, avec un record |
| Meilleur temps d'un niveau, son Uravi, sa date | oui | oui | oui |
| Mes 2e et 3e temps, mes hauts faits | oui | non | non |
| Mon code ami, ma liste d'amis | oui | non | non |
| Mail, nom et photo donnés par Google | a : gardés par Supabase, jamais montrés ni utilisés. b : pas gardés | non | non |

Toi, et l'administrateur avec b, vous pouvez tout lire. On ne garde ni âge, ni téléphone, ni trajets, ni qui est connecté.

- **Le code ami** : six signes, sans ceux qui se confondent (0 et O, 1, I et L). Cela fait 887 millions de codes (calculé). Les essais sont limités, et on peut demander un nouveau code si le sien traîne partout.
- **Monde** : le meilleur temps de chacun, les 50 premiers, puis ta place si tu es plus loin.
- **Pseudo** : 3 à 12 lettres ou chiffres, un seul joueur par pseudo. Un pseudo grossier s'efface à la main.
- **Si le parcours change** : chaque temps garde le numéro du parcours. Sinon, un raccourci corrigé laisserait des records imbattables.
- **Pour le code** : avec a, les tables sont fermées par défaut, une règle par table dit qui lit ; avec b, seul le programme touche la base. Les temps et les amis passent par des fonctions qui vérifient, pas par une écriture directe. Le jeu demande les listes sur l'île ou au chargement, jamais pendant qu'on roule ; les images d'Uravi sont déjà prêtes.

## 2. Compte obligatoire
**Première ouverture.** Une page courte : une image, une phrase sur le jeu, « Continuer avec Google », la case de la question 5, un lien « Confidentialité ». Google, retour, pseudo, puis le jeu se charge. La connexion passe **avant** le chargement, car Google fait quitter la page : sinon le jeu se chargerait deux fois. Notre règle « jouer en moins de 2 appuis » ne tient donc plus la première fois ; elle tient ensuite.

| Ce qui arrive | Ce que voit le joueur |
|---|---|
| Pas de réseau en ouvrant la page | rien ne s'ouvre, comme aujourd'hui |
| Première fois, les comptes ne répondent pas | « Réessaie dans un moment ». Il ne peut pas jouer |
| Déjà connecté sur ce téléphone, les comptes ne répondent pas | il joue ; « mes records » marche, « amis » et « monde » disent qu'il faut le réseau |
| Le réseau coupe en pleine partie | rien ne change ; le temps attend dans le téléphone et part au retour |
| iPhone, 7 jours sans jouer | Safari a tout effacé : il se reconnecte et retrouve tout, sauf un temps jamais parti |
| Lien ouvert dans une application (Instagram, Messenger...) | Google peut refuser la connexion : la page dit « Ouvre-moi dans ton navigateur » |

**Le piège, avec a seulement** : Supabase gratuit se met en pause après 7 jours presque sans usage. Avec un compte obligatoire, **plus aucun nouveau joueur n'entre** jusqu'à ce que tu le relances. Un mail te prévient avant. Notre site peut aussi poser une petite question à Supabase quelques fois par jour ; d'après leur page, cela devrait suffire.

## 3. Ta progression réunie à ton compte
- À la première connexion : les trois meilleurs temps des deux côtés, tous les hauts faits, les Uravi qu'ils donnent, l'Uravi choisi.
- **Une seule fois, et pour le premier compte.** Si un ami se connecte ensuite sur ton téléphone, il ne reçoit pas tes records.
- Le téléphone garde sa copie, et l'original n'est effacé qu'une fois le compte relu et complet.
- Tes deux téléphones se réunissent dans le même compte, chacun à sa première connexion.
- **À faire tôt** : le jeu note le temps et le jour, pas l'Uravi. Tant que ce n'est pas ajouté, chaque nouveau record aura aussi un rond vide.

## 4. L'adresse sans ta clé
- `https://uraviton.guillian.net/` : la page de connexion et le jeu, sans barre d'avis et sans enregistrement. Ton lien avec clé reste pour toi et nous.
- **Pourquoi la même adresse** : le navigateur range la progression par site, pas par page. Essayé : écrite sous `/j/clé/`, elle se relit depuis `/` ; depuis un autre sous-domaine, il n'y a rien.
- Google (et Supabase, avec a) ne connaîtront que l'adresse publique, jamais ta clé. Depuis ton lien, la connexion revient sur `/`, qui te ramène chez toi.
- Aujourd'hui, `/` ne répond rien : il faut changer `serveur/`, que nous n'avons pas le droit de toucher. **C'est à l'administrateur.**

## 5. Confidentialité, suppression, moins de 15 ans
Je ne suis pas juriste : voici ce que disent les pages lues.

- **La page de confidentialité** dit : qui tu es et comment te joindre, ce qu'on garde et pourquoi, que le compte est obligatoire pour jouer, qui le reçoit (Google, et Supabase avec a), combien de temps, les droits de chacun, et qu'on peut se plaindre à la CNIL. Nous l'écrivons, tu la valides. Il y faut ton nom : c'est toi le responsable.
- **Durée** : jusqu'à la suppression, ou deux ans sans jouer (mon choix, à valider avec la page).
- **« Supprimer mon compte »** : un bouton et une confirmation. Tout part : compte, temps, hauts faits, amitiés, et la copie du téléphone. Sans cela, elle recréerait tout à la connexion suivante. Ce bouton existe avant le premier invité.
- **Moins de 15 ans** : si on s'appuie sur le consentement, il faut l'accord de l'enfant et d'un parent. Pour un compte de jeu, la CNIL trouve cohérent qu'un jeune s'inscrive seul à partir de 15 ans, si l'information est claire et si un parent peut faire supprimer le compte. En France, Google demande aussi 15 ans, sauf compte géré par un parent. D'où la case ; elle ne prouve rien, mais elle est honnête et ne garde aucun âge.
- **Le nom** : avec le nom Google, un enfant ou un ami serait affiché à tous sous son vrai nom. D'où le pseudo.

## 6. Les faux temps dans « monde »
**Le risque** : le temps est calculé par le téléphone. Quelqu'un qui s'y connaît peut envoyer « 9 secondes » sans jouer. On ne peut pas l'empêcher tout à fait.

| Ce qu'on peut faire | Ce que ça arrête | Avis |
|---|---|---|
| Refuser sous **7 s** au jardin : en ligne droite, à la vitesse la plus haute, il faut 7,4 s (calculé) | l'absurde | **oui** |
| Écrire seulement pour soi, un nombre limité de fois par minute | changer le temps d'un autre, noyer la liste | **oui** |
| Tu effaces une ligne ou un joueur | le faux temps qu'on remarque | **oui** |
| Garder le trajet des dix premiers, pour le regarder | presque tous les autres | plus tard, si la triche arrive ; 39 à 75 Ko par partie de 19 à 35 s (mesuré) |
| Rejouer chaque partie sur le serveur | presque tout | non : beaucoup de travail, et rien ne prouve que deux appareils donnent le même trajet |

Un faux « 15 s » passera donc. « Mes amis » reste la liste sûre : tu connais les gens.

## 7. Ce que toi seul crées, pas à pas
**Avec b, la liste est courte** : 1, puis 8 à 11, puis 15, et 16 si tu veux. En 11, l'adresse de retour est sur `https://uraviton.guillian.net/` : nous te la donnerons exacte. Tu nous donnes seulement l'**identifiant** Google, qui n'est pas secret. Google crée aussi un secret : ne le donne à personne, on ne s'en sert pas.

**Avec a**, tout est à faire, de 1 à 16.

À faire après ton oui, dans cet ordre. Les noms de boutons peuvent avoir un peu changé. **Rien de payant : si on te demande une carte, arrête-toi et dis-le nous.**

**A. Le compte du jeu**
1. Crée un compte Google pour le jeu (question 4), avec la double vérification. Il sert à tout ce qui suit.

**B. Supabase** (a seulement)

2. Sur supabase.com, crée un compte, puis une organisation, offre **Free**.
3. « New project », nom `uraviton`, région **West EU (Paris)**. La région ne se change plus après.
4. Le mot de passe de la base : garde-le dans ton gestionnaire de mots de passe.
5. Si on te propose d'exposer les nouvelles tables tout seul (« Automatically expose new tables »), dis non.
6. « Authentication », fournisseur Google : copie l'adresse de retour, `https://….supabase.co/auth/v1/callback`. Laisse la page ouverte.
7. Coupe la connexion par mail.

**C. Google** (console.cloud.google.com, avec le compte du jeu)

8. Crée un projet `Uraviton`, puis ouvre « Google Auth Platform ».
9. Nom : Uraviton. Mail d'aide : celui du jeu. Public : **External**.
10. Accès aux données : seulement `openid`, mail et profil. Rien d'autre, sinon Google demande un long contrôle.
11. « Clients », nouveau client, **Web application** :
    - origine JavaScript : `https://uraviton.guillian.net`
    - adresse de retour : celle copiée en 6 (avec b, la nôtre).
12. (a seulement) Google donne un **identifiant** et un **secret**. Colle les deux dans la page Supabase laissée ouverte, active, enregistre.

**D. Finir** (13 et 14 : a seulement)

13. Dans Supabase, « URL Configuration » : Site URL et Redirect URL, `https://uraviton.guillian.net/`.
14. Colle dans « SQL Editor » le fichier que nous t'écrivons : il crée les tables et leurs règles. Fais pareil avec la petite fonction « supprimer mon compte ».
15. Quand la page de confidentialité est en ligne, mets son adresse et celle du jeu chez Google, puis passe l'application **« In production »**.
16. Plus tard, si tu veux : faire vérifier le nom. Sans cela, Google montre une adresse (celle de Supabase avec a, sans doute celle du jeu avec b) au lieu de « Uraviton ». Il faut prouver que le domaine est à toi.

Avec a :

| Tu nous donnes | Tu gardes pour toi, même si on te le demande |
|---|---|
| l'adresse du projet, `https://….supabase.co` | le **secret** Google : seulement dans Supabase |
| la clé **publishable**, `sb_publishable_…` | la clé **secret**, `sb_secret_…`, et `service_role` |
| | le mot de passe de la base, les mots de passe des comptes |

La clé « publishable » est faite pour être vue dans une page web : ce sont les règles des tables qui protègent. Elle ira quand même dans les réglages du serveur, pas dans le dépôt.

**Ensuite, avec a, une fois par semaine ou par mois** : une copie de la base sur ton serveur. L'offre gratuite ne semble pas en faire ; il faut le mot de passe de la base, donc c'est à toi ou à l'administrateur.

## Les étapes de code, dans l'ordre
Rien ne commence sans ton oui. Chaque étape s'essaie sur tes deux téléphones avant la suivante.
1. **Noter l'Uravi avec chaque temps** dans le téléphone. Ne dépend de rien.
2. **Les tables et leurs règles** (a) ou **le programme et sa copie de nuit** (b), essayés avec deux faux joueurs : aucun ne doit lire ni changer ce qui est à l'autre.
3. **L'adresse publique**, l'installation du programme avec b, et la page de confidentialité (administrateur, textes).
4. **Connexion, pseudo, suppression du compte**, dans la page autour du jeu.
5. **Progression réunie**, temps envoyés, temps en attente quand le réseau manque.
6. **La carte du niveau** : mes records, mes amis, monde.
7. **Les amis sur l'île** : mon code, ajouter, la liste, retirer.
8. **Ouvrir à tes amis.**

Les écrans suivent les croquis de ux (M171), une fois validés.

## D'où ça vient
**Lu**
- Supabase gratuit : 50 000 joueurs par mois, 500 Mo, 5 Go envoyés, 2 projets ; ensuite 25 $ par mois ([prix](https://supabase.com/pricing)).
- Pause après 7 jours de faible usage, mail environ une semaine avant, un an pour relancer, données gardées ; quelques demandes par jour suffisent d'habitude ([pause](https://supabase.com/docs/guides/platform/free-project-pausing)).
- Copies : promises aux offres payantes ; aux projets gratuits, on conseille d'en faire soi-même ([copies](https://supabase.com/docs/guides/platform/backups)). Région fixée pour toujours ([régions](https://supabase.com/docs/guides/platform/regions)).
- Clés : la « publishable » peut être vue, la « secret » jamais ([clés](https://supabase.com/docs/guides/api/api-keys)). Table fermée tant qu'aucune règle ne l'ouvre ([règles](https://supabase.com/docs/guides/database/postgres/row-level-security)), et limites d'envoi ([protection](https://supabase.com/docs/guides/api/securing-your-api)).
- Connexion Google par Supabase ([guide](https://supabase.com/docs/guides/auth/social-login/auth-google)), adresses de retour exactes ([retour](https://supabase.com/docs/guides/auth/redirect-urls)), connexion sans date de fin ([sessions](https://supabase.com/docs/guides/auth/sessions)). Mail intégré : deux par heure, et seulement à ton équipe ([mail](https://supabase.com/docs/guides/auth/auth-smtp)).
- Compte supprimé : tout ce qui y est lié peut partir avec lui, mais une connexion ouverte vaut encore jusqu'à une heure ([comptes](https://supabase.com/docs/guides/auth/managing-user-data)). La fonction de suppression reçoit sa clé secrète chez Supabase, sans passer par nous ([secrets](https://supabase.com/docs/guides/functions/secrets)).
- Façon b : Google envoie à notre adresse une preuve signée, vérifiée avec ses clés publiques et notre identifiant ; ce guide ne demande pas de secret et conseille de reconnaître le joueur par un numéro, pas par son mail ([preuve](https://developers.google.com/identity/gsi/web/guides/verify-google-id-token), [retour](https://developers.google.com/identity/gsi/web/reference/html-reference)). Une base SQLite se copie pendant qu'elle sert ([copie](https://www.sqlite.org/backup.html)).
- Google : pas de connexion dans la page intégrée d'une application ([erreurs](https://developers.google.com/identity/protocols/oauth2/web-server)). Page d'accueil qui décrit le jeu et mène à la confidentialité, mail d'aide montré à tous, nom visible après vérification ([marque](https://support.google.com/cloud/answer/15549049)). « En test » : 100 personnes, limite levée si on ne demande que nom, mail et profil ([public](https://support.google.com/cloud/answer/15549945)). La vérification prend « quelques minutes » d'après Google, « quelques jours ouvrés » d'après Supabase.
- 15 ans : [accord d'un parent](https://www.cnil.fr/fr/node/319), [compte ouvert seul](https://www.cnil.fr/fr/recommandation-1-encadrer-la-capacite-dagir-des-mineurs-en-ligne), [âge chez Google](https://support.google.com/accounts/answer/1350409?hl=fr). [Ce que la page doit dire](https://www.cnil.fr/fr/conformite-rgpd-information-des-personnes-et-transparence).
- Safari efface tout après 7 jours sans toucher au site, sauf si le jeu est sur l'écran d'accueil ([WebKit](https://webkit.org/tracking-prevention/)).
- Dans notre code : `/` ne répond rien (`serveur/site/site.py`) ; le jeu est servi par un programme Docker sur ce serveur, et nos postes lisent le dossier `avis` (`serveur/docker-compose.yml`) ; un temps gardé = secondes et jour, sans Uravi (`jeu/regles/memoire.gd`).

**Mesuré**
- La page de connexion de Google refuse de s'ouvrir dans un cadre (M167) : le bouton va dans la page autour du jeu.
- Progression relue depuis une autre page du même site, absente depuis un autre sous-domaine : `python espace/developpeur/sondes/meme_adresse.py`, dans Chromium, avec de petites pages à la place du jeu.
- Jardin : 264 m en ligne droite du départ au mât, vitesse la plus haute vue 35,5 m/s, ton record 18,12 s.
- Un trajet enregistré : 39 à 75 Ko pour tes parties de 19 à 35 s (v16 à v20).

**Supposé, à vérifier**
- Le retour de Google sur iPhone et dans ton pliant. Quelles applications ouvrent les liens dans leur propre page.
- Avec b : que l'administrateur puisse envoyer une copie hors du serveur. Aucune sauvegarde n'est décrite dans nos fichiers, je n'ai pas vu le reste. Et qu'un petit programme suffise : pas essayé.
- Avec a : que Google vérifie le nom alors que l'adresse de retour est chez Supabase, un domaine qui n'est pas à toi. Sinon le jeu marche, avec l'adresse Supabase affichée.
- Avec a : que l'offre gratuite suffise longtemps : une liste de 50 lignes pèse sans doute moins de 10 Ko, soit 500 000 ouvertures par mois.
- Avec a : qu'on ne puisse pas empêcher Supabase de garder le mail Google : pas trouvé comment.
- La case de la question 5 : aucune page lue ne dit qu'elle suffit.

---

# En attente : jouer ensemble en direct (étude M167)
Tu as dit « je sais pas encore trop » : personne n'y travaille. L'essai du 31 décembre attend aussi. Les façons de jouer et la technique sont gardées ici telles quelles ; les coûts et les étapes d'alors sont dans l'ancienne version (565779c).

**À décider ce jour-là**, avec le conseil d'alors : à quoi on joue (course ensemble), combien au début (quatre), par où passent les positions (notre programme sur ton serveur). Les comptes, le pseudo et la liste d'amis serviront aussi à s'inviter.

### Les façons de jouer
**A. La course ensemble.** On ouvre une salle, on envoie le lien, on voit qui est là. « 3, 2, 1 », tout le monde part. Les autres Uravi sont transparents, avec leur nom. À la fin, le classement et « Rejouer » pour tous.
- Deux à quatre joueurs, huit plus tard.
- Quelqu'un coupe : son Uravi s'efface, les autres continuent. S'il revient vite, il reprend sa place. Si le réseau tombe, chacun finit sa course seul.
- On arrive en retard : on attend la course suivante, qui est courte (tes bonnes parties : 19 à 35 s, mesuré).
- Un seul changement de règle, dans ce mode : le chrono part au signal, pas à la première poussée.

**B. Les billes qui se cognent.** On se pousse dans le vide. C'est la plus proche d'une bagarre, et la plus risquée : à cause du délai, les deux téléphones ne voient pas le choc au même endroit (voir plus bas), et un choc venu d'ailleurs change ta conduite. À n'essayer qu'à part, plus tard.

**C. Chacun son tour.** Sur le même téléphone, on se le passe ; le jeu garde le classement de la soirée. Deux à huit joueurs, aucun réseau après le chargement, personne ne peut couper. Plus tard, la même idée par lien : « bats mon temps », avec l'Uravi transparent de celui qui l'envoie.

**D. La course avec coups bas.** A, plus des objets à ramasser qui gênent les autres. C'est l'esprit de Super Battle Golf : un à huit joueurs, tous en même temps, avec des objets pour empêcher les amis de marquer ([lu](https://store.steampowered.com/app/4069520/Super_Battle_Golf/)). Se construit sur A sans rien jeter. Chaque objet est à inventer et à te montrer.

**Se rejoindre** : un bouton « Jouer à plusieurs », puis « Inviter » qui ouvre le partage du téléphone. Le lien contient le code de la salle ; quatre lettres s'affichent aussi, pour les dicter.

### La technique
#### Par où passent les positions
| | Notre programme (WebSocket, dans Docker) | Supabase Realtime, gratuit | De téléphone à téléphone (WebRTC) |
|---|---|---|---|
| Limite | celle du serveur ; huit joueurs ne sont rien pour lui (supposé) | 200 connexions et **100 messages par seconde**, toutes salles réunies ([lu](https://supabase.com/docs/guides/realtime/limits)) ; 2 millions par mois ([lu](https://supabase.com/docs/guides/realtime/pricing)) | aucune entre téléphones |
| Au-delà | ralentit | les connexions sont coupées (lu, même page) | |
| À installer | un petit programme et sa route, par toi ou l'administrateur | un projet Supabase, par toi | un programme pour se trouver, et un relais de secours |
| Faiblesse | un paquet perdu retarde les suivants ([lu](https://docs.godotengine.org/en/stable/tutorials/networking/webrtc.html)) | la même, et la limite est vite atteinte | 22 % des appels avaient besoin du relais ([lu](https://webrtchacks.com/usage-stats/), 2015-2016 ; rien de récent trouvé) |

**Supabase compte chaque message envoyé, plus un par personne qui le reçoit** ([lu](https://supabase.com/docs/guides/platform/manage-your-usage/realtime-messages)). Calculé d'après cette règle :

| Joueurs | 5 positions par seconde | 10 par seconde |
|---|---|---|
| 2 | 20 messages/s | 40 |
| 3 | 45 | 90 |
| 4 | **80** | 160, trop |
| 5 | 125, trop | 250, trop |

À quatre et 5 par seconde, les 2 millions partent en 7 h de jeu par mois. Supabase peut donc servir de dépannage pour une salle de quatre, pas de base pour la suite.

Le WebRTC est le plus rapide sur un mauvais réseau, mais il demande deux programmes au lieu d'un. À garder pour B.

#### Le délai
Mesuré sur tes parties enregistrées (v12 à v19), avec `python espace/developpeur2/fantomes.py` :

| | Moitié des cas | 95 cas sur 100 | Au pire |
|---|---|---|---|
| Ta vitesse en roulant | 11,5 m/s | 26,8 m/s | 35,5 m/s |
| Bille dessinée **un peu en retard**, 5 positions par seconde : écart avec son vrai trajet | 7 cm | 20 cm | 1,4 m |
| Bille **devinée** 0,2 s en avance : écart | 38 cm | 1,1 m | 7 m |

- **5 positions par seconde suffisent** pour un joli mouvement, si on dessine les autres un peu en retard. Deviner les ferait passer à travers les murs.
- Prix du retard : avec environ 0,3 s en tout (supposé, le vrai réseau n'est pas mesuré), l'autre est en vérité 3,5 m plus loin que ce que tu vois, 8 m quand il va vite (calculé). **Sans choc, cela ne gêne pas.** Avec des chocs, la bille ne fait qu'un mètre de large : c'est ce qui rend B difficile.

#### Qui a raison, et la triche
- Chaque téléphone a raison pour sa propre bille et son propre temps. Le classement se fait sur les temps, pas sur ce qu'on voit : le délai n'avantage personne.
- Un tricheur peut envoyer un faux temps. Entre amis, on l'accepte. **Pas de classement mondial** sur cette base : il faudrait refaire chaque partie sur le serveur.
- Notre programme refuse le reste : messages trop gros ou trop fréquents, salles trop pleines, salles oubliées. Il ne garde rien.

#### Les images par seconde
Trois Uravi de plus, sans ombre ni calcul de choc : coût supposé petit, **pas mesuré**. À lire sur tes deux téléphones avant d'aller à huit. Le jeu s'arrête quand on change d'application ([lu](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)) : on compte alors le joueur comme absent.

### Ce qu'on ne sait pas
- Le vrai délai entre deux téléphones, chez toi et en 4G, et le jeu à plusieurs dans Safari.
- Combien de salles notre programme tient : pas essayé.
- Si c'est amusant : toi seul le diras.
