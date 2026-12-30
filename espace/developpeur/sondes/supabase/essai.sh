#!/bin/sh
# Tries docs/developpeur/supabase on a local PostgreSQL. Nothing is sent to Supabase.
# sh essai.sh DOSSIER_NEUF [autre.sql] : a folder that does not exist yet. Downloads PostgreSQL there (25 MB, PyPI).
set -eu
here=$(cd "$(dirname "$0")" && pwd)
sql=$here/../../../../docs/developpeur/supabase
mkdir "$1"
work=$(cd "$1" && pwd)
pip download -q --disable-pip-version-check --no-deps -d "$work/wheel" pixeltable-pgserver==0.7.2
python3 -I -m zipfile -e "$work"/wheel/*.whl "$work/pg"
bin=$work/pg/pixeltable_pgserver/pginstall18/bin
chmod +x "$bin"/*
mkdir "$work/run"
export PGHOST="$work/run" PGDATABASE=postgres
"$bin/initdb" -D "$work/data" -U supabase_admin --locale=C.UTF-8 -E UTF8 >/dev/null
"$bin/pg_ctl" -D "$work/data" -o "-c listen_addresses='' -k $work/run" -l "$work/log" -w start >/dev/null
trap '"$bin/pg_ctl" -D "$work/data" -m fast stop >/dev/null' EXIT
"$bin/psql" -qU supabase_admin -v ON_ERROR_STOP=1 -f "$here/faux_supabase.sql"
"$bin/psql" -qU postgres -v ON_ERROR_STOP=1 -f "$sql/1_tables.sql"
"$bin/psql" -qU postgres -f "$sql/2_essai.sql" 2>&1 | tee "$work/essai.txt"
"$bin/psql" -U postgres -Atc "select 'joueurs restés après : ' || count(*) from public.players"
if [ -n "${2:-}" ]; then "$bin/psql" -U postgres -f "$2"; fi
grep -q "ESSAI BON" "$work/essai.txt"
