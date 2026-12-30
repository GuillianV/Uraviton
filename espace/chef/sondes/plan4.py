p='PLAN.md'; s=open(p,encoding='utf-8').read()
a="## Règles du niveau\n"; assert s.count(a)==1
s=s.replace(a,a+"""- **L'effet « waouh » réservé aux experts**, pour tous les niveaux. Mot de l'utilisateur, 15:25 UTC : « C'est le but du level designe l'effet woaw et unique que seul un joueur experimenté peu trouver ». Un niveau garde des passages spectaculaires qu'on trouve par sa vitesse et sa maîtrise ; un raccourci non prévu découvert par un joueur n'est pas un défaut, on le garde ; le débutant finit toujours par la voie normale. *Proposé, pas ses mots* : rien dans le jeu ne signale ces passages ; un raccourci que tout le monde trouve du premier coup lui est signalé, pas bouché.
""")
open(p,'w',encoding='utf-8').write(s)
