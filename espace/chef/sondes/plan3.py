s=open('PLAN.md').read()
k='## Version 8 : le menu est une île'
assert k in s
s=s.replace(k,'''## Une île plus fournie (avis de l'utilisateur sur l'île habillée, 29/12, 17:07 UTC)
« Ouai ca fait grave vide, on pourrait pas bake le niveau sur blender directement une fois fini ? » La forme lui plaît, le décor manque. **La v7 sort quand même telle quelle** ; ceci part avec la v8 si c'est prêt, sinon juste après, sans retarder le menu.
- **Ce qu'on voit du chemin, à hauteur de caméra**, pas d'en haut : petites forêts, buissons, hautes herbes, fleurs, rochers, ruines. Toujours vrais : trous et virages lisibles, bille jamais cachée, couloir du grand vol libre.
- **Essai de cuisson, un seul passage** : lumière et ombres des objets fixes calculées dans Blender (Cycles), la bille seule garde son ombre en direct. Avant et après : image, triangles, appels de dessin, Mo. Pas de gain, ou plus laid : on ne le fait pas. Se refait par une commande si le tracé bouge.
- **Budget** : 110 000 triangles était supposé. La v7 dira si son téléphone tient ; mais à 59 images par seconde, l'écran est au maximum : cela prouve que ça passe, pas combien il reste. *Proposé* : monter par paliers, une version à la fois, en lisant les lignes `images`.
- Ordre de l'artiste : retouche v7, feuilles et boules, essai de cuisson, île d'accueil, île fournie.

'''+k,1)
open('PLAN.md','w').write(s)
open('espace/chef/notes.md','a').write("""
- 29/12, 17:07 UTC, accord : île habillée vue par l'utilisateur, « ca fait grave vide ». v7 sort quand même. Ensuite île bien plus fournie (vue du chemin) et cuisson dans Blender, essai court d'abord (M057, artiste). Détail dans PLAN.md. J'avais regardé ces images et noté « conforme » sans voir qu'elles étaient vides : à chaque image, se demander aussi si le bord du chemin est rempli, à hauteur de caméra.
- Après la v7 : lire les lignes images ; après l'essai : mission « île fournie » avec un budget par palier.
""")
