# Les tables Supabase : pour l'administrateur

**PAS APPLIQUÉ.** Proposition de M174, accordée en M176. À appliquer seulement après le oui de l'utilisateur. Le pourquoi, en mots simples : `docs/developpeur/multijoueur.md`.

Aucun poste d'IA n'a besoin d'un mot de passe ni d'une clé secrète. N'en mets pas ici : cette base est publique.

## Appliquer
1. Projet « Uraviton » (`eu-west-1`, Irlande), vide, « SQL Editor » : colle `1_tables.sql`, lance-le une fois. C'est tout ou rien.
2. **Avant le premier joueur**, colle `2_essai.sql`. Il crée trois faux joueurs, essaie 84 règles, puis annule tout. Il finit **toujours par une erreur, exprès** :
   - « ESSAI BON : 84 sur 84 » : c'est bon ;
   - « ESSAI RATÉ » et une liste, ou une autre erreur : n'ouvre pas le jeu, envoie-nous le texte.
3. Vérifie que `private` n'est pas dans la liste « Exposed schemas » des réglages de l'API.
4. « Authentication » : seul Google est ouvert ; ni mail, ni téléphone, ni connexion anonyme. **Celle-ci compte** : pour nos règles, un compte anonyme est un joueur comme un autre, avec amis et « monde ». L'invité du jeu n'a pas de compte et n'a droit qu'à `ping` (essayé ici, `invite.sql`). Si l'utilisateur choisit un compte invité dans Supabase, n'applique pas ces tables : elles changent d'abord.
5. Regarde « Advisors », « Security » : une alerte sur nos tables nous intéresse.

## Les deux tâches
- **Contre la pause**, quatre fois par jour : `POST https://….supabase.co/rest/v1/rpc/ping` avec l'en-tête `apikey` et la clé **publishable**. Réponse attendue : `1`. C'est la seule demande ouverte sans compte, et elle ne lit rien.
- **La copie**, chaque semaine : les commandes de la [page de Supabase](https://supabase.com/docs/guides/platform/migrating-within-supabase/backup-restore). Elle contient les mails des joueurs : dossier fermé, hors de `/base`, de `/partage` et du site ; les copies de plus d'un mois s'effacent. Remets-en une dans un projet vide avant le premier joueur, et vérifie que `auth.users` y est.

## Plus tard, à la main
| Besoin | Où |
|---|---|
| Effacer un faux temps | sa ligne dans `records` |
| Enlever un tricheur de « monde » | `hidden` à vrai dans `players` ; ses amis le voient encore |
| Changer un pseudo grossier | `pseudo` dans `players` |
| Supprimer quelqu'un | « Authentication », « Users » : tout le reste part avec |
| Deux ans sans jouer, une fois par an | `delete from auth.users where id in (select id from public.players where seen_on < current_date - interval '2 years');` |
| Un nouveau niveau, ou un parcours changé | une ligne dans `private.courses`, avant de publier la version |
| Un nouveau haut fait | une ligne dans `private.feats`, avant de publier la version |

## Essayer ici, sans Supabase
`sh espace/developpeur/sondes/supabase/essai.sh DOSSIER_NEUF` : télécharge PostgreSQL (25 Mo) dans ce dossier, crée une base jetable, applique les deux fichiers. `faux_supabase.sql` imite ce que Supabase met autour (rôles, `auth.users`, `auth.uid()`) d'après sa documentation ; l'API elle-même n'est pas imitée.
