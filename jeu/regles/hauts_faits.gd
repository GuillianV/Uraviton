# The table of the feats, the only one: a new feat = a line here, its text in textes.json, and the way to recognize it in succes.gd.
class_name Feats

const ANY_LEVEL := 0
## In the order of PLAN.md.
## text: its key in textes.json. icon: its drawing in icones_hauts_faits.gd, the thing and not the feat: the mast serves twice. level: the number of the only level where it can be done, or ANY_LEVEL.
## ball: the one that it gives, "" for none. rarity: 1 is the easiest. Each has its own: the end of a game shows only the rarest.
const ALL := {
	"arrivee": {"text": "feat_first_finish", "icon": "arrivee", "level": ANY_LEVEL, "ball": "jaune", "rarity": 1},
	"minute": {"text": "feat_garden_minute", "icon": "minute", "level": 1, "ball": "bleue", "rarity": 2},
	"sans_chute": {"text": "feat_garden_no_fall", "icon": "sans_chute", "level": 1, "ball": "pasteque", "rarity": 3},
	"mat_en_vol": {"text": "feat_mast_in_air", "icon": "arrivee", "level": ANY_LEVEL, "ball": "ballon", "rarity": 5},
	"mur": {"text": "feat_over_wall", "icon": "mur", "level": ANY_LEVEL, "ball": "agate", "rarity": 4},
	"grand_vol": {"text": "feat_long_jump", "icon": "grand_vol", "level": ANY_LEVEL, "ball": "galet", "rarity": 6},
}


## "" when there is none.
static func find_rarest(feats: Array[String]) -> String:
	var rarest := ""
	for feat in feats:
		if not rarest or ALL[feat].rarity > ALL[rarest].rarity:
			rarest = feat
	return rarest
