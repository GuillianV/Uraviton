# Jouer à plusieurs, et les comptes : étude (M167, 30/12/2026)

Rien n'est codé, rien n'est créé. Chaque idée attend ton oui.

## En dix lignes
1. **Le mieux pour commencer : la course ensemble.** Tout le monde part au même signal, chacun voit les Uravi des autres en transparence, on ne se cogne pas.
2. On se rejoint par un lien, sans compte. Deux à quatre joueurs d'abord.
3. Ta conduite de la v18 ne change pas : chaque téléphone calcule sa propre bille, comme aujourd'hui.
4. Les positions passent par un petit programme à nous, sur ton serveur. L'offre gratuite de Supabase suffit tout juste pour quatre.
5. **Demain, 31 décembre : possible comme essai entre amis, pas comme version solide.** Il faut ton oui et une installation sur le serveur, que nous n'avons pas le droit de faire.
6. **Solide pour demain, sans serveur : chacun son tour sur le même téléphone.** C'est le plan de secours.
7. **Pas solides pour demain : les comptes Google**, les billes qui se cognent, les coups bas, plus de quatre joueurs.
8. Les comptes viennent après, avec Supabase gratuit. Ils servent à retrouver sa progression, pas à jouer.
9. **N'envoie pas ton lien actuel à tes amis** : il contient ta clé, et leurs parties se mélangeraient aux tiennes. Il faut un lien invité.
10. Coût de la première étape : 0 €.

## Décisions à prendre
| | Question | Choix | Je recommande |
|---|---|---|---|
| **1** | À quoi joue-t-on ? | A course ensemble ; B billes qui se cognent ; C chacun son tour ; D course avec coups bas | **A**, puis D par-dessus si A te plaît |
| **2** | Combien de joueurs au début ? | deux ; quatre ; huit | **quatre** ; huit après un essai sur de vrais téléphones |
| **3** | Par où passent les positions ? | notre programme sur ton serveur ; Supabase ; de téléphone à téléphone | **notre programme** |
| **4** | Que fait-on pour demain ? | a) A en essai, C en secours ; b) C seulement ; c) rien, on prend le temps | **a**, si le serveur peut être prêt demain ; sinon **b** |
| **5** | Les parties des invités sont-elles enregistrées, comme les tiennes ? | oui, à part ; non | **non** |
| **6** | Quel nom voit-on ? | un nom tapé ; seulement l'Uravi choisi | **un nom tapé**, court, oublié à la fin de la partie |
| **7** | Les comptes, quand et où ? | Supabase gratuit chez eux ; Supabase sur ton serveur ; pas de compte | **Supabase gratuit chez eux**, après la première étape |
| **8** | À la première connexion, que devient la progression du téléphone ? | réunie avec celle du compte ; remplacée | **réunie** : rien ne se perd |

## Les façons de jouer
**A. La course ensemble.** On ouvre une salle, on envoie le lien, on voit qui est là. « 3, 2, 1 », tout le monde part. Les autres Uravi sont transparents, avec leur nom. À la fin, le classement et « Rejouer » pour tous.
- Deux à quatre joueurs, huit plus tard.
- Quelqu'un coupe : son Uravi s'efface, les autres continuent. S'il revient vite, il reprend sa place. Si le réseau tombe, chacun finit sa course seul.
- On arrive en retard : on attend la course suivante, qui est courte (tes bonnes parties : 19 à 35 s, mesuré).
- Un seul changement de règle, dans ce mode : le chrono part au signal, pas à la première poussée.

**B. Les billes qui se cognent.** On se pousse dans le vide. C'est la plus proche d'une bagarre, et la plus risquée : à cause du délai, les deux téléphones ne voient pas le choc au même endroit (voir plus bas), et un choc venu d'ailleurs change ta conduite. À n'essayer qu'à part, plus tard.

**C. Chacun son tour.** Sur le même téléphone, on se le passe ; le jeu garde le classement de la soirée. Deux à huit joueurs, aucun réseau après le chargement, personne ne peut couper. Plus tard, la même idée par lien : « bats mon temps », avec l'Uravi transparent de celui qui l'envoie.

