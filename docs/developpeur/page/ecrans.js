// The screens of the account, over the game or before it. They show and tell what is touched; compte.js decides.
// Sizes: --u is one unit of the game in pixels of the page, as in jeu/regles/ecran.gd. Drawings: the same as jeu/interface/bouton.gd.
const WIDTH = 390, LEAST_HEIGHT = 480, LARGEST_UNIT = 1.2, LOW_SHEET = 330;
const BUTTON_BOX = [342, 64];
const DRAWINGS = {
	island: `<path d="M-16 8.5a16 8 0 0 1 32 0z"/><circle cx="1" cy="-11" r="6"/><circle cx="-4.5" cy="-7.5" r="4.3"/><circle cx="6.5" cy="-7.5" r="4.3"/>
		<path class="trait" stroke-width="3.5" d="M1 2V-9"/><path class="trait" stroke-width="3" d="M-15 14q3.75 -3 7.5 0t7.5 0t7.5 0t7.5 0"/>`,
	arrow: `<path class="trait" stroke-width="4" d="M-11 0H13M-2 -10L-12 0L-2 10"/>`,
	pencil: `<path class="trait" stroke-width="3" transform="rotate(45)" d="M-4.5 8V-13H4.5V8L0 15L-4.5 8H4.5"/>`,
	cross: `<circle r="9"/><path class="trait creme" stroke-width="2.5" d="M-4 -4L4 4M4 -4L-4 4"/>`,
	copy: `<path class="trait" stroke-width="3" d="M-4.5 5.5H-6.5Q-9.5 5.5 -9.5 2.5V-7.5Q-9.5 -10.5 -6.5 -10.5H1Q4 -10.5 4 -7.5V-5.5"/><rect class="trait" stroke-width="3" x="-4.5" y="-5.5" width="14" height="16.5" rx="3.5"/>`,
	check: `<path class="trait" stroke-width="4" d="M-8 0L-2.5 6L8 -6"/>`,
};
const BALLS = ["rouge", "jaune", "bleue", "pasteque", "ballon", "agate", "galet"];
const ROW = 52, COPIED_MS = 2000;
const draw = (name, size) => `<svg viewBox="${-size / 2} ${-size / 2} ${size} ${size}" style="--cote:${size}" aria-hidden="true">${DRAWINGS[name]}</svg>`;
const ERROR = `<p class="erreur" role="alert" hidden>${draw("cross", 18)}<span></span></p>`;
const HAS_PRIVACY = false;  // true once /compte/confidentialite.html is there: before the first friend
const PRIVACY = HAS_PRIVACY ? `<a class="souligne" href="/compte/confidentialite.html" target="_blank" rel="noopener" data-mot="privacy"></a>` : "";
const GOOGLE = `<div class="google">${ERROR}
	<label class="age"><input type="checkbox"><i>${draw("check", 24)}</i><span data-mot="age_line"></span></label>
	<div class="place"><div class="bouton"></div>${ERROR}</div>
	<p class="message" role="status" hidden></p></div>`;
const makeBack = (drawing, words = "back") => `<button type="button" class="retour"><i>${draw(drawing, 40)}</i><span data-mot="${words}"></span></button>`;

let words = {}, root = null, frame = null, pictures = null;

export async function loadScreens() {
	const style = Object.assign(document.createElement("link"), { rel: "stylesheet", href: "/compte/compte.css" });
	const styled = new Promise((resolve, reject) => { style.onload = resolve; style.onerror = reject; });
	document.head.append(style);
	const [answer] = await Promise.all([fetch("/compte/mots.json"), styled]);
	words = await answer.json();
	pictures = BALLS.map(ball => Object.assign(new Image(), { src: `/compte/uravi_${ball}.webp` }));  // kept, so that the list shows them at once
	root = document.createElement("div");
	root.id = "compte";
	root.hidden = true;
	document.body.append(root);
	for (const source of [window, visualViewport]) source?.addEventListener("resize", measure);
	visualViewport?.addEventListener("scroll", measure);
}

