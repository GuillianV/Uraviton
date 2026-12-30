# Inventaire de tout ce qu'on voit (M142)

Pour l'artiste : choisir **une seule variante** de chaque chose, sans ouvrir le code. Aucun style n'est proposé ici.

**État regardé** : le jeu du 30/12 à 12:48 UTC, avant les textes de la v13 (dernier changement des écrans : `95f7f60`). Tout est à sa vraie taille en 360x614, sauf ce qui est écrit « grossi ». Ouvrir les images à 100 %. Les nombres sont en unités du jeu, dessiné en 390 de large : 1 unité = 0,92 px sur son téléphone. **Cadre rose = cette pièce détonne** ; quand ce sont deux pièces ensemble, c'est écrit dans le tableau. C'est mon avis ; les comptes, eux, sont lus dans `jeu/interface` et `jeu/accueil`, et vus à l'écran.

## Ce qui détonne, du plus au moins
1. **Deux familles de papier** : les feuilles ont des coins droits et un trait en haut ; la carte, la bulle et tous les boutons sont arrondis (`feuille.gd`, contre `carte_niveau.gd` et `noms_lieux.gd`).
2. **Le même bouton change de forme** : « Jouer », « Recommencer » et le son ont 2 variantes chacun. Le son est un rond en jeu, une pastille avec un mot sur l'île, derrière la roue.
3. **14 tailles de lettres**, dont 20, 19, 18, 17, 16 et 15 qui se suivent.
4. **Deux couleurs à plusieurs sens** : le jaune dit « sous le doigt », « haut fait » et « premier rang » ; le sombre dit « action principale » et « panneau ouvert ».
5. **Les icônes n'ont pas le même poids** : la roue est la plus grasse, l'île est un petit paysage plein, les autres sont au trait (`bouton.gd`).

## 1. Boutons et icônes
![Boutons et icônes](inventaire/boutons.png)

| Sorte | Variantes | Détonne |
|---|---|---|
| « Jouer » | 2 : île (pleine largeur, lettres 29, second mot), carte (92 px, lettres 22) | les deux ensemble |
| « Recommencer » | 2 : rond sans mot en jeu, sombre avec mot à la fin | non |
| Son | 2 : rond en jeu, pastille avec mot sur l'île | la pastille, `accueil_boutons.gd` |
| « Retour » | 1 : le seul rond avec un mot dessous ; 62 de large, les autres ronds 52 | la taille |
| Choisir un Uravi | 1 bouton ; déjà choisi, un mot seul prend sa place | non |
| Sous le doigt | 1 : jaune | non |
| Icônes | 5 dessins vus (roue, son, son coupé, recommencer, île) ; traits 3, 3,5, 4,5 et 5 | roue, île |

## 2. Panneaux, arrondis, traits
![Panneaux, arrondis et traits](inventaire/panneaux.png)

| Sorte | Variantes | Détonne |
|---|---|---|
| Panneaux | 3 : feuille, carte d'îlot, bulle | la feuille, à côté des autres |
| Arrondis | 4 : 0, 16, 26, et la moitié de la hauteur (boutons) | 0 |
| Bords | 1 épaisseur, 2 ; complet, ou en haut seulement. Anneau de la boule choisie : 3 (`feuille_atelier.gd`) | non |
| Mots sur l'image | 2 : contour (10, 7 ou 6), ou bulle | la bulle, `noms_lieux.gd` |

## 3. Lettres et couleurs
![Lettres et couleurs](inventaire/lettres_couleurs.png)

- **Police : 1**, Vegur grasse. L'utilisateur ne l'aime pas encore ; le choix se fait à part.
- **Tailles : 14**, toutes vues : 60, 46, 38, 29, 28, 26, 22, 20, 19, 18, 17, 16, 15, 13. Le second mot de « Jouer » (18) et la bulle (16) devraient partir avec les textes de la v13.
- **Couleurs à l'écran : 5 vues**, plus 1 jamais affichée. Détonne : la crème claire de l'étoile, presque la crème du papier (`feuille_arbre.gd`).
- **Écritures dans le code : 10, à part.** Nuit et crème sont écrites chacune de deux façons (`f7edd6` et `0.969, 0.929, 0.839` pour la crème) : **rien ne change à l'écran**. Deux autres sont les lampes qui éclairent les boules dans la feuille de l'atelier (`feuille_atelier.tscn`), pas des couleurs d'écran.

## 4. L'île d'accueil
![L'île d'accueil](inventaire/ile.png)

| Sorte | Modèles | Détonne |
|---|---|---|
| Arbres | 3 : chêne (2 tailles), sapin, pousse du premier jour | non |
| Herbes, fleurs, buisson | 3 herbes, 1 fleur en 2 couleurs, 1 buisson | non |
| Rochers | 2 : avec et sans mousse ; plus les pierres taillées du muret | non |
| Constructions | atelier, planches du premier jour, pont, mât | non |
| Boules | 7 Uravi | non |
| Nuages | 2 : en relief sur la mer, à plat dans le ciel (`jeu/art/ciel.gdshader`), ensemble au chargement | ceux à plat |
| Étoile | 3 : bleue sur le drapeau, claire dans la liste, en relief sur l'arbre | celle de l'arbre, déjà refusée ; elle part avec le livre |

Posées dans le code mais pas repérées sur les photos : une souche creuse et deux fougères, derrière l'arbre et l'atelier.

## 5. Les hauts faits validés, à part : pas encore dans le jeu
![Les hauts faits validés](inventaire/hauts_faits.png)

Lu dans `espace/artiste/vitrines/m114/`, vu sur `docs/artiste/hauts_faits/a_montrer.jpg`. Ce qu'ils **ajoutent** si on ne choisit pas avant :
- **« Retour » a 2 dessins** : l'île dans la liste, une flèche dans le détail. Détonne (`detail.gd`).
- **2 panneaux** : carte de fin crème et bulle sombre, arrondis 20, à côté du 16 et du 26 du jeu. Détonne.
- **2 arrondis** (20 et 11), **2 tailles de lettres** (24 et 32), **traits** 1, 2,7 et 4.
- **4 couleurs** : vert, blanc, sable clair, sable foncé. L'étoile partie, sa crème claire part aussi ; il resterait crème, sable clair, sable et sable foncé. Détonnent : le blanc à côté de la crème, et le sable foncé.
- 16 dessins de hauts faits, d'une seule façon : ils vont ensemble.

## Écrit dans le code, jamais affiché : rien à choisir
Le panneau des réglages avec son curseur et son icône (`panneau.tscn`, ouvert seulement par un test), la feuille de niveau (`feuille_niveau.tscn`, seule à écrire le sable clair `e6d8b6`), et « Niveau suivant » à la fin.

## Vu et supposé
**Vu** : toutes les variantes et tous les comptes. Les états rares (son coupé, sous le doigt, roue ouverte) sont dessinés par le vrai `bouton.gd`, hors du jeu. **Supposé** : que ces écarts gênent l'utilisateur, il n'a parlé que de la police et des boutons ; et que rien d'autre ne change avec la v13.

**Refaire** : `python espace/ux/parcours.py PHOTOS 360x614 nu`, `python espace/ux/inventaire/etats.py ETATS.png`, puis `python -I espace/ux/inventaire/planches.py PHOTOS/360x614 ETATS.png docs/ux/inventaire`.
