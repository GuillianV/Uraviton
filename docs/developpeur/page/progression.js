// Brings together what the phone and the account keep: part 4 of CONTRAT.md. Nothing is ever removed, on either side. At the end, the lines of the card: part 4 bis.
import { readProgress, sendLine } from "./connexion.js";

const BEST_COUNT = 3;  // as in the base and in jeu/regles/memoire.gd
const DEFAULT_BALL = "rouge";
const refused = new Set();  // lines the base does not want: not sent again before the page is opened again

/** told: the message of the game. isMine: false as soon as the player is no longer the same. whole: what the account keeps at the end, for the game; null when the account is gone. */
export async function bringTogether(id, told, isMine) {
	const account = await readProgress(id);
	if (!account) return { whole: null, isAllSent: true };
	const lines = findMissing(told, account);
	let isAllSent = true, hasSent = false;
	for (const [action, line] of lines) {
		const name = JSON.stringify([id, action, line]);
		if (refused.has(name)) continue;
		if (!isMine()) return { whole: null, isAllSent: false };
		const word = await sendLine(action, line);
		if (word === "too_many") {
			isAllSent = false;
			break;
		}
		if (word === "kept" || word === "chosen") hasSent = true;
		else refused.add(name);
	}
	const end = hasSent && isMine() ? await readProgress(id) : account;
	return { whole: end && write(end), isAllSent };
}

/** The feats go first: the base gives a ball only to who has its feat. */
function findMissing({ boule, temps, hauts_faits }, account) {
	const lines = [];
	for (const { nom, niveau, jour } of hauts_faits)
		if (!account.feats.some(kept => kept.feat === nom)) lines.push(["add_feat", { p_feat: nom, p_level: niveau, p_day: jour }]);
	for (const { niveau, parcours, temps_cs, boule: ball, jour } of temps) {
		const same = account.times.filter(kept => kept.level === niveau && kept.course === parcours);
		const isThere = same.some(kept => kept.time_cs === temps_cs && kept.day === jour);
		if (!isThere && same.filter(kept => kept.time_cs <= temps_cs).length < BEST_COUNT)
			lines.push(["add_record", { p_level: niveau, p_course: parcours, p_time_cs: temps_cs, p_ball: ball, p_day: jour }]);
	}
	if (boule && boule !== account.ball) lines.push(["choose_ball", { p_ball: boule }]);
	return lines;
}

/** Red is what an account has before any choice: told as "no choice", so that this phone still follows a choice made later on another one. */
const write = ({ ball, times, feats }) => ({
	boule: ball === DEFAULT_BALL ? null : ball,
	temps: times.map(({ level, course, time_cs, ball, day }) => ({ niveau: level, parcours: course, temps_cs: time_cs, boule: ball, jour: day })),
	hauts_faits: feats.map(({ feat, level, day }) => ({ nom: feat, niveau: level, jour: day })),
});

/** The three lines of the card: the first, the one just ahead of the player, the player; 1, 2, 3 for who is among them or has no time. */
export function choose(rows) {
	const mine = rows.findIndex(row => row.is_me);
	const chosen = mine < 3 ? rows.slice(0, 3) : [rows[0], rows[mine - 1], rows[mine]];
	return chosen.map(({ place, pseudo, ball, time_cs, is_me }) => ({ rang: place, pseudo, boule: ball, temps_cs: time_cs, moi: is_me }));
}
