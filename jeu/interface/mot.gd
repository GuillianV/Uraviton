# The name of the balls in every text that the player reads. Another word = the line WORD, nothing else: the little words around it follow.
class_name BallWord

const WORD := {"one": "Uravi", "many": "Uravis", "is_feminine": false}

const VOWELS := "aàâeéèêiîoôuûAÀÂEÉÈÊIÎOÔUÛ"


## Fills a text: {mot}, {mots}, {ce} (ce, cet, cette), {ton} (ton, ta), {un} (un, une), {e} (the « e » of a feminine adjective, or nothing).
## fill("Choisir {ce} {mot}") -> « Choisir cet Uravi »
static func fill(text: String) -> String:
	return fill_with(text, WORD)


## The same with another word: what the check of the menu tries.
static func fill_with(text: String, word: Dictionary) -> String:
	var has_vowel: bool = word.one[0] in VOWELS
	var is_feminine: bool = word.is_feminine
	return text.format({
		"mot": word.one,
		"mots": word.many,
		"ce": "cette" if is_feminine else "cet" if has_vowel else "ce",
		"ton": "ta" if is_feminine and not has_vowel else "ton",
		"un": "une" if is_feminine else "un",
		"e": "e" if is_feminine else "",
	})
