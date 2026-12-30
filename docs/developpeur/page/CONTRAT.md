# Connexion : le contrat entre la page, le serveur et le jeu (M181)

La page autour du jeu tient Google, Supabase, le pseudo et le compte. **Le jeu ne parle qu'à la page**, jamais à Google ni à Supabase. Si tout cela manque ou tombe en panne, on joue quand même.

## 1. Pour l'administrateur : ce qui se pose
Tout est dans `docs/developpeur/page/`. Rien à fabriquer ni à compiler.

| Adresse | Fichier | En-têtes |
|---|---|---|
| `/` | `index.html` : ouverture, connexion, jeu, sans barre d'avis | `Referrer-Policy: strict-origin-when-cross-origin`, `Cache-Control: no-store`, `X-Frame-Options: SAMEORIGIN` |
| `/compte/NOM` | les autres fichiers de ce dossier, sauf les `.md`. Le serveur remplace `/compte/` par `/compte/VERSION/` dans les pages et les scripts : Cloudflare fait garder un script 4 h aux téléphones, une page changée a donc d'autres adresses | `Cache-Control: no-cache` |
| `/compte/reglages.json` | écrit par le serveur, voir plus bas | `Cache-Control: no-store` |
| `/derniere.json`, `/v022/…` | les mêmes que sous `/j/CLÉ/` | les mêmes |
| `/j/CLÉ/` | `page.html`, sa ligne déjà changée (ce39a86) | **garder `Referrer-Policy: no-referrer`** |

- Sous `/`, aucun envoi (`evenements`, `avis`) : un joueur n'est pas enregistré.
- **Ne jamais ajouter `Cross-Origin-Opener-Policy: same-origin`** : la fenêtre de Google ne pourrait plus répondre.
- `Referrer-Policy: no-referrer` sur `/` ferait refuser le bouton par Google. Sur `/j/CLÉ/`, c'est lui qui cache la clé.
- **La ligne de `page.html`** : `fetch("derniere.json").then(answer => answer.json())`, tout à la fin, est devenue
  `inTime(import("/compte/compte.js")).then(compte => compte.ouvrir()).catch(() => {}).then(() => inTime(fetch("derniere.json").then(answer => answer.json())))`

**Les réglages**, trois valeurs publiques, dans l'environnement du serveur, pas dans la base :
`{"supabase": "https://….supabase.co", "cle": "sb_publishable_…", "google": "….apps.googleusercontent.com"}`
La page refuse une clé qui ne commence pas par `sb_publishable_`. Fichier absent, illisible ou faux : on joue en invité, sans page d'ouverture (essayé).

**Chez Supabase** : Google activé avec l'identifiant seul, « Skip nonce check » **coupé**, nouveaux comptes permis, tables appliquées. **Chez Google** : origine JavaScript `https://uraviton.guillian.net`. L'adresse de retour ne sert plus.

## 2. Se connecter, sans code secret
Bouton officiel de Google dans la page, en fenêtre (`popup`) : il rend une preuve signée, la page la donne à Supabase (`signInWithIdToken`), avec un nonce neuf à chaque essai. Google reçoit son empreinte, Supabase l'original. *Lu* dans [le code de Supabase](https://github.com/supabase/auth/blob/master/internal/api/token_oidc.go) : ce chemin regarde « activé », l'identifiant et le nonce, jamais le secret.

- **Depuis `/`, le jeu ne se recharge pas.**
- **Le script de Google ne se charge que sur `/`**, jamais sous `/j/CLÉ/` : il pourrait y lire l'adresse. Depuis son lien, « Se connecter » mène à `/`, puis la page fait « précédent » : la clé n'est écrite nulle part. Là, le jeu se recharge.

## 3. Les messages, pour le jeu
Même site des deux côtés : `postMessage({compte: {type, …}}, location.origin)`, et on vérifie `origin`. Le nom `uraviton` reste au journal. Un type inconnu s'ignore. Sans réponse, le jeu fait comme pour un invité.

| Sens | Message | Quand |
|---|---|---|
| jeu → page | `{type: "pret"}` | l'île est là ; la page répond `etat` |
| page → jeu | `{type: "etat", joueur: null ou {pseudo}, memoire: "", apres: null}` | réponse à `pret`, puis à chaque changement |
| jeu → page | `{type: "ouvrir", ecran: "amis", "compte", "monde" ou "liste_amis"}` | sur l'île seulement, jamais en partie |
| page → jeu | `{type: "ferme"}` | la feuille de la page est partie, l'île reprend le doigt |

