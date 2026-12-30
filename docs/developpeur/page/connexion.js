// Google and Supabase. Everything that fails throws a Failure, which carries the name of its words in mots.json.
// No secret here: the settings are public, and Google proves who the player is with a signed answer made for one nonce.
import { dropSession, makeName, sessionPlace } from "./garde.js";

const GOOGLE = "https://accounts.google.com/gsi/client";
const SETTINGS_WAIT_MS = 4000, ANSWER_WAIT_MS = 15000, BUTTON_WAIT_MS = 5000;
const NAME_WORDS = { invalid: "name_invalid", taken: "name_taken", too_many: "name_too_many" };
const CODE_WORDS = { unknown: "code_unknown", self: "code_self", already: "code_already", full: "code_full", too_many: "code_too_many" };

export class Failure extends Error {
	constructor(words) { super(words); this.words = words; }
}

let settings = null, client = null;
const scripts = {};

/** The path of the page never leaves: for the user it holds a key. */
async function fetchInTime(address, options, waitMs) {
	const stop = new AbortController(), timer = setTimeout(() => stop.abort(), waitMs);
	try { return await fetch(address, { ...options, referrerPolicy: "no-referrer", signal: stop.signal }); }
	finally { clearTimeout(timer); }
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

function loadScript(address) {
	return scripts[address] ??= new Promise((resolve, reject) => {
		const script = Object.assign(document.createElement("script"), { src: address, async: true, onload: resolve });
		script.onerror = () => {
			delete scripts[address];
			script.remove();
			reject(new Failure(getSilence()));
		};
		document.head.append(script);
	});
}

async function getClient() {
	if (!settings) throw new Failure(getSilence());
	await loadScript("/compte/supabase.js");
	return client ??= supabase.createClient(settings.supabase, settings.cle, {
		auth: { ...sessionPlace, detectSessionInUrl: false, autoRefreshToken: false },  // no clock that would call during a game: the session is renewed when it is needed
		global: { fetch: (address, options) => fetchInTime(address, options, ANSWER_WAIT_MS) },
	});
}

/** No answer at all: whose fault. onLine may be wrong, so it only chooses the words. */
export const getSilence = () => navigator.onLine ? "no_answer" : "no_network";

/** status: of the answer, 0 or nothing without one. */
function check({ error, status }, refused = "connect_failed") {
	if (!error) return;
	const code = error.status ?? status;
	throw new Failure(!code ? getSilence() : code >= 500 ? "no_answer" : refused);
}

/** Draws the button of Google in the box. A new nonce each time: Supabase takes it once. */
export async function drawGoogle(box, onProof) {
	if (!settings) throw new Failure(getSilence());
	let timer;
	const late = new Promise((_, reject) => { timer = setTimeout(() => reject(new Failure(getSilence())), BUTTON_WAIT_MS); });
	try { await Promise.race([loadScript(GOOGLE), late]); } finally { clearTimeout(timer); }
	const nonce = makeName(16);
	const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(nonce));
	google.accounts.id.initialize({
		client_id: settings.google, ux_mode: "popup", auto_select: false,
		nonce: Array.from(new Uint8Array(digest), byte => byte.toString(16).padStart(2, "0")).join(""),
		callback: answer => onProof(answer.credential, nonce),
	});
	box.replaceChildren();
	google.accounts.id.renderButton(box, { type: "standard", theme: "outline_dark", shape: "pill", size: "large", text: "continue_with", logo_alignment: "left", width: "190", locale: "fr" });
}

/** The account of this proof: {id, pseudo}, with pseudo null the first time. */
export async function signIn(proof, nonce) {
	const { auth } = await getClient();
	const answer = await auth.signInWithIdToken({ provider: "google", token: proof, nonce });
	check(answer);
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
	const answer = await base.from("players").select("pseudo").eq("id", id).maybeSingle();
	check(answer);
	return { id, pseudo: answer.data?.pseudo ?? null };
}

export async function setPseudo(pseudo) {
	const answer = await (await getClient()).rpc("set_pseudo", { p_pseudo: pseudo });
	check(answer);
	if (answer.data !== "ok") throw new Failure(NAME_WORDS[answer.data] ?? "connect_failed");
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
	answers.forEach(answer => check(answer));
	const [player, times, feats] = answers.map(answer => answer.data);
	return player && { ball: player.ball, times, feats };
}

/** The best time of each, in order, as the function board of the base gives them. isAlone: no friend at all, not only friends without a time. */
export async function readBoard(id, isFriends, level, course) {
	const base = await getClientOf(id);
	const answer = await base.rpc("board", { p_level: level, p_course: course, p_friends: isFriends });
	check(answer);
	const rows = answer.data;
	if (!isFriends || rows.some(row => !row.is_me)) return { rows, isAlone: false };
	const friends = await base.from("friendships").select("player_a").limit(1);
	check(friends);
	return { rows, isAlone: !friends.data.length };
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
	answers.forEach(answer => check(answer));
	const [mine, friends] = answers.map(answer => answer.data);
	if (!mine) throw new Failure("connect_failed");
	return { code: mine.code, friends: friends.sort((one, other) => one.pseudo.localeCompare(other.pseudo, "fr")) };
}

/** Friends at once, on both sides. Gives the name of an error, or null. */
export async function addFriend(id, code) {
	const answer = await (await getClientOf(id)).rpc("add_friend", { p_code: code });
	check(answer);
	return answer.data === "added" ? null : CODE_WORDS[answer.data] ?? "connect_failed";
}

/** "unknown" is fine too: they are no longer friends. */
export async function removeFriend(id, pseudo) {
	check(await (await getClientOf(id)).rpc("remove_friend", { p_pseudo: pseudo }));
}

/** One line of the progress, by add_record, add_feat or choose_ball. Gives the word of the base; "refused" too for a line that it cannot read. */
export async function sendLine(action, line) {
	const answer = await (await getClient()).rpc(action, line);
	if (answer.status === 400) return "refused";
	check(answer);
	return answer.data;
}

export async function deleteAccount() {
	const answer = await (await getClient()).rpc("delete_account");
	if (answer.error) throw new Failure(!answer.status && !navigator.onLine ? "delete_offline" : !answer.status || answer.status >= 500 ? "no_answer" : "delete_failed");
}

/** Leaves an account that never got a pseudo: nobody would ever be able to delete it. Without network it stays, empty. */
export async function leaveUnnamed() {
	try { if ((await readAccount())?.pseudo === null) await deleteAccount(); } catch {}
	client = null;
	dropSession();
}