**D. La course avec coups bas.** A, plus des objets à ramasser qui gênent les autres. C'est l'esprit de Super Battle Golf : un à huit joueurs, tous en même temps, avec des objets pour empêcher les amis de marquer ([lu](https://store.steampowered.com/app/4069520/Super_Battle_Golf/)). Se construit sur A sans rien jeter. Chaque objet est à inventer et à te montrer.

**Se rejoindre** : un bouton « Jouer à plusieurs », puis « Inviter » qui ouvre le partage du téléphone. Le lien contient le code de la salle ; quatre lettres s'affichent aussi, pour les dicter.

## Demain, franchement
| | Pour demain | Pourquoi |
|---|---|---|
| C, même téléphone | **solide** | rien à installer, tout se vérifie ici |
| A, deux à quatre amis | **essai seulement** | le réseau des vrais téléphones, Safari et la fluidité ne se vérifient pas ici |
| A, ouverte à n'importe qui | non | pas de protection contre les abus |
| Comptes Google | non | adresse publique, page de confidentialité, réglages chez Google et Supabase, perte de progression à éviter |
| B et D | non | à inventer, puis à essayer longtemps |

Écrire A me prendrait moins d'une heure, essais d'ici compris (supposé). Le reste ne dépend pas de moi : ton oui, l'installation sur le serveur, puis **un essai à deux vrais téléphones, dont un en 4G**. Sans cet essai avant la soirée, prévois C.

## La technique
### Par où passent les positions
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

### Le délai
Mesuré sur tes parties enregistrées (v12 à v19), avec `python espace/developpeur2/fantomes.py` :

| | Moitié des cas | 95 cas sur 100 | Au pire |
|---|---|---|---|
| Ta vitesse en roulant | 11,5 m/s | 26,8 m/s | 35,5 m/s |
| Bille dessinée **un peu en retard**, 5 positions par seconde : écart avec son vrai trajet | 7 cm | 20 cm | 1,4 m |
| Bille **devinée** 0,2 s en avance : écart | 38 cm | 1,1 m | 7 m |

- **5 positions par seconde suffisent** pour un joli mouvement, si on dessine les autres un peu en retard. Deviner les ferait passer à travers les murs.
- Prix du retard : avec environ 0,3 s en tout (supposé, le vrai réseau n'est pas mesuré), l'autre est en vérité 3,5 m plus loin que ce que tu vois, 8 m quand il va vite (calculé). **Sans choc, cela ne gêne pas.** Avec des chocs, la bille ne fait qu'un mètre de large : c'est ce qui rend B difficile.

### Qui a raison, et la triche
- Chaque téléphone a raison pour sa propre bille et son propre temps. Le classement se fait sur les temps, pas sur ce qu'on voit : le délai n'avantage personne.
- Un tricheur peut envoyer un faux temps. Entre amis, on l'accepte. **Pas de classement mondial** sur cette base : il faudrait refaire chaque partie sur le serveur.
- Notre programme refuse le reste : messages trop gros ou trop fréquents, salles trop pleines, salles oubliées. Il ne garde rien.

### Les images par seconde
Trois Uravi de plus, sans ombre ni calcul de choc : coût supposé petit, **pas mesuré**. À lire sur tes deux téléphones avant d'aller à huit. Le jeu s'arrête quand on change d'application ([lu](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)) : on compte alors le joueur comme absent.

## Les comptes
**Google dans le jeu : non. Dans la page autour : oui.** Mesuré : la page de connexion de Google répond `x-frame-options: DENY`, elle refuse de s'ouvrir dans une iframe. Mais notre page et le jeu ont la même adresse (vu dans `serveur/site/page.html`) : le bouton est dans la page, qui part chez Google, revient, puis passe le compte au jeu.

- **Il faut d'abord une adresse publique sans clé.** Google et Supabase doivent connaître l'adresse de retour, et la tienne contient ta clé secrète.
- **Sans compte, tout marche comme aujourd'hui**, à plusieurs aussi. Le compte n'est demandé nulle part ; il se propose une fois, dans un réglage.
- **À quoi il sert** : changer de téléphone, et ne rien perdre. Safari efface ce qu'un site a gardé après 7 jours sans y toucher ([lu](https://webkit.org/tracking-prevention/)) ; ton jeu est concerné sur iPhone (déduit).
- **Première connexion** : on réunit. Les trois meilleurs temps des deux côtés, tous les hauts faits, les Uravi qui en découlent. Le téléphone garde sa copie, et le jeu marche même si Supabase est arrêté.
- **Ce qu'on garde** : un numéro de joueur, un nom choisi, les temps, les hauts faits, l'Uravi. Supabase garde aussi l'adresse mail et le nom donnés par Google (supposé : pas trouvé comment l'éviter). Ni âge, ni liste d'amis, ni trajets.
- **Ce que cela oblige** : une page de confidentialité, un bouton « Supprimer mon compte ». En France, avant 15 ans, l'accord d'un parent est demandé quand un service repose sur le consentement ([lu](https://cnil.fr/fr/node/319)) ; ce que cela impose à ce jeu est à vérifier.
- **Google, en test** : 100 personnes au plus, accès de 7 jours, sauf si on ne demande que nom, mail et profil, notre cas ([lu](https://support.google.com/cloud/answer/15549945)). Montrer notre nom et notre logo demande une vérification de quelques jours ouvrés ([lu](https://supabase.com/docs/guides/auth/social-login/auth-google)).

## Les coûts
| | Gratuit jusqu'à | Ensuite |
|---|---|---|
| Notre programme | ton serveur, déjà là | rien |
| **Supabase chez eux** ([lu](https://supabase.com/pricing)) | 50 000 joueurs par mois, 500 Mo de données, 5 Go envoyés, 2 projets | 25 $ par mois |
| **Supabase sur ton serveur** ([lu](https://supabase.com/docs/guides/self-hosting/docker)) | 0 €, mais 4 Go de mémoire au moins, 8 conseillés, 2 processeurs, 40 Go de disque | ton temps |

- **Piège du gratuit** : un projet peu utilisé pendant 7 jours est mis en pause ; un mail prévient, et tu le relances à la main ([lu](https://supabase.com/docs/guides/platform/free-project-pausing)). Le jeu doit donc marcher sans lui.
- **Sur ton serveur** : la place existe (mesuré : 16 Go de mémoire et 231 Go de disque libres), mais mises à jour, sécurité et sauvegardes seraient à toi ([lu](https://supabase.com/docs/guides/self-hosting)). Beaucoup de travail pour quelques temps et hauts faits.

## Les étapes
1. **Jouable à plusieurs** : C sur le même téléphone, et A à quatre par lien, sans compte, avec le lien invité. Fini quand deux vrais téléphones, dont un en 4G, font cinq courses de suite.
2. **A solide** : revenir après une coupure, huit joueurs, écrans revus par « ux » et « textes », fluidité lue sur tes téléphones.
3. **Comptes** : adresse publique, page de confidentialité, Google, progression réunie, suppression.
4. **Coups bas (D)**, un objet à la fois. Les chocs (B) seulement si tu les demandes.

## Ce que toi seul peux faire
**Pour l'étape 1**
1. Répondre aux décisions 1 à 6.
2. Installer notre programme sur le serveur, ou le demander à l'administrateur : un conteneur de plus, une route sur la même adresse. Nous l'écrivons, `serveur/` n'est pas dans nos droits.
3. Faire créer un **lien invité**, sans ta clé, sans la barre « Là, bien / Là, pénible / Mon avis » et sans enregistrement.
4. Essayer à deux téléphones avant la soirée.

**Pour l'étape 3, pas avant**

5. Créer le projet Supabase, en Europe, offre gratuite.
6. Créer l'accès Google dans Google Cloud, et le coller dans Supabase.
7. Choisir l'adresse publique du jeu et valider la page de confidentialité.
8. Garder toi-même les clés secrètes : jamais dans le dépôt, il est public.

## Ce qu'on ne sait pas
- Le vrai délai entre deux téléphones, chez toi et en 4G.
- Le jeu à plusieurs dans Safari, et le retour de Google sur iPhone.
- Combien de salles notre programme tient : pas essayé.
- Si c'est amusant : toi seul le diras.
