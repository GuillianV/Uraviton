"""python adapter_enfermee.py COPY/essais/enfermee.gd : on a COPY of the tester's tool, never on jeu/.
Its stand-in camera lacks get_push_heading() (ball of version 3), and a long level passes the 10240 bodies of Jolt: adds tranche=ZMIN:ZMAX."""
import sys
p = sys.argv[1]; s = open(p).read()
def put(old, new):
    global s
    assert old in s, old
    s = s.replace(old, new, 1)
if "get_push_heading" not in s:
    put("	var heading := 0.0\n", "	var heading := 0.0\n\n	func get_push_heading() -> float:\n		return heading\n")
if "_slice" not in s:
    put("var _laid := 0\n", "var _laid := 0\nvar _slice := Vector2(-INF, INF)\n")
    put('			"graine": _dice', '			"tranche": _slice = Vector2(float(parts[1].get_slice(":", 0)), float(parts[1].get_slice(":", 1)))\n			"graine": _dice')
    put("		while z < _bounds.end.z:\n", "		while z < _bounds.end.z:\n			if z < _slice.x or z > _slice.y:\n				z += STEP_M\n				continue\n")
open(p, "w").write(s)
