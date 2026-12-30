// The account around the game: the opening, signing in, the pseudo, deleting. What the page, the server and the game say to each other: CONTRAT.md.
// Used by index.html and by the page of the link with a key: ouvrir() ends when the game may start. Whatever fails here, the game starts.
import * as kept from "./garde.js";
import * as link from "./connexion.js";
import * as screens from "./ecrans.js";
import { bringTogether, choose } from "./progression.js";

const SCREENS = ["amis", "liste_amis", "monde", "compte"];
const getTitle = screen => "sheet_" + screen.replace("liste_", "");  // the names of the words
const NAME = /^[A-Za-z0-9À-ÖØ-öø-ÿ]{3,12}$/;  // the base checks it too
const CODE_LENGTH = 6;
const RETURN_WAIT_MS = 1500, SCREENS_WAIT_MS = 10000;
const LIST_WAIT_MS = 18000, SENDING_WAIT_MS = 5000;  // the game waits 20 s for a list; the times on their way may take the first five
const isPublic = location.pathname === "/";  // the only address where the script of Google may be: it could read the key in the other
// Google refuses to sign in inside another application.
const isInApp = /Instagram|FBAN|FBAV|FB_IAB|Line\/|TikTok|musical_ly|Snapchat|; wv\)/.test(navigator.userAgent);

let isReady = false;  // the screens can be shown
const levels = [];  // the sheets open over the game, from below
let closing = null, onClosed = null;  // the step back under way, and what ends it
let progress = null, lastTold = null;  // what the game keeps; progress: not yet brought to the account
let bringing = null, isBehind = false;  // the work under way; behind: the account may lack something
let removing = Promise.resolve();

export async function ouvrir() {
	// It lists the pages before this one, so perhaps the link with its key: Google must not read it.
	if (isPublic && window.navigation) Object.defineProperty(window, "navigation", { value: undefined });
	addEventListener("message", hear);
	addEventListener("popstate", followHistory);
	addEventListener("online", () => { if (isBehind || kept.getRemovals(kept.getPlayer()?.id).length) tell(null); });  // the game answers with its progress once on the island: nothing is sent while the ball rolls
	addEventListener("pageshow", event => { if (event.persisted) comeBack(); });
	if (history.state?.compte) history.replaceState({ ...history.state, compte: 0 }, "");
	const [, hasSettings] = await Promise.all([kept.eraseForgotten(), link.loadSettings(), link.inTime(screens.loadScreens(), SCREENS_WAIT_MS)]);
	isReady = true;
	const asked = kept.takeVisit();
	if (isPublic && asked) history.replaceState({ ...history.state, visit: asked }, "");  // stays with this page of the history, not with the tab
	const visit = isPublic && history.state?.visit;
	if (visit) {
		if (!kept.getPlayer()) await signInAway(visit);
		return goBack();
	}
	if (kept.hasChosen()) { verify(); sendRemovals(); }
	else if (isPublic && hasSettings && kept.canKeep) await meet();  // under the link with a key, no opening: the island at once
}

// ---- Before the game

/** The opening, until the player has chosen. */
async function meet() {
	const hasFinished = await kept.hasFinished();
	await new Promise(resolve => {
		const home = screens.openHome(hasFinished, () => {
			if (kept.hasSession()) link.leaveUnnamed();
			kept.keepGuest();
			end();
		});
		const end = () => { home.close(); resolve(); };
		offerGoogle(home.google, account => name(account, end));
	});
}

/** The page left by the game of the link with a key, to sign in. */
async function signInAway(screen) {
	const island = screens.openIsland(await kept.hasFinished());
	await new Promise(resolve => {
		const end = () => { sheet.close(); resolve(); };
		const sheet = screens.openSignIn(getTitle(screen), end);
		offerGoogle(sheet.google, account => name(account, () => { kept.keepAfter(screen); end(); }));
	});
	island.close();
}

/** From the link with a key to /: only there may the button of Google be. Not replace(): Chrome would then show the address of the link in navigation.entries(). */
function leave(screen) {
	kept.askVisit(screen);
	location.assign("/");
}

/** The key is written nowhere: only the history knows the way back. If it fails, the game is played here. */
async function goBack() {
	history.back();
	await new Promise(resolve => setTimeout(resolve, RETURN_WAIT_MS));
	history.replaceState({ ...history.state, visit: null }, "");
}

/** The browser shows the page as it was left, instead of loading it again. */
function comeBack() {
	say({ type: "ferme" });
	tell(kept.takeAfter());
}

// ---- Signing in

