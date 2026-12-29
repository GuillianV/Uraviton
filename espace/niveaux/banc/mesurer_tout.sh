# sh espace/niveaux/banc/mesurer_tout.sh FOLDER : a fresh copy in FOLDER, then all the measures. About 2 minutes.
rm -rf "$1"; sh espace/niveaux/banc/preparer_niveau.sh "$1" && sh espace/niveaux/banc/mesurer_niveau.sh "$1"
