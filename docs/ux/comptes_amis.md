# Connexion, amis, records à trois listes (M171, M175, M177, M178, M182)

**Validé par lui le 30/12 : la mise en page ne change plus. Prêt à coder.** Croquis posés sur le vrai jeu, avec sa police et ses Uravi. Les pseudos, les codes et les mots sont des exemples. **Les mots à coder sont ceux de « textes »** : [page_connexion.md](../textes/page_connexion.md) et `jeu/textes/amis.json`, même quand la planche ou cette page en montre d'autres. Déjà décidé par lui : on peut jouer en invité, sans compte ; avec un compte, un pseudo, Google seul, la case « 15 ans ou plus, ou un parent est d'accord ».

**Téléphone debout, 360x614, à la vraie taille**

![360x614](comptes_amis_360.jpg)

**Son écran, 932x476, réduit aux trois quarts**

![932x476](comptes_amis_932.jpg)

Dans l'ordre, ligne par ligne :
- l'ouverture, avec ses deux choix ; la même pour qui a déjà des records ; le pseudo, une seule fois, après Google ;
- la carte sans aucun record ; l'île avec les trois petites boules ;
- **l'invité** : il touche les petites boules ; l'onglet « Amis » ; l'onglet « Monde » ; « Compte », derrière la roue ;
- aucun ami ; ajouter par code ; code inconnu ; la liste ; code copié ; retirer un ami ;
- la carte du niveau : toi, amis, monde, et sans aucun ami ;
- la roue ouverte ; ton compte ; changer de pseudo ; supprimer son compte.

## Le bouton Google (M182, point 5)
**Le bouton officiel, dessiné par Google dans la page. Il a la même allure que sur les planches : la mise en page ne change pas.**

