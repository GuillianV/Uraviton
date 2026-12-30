# Comptes, amis, records (l'utilisateur, 30/12, reçu à 15:44 UTC)

Sa réponse à l'étude multijoueur. Elle remplace les recommandations de l'étude là où elles diffèrent. **Rien ne se code dans `jeu/`** : il valide d'abord (« Toutes les idées, tu me les renvoies que je les valide »).

## Ses mots (dictés)
« je veux un système où on se connecte avec un compte, Google, voilà, ou même, juste non, mais les gens doivent se connecter avec un compte, sinon ils jouent pas, ce sera plus simple. Et quand tu es in game, je veux que tu aies une partie amis, donc soit sur l'île de base, là où on peut changer la boule, il y a les hauts faits, et ben on rajoute des petites bouboules à côté. Quand on clique dessus, ce sera la liste des amis. Et dessus, je veux un écran avec notre code ami à nous, un petit bouton pour ajouter un ami dans lequel on peut rentrer un code, la liste des amis connectés, peut-être pas connectés, mais la liste des amis qu'on possède. Un niveau, trouver un système pour afficher : là, par exemple, on affiche que nos records avec un bouton jouer. Sauf qu'en fait, on pourrait afficher un bouton avec mes records, et mes amis, et pourquoi pas world, en mode tous les gens qui jouent au jeu, et dans la liste, on a la boule que tu as utilisée, donc l'image de la boule, le nom du gars, le temps record et la date, pourquoi pas. Ça, ce sera à voir. »

Sur le jeu à plusieurs en direct : « je sais pas encore trop. […] pour l'instant, focus-toi sur ce que je t'ai dit au début. »

## Ce qu'il demande
1. **Compte obligatoire** : sans compte, on ne joue pas. Google est ce qu'il cite.
2. **Les amis, sur l'île** : des petites boules à côté de l'atelier et du livre. Les toucher ouvre mon code ami, un bouton pour ajouter un ami par son code, la liste de mes amis. Dire qui est connecté : pas demandé fermement.
3. **La carte d'un niveau**, avec « Jouer » : mes records, mes amis, monde. Une ligne : image de la boule utilisée, nom, temps record, peut-être la date.

## En attente, ne pas y travailler
Course en direct, versus, coups bas, chacun son tour, programme WebSocket, essai du 31 décembre.

## Suggestion de l'administrateur, pas une demande de l'utilisateur
Supabase gratuit, déjà recommandé par l'étude.

## Précision (reçue à 15:50 UTC)
« il y a un système, au moins pour les records des îles, il va falloir faire un système sur le serveur pour enregistrer les records. » Les records sont donc gardés sur le serveur, plus seulement sur le téléphone.

L'administrateur demande de comparer deux façons, avec un conseil : a) comptes, amis et records dans Supabase gratuit ; b) connexion Google, puis comptes, amis et records dans un petit programme à nous sur le serveur de l'utilisateur (l'administrateur l'installe), sans Supabase. Pour chacune : ce que l'utilisateur doit créer, sauvegardes, risque de panne ou de pause, faux temps.

## Sa décision, 30/12, 15:57 UTC (relayée par l'administrateur)
Supabase, pour les données et pour la connexion Google. Le projet « Uraviton » est créé par lui. La comparaison avec un programme à nous est abandonnée. L'administrateur applique les tables lui-même, après l'accord de l'utilisateur. Aucun poste ne demande ni ne reçoit de mot de passe ou de clé secrète. Toujours rien dans `jeu/` avant son oui.

## Ses quatre réponses, 30/12, 16:00 UTC (relayées par l'administrateur) : « d'accord pour les quatre »
Closes, à ne pas lui reposer.
1. Les autres voient un **pseudo** choisi à la première connexion, jamais le nom Google ni le mail.
2. Connexion avec **Google seul**.
3. Adresse publique : `https://uraviton.guillian.net/`, sans sa clé, et un compte Google créé pour le jeu.
4. Une case « **15 ans ou plus, ou un parent est d'accord** ».

**Attendent encore son oui** : les croquis, les tables, et les lignes « Nos choix, sauf si tu dis non », qu'il n'a pas encore vues.

Supabase, vérifié par l'administrateur : projet « Uraviton » en marche, vide, offre gratuite, région eu-west-1 (Irlande, pas Paris). L'administrateur y a accès ; aucun poste n'en a besoin.

## CHANGEMENT, 30/12, 16:17 UTC (relayé par l'administrateur) : on peut jouer en invité
**Remplace « compte obligatoire »**, partout dans cette page. Ses mots, dictés : « il faut qu'on fasse une connexion invitée et que, pour ajouter des amis ou pour accéder au classement mondial, en mode, bah, connectez-vous avec Google. Dans le sens où on devrait pouvoir faire des versus et des choses comme ça. […] si demain tu as pas de compte Google […] faudrait pouvoir faire une connexion en mode invité. »
1. L'écran de connexion a deux choix : « Continuer avec Google », et jouer en invité.
2. L'invité joue et voit ses propres records.
3. Les amis et le classement monde demandent Google : au toucher, une invitation courte à se connecter.
4. Un invité qui se connecte ensuite garde sa progression.

**Pas tranché, à lui demander** : l'invité a-t-il un compte invité dans Supabase, ou tout reste-t-il dans son téléphone ? *Conseil du chef, pas une décision* : dans son téléphone, tant que le versus n'existe pas.
**Le versus reste en attente** : il dit seulement qu'un invité devrait pouvoir en faire un jour. Le reste de ses quatre réponses tient toujours.

## VALIDÉ, 30/12, 16:43 UTC (relayé par l'administrateur)
Ses mots : « Oui, je valide, toutes les planches. Toutes les planches sont bien et elles me conviennent, en tout cas pour la partie amis. Donc je te laisse mettre ça en place, en plus, pour tester, avec toutes les applications de connexion. »
Avec : les tables, l'invité gardé dans son téléphone seulement, l'ami ajouté dès que le code est entré. Ordre et partage du travail : `PLAN.md`.
