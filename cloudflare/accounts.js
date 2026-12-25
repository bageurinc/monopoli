// Akun pemain: memeriksa login Google, lalu menyimpan riwayat dan poin di D1.
// Hanya permainan online yang dicatat, karena hanya itu yang dihitung server.

const KEYS_URL = 'https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com';
const WIN_POINTS = 10; // untuk tiap lawan yang dikalahkan
const LOSE_POINTS = 3; // untuk tiap lawan yang mengalahkan atau seri
const PAIR_LIMIT = 5; // permainan per hari yang berpoin melawan orang yang sama
const HISTORY = 20;
const TOP = 50;
const ALL = 'semua';

/** Nama yang aman ditampilkan, paling panjang 12 huruf. '' bila tidak ada isinya. */
export function cleanName(raw) {
	const name = String(raw ?? '').replace(/[\p{C}\p{Z}]+/gu, ' ').trim();
	return [...name].slice(0, 12).join('').trim();
}

// --- Login ---

let keys = { list: [], until: 0 };

async function publicKey(kid, env) {
	const now = Date.now();
	if (now >= keys.until) {
		const answer = await fetch(env.AUTH_KEYS ?? KEYS_URL);
		if (!answer.ok) throw new Error(`Kunci login gagal diambil: ${answer.status}`);
		const age = Number(answer.headers.get('cache-control')?.match(/max-age=(\d+)/)?.[1] ?? 300);
		keys = { list: (await answer.json()).keys, until: now + age * 1000 };
	}
	return keys.list.find((k) => k.kid === kid);
}

const bytes = (text) => Uint8Array.from(atob(text.replace(/-/g, '+').replace(/_/g, '/')), (c) => c.charCodeAt(0));
const json = (text) => JSON.parse(new TextDecoder().decode(bytes(text)));

/**
 * ID akun dari token login Firebase, atau null bila tokennya tidak sah.
 * Syaratnya: https://firebase.google.com/docs/auth/admin/verify-id-tokens
 * Proyek Firebase dipakai bersama aplikasi lain, jadi hanya login Google yang diterima.
 */