```js
google.accounts.id.renderButton(boite, {type: "standard", theme: "outline_dark", shape: "pill",
  size: "large", text: "continue_with", logo_alignment: "left", width: "190", locale: "fr"})
```
- **Ce que Google permet** ([réglages](https://developers.google.com/identity/gsi/web/reference/js-reference)) : trois hauteurs, 40, 32 ou 20 px ; largeur demandée de 400 px au plus ; coins droits ou pilule ; quatre couleurs ; quatre textes à lui, « Continuer avec Google » est l'un d'eux. `outline_dark` a exactement notre fond `131314` et notre bord `8E918F`.
- **Largeur 190, exprès** : sous 200, Google n'écrit pas le nom et le mail du joueur dans le bouton ([règle](https://developers.google.com/identity/gsi/web/guides/personalized-button)). Le bouton prend quand même la place de son texte : 217 x 40 px mesurés ici, un peu moins ou plus selon la police du téléphone.
- **L'agrandir reste permis** ([marque](https://developers.google.com/identity/branding-guidelines) : garder les proportions). On agrandit la boîte entière avec `transform: scale(e)`, jamais la hauteur ou la largeur seule.
- **Quelle taille** : `u` = pixels de la page pour une unité du jeu = le plus petit de largeur / 390, hauteur / 480 et 1,2 (`jeu/regles/ecran.gd`). Une fois le bouton dessiné, mesurer sa largeur `l` et sa hauteur `h`, puis `e` = le plus petit de `64u / h` et `342u / l`. En 360x614 : 316 x 58 px.
- **Où** : centré dans une place réservée de 342 x 64 unités, au bas du papier de Google (à 12 du bord), et dans la feuille pour se connecter (18 au-dessus de « Retour »). La place est gardée avant que le bouton arrive : rien ne saute.
- **Ces deux papiers sont donc dans la page, pas dans le jeu** : papier, case, bouton, « Retour », « Confidentialité ». Le même bloc sert aux deux endroits. Un bouton Google ne peut pas être dessiné par Godot.
- **Case vide** : on ne peut pas arrêter un appui une fois qu'il est dans le bouton. Mettre `inert` sur la boîte du bouton, et écouter l'appui sur la place autour : le bord de la case passe de 2 à 4. Case cochée : enlever `inert`. Le bouton ne pâlit pas.
- **Le bouton n'arrive pas** (pas de réseau, bloqueur) : après 5 s, une ligne de 17 à sa place, mots à « textes ». « Jouer en invité » et « Retour » marchent toujours.

**Vu**, dans Chromium en 360x614 avec un faux identifiant : l'allure, les tailles, l'agrandissement net, les trois appuis arrêtés case vide, la fenêtre de Google ouverte case cochée. **Supposé** : le même résultat avec le vrai identifiant, sur iPhone et sur son pliant.

## Quatre retouches (M182, points 1 à 4)
**1 et 2. Une place pour les mots sur l'ouverture**, la même pour tous : « Uraviton » en 28, puis des lignes de 17, crème, contour nuit de la charte. De vrais mots de la page, pas dans l'image : Google doit pouvoir les lire.

| | Debout | Couché |
|---|---|---|
| Milieu, en largeur | celui de l'écran | celui de « Jouer », 195 du bord droit |
| Milieu du nom, depuis le haut | 64 | 100 |
| Milieu des lignes | 96, puis 120 | 132, puis 156 |

- **Nouveau joueur** : deux lignes au plus, 350 de large au plus, environ 42 signes chacune. Google demande à la page d'accueil [ce que fait l'application et pourquoi elle demande des données](https://support.google.com/cloud/answer/13807376). Les mots de « textes » (`game_line`) disent le jeu, sur les deux lignes ; le pourquoi des données est derrière « Confidentialité ». **Supposé** : que cela suffise à Google. Les deux barres claires des planches tiennent la place de ces mots, elles ne se codent pas.
- **Il a déjà des records** (son cas) : une seule ligne, `keep_progress`, à la place des deux autres. **Au-dessus, sous « Uraviton », pas en haut du papier de Google** comme l'écrit la page de « textes » : le papier garde sa taille validée et rien ne bouge.
- **L'île derrière lui est la sienne**, avec l'atelier, le livre et les petites boules : une île nue ferait croire que tout est perdu. Ni noms de lieux, ni roue.
- **Quatre images toutes faites** : île nue et île avec l'atelier, chacune debout et large. Ce sont des photos de l'île du jeu, sans rien par-dessus, centrées, qui remplissent l'écran. Sans les petites boules tant que le jeu les cache. L'île nue est faite (`ile_haute.webp`, `ile_large.webp`, dans `docs/developpeur/page/`) ; **il manque les deux avec l'atelier**, à faire avec le même script, `espace/developpeur2/ouverture/`.
- **Laquelle** : le haut fait `arrivee` est dans `user://memoire.json`, comme pour l'île du jeu (`stage`). Fichier absent ou illisible : l'ouverture du nouveau joueur. **Supposé** : que la page puisse lire ce fichier avant que le jeu soit lancé.

**3. Les noms des lieux** : `GAP` passe de 6 à 16 dans `jeu/interface/noms_lieux.gd`, une ligne. En 932x476, il y a 17 px entre « Choisir ton Uravi » et « Tes hauts faits ». Debout, rien ne bouge.

**4. La liste d'amis montre qu'elle continue** : s'il y a plus d'amis que de place, la dernière ligne visible est coupée au milieu.
- `ligne = place / (arrondi(place / 52 - 0,5) + 0,5)`, où `place` est la hauteur entre la bande « Tes amis » et les boutons. Debout : 418, donc 8 lignes et demie de 49 (45 px). Couché : 233, donc 4 et demie de 52. Si tous tiennent, la ligne reste à 52.
- La liste coupe ce qui dépasse, avec un trait sable de 1 au bas. Elle défile au doigt comme celle des hauts faits ; au bout, la dernière ligne est entière.
- Toucher une ligne coupée la marque et fait défiler juste assez pour la voir entière, « Retirer » compris.

## Nos choix, sauf si tu dis non
- **L'invité a le même jeu que les autres** : même île, mêmes records, mêmes Uravi. Rien n'est grisé, aucun cadenas. Google n'est proposé que s'il touche les amis, « Amis », « Monde » ou « Compte ».
- **La case « 15 ans ou plus » ne vaut que pour Google.** L'invité ne coche rien.
- **On entre ton code : vous êtes amis tout de suite**, des deux côtés. Donner son code, c'est déjà dire oui.
- **La date, seulement pour tes propres records.** Pour les amis et le monde, le pseudo prend la place.
- **« Amis » et « Monde » montrent trois lignes** : le premier, celui juste devant toi, toi.
- **Un ancien record a un rond vide** à la place de l'Uravi : le jeu ne l'a pas noté.
- **Retirer un ami ne demande pas « sûr ? »** : un bouton « Annuler » prend la place de « Retirer » tant que la feuille est ouverte.
- **Supprimer son compte demande « sûr ? »**, une seule fois : c'est la seule chose du jeu qu'on ne peut pas rattraper.

## Jouer en invité : ce que je choisis, et pourquoi
- **« Jouer en invité » est le bouton « Jouer »** : même place, même taille, même couleur. Google est juste au-dessus, aussi gros : aucun des deux n'est caché. La case est sur le papier de Google, « Jouer en invité » est dehors : on voit à quoi elle sert.
- **Cette page ne vient qu'une fois.** Ensuite l'invité arrive droit sur l'île, comme un joueur connecté. La première fois, cela fait un appui de plus qu'aujourd'hui, au même endroit que les deux suivants.
- **Une seule feuille pour se connecter**, d'où qu'on vienne ; seul le titre change. « Tu gardes toute ta progression » se lit avant le bouton Google. « Retour » est toujours là, et rien ne s'ouvre tout seul.
- **Les trois petites boules sont là pour l'invité aussi**, avec leur nom : les cacher, c'est cacher que les amis existent.
- **Les trois onglets restent**, la carte s'ouvre sur « Toi », avec ses records. « Amis » et « Monde » : une ligne et « Se connecter ». La carte garde sa taille, « Jouer » ne bouge pas.
- **« Compte » montre à l'invité la même feuille**, titrée « Tu joues en invité ». Ni pseudo ni « Supprimer mon compte » : il n'a ni l'un ni l'autre. Une fois connecté, la même place montre le compte dessiné plus bas.

## Le reste : ce que je choisis, et pourquoi
- **Trois petites boules, toujours trois**, même avec 100 amis, la limite de l'étude. Elles arrivent avec l'atelier et le livre. Leur nom part au premier appui, comme les deux autres.
- **« Jouer » ne bouge pas** : même place sur l'île, sur la carte vide et sur la carte pleine. Deux appuis au même endroit lancent la partie. La carte grandit vers le haut, de 104 à 240.
- **Trois lignes, pas la liste entière** : le premier, celui juste devant toi, toi. Si tu es dans les trois premiers : 1, 2, 3. La carte garde sa taille avec 5 amis ou 1 204 joueurs. L'autre forme, une longue liste qui défile, cacherait l'île.
- **La carte s'ouvre sur « Toi »** : on ne se compare aux autres que si on le demande.
- **Aucun record** : la carte d'aujourd'hui, sans les listes.
- **La case et Google sur un seul papier.** La case n'est jamais cochée d'avance. Google touché sans elle : son bord passe de 2 à 4, rien d'autre ne s'ouvre.
- **Copier** : tout le code est le bouton. « Ton code » devient « Copié » et l'icône une coche, deux secondes.
- **Retirer** : on touche un ami, sa ligne se marque et « Retirer » paraît. Rien sur les autres lignes : c'est rare, et un bouton par ami remplirait la liste.
- **Le compte est derrière la roue de l'île**, sous « Son ». C'est là qu'on cherche un réglage, rien ne s'ajoute sur l'île tant qu'on ne la touche pas, et elle n'est pas là quand on joue. Pas dans la feuille des amis : on y va souvent, et « Supprimer » n'a rien à y faire.
- **Changer de pseudo** : tout le pseudo est le bouton, comme le code. Le champ s'ouvre avec le pseudo actuel ; « Changer » ramène au compte, où le nouveau se lit.
- **Supprimer, jamais par erreur** : quatre appuis, à quatre endroits différents (la roue, « Compte », « Supprimer mon compte », « Supprimer »). La question dit le pseudo et tout ce qui part. « Garder » est à la place de « Retour » : qui appuie là par habitude ne perd rien.
- **Supprimer, sans piège** : les deux boutons ont la même taille, aucune phrase pour retenir. Pas de rouge : il est à l'Uravi rouge.
- **Après « Supprimer »** : la page d'ouverture, la première image, avec ses deux choix. Le téléphone a effacé sa copie : en invité, on repart de zéro.

## Mesures (unités du jeu, 390 de large)
| Chose | Mesure |
|---|---|
| « Jouer en invité » | 342 x 68, exactement « Jouer », lettres comprises |
| Mots de l'ouverture | nom 28, lignes 17, 350 de large au plus ; places dans « Quatre retouches » |
| Papier de Google | 366 x 138, à 12 au-dessus ; case de 28, zone d'appui de toute la ligne, 60 de haut ; lettres 17 |
| Feuille pour se connecter | 327 de haut ; titre 28, promesse 17 ; 18 entre Google et « Retour » ; « Confidentialité » 17, souligné, zone d'appui de 48 de haut |
| « Se connecter », sur la carte | 48 de haut, lettres 20, le même que « Ajouter un ami » |
| Bouton Google | place de 342 x 64 ; le bouton officiel de 40 px, agrandi pour la remplir sans se déformer |
| Petites boules | rayons 0,50, 0,42 et 0,36 m, autour de (2,95 ; 1,20) sur l'île ; zone d'appui de 64 au moins |
| Feuille des amis | « Ton code » 20, le code 36 dans un bouton de 56 de haut, bande de 36, lignes de 52, ou 49 à 52 quand la liste défile, image de 36 ; « Retirer » 96 x 40, zone d'appui de 52 |
| Champ | 64 de haut, 56 couché ; lettres 36 ; bord de 2, de 4 après une erreur |
| Erreur | 17, sous le champ, avec une croix ; la saisie reste ; elle part à la première lettre tapée |
| Onglets | 114 x 48 chacun ; trait de 4 sous celui qui est ouvert |
| Lignes de la carte | 31 de haut, image de 26, lettres 17 ; ta ligne sur une bande claire ; rond vide de 23, trait de 2, sable foncé |
| « Compte » | 160 x 52, à 8 sous « Son », le même bouton |
| Feuille du compte | « Ton pseudo » 20, le pseudo 36 dans un bouton de 56 de haut ; « Supprimer mon compte » 17, souligné, zone d'appui de 48 de haut |
| Supprimer | question 28, trois lignes de 17 ; deux boutons de 169 x 64, 12 entre eux |
| Pseudo trop large | la taille de lettres du dessous, 28 puis 20 : « MAMMOUTH2026 » ferait 370 dans son bouton et 368 dans la question, pour 350 de place |

Clavier **supposé** : 44 % de la hauteur debout, 48 % couché. Le champ, l'erreur et les boutons restent au-dessus dans les deux tailles.

## Les autres états, pas dessinés
- **Pseudo déjà pris ou refusé** : même ligne d'erreur que le code inconnu.
- **« C'est ton code », « Déjà ton ami »** : à la place de « Aucun joueur avec ce code ». Ami trouvé : retour à la liste, il y est.
- **Ça charge, pas de réseau** : une ligne à la place des noms, jamais « Personne » pendant que ça charge. « Toi » et « Jouer » marchent toujours.
- **Un ami sans temps** n'est pas dans la liste du niveau. **Pas de temps à toi, mais tes amis en ont** : la carte pleine, ouverte sur « Amis ».
- **Supprimer sans réseau, ou si ça échoue** : la question reste ouverte, une ligne d'erreur avec sa croix au-dessus des boutons, rien n'est effacé, ni ici ni là-bas. Pendant l'envoi, les deux boutons ne répondent plus.
- **Déjà connecté, ou déjà invité** : on arrive droit sur l'île, « Jouer » est là.
- **« Se connecter » depuis « Monde »** : la même feuille, avec un titre pour « Monde », « Compare-toi au monde » par exemple.
- **Google annulé ou en échec** : retour au jeu, toujours invité, rien de perdu.

## Pour le développeur et l'artiste
- Le champ doit être un vrai champ de la page, sinon le clavier du téléphone risque de ne pas s'ouvrir (**supposé**). Coller, minuscules, espaces et tirets acceptés. Six signes, montrés trois par trois ; pseudo de 3 à 12 lettres ou chiffres (`docs/developpeur/multijoueur.md`).
- **Bouton Google** : voir plus haut. Seule exception à notre police et à nos couleurs.
- **Se connecter ne perd rien** : les records, hauts faits et Uravi du téléphone et ceux du compte se réunissent, le meilleur temps gagne. Sans cela, « Tu gardes toute ta progression » est faux et ne doit pas s'afficher. La copie du téléphone reste tant que la base n'a pas répondu.
- **Après Google** : le pseudo si c'est la première fois, puis l'endroit d'où il venait (les amis, l'onglet touché, ou « Compte ») : c'est `apres` dans le [contrat](../developpeur/page/CONTRAT.md). Depuis `/`, le jeu ne se recharge pas.
- **« Compte », le pseudo et la suppression sont aussi dans la page** (même contrat) : mêmes tailles et mêmes couleurs que sur les planches.
- **Depuis son lien avec clé**, le bouton de Google ne peut pas être affiché (même contrat). Mon conseil : pas d'ouverture là, on arrive droit sur l'île comme aujourd'hui, et « Compte » mène à `/`. **Au chef de trancher.**
- **Si les données de l'invité vont un jour dans la base**, « Compte » devra aussi permettre de les effacer. Tant qu'elles restent dans le téléphone, le dessin suffit.
- L'ouverture passe avant le chargement du jeu : l'île y est donc une image toute faite, sans la roue (voir « Quatre retouches »). « Confidentialité » est dans l'étude, je l'ai ajouté en haut à droite.
- **La roue reste sur l'île**, avec « Son » et « Compte » (tranché par le chef) ; en jeu, le haut-parleur seul. La planche de la charte est à corriger.
- « Supprimer » n'efface la copie du téléphone qu'une fois la réponse de la base reçue.
- Un record ne garde aujourd'hui que le temps et le jour : il faut aussi garder **l'Uravi utilisé**. Les anciens n'en ont pas : rond vide.
- L'image des Uravi dans les listes est une image toute faite, jamais une scène 3D ouverte à ce moment-là.
- Les onglets, « Ajouter un ami » et « Se connecter » prennent le doigt en plus de « Jouer » ; le reste de la carte le laisse passer.
- Deux touffes de fleurs à déplacer, à (2,6 ; 1,0) et (3,3 ; 1,7) : elles cachent les boules.
- Charte à compléter : l'image d'un Uravi dans une liste, qu'il a demandée, les onglets, la case, les icônes « copier », « crayon » et « compte », la coche nuit de « Copié », le mot souligné, et « Supprimer » en crème, aussi grand que « Garder ».

## Limites
- **Vu** sur images seulement, dans les deux tailles ; rien n'a été essayé au doigt.
- Debout, la carte pleine cache le bas des petites boules. La bille sur l'îlot reste visible.
- Pas essayés : le défilement de la liste, et les vrais mots de « textes » à la place des barres.
- **Supposé** : que l'invité comprenne que la case ne le concerne pas, et que « progression » dise bien records, hauts faits et Uravi.
- **Supposé** aussi : qu'on cherche son compte derrière la roue, qu'on pense à toucher un ami pour le retirer, et que deux feuilles se lisent « copier ».
- Refaire les images, 1 min : `python -m outils.pc sh espace/ux/amis.sh /tmp/m182`, puis `python3 -I espace/ux/amis_planche.py /tmp/m182 docs/ux/comptes_amis`.

## La page codée, regardée avant la pose (M192, version 673996d)
**À revoir : un seul point bloque, le 1. Le reste ressemble aux planches, debout et couché.** « Vu » sur captures, faux Google et faux Supabase.
1. **Ouverture et feuille Google, « Confidentialité » : bloque.** Le lien mène à une page qui n'existe pas, juste où l'on demande un accord. Cacher le lien dans `ecrans.js` jusqu'à ce que la page de « textes » soit validée et posée ; le remettre avant le premier ami.
2. **Pseudo, première fois : plus tard.** « Retour » montre l'île mais ramène à l'écran d'avant : mettre la flèche (`makeBack`, ligne 150).
3. **Ouverture debout : plus tard.** Les mots de 17 passent sur les nuages blancs, lettres collées par le contour, trait de « Confidentialité » perdu dans le blanc. Ôter de l'image les nuages derrière les mots.
4. **Google bloqué : plus tard.** La case reste alors qu'elle ne sert plus, et « Pas de réponse » n'a pas la croix des autres erreurs. Cacher la case, mettre la croix.
5. **Envoi du pseudo : plus tard.** Le bouton pâlit seulement, jusqu'à 15 s sans un mot : y écrire que ça part.
6. **Tailles : plus tard, avec tout le jeu.** « Retour » 62 et lettres de 15 (charte : 52 et 17), traits soulignés de 2 (charte : 1,5).

**Pas vu** : la feuille titrée « Tu joues en invité » (la même que « Ajoute tes amis », lu dans le code). **Supposé** : le vrai bouton Google, le vrai clavier, son pliant, ce qu'on voit si les réglages tardent (jusqu'à 4 s).

