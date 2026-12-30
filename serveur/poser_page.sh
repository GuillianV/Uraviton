#!/bin/sh
# Puts the page of the account online, once read: ./poser_page.sh SOURCE BASE
# Tries it first with a false Google and a false Supabase; if one case fails, nothing changes. Keeps the page of before in BASE/site_avant.
set -eu
source=$(cd "$1" && pwd); base=$(cd "$2" && pwd); out=$(mktemp -d); chmod 777 "$out"
run() { docker run --rm --network none --shm-size 1g -v "$source:/w:ro" -v "$out:/sortie" -w /w uraviton-ia "$@" </dev/null; }
run python espace/developpeur2/compte/essai.py /sortie > "$out/essai.txt" 2>&1 & page=$!
run python -B -m unittest test.test_site > "$out/site.txt" 2>&1 & site=$!
wait $page || { grep -v "^BON" "$out/essai.txt" | tail -40; exit 1; }
wait $site || { tail -30 "$out/site.txt"; exit 1; }
tail -1 "$out/essai.txt"; tail -1 "$out/site.txt"
rsync -a --delete "$base/site/" "$base/site_avant/"
rsync -a --exclude '*.md' --exclude index.html "$source/docs/developpeur/page/" "$base/site/compte/"
cp "$source/docs/developpeur/page/index.html" "$base/site/compte/index.html"  # last: it opens the page
echo "posée, images dans $out"