- `joueur: null` : un invité. `apres` : l'écran demandé avant de se connecter, à ouvrir maintenant ; donné une fois.
- `ouvrir` : la page pose sa feuille sur le jeu. Invité : se connecter, puis `etat` avec `apres`. Connecté : `compte` montre pseudo et suppression, `amis` la feuille des amis ; `monde` et `liste_amis`, deux onglets de la carte, rendent aussitôt un `etat` avec `apres`.
- **`apres`, ce que le jeu en fait** : `amis` ou `compte`, il renvoie `ouvrir` avec le même nom ; `monde` ou `liste_amis`, il ouvre la carte sur cet onglet. Ainsi « Se connecter » ramène d'où on vient, même si le jeu s'est rechargé (lien avec clé).
- `memoire` : la fin du nom du fichier gardé, `user://memoire` + `memoire` + `.json`. Vide au départ. Un nouveau compte prend le fichier de l'invité ; si ce fichier est déjà celui d'un autre compte, il a le sien, par exemple `_3fa9c1d2` : il ne reçoit pas les records du premier. **Un invité peut donc avoir un nom non vide**, après une suppression.
- **Où est ce fichier** : la page le lit pour montrer la bonne île, et l'efface avec le compte, dans la base `/userfs` du navigateur, sous `/userfs/godot/app_userdata/Uraviton/`. `Uraviton` est `config/name` dans `project.godot` : **le changer ferait perdre leur progression à tous.**
- **Suppression** : la page efface le compte, ferme le jeu, efface ce fichier, revient à l'ouverture. Le jeu n'a rien à faire. Le nom ne resert jamais : si le navigateur refuse d'effacer, ou si un autre onglet joue encore avec, le compte suivant n'en voit rien. L'effacement raté est retenté au démarrage suivant. Compte supprimé depuis un autre téléphone : le joueur garde son fichier, et le compte qu'il crée ensuite le prend.

## 4. Étape 5 : la progression et les temps envoyés
Un seul message, le même dans les deux sens :
```
{type: "progression", memoire: "", boule: "rouge" ou null,
 temps: [{niveau: 1, parcours: 1, temps_cs: 1812, boule: "rouge" ou null, jour: "2026-12-29"}],
 hauts_faits: [{nom: "arrivee", niveau: 1 ou null, jour: "2026-12-29" ou null}]}
```
- **Jeu → page** : tout ce que le téléphone garde, après un `etat` avec un joueur, puis à chaque arrivée, une fois la mémoire écrite.
- **Page → jeu** : tout ce que le compte garde, une fois les envois finis. Le jeu ajoute ce qui lui manque, garde les trois meilleurs, n'enlève rien.
- La page n'envoie à Supabase que ce que le compte n'a pas. **Pas de file d'attente** : la mémoire du téléphone en tient lieu, un temps pas parti repart au `pret` suivant ou au retour du réseau. Le même temps envoyé deux fois compte une fois.
- **La boule du haut, `null`** : rien n'est choisi sur ce téléphone. La page n'envoie alors rien pour elle, et le compte garde la sienne (D021).
- `parcours` vaut 1 et monte avec `private.courses`. Boule d'un temps jamais notée : `null`.

- **Au retour du réseau**, la page ne sait pas si on joue : elle renvoie un `etat` (`apres: null`). Le jeu le lit sur l'île et répond par sa `progression` ; rien ne part donc pendant une partie.
- **Boule du compte rouge** : la page rend `null`, car c'est aussi celle d'un compte où rien n'est choisi. Le téléphone est rouge de toute façon, et suivra un choix fait plus tard ailleurs.
- **Refusé par la base** (temps impossible, date fausse) : gardé dans le téléphone, pas redemandé avant la prochaine ouverture de la page.

