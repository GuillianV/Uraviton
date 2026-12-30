// What the phone keeps about the player: who plays, and which file of the game is theirs. No network here.
// The browser may refuse to keep anything (private window): then it lasts as long as the page.
const FOLDER = "/userfs/godot/app_userdata/Uraviton/", FILES = "FILE_DATA";  // where Godot puts user:// in IndexedDB; the last name is config/name of project.godot
const CHOICE = "uraviton.choix", PLAYER = "uraviton.joueur", MEMORY = "uraviton.memoire", MEMORIES = "uraviton.memoires", ERASE = "uraviton.effacer";
const REMOVALS = "uraviton.retraits";
const SESSION = "uraviton.session";  // written by Supabase
const RETURN = "uraviton.retour", AFTER = "uraviton.apres";  // for this tab only

function openStore(find) {
	try {
		const store = find();
		store.setItem("uraviton.essai", "1");
		store.removeItem("uraviton.essai");
		return store;
	} catch { return null; }
}
const phone = openStore(() => localStorage), tab = openStore(() => sessionStorage);
const spare = {};

export const canKeep = phone !== null && tab !== null;
export const sessionPlace = { storageKey: SESSION, ...(phone ? { storage: phone } : { persistSession: false }) };

function read(name, store = phone) {
	try { return store ? JSON.parse(store.getItem(name)) : spare[name] ?? null; } catch { return null; }
}
function write(name, value, store = phone) {
	if (!store) spare[name] = value;
	else if (value === null) store.removeItem(name);
	else store.setItem(name, JSON.stringify(value));
}

export const hasChosen = () => read(CHOICE) !== null;
export const getPlayer = () => read(PLAYER);  // {id, pseudo, code}, or null for a guest; code: their own, once it was read
export const getMemory = () => read(MEMORY) ?? "";  // the end of the name of the file of the game, see CONTRAT.md
export const hasSession = () => read(SESSION) !== null;

export function dropSession() {
	for (const end of ["", "-user", "-code-verifier"]) write(SESSION + end, null);
}

export function keepGuest() {
	write(CHOICE, "invite");
	write(PLAYER, null);
	write(MEMORY, null);
}

/** The first account of the phone takes the file of the guest, with its records. Another account has its own. */
export function keepPlayer(id, pseudo) {
	const memories = read(MEMORIES) ?? {};
	memories[id] ??= Object.values(memories).includes("") ? "_" + makeName(4) : "";
	write(MEMORIES, memories);
	write(MEMORY, memories[id]);
	write(PLAYER, { id, pseudo, code: getPlayer()?.id === id ? getPlayer().code : undefined });
	write(CHOICE, "google");
}

export function keepCode(id, code) {
	if (getPlayer()?.id === id) write(PLAYER, { ...getPlayer(), code });
}

/** The pseudos of the friends taken away that the base does not know yet. */
export const getRemovals = id => read(REMOVALS)?.[id] ?? [];

export function keepRemoval(id, pseudo, isRemoved) {
	const others = getRemovals(id).filter(other => other !== pseudo);
	write(REMOVALS, { ...read(REMOVALS), [id]: isRemoved ? [...others, pseudo] : others });
}

/** Supabase no longer knows this session: the player goes on with the same file, and may sign in again. */
export function losePlayer() {
	dropSession();
	write(PLAYER, null);
	write(CHOICE, "invite");
}

/** After the account is deleted. The file goes at the next start, before the game: a game that runs would write it again. */
export function forgetPlayer() {
	const memories = read(MEMORIES) ?? {};
	delete memories[getPlayer()?.id];
	write(MEMORIES, memories);
	write(ERASE, "memoire" + getMemory() + ".json");
	dropSession();
	for (const name of [CHOICE, PLAYER, MEMORY, REMOVALS]) write(name, null);
}

export async function eraseForgotten() {
	const name = read(ERASE);
	if (name === null) return;
	await useFiles("readwrite", files => files.delete(FOLDER + name));
	write(ERASE, null);
}

/** Whether the guest of this phone reached the mast once, as `stage` in jeu/regles/memoire.gd. */
export async function hasFinished() {
	try {
		const { contents } = await useFiles("readonly", files => files.get(FOLDER + "memoire.json"));
		return JSON.parse(new TextDecoder().decode(contents)).feats.includes("arrivee");
	} catch { return false; }
}

/** null when the game never ran in this phone: its base is not created here. */
function useFiles(mode, ask) {
	return new Promise(resolve => {
		const opening = indexedDB.open("/userfs");
		opening.onupgradeneeded = () => opening.transaction.abort();
		opening.onerror = event => { event.preventDefault(); resolve(null); };
		opening.onsuccess = () => {
			const base = opening.result;
			const finish = value => { base.close(); resolve(value); };
			if (!base.objectStoreNames.contains(FILES)) return finish(null);
			const work = base.transaction(FILES, mode), request = ask(work.objectStore(FILES));
			work.oncomplete = () => finish(request.result);
			work.onabort = () => finish(null);
		};
	}).catch(() => null);
}

/** The link with a key sends the player to / to sign in: the screen to open there, kept without the key. */
export const askVisit = screen => write(RETURN, screen, tab);
export const takeVisit = () => take(RETURN);

/** The screen asked before signing in: the game opens it, once. */
export const keepAfter = screen => write(AFTER, screen, tab);
export const takeAfter = () => take(AFTER);

function take(name) {
	const value = read(name, tab);
	write(name, null, tab);
	return value;
}

/** Random, in hexadecimal. */
export const makeName = byteCount => toHex(crypto.getRandomValues(new Uint8Array(byteCount)));
export const toHex = bytes => Array.from(bytes, byte => byte.toString(16).padStart(2, "0")).join("");
