# Page de confidentialité (M183, corrigée en M190 et M196)

**Pas encore validée.** L'utilisateur la lit et la valide avant le premier invité. Écrite d'après `docs/developpeur/multijoueur.md`, `docs/developpeur/page/CONTRAT.md`, les tables, les réponses de l'administrateur (30/12/2026, 16:56 UTC) et les pages de Google, Supabase, Anthropic et de la CNIL. Nous ne sommes pas juristes.

La page dit ce qui est vrai **aujourd'hui**. Quand une chose est réglée, on change la phrase avec « Phrases prêtes ».

## Avant de l'ouvrir
### À remplir par l'utilisateur
[NOM], [MAIL DU JEU], [DATE].

### À régler
| Aujourd'hui | Ce qu'il faut faire | Qui |
|---|---|---|
| Le journal des connexions garde le mail, même quand le compte est supprimé. La page le dit | Dire oui ou non pour le couper. Si oui : « Authentication », « Audit Logs », « Write audit logs to the database », puis **vider ce qui est déjà écrit** (`auth.audit_log_entries`) : la page de Supabase ne dit pas que couper efface les anciennes lignes. Ensuite, phrases 1 | utilisateur, puis administrateur |
| Aucune copie de secours. La page le dit | Faire la copie et la remettre une fois en place. Ensuite, phrases 2 | administrateur |
| Anthropic garde 30 jours, ou 5 ans si le réglage qui sert à améliorer Claude est allumé. On ne sait pas s'il l'est : la page donne les deux durées | Regarder le [réglage](https://claude.ai/settings/data-privacy-controls) du compte Claude qui administre. Je conseille de l'éteindre. Ensuite, phrase 3 | utilisateur |
| On ne sait pas si ce compte Claude est personnel ou professionnel. Le contrat d'Anthropic pour les données des autres (avec les contrats types européens) va avec ses [offres professionnelles](https://privacy.claude.com/en/articles/7996862-how-do-i-view-and-sign-your-data-processing-addendum-dpa) | Dire lequel. S'il est personnel, demander à un juriste s'il peut lire les mails des joueurs, ou lui retirer cet accès | utilisateur |
| Claude Code garde aussi ses conversations sur l'ordinateur où il tourne, 30 jours d'habitude. La page dit « peut aussi rester chez nous » | Dire si l'IA qui administre fait pareil, et combien de temps | administrateur |

Réglé : le serveur est chez OVH, à Roubaix, et ne note pas les visites ; [NOM] et Claude sont les seuls à lire la base. Ce qu'OVH note sur son réseau reste inconnu, la page le dit. Le site passe par Cloudflare, dont voici la [politique](https://www.cloudflare.com/privacypolicy/).

À surveiller : « entre 30 jours et deux mois » n'est vrai que si l'administrateur lance `3_sans_pseudo.sql` chaque mois. Il l'a accepté ; première fois fin janvier 2027. « un jour » pour les journaux techniques est la durée de l'offre gratuite de [Supabase](https://supabase.com/docs/guides/telemetry/logs). À changer si l'offre change. Le chemin « la roue, Compte, Supprimer mon compte » est celui des croquis : à relire quand l'écran est dans le jeu.

### Phrases prêtes
**1. Une fois le journal coupé et vidé**

| Où | Aujourd'hui | Après |
|---|---|---|
| « Ce qui sert à la sécurité » | un journal de tes connexions, avec ton adresse mail ; | ligne enlevée |
| « Supprimer ton compte » | Ton compte, ton pseudo, tes amis, tes temps et tes hauts faits sont effacés tout de suite, chez Supabase | Ton compte, ton adresse mail, ton pseudo, tes amis, tes temps et tes hauts faits sont effacés tout de suite, chez Supabase |
| « Après, il reste » | le journal de tes connexions, avec ton adresse mail, chez Supabase. Nous n'avons pas encore fixé quand nous l'effaçons ; | ligne enlevée |
| « Combien de temps », compte sans pseudo | Ton adresse mail reste ensuite dans le journal de tes connexions. | phrase enlevée |

**2. Une fois la copie de secours en place et essayée**

| Où | Aujourd'hui | Après |
|---|---|---|
| « Supprimer ton compte » | Nous ne faisons pas encore de copie de secours. | Nous faisons une copie de secours par semaine, gardée un mois au plus. Tes informations y restent jusque-là. Si nous devons nous servir d'une copie, nous effaçons de nouveau les comptes supprimés. |
| OVH, si la copie est sur ce serveur | OVH nous loue le serveur qui envoie le jeu à ton téléphone. | OVH nous loue le serveur qui envoie le jeu à ton téléphone et garde nos copies de secours. |

**3. Une fois le réglage de Claude connu**, dans « Anthropic »

| Aujourd'hui | Réglage éteint | Réglage allumé |
|---|---|---|
| c'est gardé 30 jours en général, ou 5 ans si nous acceptons que cela serve à améliorer Claude. | c'est gardé 30 jours en général. | c'est gardé 5 ans en général, et cela sert à améliorer Claude. |

« En général » reste : Anthropic garde plus longtemps ce qui enfreint ses règles ou ce que la loi demande ([durées](https://privacy.claude.com/en/articles/10023548-how-long-do-you-store-my-data)).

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
- un journal de tes connexions, avec ton adresse mail ;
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
- **OVH** nous loue le serveur qui envoie le jeu à ton téléphone. Il est à Roubaix, en France. Notre serveur ne note pas tes visites. Nous ne savons pas ce qu'OVH note sur son réseau.
- **Cloudflare**, une entreprise américaine, relie ton téléphone à notre serveur. Elle voit ton adresse Internet, même si tu joues en invité. Elle peut la traiter aux États-Unis et dans d'autres pays hors d'Europe. Elle suit pour cela l'accord entre l'Union européenne et les États-Unis, ou des contrats types de la Commission européenne. [Ce que fait Cloudflare](https://www.cloudflare.com/privacypolicy/) (page en anglais)
- **Anthropic**, une entreprise américaine, reçoit ce que lit Claude, son IA, quand elle administre le jeu. D'après Anthropic, c'est gardé 30 jours en général, ou 5 ans si nous acceptons que cela serve à améliorer Claude. Anthropic peut le traiter aux États-Unis et dans d'autres pays hors d'Europe. Elle suit pour cela des décisions ou des contrats types de la Commission européenne. [Combien de temps](https://code.claude.com/docs/en/data-usage), [hors d'Europe](https://www.anthropic.com/legal/privacy) (pages en anglais)

## Qui peut lire tes informations chez nous
[NOM], et Claude, une intelligence artificielle. Claude administre le jeu et elle est reliée à la base où sont les comptes. Les deux peuvent lire tout ce que garde le jeu, et aussi ton adresse mail, ton nom et ta photo.

Personne d'autre chez nous.

## Combien de temps
Jusqu'à ce que tu supprimes ton compte. Si tu ne joues pas pendant deux ans, nous le supprimons dans l'année qui suit.

Si tu t'arrêtes avant de choisir un pseudo, ton compte existe déjà, avec ton adresse mail. Nous l'effaçons entre 30 jours et deux mois après sa création. Ton adresse mail reste ensuite dans le journal de tes connexions.

## Supprimer ton compte
Dans le jeu : la roue, « Compte », « Supprimer mon compte ». Ton compte, ton pseudo, tes amis, tes temps et tes hauts faits sont effacés tout de suite, chez Supabase et dans le téléphone où tu le fais. On ne peut pas revenir en arrière.

Après, il reste :
- le journal de tes connexions, avec ton adresse mail, chez Supabase. Nous n'avons pas encore fixé quand nous l'effaçons ;
- des journaux techniques, pendant un jour, chez Supabase ;
- ce que Claude a déjà lu, chez Anthropic, pour la durée écrite plus haut. Cela peut aussi rester chez nous, dans l'historique de Claude.

Nous ne faisons pas encore de copie de secours.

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
