# sh espace/niveaux/banc/mesurer_niveau.sh FOLDER [SEED] : like mesurer.sh, on jeu/niveaux/tutoriel.tscn copied in FOLDER/j. About 1 minute.
D=$1; J=$(cat $D/sauts.txt); L=res://niveaux/tutoriel.tscn; G="timeout 90 godot --headless --path $D/j --fixed-fps 60"
rm -f $D/p_*.txt $D/creux*.txt
timeout 20 godot --headless --path $D/j res://parcours/points.tscn -- niveau=res://niveaux/tutoriel.json sortie=$D/principal.json > $D/points.txt 2>&1
{ for t in -20:20 -60:-20 -86:-60 -112:-86 -136:-112 -160:-136 -210:-160 -260:-210; do
    echo "$G res://essais/enfermee.tscn -- scene=$L chemin=$D/principal.json graine=${2:-1} tranche=$t image=$D/creux.$t.png > $D/creux.$t.txt 2>&1"; done
  for w in sur court; do
    for p in 0.8 0.9 1; do echo "$G res://banc/pilote.tscn -- scene=$L voie=$D/pilote_$w.json part=$p sauts=$J > $D/p_$w$p.txt 2>&1"; done
    for e in -0.6 0.6; do echo "$G res://banc/pilote.tscn -- scene=$L voie=$D/pilote_$w.json ecart=$e sauts=$J > $D/p_$w.e$e.txt 2>&1"; done
  done
  echo "$G res://banc/franchir.tscn -- scene=$L sauts=$J > $D/franchir.txt 2>&1"
} | tr '\n' '\0' | xargs -0 -P 6 -I{} sh -c '{}'
grep -A1 PILOTE $D/p_*.txt | sed "s#$D/##"; grep -h SAUT $D/franchir.txt; tail -qn 2 $D/creux.*.txt; grep -l "SCRIPT ERROR" $D/*.txt || true
