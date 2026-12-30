# Tous les mots des comptes (M183)

Pour developpeur2 (la page), puis pour les écrans du jeu. Les places sont celles de `docs/ux/comptes_amis.md`. Pas encore vus par l'utilisateur : il a validé les écrans, avec des mots d'exemple.

« / » : la phrase va à la ligne là. Apostrophe courbe partout (’).

## 1. La page web
Tout ce qui porte le bouton Google, le pseudo ou le compte.

### Ouverture
| Nom | Texte | Où, quand |
|---|---|---|
| `game_name` | Uraviton | titre de l'onglet du navigateur |
| `game_line` | Pousse ta boule jusqu’au drapeau, / le plus vite possible. | ce qu'est le jeu, sur les deux lignes sous « Uraviton » (place de ux, M182) |
| `age_line` | 15 ans ou plus, / ou un parent est d’accord | à côté de la case |
| *(pas à nous)* | Continuer avec Google | écrit par Google dans son bouton : demander le français et la forme « continuer » |
| `guest_play` | Jouer en invité | le grand bouton |
| `privacy` | Confidentialité | souligné ; ici et sur la feuille |
| `keep_progress` | Avec un compte, tu gardes ta progression | sous « Uraviton », à la place de `game_line`, seulement s'il y a déjà des records dans ce téléphone |

### Feuille pour se connecter
| Nom | Texte | Où, quand |
|---|---|---|
| `sheet_friends` | Ajoute tes amis | titre, depuis les petites boules ou l'onglet « Amis » |
| `sheet_world` | Classement mondial | titre, depuis l'onglet « Monde » |
| `sheet_account` | Tu joues en invité | titre, depuis « Compte » |
| `keep_progress` | *le même qu'à l'ouverture* | sous les trois titres |
| `age_line`, `privacy` | *les mêmes* | |
| `back` | Retour | |

### Pseudo, compte, suppression
| Nom | Texte | Où, quand |
|---|---|---|
| `name_first` | Choisis ton pseudo | titre, la première fois |
| `name_first_ok` | Valider | bouton, la première fois |
| `name_label` | Ton pseudo | au-dessus du pseudo dans le compte ; titre quand on le change |
| `name_change` | Changer | bouton, quand on le change |
| `account_delete` | Supprimer mon compte | souligné |
| `delete_title` | Supprimer ton compte ? | sans le pseudo : un pseudo de 12 lettres débordait |
| `delete_lines` | Tu perds pour toujours ton pseudo, / ton code, tes amis, tes temps, / tes hauts faits et tes Uravis. | |
| `delete_keep` | Garder | |
| `delete_ok` | Supprimer | |

### Attente et erreurs
| Nom | Texte | Où, quand |
|---|---|---|
| `connecting` | Connexion en cours | après Google, jusqu'à la réponse de Supabase, à la place de la case et du bouton |
| `connect_failed` | La connexion a échoué. Réessaie. | Google ou Supabase a répondu par une erreur |
| `open_in_browser` | Pour te connecter, ouvre le jeu / dans Chrome ou Safari. | lien ouvert dans une application où Google refuse : à la place de la case et du bouton |
| `name_invalid` | Il faut 3 à 12 lettres ou chiffres | réponse `invalid` : trop court, trop long, espace ou autre signe |
| `name_taken` | Ce pseudo est déjà pris | réponse `taken` |
| `name_too_many` | Trop d’essais. Réessaie dans une heure. | réponse `too_many` |
| `deleting` | Suppression en cours | pendant l'envoi, à la place de l'erreur |
| `delete_offline` | Pas de réseau. Rien n’est supprimé. | seulement si rien n'est parti |
| `delete_failed` | Ton compte n’est pas supprimé. Réessaie. | seulement si la base a répondu non |
| `no_network` | Pas de réseau | partout ailleurs |
| `no_answer` | Pas de réponse. Réessaie plus tard. | Supabase en panne ou en pause. Aussi quand la suppression est partie sans réponse : on ne sait pas si elle est faite, donc jamais « Rien n’est supprimé » |

