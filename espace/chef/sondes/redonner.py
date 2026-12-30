import json,subprocess
E=[json.loads(l) for l in open('/partage/journal.jsonl')]
def full(i): return "\n".join(e['text'] for e in E if e.get('id')==i and e['kind'] in('donnee','complement'))
def give(t,x): print(len(x.split()),subprocess.run(['python','-m','outils.missions','donner','developpeur',t,'--texte',x],capture_output=True,text=True))
give("V13, 3 : tous les raccords des murs propres",full('M107').replace("\nNe découpe pas encore le chemin : même code, mission suivante.",""))
give("V13, 4 : brancher les textes revus",full('M108'))
give("V13, 5 : pas de saccade au départ","L'image ne change pas : avant/après aux mêmes endroits.\nLes premières secondes tombent à 12 images/s chez lui, chargement compris. Dessine chaque matière une fois derrière l'écran de chargement avant de le lever, herbe, objets, choc et confettis compris. Mesure la pire image des 5 premières secondes, avant et après, et le temps de chargement.\nUne seule commande refait tout pour un autre niveau : écris-la dans docs/developpeur/.\nFini : verifier et navigateur_partie passent, chiffres et images rendus. Pas publié.")