/** Shows the button of Google; onAccount gets {id, pseudo} once Supabase knows the player. */
function offerGoogle(block, onAccount) {
	if (isInApp) return block.showOnly("open_in_browser");
	const offer = () => link.drawGoogle(block.box, enter).catch(failure => block.showMissing(failure.words ?? "no_answer"));
	const enter = async (proof, nonce) => {
		block.showError(null);
		block.showOnly("connecting");
		try {
			const account = await link.signIn(proof, nonce);
			if (!block.box.isConnected || block.box.closest("[inert].part")) return link.leaveUnnamed();  // the player went on without waiting
			if (!account) throw new link.Failure("connect_failed");
			block.showOnly(null);
			onAccount(account);
		} catch (failure) {
			block.showOnly(null);
			block.showError(failure.words ?? "connect_failed");
		}
		offer();
	};
	offer();
}

/** The pseudo, the first time only. onEnd: once the player is kept. */
function name(account, onEnd) {
	const keep = pseudo => { kept.keepPlayer(account.id, pseudo); onEnd(); };
	if (account.pseudo) return keep(account.pseudo);
	const asked = [];
	let sending = null;
	const sheet = screens.openName(true, "", async pseudo => {
		asked.push(pseudo);
		sending = sendName(pseudo);
		const error = await sending;
		if (error || !isAbove(sheet)) return error;  // the player went back without waiting: leaveUnnamed
		levels.at(-1).onLeft = null;
		await back();
		keep(pseudo);
		return null;
	}, back);
	openLevel(sheet, () => link.leaveUnnamed(asked, sending));
}

/** The name of an error, or null. */
async function sendName(pseudo) {
	if (!NAME.test(pseudo)) return "name_invalid";
	try { await link.setPseudo(pseudo); } catch (failure) { return failure.words ?? "no_answer"; }
	return null;
}

/** What the phone remembers is shown at once; Supabase corrects it later. In trouble, nothing changes. */
async function verify() {
	const player = kept.getPlayer();
	if (!player) return;
	try {
		const account = await link.readAccount();
		if (kept.getPlayer()?.id !== player.id || account?.pseudo === player.pseudo) return;
		if (account?.pseudo) kept.keepPlayer(account.id, account.pseudo);
		else kept.losePlayer(account?.id === player.id);
		tell(null);
	} catch {}
}

// ---- Over the game

const getGame = () => document.querySelector("iframe")?.contentWindow;
const say = message => getGame()?.postMessage({ compte: message }, location.origin);

function tell(after) {
	const player = kept.getPlayer();
	say({ type: "etat", joueur: player && { pseudo: player.pseudo }, memoire: kept.getMemory(), apres: after });
}

function hear(event) {
	if (event.origin !== location.origin || event.source !== getGame() || !event.data?.compte) return;
	const told = event.data.compte, { type, ecran, laquelle } = told;
	if (type === "pret") tell(kept.takeAfter());
	else if (type === "progression") {
		bring(told);
		if (!levels.length) sendRemovals();
	}
	else if (type === "liste" && ["amis", "monde"].includes(laquelle)) answerList(told);
	else if (type === "ouvrir" && SCREENS.includes(ecran) && !levels.length) open(ecran);
}

/** One at a time, and only the last one told: it holds all the others. In trouble nothing is lost, the phone keeps everything and the game tells it again. */
function bring(told) {
	progress = lastTold = told;
	return bringing ??= bringAll().finally(() => { bringing = null; });
}

async function bringAll() {
	isBehind = true;
	while (progress) {
		const { id } = kept.getPlayer() ?? {}, now = progress;
		const isMine = () => kept.getPlayer()?.id === id && kept.getMemory() === now.memoire;  // another account may have come meanwhile
		progress = null;
		if (!id || !isMine()) continue;
		try {
			const { whole, isAllSent } = await bringTogether(id, now, isMine);
			if (!isMine()) continue;
			if (whole) say({ type: "progression", memoire: now.memoire, ...whole });
			else verify();
			isBehind = !isAllSent;
		} catch { isBehind = true; }
	}
}

/** Always answers, and in time: the card shows "loading" until then. */
async function answerList({ laquelle, niveau, parcours }) {
	const id = kept.getPlayer()?.id;
	let answer;
	try { answer = await link.inTime(findList(id, laquelle === "amis", niveau, parcours), LIST_WAIT_MS); }
	catch (failure) {
		answer = { resultat: failure.words === "no_network" ? "reseau" : "panne", lignes: [] };
		if (failure.words === "connect_failed") verify();  // perhaps the account is gone
	}
	if (kept.getPlayer()?.id !== id) answer = { resultat: "panne", lignes: [] };  // the list of another player
	say({ type: "liste", laquelle, niveau, parcours, ...answer });
}

/** The times that wait go first: the line of the player is then the right one. */
async function findList(id, isFriends, level, course) {
	if (isBehind && lastTold && !bringing) bring(lastTold);
	if (bringing) await Promise.race([bringing, new Promise(resolve => setTimeout(resolve, SENDING_WAIT_MS))]);
	if (isFriends && !levels.length) await sendRemovals();
	const board = await link.readBoard(id, isFriends, level, course);
	return { resultat: board.isAlone ? "seul" : "lignes", lignes: choose(board.rows) };
}

