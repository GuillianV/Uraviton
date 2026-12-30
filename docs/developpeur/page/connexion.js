// Google and Supabase. Everything that fails throws a Failure, which carries the name of its words in mots.json.
// No secret here: the settings are public, and Google proves who the player is with a signed answer made for one nonce.
import { dropSession, makeName, sessionPlace, toHex } from "./garde.js";

const GOOGLE = "https://accounts.google.com/gsi/client";
const SETTINGS_WAIT_MS = 4000, ANSWER_WAIT_MS = 15000, BUTTON_WAIT_MS = 5000;
const NAME_WORDS = { invalid: "name_invalid", taken: "name_taken", too_many: "name_too_many" };
const CODE_WORDS = { unknown: "code_unknown", self: "code_self", already: "code_already", full: "code_full", too_many: "code_too_many" };

export class Failure extends Error {
	constructor(words) { super(words); this.words = words; }
}

let settings = null, client = null;
let leaving = Promise.resolve();
const scripts = {};
let lateCount = 0;

/** The whole answer, not only its first lines. The path of the page never leaves: for the user it holds a key. */
async function fetchInTime(address, options, waitMs) {
	const stop = new AbortController(), timer = setTimeout(() => stop.abort(), waitMs);
	try {
		const answer = await fetch(address, { ...options, referrerPolicy: "no-referrer", signal: stop.signal });
		await answer.clone().arrayBuffer();
		return answer;
	} finally { clearTimeout(timer); }
}

/** False when there is nothing to sign in with: the game is then played as a guest. */
export async function loadSettings() {
	try {
		const answer = await fetchInTime("/compte/reglages.json", { cache: "no-store" }, SETTINGS_WAIT_MS);
		const { supabase, cle, google } = await answer.json();
		if (new URL(supabase).protocol === "https:" && cle.startsWith("sb_publishable_") && google.endsWith(".apps.googleusercontent.com")) settings = { supabase, cle, google };
	} catch {}
	return settings !== null;
}

/** Forgotten when it fails or takes too long. The next try has another address: the browser would wait for the same request again. */
function loadScript(address, waitMs) {
	if (scripts[address]) return scripts[address];
	const script = Object.assign(document.createElement("script"), { src: address + (lateCount ? "?" + lateCount : ""), async: true });
	const loading = new Promise((resolve, reject) => Object.assign(script, { onload: resolve, onerror: () => reject(new Failure(getSilence())) }));
	document.head.append(script);
	return scripts[address] = inTime(loading, waitMs).catch(failure => {
		delete scripts[address];
		script.remove();
		lateCount++;
		throw failure;
	});
}

async function getClient() {
	if (!settings) throw new Failure(getSilence());
	await loadScript("/compte/supabase.js", ANSWER_WAIT_MS);
	return client ??= supabase.createClient(settings.supabase, settings.cle, {
		auth: { ...sessionPlace, detectSessionInUrl: false, autoRefreshToken: false },  // no clock that would call during a game: the session is renewed when it is needed
		global: { fetch: (address, options) => fetchInTime(address, options, ANSWER_WAIT_MS) },
	});
}

/** No answer at all: whose fault. onLine may be wrong, so it only chooses the words. */
const getSilence = () => navigator.onLine ? "no_answer" : "no_network";

/** The work, or a Failure when it takes too long. */
export async function inTime(work, waitMs) {
	let timer;
	const late = new Promise((_, reject) => { timer = setTimeout(() => reject(new Failure(getSilence())), waitMs); });
	try { return await Promise.race([work, late]); } finally { clearTimeout(timer); }
}

/** The data of an answer. status: 0 or nothing when none came. */
function check({ data, error, status }) {
	if (!error) return data;
	const code = error.status ?? status;
	throw new Failure(!code ? getSilence() : code >= 500 ? "no_answer" : "connect_failed");
}

/** Draws the button of Google in the box. A new nonce each time: Supabase takes it once. */
export async function drawGoogle(box, onProof) {
	if (!settings) throw new Failure(getSilence());
	await loadScript(GOOGLE, BUTTON_WAIT_MS);
	const nonce = makeName(16);
	const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(nonce));
	google.accounts.id.initialize({
		client_id: settings.google, ux_mode: "popup", auto_select: false,
		nonce: toHex(new Uint8Array(digest)),
		callback: answer => onProof(answer.credential, nonce),
	});
	box.replaceChildren();
	google.accounts.id.renderButton(box, { type: "standard", theme: "outline_dark", shape: "pill", size: "large", text: "continue_with", logo_alignment: "left", width: "190", locale: "fr" });
}