**Aucun mot, exprès** : Google annulé (le joueur l'a voulu, il revient où il était) ; Google touché sans la case (le bord de la case suffit) ; après la suppression (la page d'ouverture le montre).

## 2. Dans le jeu
Les textes sont dans **`jeu/textes/amis.json`**, à part : le test `textes` refuse dans `textes.json` une clé que le code ne lit pas. Quand le code lit une ligne, **la déplacer dans `textes.json`**.

| Clé | Où, quand |
|---|---|
| `place_friends` | nom des trois petites boules |
| `account_open` | bouton derrière la roue, sous « Son » |
| `tab_you` `tab_friends` `tab_world`, `row_you` | onglets de la carte ; ta ligne dans une liste |
| `guest_friends` `guest_world`, `sign_in` | la ligne et le bouton que l'invité voit dans « Amis » et « Monde » |
| `friends_code`, `friends_code_copied` | au-dessus du code ; pendant deux secondes après l'appui |
| `friends_title`, `friends_none` | bande de la liste ; liste vide |
| `friend_add` | bouton de la feuille, et de la carte sans ami |
| `friend_remove`, `friend_undo` | sur la ligne touchée ; à sa place une fois l'ami retiré |
| `code_title`, `code_add` | feuille du code |
| `code_invalid` | moins ou plus de six signes, avant d'envoyer |
| `code_unknown` `code_self` `code_already` `code_full` `code_too_many` | les réponses de la base : `unknown`, `self`, `already`, `full`, `too_many` |
| `no_network`, `no_answer` | à la place des noms, ou sous le champ |
| `loading` | « Chargement », déjà dans `textes.json` : à la place des noms pendant que ça charge |
| `back`, `play` | déjà dans `textes.json` |

## 3. Les mots changés, et pourquoi
| Croquis | Maintenant | Pourquoi |
|---|---|---|
| Tu gardes toute ta progression | **Avec un compte, tu gardes ta progression** | sous « Tu joues en invité », on lisait que l'invité garde tout |
| Retrouve tes amis | **Ajoute tes amis** | la première fois, il n'y a personne à retrouver |
| *(rien pour « Monde »)* | **Classement mondial** | les mots de l'utilisateur |
| Compare tes temps avec tes amis | **Vois ta place parmi tes amis** | ce que la carte montre : trois lignes et ta place |
| Compare tes temps avec tout le monde | **Vois ta place parmi tous les joueurs** | pareil |
| Ton pseudo / C’est moi, la première fois | **Choisis ton pseudo** / **Valider** | « C’est moi » ne dit pas ce que fait le bouton |
| Personne pour l’instant | **Donne ton code à un ami** | on voit que la liste est vide ; on ne voyait pas à quoi sert le code |
| Aucun joueur avec ce code | **Aucun joueur n’a ce code** | une vraie phrase |
| Supprimer Bilou ? | **Supprimer ton compte ?** | Bilou pouvait être un ami |
| Tout part, pour toujours : … | **Tu perds pour toujours…** | dit qui perd quoi, et ajoute les Uravis |

### Trois versions des phrases importantes
**Ce qu'est le jeu**
1. « Pousse ta boule jusqu’au drapeau, le plus vite possible. » **Gardée** : ce qu'on fait, et le but. « Boule », pas « Uravi » : ici, personne ne connaît encore ce mot.
2. « Un jeu de boule contre la montre. » Plus courte, mais on peut penser à la pétanque.
3. « Fais rouler ta boule sur le chemin sans tomber. » Oublie le chrono.

**Pourquoi se connecter**
1. « Avec un compte, tu gardes ta progression » **Gardée** : vraie sous les trois titres et à l'ouverture.
2. « Sans compte, ta progression peut s’effacer » : vraie aussi, mais elle fait peur sous « Ajoute tes amis ».
3. « Connecte-toi pour garder ta progression » : on croit la perdre en jouant une partie de plus.
