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

## À savoir
- `TAILLES=360x614,390x844,932x516 python espace/artiste/regarder.py DOSSIER SCENE INSTANTS arguments` donne les images par taille. Serveur chargé (plus de 30) : 10 s de jeu prennent plusieurs minutes, le lancer en arrière-plan.
- Suite prévue par le chef : M135, tous les raccords des murs propres.