/** The screens cover the game and nothing else: under the link with a key, a bar stays below. */
function measure() {
	if (root.hidden) return;
	const whole = { left: 0, top: 0, width: innerWidth, height: innerHeight };
	const { left, top, width, height } = frame?.isConnected ? frame.getBoundingClientRect() : whole;
	const seenBottom = visualViewport ? visualViewport.offsetTop + visualViewport.height : innerHeight;
	const unit = Math.min(width / WIDTH, height / LEAST_HEIGHT, LARGEST_UNIT), seen = Math.min(height, seenBottom - top);
	Object.assign(root.style, { left: left + "px", top: top + "px", width: width + "px", height: height + "px" });
	root.style.setProperty("--u", unit + "px");
	root.style.setProperty("--vu", seen + "px");  // what the keyboard leaves
	root.classList.toggle("couche", width > height);
	root.classList.toggle("bas-de-place", seen < LOW_SHEET * unit);
	for (const name of root.querySelectorAll(".pseudo")) fitName(name);
}

function add(kind, html) {
	const screen = document.createElement(kind === "ouverture" ? "main" : "section");
	screen.className = kind;
	screen.innerHTML = html;  // written above and below only: words go through textContent
	for (const place of screen.querySelectorAll("[data-mot]")) place.textContent = words[place.dataset.mot];
	frame = document.querySelector("iframe");
	root.hidden = false;
	root.append(screen);
	measure();
	return screen;
}

/** Takes a screen away: at once, or going down when the game is behind. */
function remove(screen, isSliding) {
	screen.inert = true;
	const end = () => { screen.remove(); root.hidden = !root.childElementCount; };
	if (!isSliding) return end();
	screen.classList.add("part");
	setTimeout(end, 200);
}

/** The largest letters that hold: 36, then 28, then 20. */
function fitName(name) {
	for (const size of [36, 28, 20]) {
		name.style.setProperty("--lettres", size);
		if (name.offsetWidth <= name.parentElement.clientWidth) return;
	}
}

function showError(screen, name) {
	const error = screen.querySelector(".erreur");
	error.hidden = !name;
	error.lastElementChild.textContent = words[name] ?? "";
}

/** The age, the button of Google, and what replaces them. The button answers only once the box is checked. */
function wireGoogle(screen) {
	const block = screen.querySelector(".google"), place = block.querySelector(".place"), box = place.firstElementChild, message = block.querySelector(".message");
	const check = block.querySelector("input");
	box.inert = true;
	check.onchange = () => {
		box.inert = !check.checked;
		block.classList.remove("oubli");
		showError(block, null);
	};
	place.onclick = () => block.classList.toggle("oubli", !check.checked);
	const fit = new ResizeObserver(() => {
		const button = box.firstElementChild;
		if (!button?.offsetWidth || !button.offsetHeight) return;
		const unit = parseFloat(root.style.getPropertyValue("--u"));
		box.style.transform = `translate(-50%, -50%) scale(${Math.min(BUTTON_BOX[0] * unit / button.offsetWidth, BUTTON_BOX[1] * unit / button.offsetHeight)})`;
	});
	for (const part of [box, place]) fit.observe(part);  // the button comes late, and the screen may turn
	return {
		box,
		showError: name => showError(block, name),
		showMissing: name => { block.querySelector(".age").hidden = box.hidden = true; showError(place, name); },
		showOnly: name => { message.hidden = !name; message.textContent = words[name] ?? ""; block.classList.toggle("vide", !!name); },
	};
}

/** hasFinished: the island behind is the one this player knows. */
export function openHome(hasFinished, onGuest) {
	const screen = add("ouverture", `${PRIVACY}<div class="phrase"><h1 data-mot="game_name"></h1><p data-mot="${hasFinished ? "keep_progress" : "game_line"}"></p></div>
		<div class="bas"><div class="papier">${GOOGLE}</div>
		<button type="button" class="plein jouer" data-mot="guest_play"></button></div>`);
	screen.classList.toggle("connue", hasFinished);
	screen.querySelector(".jouer").onclick = onGuest;
	return { google: wireGoogle(screen), close: () => remove(screen, false) };
}

/** The island behind a sheet, when the game is not there. */
export function openIsland(hasFinished) {
	const screen = add("ouverture", "");
	screen.classList.toggle("connue", hasFinished);
	return { close: () => remove(screen, false) };
}

export function openSignIn(titleName, onBack) {
	const screen = addSheet(titleName, `<h1 data-mot="${titleName}"></h1><p class="promesse" data-mot="keep_progress"></p>${GOOGLE}
		<div class="pied">${makeBack("island")}${PRIVACY}</div>`);
	screen.querySelector(".retour").onclick = onBack;
	return { google: wireGoogle(screen), close: () => remove(screen, true) };
}

function addSheet(titleName, html, kind = "") {
	const screen = add("feuille " + kind, html);
	screen.setAttribute("role", "dialog");
	screen.setAttribute("aria-label", words[titleName]);
	return screen;
}

