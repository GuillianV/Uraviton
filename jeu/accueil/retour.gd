# The back gesture of the phone, in a browser: it closes what is open on the island, one level at a time, instead of leaving the game.
# The browser only knows how to go back in its history. So the history gets one entry for each level open, and what the button « Retour » closes takes its entry away: no gesture is left without effect.
# With nothing open there is no entry: the gesture does what it always did. How to use it: docs/developpeur/accueil.md.
class_name BackGesture
extends Node

## The gesture was made: this many levels stay open. The one who listens closes the others, without waiting.
signal asked(depth: int)

## depth: what the game wants. The number of an entry is kept in it (history.state), so it is known again after the page was reloaded.
## The browser goes back a little later than it is asked to, and says so by popstate: until then nothing else is asked (is_moving).
## In a frame, the history of the page around it is used when the game may (same site): a frame forgets its history.state when that page is reloaded.
const PAGE_CODE := """window.uraviton_back ??= (() => {
	let page = window;
	try { if (parent.document) page = parent; } catch {}
	const back = {depth: 0, is_moving: false, tell: null, follow(depth) { back.depth = depth; settle(); }};
	const get_entry = () => page.history.state?.uraviton_depth ?? 0;
	function settle() {
		if (back.is_moving) return;
		for (let i = get_entry() + 1; i <= back.depth; i++) page.history.pushState({uraviton_depth: i}, '');
		if (get_entry() > back.depth) {
			back.is_moving = true;
			page.history.go(back.depth - get_entry());
		}
	}
	page.addEventListener('popstate', () => {
		const is_asked = back.is_moving;
		back.is_moving = false;
		if (!is_asked && get_entry() < back.depth) {
			back.depth = get_entry();
			back.tell?.(back.depth);
		}
		settle();
	});
	return back;
})()"""

var _depth := -1  # the last one told to the page
var _page: JavaScriptObject
var _listener: JavaScriptObject  # the page does not keep it alive


func _ready() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval(PAGE_CODE, true)
	_page = JavaScriptBridge.get_interface("uraviton_back")
	_listener = JavaScriptBridge.create_callback(_hear)
	_page.tell = _listener


func _exit_tree() -> void:
	if _page:
		_page.tell = null


## depth: how many levels are open, 0 for none. At each frame if you like: the page is told only when it changes.
func follow(depth: int) -> void:
	if _page and depth != _depth:
		_depth = depth
		_page.follow(depth)


func _hear(told: Array) -> void:
	_depth = int(told[0])
	asked.emit(_depth)