## La feuille des amis codée, regardée avant la v26 (M200, version f45d161)
**Bon : rien ne bloque.** Vu sur captures à 360x614, debout, faux Google et faux Supabase : code et « Copié », code faux, liste vide, douze amis, « Retirer » puis « Annuler », sans réseau. Mêmes places, mêmes boutons que sur les planches ; la dernière ligne est coupée au milieu, puis entière en bout de liste.

**Plus tard**, du plus gênant au moins gênant :
1. **Après « Retirer »** (vu) : la ligne reste identique, seuls le mot du bouton et le nombre changent ; on peut douter que c'est fait. Pâlir l'image et le nom, garder « Annuler » net.
2. **« Pas de réseau » dans la liste** (vu) : pas de croix, contrairement aux autres erreurs, et rien pour réessayer sur place, il faut fermer et rouvrir (lu dans le code). Mettre la croix, et recharger quand on touche la ligne.
3. **Première ligne touchée** (supposé, d'après `compte.css`) : même couleur que la bande « Tes amis », sans trait entre les deux. Un trait fin suffit.
4. **« Retour »** (vu) : 62 et lettres de 15, déjà noté en M192.

**Pas vu** : l'île avec les trois boules (`docs/developpeur/amis_ile.png` n'existait pas encore), la feuille couchée, « Chargement », le vrai clavier, son téléphone.
