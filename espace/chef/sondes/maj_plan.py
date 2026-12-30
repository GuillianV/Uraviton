p='PLAN.md';t=open(p).read()
def r(a,b):
    global t
    assert t.count(a)==1,(t.count(a),a[:60]); t=t.replace(a,b)
r("fait, cases de 24 m dans le jeu, *à confirmer au banc*.","fait, cases de 24 m dans le jeu, **gardées** (il tranche, 10:39 UTC).")
r("banc2 : 2x, FXAA, « Tout » trois fois | développeur, M115 ; planches et vidéos à quatre réglages : testeur, M124 | en cours, pas dans le jeu avant son choix |","banc2 : 2x, FXAA, « Tout » trois fois | développeur, M115 ; planches et vidéos à quatre réglages : testeur, M124 | banc2 fait, planches en cours |")
i=t.index("| **Lissage : il choisit le FXAA, si"); j=t.index("\n",i)
t=t[:i]+"| **Le FXAA remplace le 4x** (décidé, 10:39 UTC), repli automatique compris | développeur, M127 | après M115 |"+t[j:]
r("| Distance de disparition selon la taille | artiste | après le lissage, si le banc2 montre qu'il en faut encore |","| Distance de disparition selon la taille, et tout autre travail sur les objets | personne | **coupé pour la v13** (sa décision, 10:39 UTC) |\n| Pourquoi le Z Fold ralentit au fil de l'essai | à donner | après la v13 |")
r("Ensuite le testeur : murs rejoués, trajets, chutes et temps pareils, rien qui apparaît d'un coup. Puis mes contrôles et la publication.","""**Le banc2 sur ses deux téléphones** (30/12, un dessin, en ms) :

| | Tout, début / milieu / fin | 2x | **FXAA** | sans lissage | résolution 0,75 | sans objets | paquets d'avant | cases 48 m | cases 16 m |
|---|---|---|---|---|---|---|---|---|---|
| Habituel, 360x666 (but : 16,7) | 15,1 / 15,1 / 15,1 | 10,2 | **8,0** | 5,0 | 10,4 | 14,6 | 17,8 | 15,7 | 15,0 |
| Z Fold ouvert, 932x568 (but : 8,3) | 7,0 / 9,1 / 10,5 | 5,0 | **4,0** | 2,9 | 5,8 | 8,4 | 9,8 | 9,1 | 9,4 |

- **Mesuré** : le FXAA divise presque le dessin par deux sur les deux. **Il remplace le 4x dans la v13.** Le calcul de la bille ne coûte rien de mesurable.
- Le Z Fold ralentit pendant l'essai : ses chiffres ne se comparent qu'au « Tout » le plus proche. *Supposé* : la chaleur. À comprendre après la v13.
- **Avant de publier** : l'herbe en mouvement, le chrono et les boutons nets, le repli automatique. Si l'herbe scintille de façon gênante, on le lui dit avec une vidéo ; on ne revient pas au 4x sans lui.

**Au plus court vers la publication** : FXAA, murs, textes, démarrage sans saccade. Ensuite le testeur : murs rejoués, trajets, chutes et temps pareils, rien qui apparaît d'un coup. Puis mes contrôles et la publication.""")
open(p,'w').write(t)
n='espace/chef/notes.md'
open(n,'a').write("""- 30/12, 10:39 UTC, accord : BANC2 LU (chiffres dans PLAN). LE FXAA REMPLACE LE 4x DANS LA V13, M127 complétée : allumé. À vérifier avant de publier : herbe en mouvement (M124), chrono et boutons nets, repli automatique. S'il scintille de façon gênante : le dire à l'utilisateur avec une vidéo, NE PAS revenir au 4x de moi-même. Cases de 24 m gardées, tranché. Plus aucun travail de performances sur les objets pour la v13 : FXAA, murs, textes, saccade, publier. Après la v13 : pourquoi le Z Fold ralentit au fil de l'essai (7,0 -> 10,5 ms ; chaleur supposée).
- M132 rendue (10:40 UTC) : livre.jpg et livre_3.jpg regardées. Attend M131 (textes) pour refaire la liste, le détail, la fin et a_montrer.jpg avec ce livre ; puis montrer à l'utilisateur, en disant que le rond gris sur le rail est le doigt.
""")
