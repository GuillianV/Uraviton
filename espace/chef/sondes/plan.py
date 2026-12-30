p='PLAN.md'; t=open(p).read()
a=t.index("## Version 13 :"); b=t.index("## Règles du niveau")
s=t[a:b]
i=s.index("2. **Performances**"); j=s.index("**Hauts faits :")
s=s[:i]+"""2. **Textes revus** (M102, poste « textes ») : « soit concis, soit précis ». Enlever d'abord, réécrire ensuite, tout ranger dans `jeu/textes/textes.json` ; le développeur branche.
3. **Raccords des murs** (M099) : « c'est pas bien, à tous les endroits où les murs n'ont pas des jonctions qui sont propres ». Tous les raccords, en corrigeant la règle qui construit les murs. Planche avant/après à lui montrer. Le tracé et la conduite ne changent pas : ses deux moments pénibles venaient de là, pas de la conduite.
4. **Performances** : 120 images par seconde sur le pliant ouvert, 60 tenues sur le téléphone habituel, **sans enlaidir** : images avant/après aux mêmes endroits, aucune différence visible à taille réelle. Mesuré en v12 : 46 et 47 au début du niveau puis 55 à 60 ; pliant 60 à 85.

| Quoi | Qui | Quand |
|---|---|---|
| Banc d'essai, une page qui coupe une chose à la fois ; l'utilisateur la met en ligne à part | développeur, M098 | d'abord |
| Sol, murs et mer dessinés une seule fois, ombre de la bille calculée dans le sol | artiste, M101 | sans attendre le banc |
| Chemin coupé en morceaux ; matières dessinées derrière le chargement | développeur, M100 | après les raccords |
| Mer et ciel moins chers | artiste | après M101 |
| Ne pas dessiner ce qui est caché, objets allégés, images compressées, filtre du sol, herbe | à voir | selon les chiffres du banc ; ce qui ne rapporte rien ne se garde pas |
| Résolution et lissage | personne | dernier recours |

Tout ceci est supposé tant que le banc n'a pas parlé. Ensuite le testeur : murs rejoués, trajets, chutes et temps pareils, rien qui apparaît d'un coup. Puis mes contrôles et la publication.

"""+s[j:]
k=s.index("**Textes** : «"); s=s[:k]+"**Police et dessin des boutons : v14**, on n'y touche pas.\n\n"
s=s.replace("## Version 13 : l'île sans textes, puis les performances","## Version 13 : les textes, les raccords des murs, les performances")
s=s.replace("les idées mal comprises ne partent pas, puis","les idées mal comprises ne partent pas, « textes » relit, puis")
open(p,'w').write(t[:a]+s+t[b:])
open('espace/chef/notes.md','a').write("""- 30/12, 06:48 à 06:54 UTC, accords : v13 = île sans textes + textes revus + raccords des murs + performances (détail dans PLAN). Données vers 06:59 : M098 (dév., banc d'essai, PAS publié : transmettre à l'utilisateur le dossier, la commande, et le format exact d'une ligne « banc »), M099 (dév., raccords), M100 (dév., découpe + matières au chargement), M101 (artiste, sol en un passage), M102 (textes). Ensuite : M097 rendue -> juge sur idee_*.jpg sans explication, puis « textes » relit, puis l'utilisateur ; textes.json -> branchement au développeur ; M101 -> mer et ciel ; tout fini -> testeur. Pistes D, E, F, H seulement avec les chiffres du banc. Pas de mission sur la poussée aux deux moments pénibles.
- Règles nouvelles de ma fiche (9 et 10) : aucun texte affiché sans « textes » ; un dessin se comprend sans légende.
""")
