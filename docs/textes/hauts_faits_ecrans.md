# Hauts faits : les mots des images de M114, relus (M123)

**Depuis M131, les phrases de ces images sont remplacées** : elles parlaient de choses absentes du jeu. Les nouvelles sont dans `hauts_faits.md`. Les remarques sur la coche et l'Uravi bleu valent toujours.

Les 15 images `docs/artiste/hauts_faits/liste_*.jpg`, sauf `liste_icones`. Je les ai regardées une par une.

**À refaire avant de les montrer : 11 images sur 15.** Le plus grave : l'Uravi bleu, sur quatre images, dévoile un vrai haut fait caché.

## Image par image
| Image | Actuel | À mettre |
|---|---|---|
| `liste_5` | Tomber 100 fois | **Tomber 100 fois en tout** |
| `liste_5_large` | Tomber 100 fois | **Tomber 100 fois en tout** |
| `liste_600_1` | | rien à changer |
| `liste_600_2` | Tomber, puis finir en moins de 50 s | **Finir en moins de 50 s malgré une chute** |
| `liste_600_3` | Tomber, puis finir en moins de 50 s | **Finir en moins de 50 s malgré une chute** |
| `liste_600_4` | | rien à changer |
| `liste_600_5` | | rien à changer |
| `liste_600_large_1` | | rien à changer |
| `liste_600_large_2` | Tomber, puis finir en moins de 50 s | **Finir en moins de 50 s malgré une chute** |
| `liste_detail_1` | l'Uravi bleu | aucun mot ; **l'Uravi jaune** |
| `liste_detail_2` | hier | **Hier** |
| | Monter sur le / plus haut rocher | mêmes mots, coupés ainsi : **Monter sur / le plus haut rocher** |
| `liste_detail_large` | l'Uravi bleu | aucun mot ; **l'Uravi jaune** |
| `liste_fin_1` | l'Uravi bleu | aucun mot ; **l'Uravi jaune**, et **une coche** sur l'icône |
| `liste_fin_2` | Monter sur le / plus haut rocher | mêmes mots, coupés ainsi : **Monter sur / le plus haut rocher**, et **une coche** sur l'icône |
| `liste_fin_large` | l'Uravi bleu | aucun mot ; **l'Uravi jaune**, et **une coche** sur l'icône |

## Pourquoi
- **L'Uravi bleu** : dans le jeu, c'est la récompense du haut fait caché `minute` (`jeu/regles/memoire.gd`, `FEATS`). Un chrono dans Le jardin qui donne le bleu, c'est presque le vrai. Le jaune se gagne à la première arrivée : il ne dévoile rien. L'erreur venait de mes exemples de M111.
- **Tomber 100 fois** : sous « N'importe quel niveau », on peut comprendre 100 chutes dans un même niveau. « En tout » est déjà dans « Rouler 10 km en tout ».
- **Tomber, puis finir en moins de 50 s** : on ne sait pas si les 50 s partent du départ ou de la chute.
- **hier** : le seul texte de l'écran sans majuscule. Pareil pour « Aujourd'hui ».

## La fin d'un niveau : la phrase se lit-elle comme gagnée ?
**Pas toujours, le problème existe.**
- `liste_fin_1` : oui. « Uravi débloqué » et le temps, 0:38,2, le disent.
- `liste_fin_2` : non. « Monter sur le plus haut rocher », juste au-dessus de « Recommencer », se lit comme la prochaine chose à faire. La plupart des hauts faits seront dans ce cas : sans Uravi, sans chiffre.

**Correction : une coche sur l'icône, aucun mot.** La phrase reste la même partout, rien en dessous, et la carte garde sa taille. Seulement à la fin d'un niveau : dans la liste et le détail, tout est déjà gagné.

S'il faut un mot : **« Réussi »**, en petit au-dessus de la phrase. Il se lit bien aussi, mais il agrandit la carte. Écarté : « Gagné », on croit que c'est la partie.

Les deux, essayés à leur place : `docs/textes/fin_coche.jpg` (coche, coche, « Réussi »). C'est un essai : le dessin et la couleur de la coche sont à l'artiste.

## Regardé et gardé
- **Tes hauts faits** : ce titre dit que tout est déjà gagné.
- **N'importe quel niveau** : juste. Un peu moins naturel au-dessus de « Finir 10 niveaux », mais je n'ai pas trouvé plus clair.
- **Retour** : vers l'île dans la liste et à la fin, vers la liste dans le détail. Le dessin change comme il faut.
- **1er décembre**, **28 décembre** : justes. Seule sur la ligne du niveau, la date se comprend sans « Obtenu le ».
- **Ton record**, **Nouveau record**, **2,8 s de mieux**, **Recommencer** : les mots de l'arrivée.
- **Uravi débloqué** : clair, l'image montre lequel.
- **Le jardin**, **Les ruines**, **La bambouseraie**, **Le col enneigé** : bien écrits. Seul Le jardin existe ; les 26 autres noms n'apparaissent sur aucune image.
- Aucune phrase d'un vrai haut fait caché.

## Pour refaire les images (artiste)
1. `docs/textes/hauts_faits.json` est déjà corrigé : phrases, « Hier », Uravi jaune du détail. Des espaces insécables y règlent les coupures, et empêchent « 50 / s ».
2. Dans `espace/artiste/vitrines/m114_fin.gd`, `ENDS` : `"bleue"` devient `"jaune"`.
3. Dans `espace/artiste/vitrines/m114/carte.gd` : la coche.
4. `python espace/artiste/m114.py DOSSIER 5 5_large 600_2 600_3 600_large_2 detail_1 detail_2 detail_large fin_1 fin_2 fin_large`

Essayé dans une copie en 360x614 : `5`, `600_3`, `detail_1`, `detail_2`, `fin_1`, `fin_2` ; en 932x516 : `detail_large`, `fin_large`. Rien de coupé. Pas repris en photo : `5_large`, `600_2`, `600_large_2`, qui montrent les mêmes phrases.

## Vu en passant, pour l'artiste
- « Traverser le pont sans toucher les bords » (`liste_600_4`) a l'icône de « Passer sous le pont » : une flèche sous une arche. On passe dessus, pas dessous.
- Les ronds 1, 2 et 3 sont des doigts, pas des textes du jeu : le dire à l'utilisateur en montrant les images.