/** The account of this proof: {id, pseudo}, with pseudo null the first time. */
export async function signIn(proof, nonce) {
	await leaving;
	const { auth } = await getClient();
	check(await auth.signInWithIdToken({ provider: "google", token: proof, nonce }));
	return readAccount();
}

async function getUserId(base) {
	const { data, error } = await base.auth.getSession();
	if (error?.name === "AuthRetryableFetchError") throw new Failure("no_answer");
	return data.session?.user.id ?? null;
}

/** null: this phone is no longer signed in. */
export async function readAccount() {
	const base = await getClient(), id = await getUserId(base);
	if (!id) return null;
	const player = check(await base.from("players").select("pseudo").eq("id", id).maybeSingle());
	return { id, pseudo: player?.pseudo ?? null };
}

export async function setPseudo(pseudo) {
	const word = check(await (await getClient()).rpc("set_pseudo", { p_pseudo: pseudo }));
	if (word !== "ok") throw new Failure(NAME_WORDS[word] ?? "connect_failed");
}

/** All that this account keeps, with the names of the tables. null: this phone is no longer signed in to it, or it is gone. */
export async function readProgress(id) {
	const base = await getClient();
	if (await getUserId(base) !== id) return null;
	const answers = await Promise.all([
		base.from("players").select("ball").eq("id", id).maybeSingle(),
		base.from("records").select("level,course,time_cs,ball,day"),
		base.from("player_feats").select("feat,level,day"),
	]);
	const [player, times, feats] = answers.map(check);
	return player && { ball: player.ball, times, feats };
}

/** The best time of each, in order, as the function board of the base gives them. isAlone: no friend at all, not only friends without a time. */
export async function readBoard(id, isFriends, level, course) {
	const base = await getClientOf(id);
	const rows = check(await base.rpc("board", { p_level: level, p_course: course, p_friends: isFriends }));
	if (!isFriends || rows.some(row => !row.is_me)) return { rows, isAlone: false };
	const friends = check(await base.from("friendships").select("player_a").limit(1));
	return { rows, isAlone: !friends.length };
}

async function getClientOf(id) {
	const base = await getClient();
	if (!id || await getUserId(base) !== id) throw new Failure("connect_failed");
	return base;
}

/** The code of the player, and their friends in the order of the alphabet: {pseudo, ball}. */
export async function readFriends(id) {
	const base = await getClientOf(id);
	const answers = await Promise.all([
		base.from("friend_codes").select("code").eq("player_id", id).maybeSingle(),
		base.from("players").select("pseudo,ball").neq("id", id),  // the base shows only the player and their friends
	]);
	const [mine, friends] = answers.map(check);
	if (!mine) throw new Failure("connect_failed");
	return { code: mine.code, friends: friends.sort((one, other) => one.pseudo.localeCompare(other.pseudo, "fr")) };
}

/** Friends at once, on both sides. Gives the name of an error, or null. */
export async function addFriend(id, code) {
	const word = check(await (await getClientOf(id)).rpc("add_friend", { p_code: code }));
	return word === "added" ? null : CODE_WORDS[word] ?? "connect_failed";
}

/** "unknown" is fine too: they are no longer friends. */
export async function removeFriend(id, pseudo) {
	check(await (await getClientOf(id)).rpc("remove_friend", { p_pseudo: pseudo }));
}

/** One line of the progress, by add_record, add_feat or choose_ball. Gives the word of the base; "refused" too for a line that it cannot read. */
export async function sendLine(action, line) {
	const answer = await (await getClient()).rpc(action, line);
	return answer.status === 400 ? "refused" : check(answer);
}

export async function deleteAccount() {
	const answer = await (await getClient()).rpc("delete_account");
	if (answer.error) throw new Failure(!answer.status && !navigator.onLine ? "delete_offline" : !answer.status || answer.status >= 500 ? "no_answer" : "delete_failed");
}

/** Leaves an account that never got a pseudo: nobody would ever be able to delete it. Without network it stays. asked: the pseudos sent by a player who did not wait for the answer; sending: the last one, perhaps still on its way. */
export function leaveUnnamed(asked = [], sending = null) {
	return leaving = leaving.then(async () => {
		await sending;
		try {
			const account = await readAccount();
			if (account && [null, ...asked].includes(account.pseudo)) await deleteAccount();
		} catch {}
		client = null;
		dropSession();
	});
}