export async function verify(token, env) {
	let head, body, signature, signed;
	try {
		const parts = token.split('.');
		if (parts.length !== 3) return null;
		[head, body] = [json(parts[0]), json(parts[1])];
		signature = bytes(parts[2]);
		signed = new TextEncoder().encode(`${parts[0]}.${parts[1]}`);
	} catch {
		return null;
	}
	const now = Date.now() / 1000;
	if (head.alg !== 'RS256' || body.aud !== env.FIREBASE_PROJECT || body.iss !== `https://securetoken.google.com/${env.FIREBASE_PROJECT}`) return null;
	if (!(body.exp > now) || !(body.iat <= now + 60) || typeof body.sub !== 'string' || !body.sub) return null;
	if (body.firebase?.sign_in_provider !== 'google.com') return null;
	const jwk = await publicKey(head.kid, env);
	if (!jwk) return null;
	const algorithm = { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' };
	const key = await crypto.subtle.importKey('jwk', jwk, algorithm, false, ['verify']);
	return (await crypto.subtle.verify(algorithm, key, signature, signed)) ? body.sub : null;
}

// --- Mencatat permainan ---

/** Tanggal di WIB, misalnya '2026-12-25'. */
const dayOf = (at) => new Date(at + 7 * 60 * 60_000).toISOString().slice(0, 10);

/**
 * Menyimpan satu permainan yang selesai dan mengembalikan poin tiap akun.
 * Aman diulang: permainan yang sudah tersimpan tidak dihitung dua kali.
 * game: {id, at, mode, map_id, limit, reason, players: [{name, bot, char, place, worth, out, uid, away}]}
 */
export async function recordGame(db, game) {
	const old = await db.prepare('SELECT uid, points FROM results WHERE game_id = ?').bind(game.id).all();
	if (old.results.length) return new Map(old.results.map((r) => [r.uid, r.points]));
	const day = dayOf(game.at);
	const members = game.players.flatMap((p, seat) => (p.uid ? [{ ...p, seat, points: 0 }] : []));
	const marks = members.map(() => '?').join(', ');
	const pairs = await db.prepare(`SELECT a.uid AS a, b.uid AS b, COUNT(*) AS n FROM results a JOIN results b ON b.game_id = a.game_id AND b.uid <> a.uid
		WHERE a.day = ? AND a.uid IN (${marks}) AND b.uid IN (${marks}) GROUP BY a.uid, b.uid`)
		.bind(day, ...members.map((m) => m.uid), ...members.map((m) => m.uid)).all();
	const met = new Map(pairs.results.map((r) => [`${r.a} ${r.b}`, r.n]));
	for (const m of members) {
		if (m.away) continue; // yang meninggalkan permainan tidak mendapat poin
		for (const other of members) {
			if (other === m || (met.get(`${m.uid} ${other.uid}`) ?? 0) >= PAIR_LIMIT) continue;
			m.points += m.place < other.place ? WIN_POINTS : LOSE_POINTS;
		}
	}
	const shown = game.players.map(({ name, bot, char, place, worth, out }) => ({ name, bot, char, place, worth, out }));
	const work = [db.prepare('INSERT INTO games (id, ended_at, mode, map_id, round_limit, reason, players) VALUES (?, ?, ?, ?, ?, ?, ?)')
		.bind(game.id, game.at, game.mode, game.map_id ?? 'modern', game.limit, game.reason, JSON.stringify(shown))];
	for (const m of members) {
		work.push(db.prepare('INSERT INTO players (uid, name, created_at) VALUES (?, ?, ?) ON CONFLICT DO NOTHING').bind(m.uid, m.name, game.at));
		work.push(db.prepare('INSERT INTO results (game_id, uid, seat, place, points, away, ended_at, day) VALUES (?, ?, ?, ?, ?, ?, ?, ?)')
			.bind(game.id, m.uid, m.seat, m.place, m.points, Number(m.away), game.at, day));
		for (const period of [day.slice(0, 7), ALL]) {
			work.push(db.prepare(`INSERT INTO scores (period, uid, points, games, wins) VALUES (?, ?, ?, 1, ?)
				ON CONFLICT DO UPDATE SET points = points + excluded.points, games = games + 1, wins = wins + excluded.wins`)
				.bind(period, m.uid, m.points, Number(m.place === 1 && !m.away)));
		}
	}
	await db.batch(work); // satu transaksi: tersimpan semua atau tidak sama sekali
	return new Map(members.map((m) => [m.uid, m.points]));
}

// --- API ---

/** GET dan PUT /api/me, GET /api/ranks?period=bulan|semua */
export async function accounts(request, env, url) {
	const { success } = await env.LIMIT.limit({ key: `akun ${request.headers.get('cf-connecting-ip') ?? ''}` });
	if (!success) return reply({ error: 'Terlalu sering, coba lagi sebentar.' }, 429);
	try {
		const token = request.headers.get('authorization')?.match(/^Bearer (.+)$/)?.[1];
		const uid = token ? await verify(token, env) : null;
		if (url.pathname === '/api/ranks' && request.method === 'GET') return reply(await ranks(env.DB, uid, url.searchParams.get('period') === ALL));
		if (url.pathname !== '/api/me') return reply({ error: 'Tidak ditemukan' }, 404);
		if (!uid) return reply({ error: 'Masuk dulu dengan Google.' }, 401);
		if (request.method === 'GET') return reply(await profile(env.DB, uid));
		if (request.method === 'PUT') return await rename(env.DB, uid, request);
		return reply({ error: 'Tidak didukung' }, 405);
	} catch (err) {
		console.error(err);
		return reply({ error: 'Data belum bisa dibuka. Coba lagi sebentar.' }, 503);
	}
}

const reply = (data, status = 200) => Response.json(data, { status, headers: { 'cache-control': 'no-store' } });

async function rename(db, uid, request) {
	const raw = await request.text();
	let name = '';
	try {
		if (raw.length <= 1000) name = cleanName(JSON.parse(raw).name);
	} catch {
		// Nama kosong ditolak di bawah.
	}
	if (!name) return reply({ error: 'Nama tidak boleh kosong.' }, 400);
	await db.prepare('INSERT INTO players (uid, name, created_at) VALUES (?, ?, ?) ON CONFLICT DO UPDATE SET name = excluded.name').bind(uid, name, Date.now()).run();
	return reply({ name });
}

async function profile(db, uid) {
	const month = dayOf(Date.now()).slice(0, 7);
	const [player, total, now, history] = await db.batch([
		db.prepare('SELECT name FROM players WHERE uid = ?').bind(uid),
		score(db, ALL, uid),
		score(db, month, uid),
		db.prepare(`SELECT g.ended_at, g.mode, g.map_id, g.round_limit, g.reason, g.players, r.seat, r.place, r.points, r.away
			FROM results r JOIN games g ON g.id = r.game_id WHERE r.uid = ? ORDER BY r.ended_at DESC LIMIT ?`).bind(uid, HISTORY),
	]);
	return {
		name: player.results[0]?.name ?? '',
		total: total.results[0] ?? null,
		month: now.results[0] ?? null,
		history: history.results.map((r) => ({ ...r, away: !!r.away, players: JSON.parse(r.players) })),
	};
}

/** Poin dan peringkat satu akun. Poin yang sama berbagi peringkat. */
const score = (db, period, uid) => db.prepare(`SELECT p.name, s.points, s.games, s.wins,
	1 + (SELECT COUNT(*) FROM scores o WHERE o.period = s.period AND o.points > s.points) AS place
	FROM scores s JOIN players p ON p.uid = s.uid WHERE s.period = ? AND s.uid = ?`).bind(period, uid);

async function ranks(db, uid, all) {
	const month = dayOf(Date.now()).slice(0, 7);
	const period = all ? ALL : month;
	const [top, mine] = await db.batch([
		db.prepare(`SELECT s.uid, p.name, s.points, s.games, s.wins FROM scores s JOIN players p ON p.uid = s.uid
			WHERE s.period = ? AND s.points > 0 ORDER BY s.points DESC, s.wins DESC LIMIT ?`).bind(period, TOP),
		score(db, period, uid ?? ''),
	]);
	let place = 0;
	const rows = top.results.map((r, i, list) => {
		if (i === 0 || r.points < list[i - 1].points) place = i + 1;
		return { place, name: r.name, points: r.points, games: r.games, wins: r.wins, me: r.uid === uid };
	});
	return { month, rows, me: mine.results[0] ?? null };
}
