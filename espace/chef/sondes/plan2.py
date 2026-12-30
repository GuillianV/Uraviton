s=open('PLAN.md').read()
def r(a,b):
    global s
    assert a in s,a
    s=s.replace(a,b,1)
r("**La v7 passe avant ; la v8 ne se publie qu'après son avis sur la v7**, et l'habillage de l'île d'accueil attend cet avis.","**La v7 sort avant ; la v8 se publie dès qu'elle est prête, sans attendre son avis sur la v7** (17:01 UTC : « Même si je confirme pas la v7 envoie la v8 »). L'île d'accueil reprend le style de l'île de la v7. Un avis sur la v7 entre-temps : pris dans la v8 si c'est court, sinon dans la suivante.")
r("; avis v7 ; habillage de l'île d'accueil ; branchement","; habillage de l'île d'accueil, dès que l'artiste est libre ; branchement une fois la v7 publiée")
open('PLAN.md','w').write(s)
open('espace/chef/notes.md','a').write("""
- 29/12, 17:01 UTC, accord : la v8 se publie dès qu'elle est prête, SANS attendre son avis sur la v7 ; l'habillage de l'île d'accueil n'attend plus non plus (style de l'île v7). Remplace la note de 16:53. La v7 sort quand même avant. M053 complétée. Artiste : feuilles et boules, puis île d'accueil, dès M051 rendue et les retouches de la v7 faites.
""")
