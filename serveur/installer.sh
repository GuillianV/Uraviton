#!/bin/bash
# Puts the team on the server from this folder: shared repository, one clone per post, tools out of reach of the AIs. Starts nothing.
# ./installer.sh SOURCE_FOLDER BASE_FOLDER      only the first time; ./installer.sh SOURCE BASE outils replaces the tools, the site and the settings
set -euo pipefail
source=$1; base=$2; posts="chef niveaux artiste developpeur developpeur2 testeur juge textes ux"
mkdir -p "$base"/{postes,hooks,outillage,publie,avis,site,partage/{etat,quotas},ressources/{blender,level-design}}
rsync -a --delete --exclude __pycache__ "$source/outils" "$source/serveur/settings.json" "$base/outillage/"
rsync -a "$source/serveur/site/" "$base/site/"; cp "$source"/serveur/{docker-compose.yml,voir.sh} "$base/"; cp "$source/serveur/pre-receive" "$base/hooks/"
chmod +x "$base/hooks/pre-receive" "$base/voir.sh"
[ -e "$base/.env" ] || { umask 077; echo "CLE_DU_LIEN=$(python3 -c 'import secrets; print(secrets.token_hex(6))')" > "$base/.env"; }
[ "${3:-}" = outils ] && exit 0
[ -e "$base/depot.git" ] && { echo "$base/depot.git existe déjà"; exit 1; }
git clone -q --bare "$source" "$base/depot.git"; git -C "$base/depot.git" branch -m "$(git -C "$base/depot.git" branch --show-current)" main 2>/dev/null || true
git -C "$base/depot.git" symbolic-ref HEAD refs/heads/main
git -C "$base/depot.git" config receive.denyNonFastForwards true; git -C "$base/depot.git" config receive.denyDeletes true
git -C "$base/depot.git" remote remove origin
for post in $posts; do
  git clone -q "$base/depot.git" "$base/postes/$post"
  git -C "$base/postes/$post" remote set-url origin /depot.git
  git -C "$base/postes/$post" config user.name "$post"; git -C "$base/postes/$post" config user.email "$post@local"
done
echo "$(git -C "$base/depot.git" ls-tree -r --name-only main | wc -l) fichiers, $(ls "$base/postes" | wc -l) postes"