/** isFirst: the pseudo is chosen, not changed. onSend(pseudo) gives the name of an error, or null. */
export function openName(isFirst, pseudo, onSend, onBack) {
	return openField(isFirst ? "name_first" : "name_label", isFirst ? "name_first_ok" : "name_change", pseudo, onSend, onBack).sheet;
}

/** The code of a friend, shown three signs at a time. onSend as above. */
export function openCode(onSend, onBack) {
	const { sheet, field } = openField("code_title", "code_add", "", onSend, onBack);
	field.autocapitalize = "characters";
	field.classList.add("signes");
	const space = () => {
		const before = field.value, after = showCode(before);
		if (after === before) return;
		const rest = before.slice(field.selectionEnd).replace(/[^a-z0-9]/gi, "").length;  // the signs after the caret stay after it
		field.value = after;
		let caret = after.length;
		for (let left = rest; left > 0; caret--) if (after[caret - 1] !== " ") left--;
		field.setSelectionRange(caret, caret);
	};
	field.addEventListener("input", event => { if (!event.isComposing) space(); });  // a keyboard that is still composing would write the letters twice
	field.addEventListener("compositionend", space);
	return sheet;
}

const showCode = code => code.replace(/[^a-z0-9]/gi, "").toUpperCase().replace(/(.{3})(?=.)/g, "$1 ");

/** One field, its error, and two buttons, above the keyboard. */
function openField(titleName, sendName, value, onSend, onBack) {
	const screen = addSheet(titleName, `<h1 data-mot="${titleName}"></h1><form novalidate>
		<input class="champ" type="text" maxlength="24" autocomplete="off" autocorrect="off" autocapitalize="words" spellcheck="false" enterkeyhint="done">${ERROR}
		<div class="pied">${makeBack("arrow")}<button class="plein" data-mot="${sendName}"></button></div></form>`, "haute");
	const field = screen.querySelector(".champ"), send = screen.querySelector(".plein");
	const tell = name => { showError(screen, name); field.classList.toggle("faux", !!name); };
	let isSending = false;
	field.value = value;
	field.setAttribute("aria-label", words[titleName]);
	field.oninput = () => tell(null);
	screen.querySelector(".retour").onclick = onBack;
	screen.querySelector("form").onsubmit = async event => {
		event.preventDefault();
		if (isSending) return;
		isSending = true;
		send.setAttribute("aria-busy", "true");
		tell(await onSend(field.value.trim()));
		send.removeAttribute("aria-busy");
		isSending = false;
	};
	field.focus({ preventScroll: true });
	return { field, sheet: { close: () => { field.blur(); remove(screen, true); } } };
}