function open(screen) {
	if (!isReady) return say({ type: "ferme" });
	if (kept.getPlayer()) {
		if (screen === "compte") return openAccount();
		return screen === "amis" ? openFriends() : tell(screen);
	}
	if (!isPublic) return leave(screen);
	const sheet = screens.openSignIn(getTitle(screen), back);
	openLevel(sheet);
	offerGoogle(sheet.google, account => name(account, async () => { await closeLevels(levels.length); tell(screen); }));
}

function openAccount() {
	const account = screens.openAccount(kept.getPlayer().pseudo, () => {
		const { id, pseudo } = kept.getPlayer();
		const sheet = screens.openName(false, pseudo, async changed => {
			const error = changed === pseudo ? null : await sendName(changed);
			if (error) return error;
			if (kept.getPlayer()?.id === id) {
				kept.keepPlayer(id, changed);
				account.show(changed);
				tell(null);
			}
			if (isAbove(sheet)) await back();
			return null;
		}, back);
		openLevel(sheet);
	}, () => openLevel(screens.openDelete(erase, back)), back);
	openLevel(account);
}

function openFriends() {
	const { id, code } = kept.getPlayer();
	const load = async () => {
		try {
			const found = await link.readFriends(id);
			kept.keepCode(id, found.code);
			friends.show(found.code, found.friends, kept.getRemovals(id));
		} catch (failure) {
			friends.showMessage(failure.words ?? "no_answer");
			if (failure.words === "connect_failed") verify();
		}
	};
	const openCode = () => {
		const sheet = screens.openCode(async typed => {
			const removalCount = kept.getRemovals(id).length;
			const error = await addFriend(id, typed);
			if (!error || kept.getRemovals(id).length < removalCount) await load();
			if (error) return error;
			if (isAbove(sheet)) await back();
			return null;
		}, back);
		openLevel(sheet);
	};
	const friends = screens.openFriends(code, openCode, (pseudo, isRemoved) => kept.keepRemoval(id, pseudo, isRemoved), back);
	openLevel(friends, sendRemovals);
	sendRemovals().then(load);  // first those of a page that was closed too early
}

/** The name of an error, or null. */
async function addFriend(id, typed) {
	const code = typed.replace(/[^a-z0-9]/gi, "").toUpperCase();
	if (code.length !== CODE_LENGTH) return "code_invalid";
	try {
		const error = await link.addFriend(id, code);
		if (error !== "code_already" || !kept.getRemovals(id).length) return error;
		await sendRemovals();  // perhaps the one who was just taken away
		return await link.addFriend(id, code);
	} catch (failure) { return failure.words ?? "no_answer"; }
}

/** A friend taken away goes when the sheet is closed: until then « Annuler » has nothing to undo in the base, which would ask for their code. In trouble the phone keeps it for the next time. */
function sendRemovals() {
	return removing = removing.then(async () => {
		const { id } = kept.getPlayer() ?? {};
		try {
			for (const pseudo of kept.getRemovals(id)) {
				await link.removeFriend(id, pseudo);
				kept.keepRemoval(id, pseudo, false);
			}
		} catch {}
	});
}

async function erase() {
	try { await link.deleteAccount(); } catch (failure) { return failure.words ?? "no_answer"; }
	document.querySelector("iframe")?.remove();  // it must not write its file again
	kept.forgetPlayer();
	location.reload();
	return new Promise(() => {});
}

// Each sheet over the game has its entry in the history: the back gesture of the phone closes it. jeu/accueil/retour.gd does the same for the game, in the same history.
function openLevel(sheet, onLeft = null) {
	levels.push({ sheet, onLeft, hasEntry: !!getGame() });
	if (getGame()) history.pushState({ ...history.state, compte: levels.length }, "");
}

const back = () => closeLevels(1);
const isAbove = sheet => levels.at(-1)?.sheet === sheet;

function closeLevels(count) {
	if (!levels.at(-1)?.hasEntry) return dropLevels(levels.length - count);
	return closing ??= new Promise(resolve => {  // a second tap does not go back twice
		onClosed = resolve;
		history.go(-count);
	});
}

function followHistory() {
	if (levels.at(-1)?.hasEntry) dropLevels(history.state?.compte ?? 0);
	closing = null;
	onClosed?.();
	onClosed = null;
}

function dropLevels(depth) {
	const hadEntry = levels[0]?.hasEntry;
	while (levels.length > Math.max(depth, 0)) {
		const { sheet, onLeft } = levels.pop();
		sheet.close();
		onLeft?.();
	}
	if (hadEntry && !levels.length) say({ type: "ferme" });
}
