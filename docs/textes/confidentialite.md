# Page de confidentialité (M183)

**Pas encore validée.** L'utilisateur la lit et la valide avant le premier invité. Écrite d'après `docs/developpeur/multijoueur.md`, `docs/developpeur/page/CONTRAT.md`, les tables et les pages de Google, Supabase et de la CNIL. Nous ne sommes pas juristes.

## Avant de l'ouvrir
### À remplir
| Dans la page | Qui le sait |
|---|---|
| [NOM], [MAIL DU JEU], [DATE] | l'utilisateur |
| [HÉBERGEUR ET PAYS DU SERVEUR] | l'administrateur : le serveur qui envoie le jeu et garde les copies |

### À régler, sinon la page ment
| Ce que dit la page | Ce qui manque aujourd'hui | Qui |
|---|---|---|
| le mail est effacé avec le compte | Supabase peut écrire chaque connexion, **avec le mail**, dans un journal de la base (`auth.audit_log_entries`) que la suppression du compte ne vide pas. À couper **avant le premier compte** : « Authentication », « Audit Logs », « Write audit logs to the database » | administrateur |
| un compte qui ne sert plus est effacé | celui qui se connecte avec Google puis s'arrête avant le pseudo a un compte, avec son mail, mais pas de ligne dans `players` : la commande des deux ans ne le voit jamais | developpeur, `docs/developpeur/supabase/LISEZMOI.md` |
| notre serveur ne note pas les visites | vrai pour le programme du site (`serveur/site/site.py`) ; pas vérifié pour ce qui est devant lui (Traefik) ni chez l'hébergeur | administrateur |
| les journaux techniques restent un jour | c'est la durée de l'offre gratuite, lue dans la [page de Supabase](https://supabase.com/docs/guides/telemetry/logs). À changer si l'offre change | administrateur |
| deux personnes peuvent tout lire | c'est ce que dit l'étude. Si quelqu'un d'autre, ou une IA, peut lire la base ou les copies, il faut l'écrire | utilisateur |

### À décider par l'utilisateur
- **La raison donnée par la loi.** La CNIL demande de l'écrire. J'ai mis « l'exécution d'un contrat » pour le compte et « l'intérêt légitime » pour la protection contre les abus : c'est le choix qui me paraît juste, un juriste peut en préférer un autre.
- **Le bouton Google à l'ouverture** : il vient de chez Google, qui voit donc l'adresse Internet de tout le monde, même de celui qui joue en invité. La page le dit.
- **Répondre en un mois** : c'est le délai de la loi. La page le promet.

---

# LA PAGE : tout ce qui suit, et rien d'autre

# Confidentialité

Tu peux jouer sans compte. Le compte sert à voir tes amis et le classement mondial, et à garder ta progression.

## Qui est responsable
[NOM]. Pour une question ou une demande : [MAIL DU JEU].

## Si tu joues en invité
Ta progression reste dans ton navigateur. Nous ne la recevons pas.

Tu la perds si tu vides ton navigateur ou si tu changes de téléphone. Safari peut aussi l'effacer après 7 jours sans jouer.

## Si tu as un compte
**Ce que Google nous donne** : ton adresse mail, ton nom, ta photo et un numéro qui permet de te reconnaître. Le jeu n'affiche ni ton mail, ni ton nom, ni ta photo. Il ne reçoit jamais ton mot de passe.

**Ce que le jeu garde** :
- ton pseudo, ton Uravi et ton code ami ;
- la liste de tes amis ;
- tes trois meilleurs temps par niveau, avec la date et l'Uravi ;
- tes hauts faits, avec la date et le niveau ;
- le dernier jour où tu as joué.

**Ce qui sert à la sécurité** :
- l'adresse Internet et le navigateur de tes connexions ;
- combien de fois tu as envoyé quelque chose récemment, par exemple un temps ou un code ;
- si nous t'avons retiré du classement mondial pour triche.

Nous ne gardons ni ton âge, ni tes parties.

## Pourquoi
Pour te reconnaître, garder ta progression, et te montrer ta place parmi tes amis et dans le monde. Tu demandes un compte, nous gardons ce qu'il faut pour qu'il marche : la loi appelle cela « l'exécution d'un contrat ».

Ce qui sert à la sécurité évite les abus. La loi appelle cela « l'intérêt légitime ».

Rien ne sert à la publicité. Rien n'est vendu.

## Ce que voient les autres joueurs
Ton pseudo, ton Uravi et ton meilleur temps par niveau. Rien d'autre.

Tes amis les voient. Dans le classement mondial, tous les joueurs connectés peuvent les voir. Choisis un pseudo qui ne donne pas ton vrai nom.

## Qui reçoit tes informations
- **Supabase** garde les comptes pour nous, en Irlande, donc dans l'Union européenne. Ses journaux techniques et ses demandes d'aide peuvent être traités dans d'autres pays, avec un contrat type de la Commission européenne. [Ce contrat](https://supabase.com/legal/dpa)
- **Google** sait que tu te connectes à Uraviton. Quand son bouton s'affiche, Google voit ton adresse Internet, même si tu joues ensuite en invité. Google a des serveurs dans le monde entier et peut traiter tes informations hors d'Europe. Il suit pour cela l'accord entre l'Union européenne et les États-Unis, et ailleurs des contrats types de la Commission européenne. [Ce que fait Google](https://policies.google.com/privacy?hl=fr), [hors d'Europe](https://policies.google.com/privacy/frameworks?hl=fr)
- **[HÉBERGEUR ET PAYS DU SERVEUR]** : le serveur qui envoie le jeu à ton téléphone et garde nos copies. Il ne note pas tes visites.

[NOM] et l'administrateur du serveur peuvent lire tout ce que garde le jeu. Personne d'autre chez nous.

## Combien de temps
Jusqu'à ce que tu supprimes ton compte. Si tu ne joues pas pendant deux ans, nous le supprimons dans l'année qui suit.

## Supprimer ton compte
Dans le jeu : la roue, « Compte », « Supprimer mon compte ». Tout est effacé tout de suite, chez Supabase et dans le téléphone où tu le fais. On ne peut pas revenir en arrière. Seuls les journaux techniques de Supabase restent encore un jour.

Nous faisons une copie de secours par semaine, gardée un mois au plus. Tes informations y restent jusque-là. Si nous devons nous servir d'une copie, nous effaçons de nouveau les comptes supprimés.

Ton compte Google ne change pas. Tu peux y retirer Uraviton dans [tes applications connectées](https://myaccount.google.com/connections).

## Moins de 15 ans
Il faut l'accord d'un parent pour ouvrir un compte. Un parent peut nous écrire pour le faire supprimer.

## Tes droits
Écris à [MAIL DU JEU] pour :
- savoir ce que nous gardons sur toi, et en recevoir une copie ;
- faire corriger ou effacer une information ;
- demander que nous arrêtions de nous en servir, pour toujours ou pour un moment.

Nous répondons en un mois au plus.

Si la réponse ne te va pas, tu peux te plaindre à la [CNIL](https://www.cnil.fr/fr/plaintes), qui protège les informations personnelles en France.

Page mise à jour le [DATE].