/** code: undefined until it was read once. onRemove(pseudo, isRemoved): nothing has left yet, « Annuler » stays as long as the sheet. */
export function openFriends(code, onAdd, onRemove, onBack) {
	const screen = addSheet("friends_title", `<div class="mien"><h2 role="status" data-mot="friends_code"></h2>
		<div class="ligne"><button type="button" class="pseudo"><span></span>${draw("copy", 34)}${draw("check", 34)}</button></div></div>
		<div class="bande"><h2 data-mot="friends_title"></h2><span></span></div>
		<ul class="liste"></ul>
		<div class="pied">${makeBack("island")}<button type="button" class="plein" data-mot="friend_add"></button></div>`, "haute amis");
	const mine = screen.querySelector(".mien"), title = mine.querySelector("h2"), button = mine.querySelector("button");
	const list = screen.querySelector(".liste"), count = screen.querySelector(".bande span");
	let timer, known = null;

	const showMine = text => { mine.classList.toggle("vide", !text); button.firstElementChild.textContent = showCode(text ?? ""); };
	const showCopied = isCopied => { mine.classList.toggle("copie", isCopied); title.textContent = words[isCopied ? "friends_code_copied" : "friends_code"]; };
	button.onclick = async () => {
		if (!await copy(button.innerText.trim())) return;
		showCopied(true);
		clearTimeout(timer);
		timer = setTimeout(showCopied, COPIED_MS, false);
	};

	/** When they do not all hold, the last one is cut in the middle: one sees that there are more. */
	const fit = () => {
		const room = list.clientHeight / parseFloat(root.style.getPropertyValue("--u")), isLong = list.querySelectorAll(".ami").length * ROW > room + 1;
		list.classList.toggle("longue", isLong);
		list.style.setProperty("--rang", isLong ? room / (Math.max(Math.round(room / ROW - .5), 1) + .5) : ROW);
	};
	const showCount = () => { count.textContent = list.querySelectorAll(".ami:not(.parti)").length || ""; };
	const showMessage = name => {
		const line = Object.assign(document.createElement("p"), { textContent: words[name] });
		line.setAttribute("role", "status");
		list.replaceChildren(line);
		known = null;
		showCount();
		fit();
	};
	const makeRow = ({ pseudo, ball }, isRemoved) => {
		const row = document.createElement("li");
		row.className = "ami";
		row.innerHTML = `<button type="button" class="nom"><i></i><span></span></button><button type="button" class="retirer"><span></span></button>`;
		const [name, remove] = row.children, picture = pictures[BALLS.indexOf(ball)];
		if (picture) name.firstElementChild.replaceWith(Object.assign(picture.cloneNode(), { alt: "" }));
		name.lastElementChild.textContent = pseudo;
		const show = () => {
			row.classList.toggle("parti", isRemoved);
			remove.firstElementChild.textContent = words[isRemoved ? "friend_undo" : "friend_remove"];
		};
		name.onclick = () => {
			const isMarked = !row.classList.contains("touche");
			for (const other of list.children) other.classList.toggle("touche", isMarked && other === row);
			row.scrollIntoView({ block: "nearest", behavior: "smooth" });
		};
		remove.onclick = () => {
			isRemoved = !isRemoved;
			row.classList.remove("touche");
			show();
			showCount();
			onRemove(pseudo, isRemoved);
		};
		show();
		return row;
	};
	const show = (text, friends, removed) => {
		showMine(text);
		if (!friends.length) return showMessage("friends_none");
		const before = known;
		known = friends.map(friend => friend.pseudo);
		list.replaceChildren(...friends.map(friend => makeRow(friend, removed.includes(friend.pseudo))));
		showCount();
		fit();
		if (before) list.children[known.findIndex(pseudo => !before.includes(pseudo))]?.scrollIntoView({ block: "nearest" });
	};
	new ResizeObserver(fit).observe(list);
	screen.querySelector(".plein").onclick = onAdd;
	screen.querySelector(".retour").onclick = onBack;
	showMine(code);
	showMessage("loading");
	return { show, showMessage, close: () => remove(screen, true) };
}

async function copy(text) {
	try { await navigator.clipboard.writeText(text); return true; } catch {}
	const field = Object.assign(document.createElement("textarea"), { value: text, readOnly: true });
	field.style.cssText = "position:fixed;top:0;opacity:0";
	document.body.append(field);
	field.select();
	const isCopied = document.execCommand("copy");
	field.remove();
	return isCopied;
}

export function openAccount(pseudo, onName, onDelete, onBack) {
	const screen = addSheet("name_label", `<h2 data-mot="name_label"></h2>
		<div class="ligne"><button type="button" class="pseudo"><span></span>${draw("pencil", 34)}</button></div>
		<button type="button" class="souligne" data-mot="account_delete"></button><div class="pied">${makeBack("island")}</div>`);
	const name = screen.querySelector(".pseudo");
	const show = text => { name.firstElementChild.textContent = text; fitName(name); };
	show(pseudo);
	document.fonts?.ready.then(() => fitName(name));
	name.onclick = onName;
	screen.querySelector(".souligne").onclick = onDelete;
	screen.querySelector(".retour").onclick = onBack;
	return { show, close: () => remove(screen, true) };
}

/** onDelete() gives the name of an error, or null. Both buttons are deaf while it runs. */
export function openDelete(onDelete, onKeep) {
	const screen = addSheet("delete_title", `<h1 data-mot="delete_title"></h1><p class="perdu" data-mot="delete_lines"></p>${ERROR}<p class="message" role="status" data-mot="deleting" hidden></p>
		<div class="deux"><button type="button" class="plein" data-mot="delete_keep"></button><button type="button" class="creux" data-mot="delete_ok"></button></div>`);
	const buttons = screen.querySelector(".deux"), [keep, erase] = buttons.children, message = screen.querySelector(".message");
	keep.onclick = onKeep;
	erase.onclick = async () => {
		buttons.inert = true;
		message.hidden = false;
		showError(screen, null);
		const name = await onDelete();
		message.hidden = true;
		buttons.inert = false;
		showError(screen, name);
	};
	return { close: () => remove(screen, true) };
}