## 4 bis. Étape 6 : les trois listes de la carte
**« Toi » ne demande rien** : c'est la mémoire du téléphone, déjà réunie avec le compte. Pour les deux autres, une question, une réponse :
```
jeu → page  {type: "liste", laquelle: "amis" ou "monde", niveau: 1, parcours: 1}
page → jeu  {type: "liste", laquelle: "amis", niveau: 1, parcours: 1, resultat: "lignes",
             lignes: [{rang: 1, pseudo: "Zoé", boule: "bleue" ou null, temps_cs: 1812, moi: false}]}
```
| `resultat` | Sur la carte | `lignes` |
|---|---|---|
| `lignes` | `LIST` | trois au plus, déjà choisies et dans l'ordre : le premier, celui juste devant toi, toi ; si tu es dans les trois premiers, ou sans temps : 1, 2, 3 |
| `seul` | `NO_FRIEND` | aucun ami : ta ligne, ou rien si tu n'as pas de temps |
| `reseau` | `NO_NETWORK` | `[]` |
| `panne` | `NO_ANSWER` | `[]` |

- **Quand demander** : à `tab_opened`, qui sert aussi à réessayer ; et « amis » à l'ouverture de la carte d'un joueur sans temps, car elle s'ouvre alors sur ses amis s'ils en ont. Sur l'île seulement, jamais en partie.
- **Invité** : le jeu ne demande rien, il montre `GUEST`. `player` vide suffit à le savoir.
- **La page répond toujours**, en 20 s au plus (18 s dans `compte.js`), même `panne` à un invité : `LOADING` a une fin. Elle envoie d'abord les temps en attente, pour que ta ligne soit la bonne.
- La réponse redit `laquelle`, `niveau` et `parcours` : pour une autre carte que celle ouverte, le jeu l'oublie.
- Des amis, mais aucun n'a de temps ici : `lignes`, avec toi seul. Ta ligne peut manquer dans « monde » si l'utilisateur t'y a caché.
- Aucune date : celle d'un autre joueur ne sort jamais de la base.

## 4 ter. Étape 7 : les amis
**Le jeu ne reçoit rien de plus** : ni code, ni liste, ni nombre d'amis. Les trois petites boules sont toujours trois, et ajouter, copier, retirer se passent dans la feuille de la page.
- Petites boules, ou « Ajouter un ami » (`add_friend_pressed`) : `ouvrir` `amis`. « Se connecter » dans l'onglet « Amis » : `ouvrir` `liste_amis`.
- À `ferme`, si la carte est ouverte sur « Amis » : redemander la liste, elle a pu changer.

**La feuille** (M194) : connecté, `ouvrir` `amis` l'ouvre ; `ferme` quand le joueur la quitte.
- « Retirer » n'est envoyé qu'à la fermeture de la feuille : jusque-là, « Annuler » ne coûte rien. Sans réseau, le retrait reste dans le téléphone et part avec la prochaine `progression` du jeu, demandée au retour du réseau, ou avant la prochaine liste « amis » : jamais pendant que la bille roule.
- Le code de l'ami : espaces et minuscules acceptés, trois signes par trois. S'il n'a pas 6 signes, rien n'est envoyé.

## 5. Les fichiers de la page
| Fichier | Rôle |
|---|---|
| `mots.json` | **tous les mots de la page**, d'après `docs/textes/page_connexion.md`, sauf « Pas de réponse. Réessaie plus tard. » et « Recommencer », écrits dans `index.html` pour quand rien ne répond |
| `compte.js` | l'ordre des écrans, les messages du jeu, l'aller-retour depuis le lien avec clé |
| `ecrans.js`, `compte.css` | ce qui se voit, d'après `docs/ux/comptes_amis.md` |
| `connexion.js` | Google, Supabase, les réglages |
| `progression.js` | ce qui manque au compte, ce qu'il rend au jeu (partie 4) |
| `garde.js` | ce qui est gardé dans le téléphone, dont le code du joueur et les retraits pas encore envoyés |
| `supabase.js` | supabase-js 2.121.0, licence MIT, tel quel, pris sur registry.npmjs.org |
| `ile_*`, `atelier_*` | images du jeu, refaites par `espace/developpeur2/ouverture/ouverture.sh` |
| `uravi_*` | les sept Uravis de la liste d'amis, refaits par `espace/developpeur2/compte/uravis.py` |

« Confidentialité », sur l'ouverture et la feuille pour se connecter, ouvre `/confidentialite` dans un autre onglet. Cette page est faite et posée par l'administrateur depuis `docs/textes/confidentialite.md`. Pour cacher le lien : `HAS_PRIVACY = false` dans `ecrans.js`.

**L'essai entier** (50 s), faux Google, faux Supabase, vrai serveur : `python -m outils.pc python3 espace/developpeur2/compte/essai.py /tmp/compte`. La progression avec le vrai jeu (85 s) : la même commande, suivie de `real_progress`.
