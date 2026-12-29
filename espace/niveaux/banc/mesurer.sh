# sh espace/niveaux/banc/mesurer.sh FOLDER : after preparer.sh, 6 programs at a time, about 1 minute.
# The pilot (the user's gestures) on both ways, the speed each gap asks for, the search for closed hollows by slices.
D=$1; J=$(cat $D/sauts.txt); G="timeout 100 godot --headless --path $D/j --fixed-fps 60"
export D J G; rm -f $D/p_*.txt $D/creux*.txt
{ for w in sur court; do
    for p in 0.8 0.9 1; do echo "$G res://banc/pilote.tscn -- voie=$D/pilote_$w.json part=$p sauts=$J > $D/p_$w$p.txt 2>&1"; done
    for e in -0.6 0.6; do echo "$G res://banc/pilote.tscn -- voie=$D/pilote_$w.json ecart=$e sauts=$J > $D/p_$w.e$e.txt 2>&1"; done
  done
  echo "$G res://banc/franchir.tscn -- sauts=$J > $D/franchir.txt 2>&1"
  for g in 1 2; do for t in -60:20 -112:-60 -156:-112 -250:-156; do
    echo "$G res://essais/enfermee.tscn -- scene=res://banc/monde.tscn chemin=$D/sur.json graine=$g tranche=$t image=$D/creux.$g.$t.png > $D/creux.$g.$t.txt 2>&1"; done; done
} | tr '\n' '\0' | xargs -0 -P 6 -I{} sh -c '{}'
grep -A1 PILOTE $D/p_*.txt | sed "s#$D/##"; grep -h SAUT $D/franchir.txt; tail -qn 1 $D/creux.*.txt; grep -l "SCRIPT ERROR" $D/*.txt
