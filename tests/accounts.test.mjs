// Menguji akun, riwayat, dan poin tanpa server: node tests/accounts.test.mjs
// Dengan alamat server, satu permainan online juga dimainkan sampai tercatat:
// node tests/accounts.test.mjs ws://localhost:8787
// Servernya: wrangler dev --var AUTH_KEYS:http://localhost:8788, setelah migrasi lokal.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { DatabaseSync } from 'node:sqlite';
import { accounts, cleanName, recordGame, verify } from '../cloudflare/accounts.js';
import { choose } from '../cloudflare/bot.js';
import { Phase } from '../cloudflare/rules.js';
import { Client } from './client.mjs';
import { KEYS, PROJECT, token } from './tokens.mjs';

const keyServer = createServer((_, res) => res.setHeader('cache-control', 'max-age=0').end(KEYS)).listen(8788);
await new Promise((resolve) => { keyServer.once('listening', resolve); });

/** Bagian D1 yang dipakai accounts.js, di atas SQLite bawaan Node. */
function openDb() {
	const sql = new DatabaseSync(':memory:');
	sql.exec(readFileSync(new URL('../cloudflare/migrations/0001_akun.sql', import.meta.url), 'utf8'));
	sql.exec(readFileSync(new URL('../cloudflare/migrations/0002_peta.sql', import.meta.url), 'utf8'));
	sql.exec(readFileSync(new URL('../cloudflare/migrations/0003_talent.sql', import.meta.url), 'utf8'));
	const statement = (text, args = []) => ({
		bind: (...values) => statement(text, values),
		all: async () => ({ results: sql.prepare(text).all(...args) }),
		run: async () => sql.prepare(text).run(...args),
	});
	return {
		prepare: (text) => statement(text),
		async batch(list) {
			sql.exec('BEGIN');
			try {
				const out = [];
				for (const s of list) out.push(await s.all());
				sql.exec('COMMIT');
				return out;
			} catch (err) {
				sql.exec('ROLLBACK');
				throw err;
			}
		},
	};
}

const env = { FIREBASE_PROJECT: PROJECT, AUTH_KEYS: 'http://localhost:8788', LIMIT: { limit: async () => ({ success: true }) }, DB: openDb() };

async function api(path, uid, options = {}) {
	const url = new URL(path, 'http://uji');
	const headers = uid ? { authorization: `Bearer ${token(uid)}` } : {};
	const answer = await accounts(new Request(url, { headers, ...options }), env, url);
	return { status: answer.status, ...(await answer.json()) };
}

async function login() {
	assert.equal(await verify(token('ani'), env), 'ani');
	const now = Math.floor(Date.now() / 1000);
	const bad = {
		'proyek lain': token('ani', { aud: 'lain' }),
		'penerbit lain': token('ani', { iss: 'https://securetoken.google.com/lain' }),
		kedaluwarsa: token('ani', { exp: now - 1 }),
		'dari masa depan': token('ani', { iat: now + 3600 }),
		'tanpa ID': token(''),
		'login anonim': token('ani', { firebase: { sign_in_provider: 'anonymous' } }),
		'kunci palsu': token('ani', {}, { forged: true }),
		'tanpa tanda tangan': token('ani', {}, { alg: 'none' }),
		rusak: 'a.b.c',
		kosong: '',
	};
	for (const [why, t] of Object.entries(bad)) assert.equal(await verify(t, env), null, why);
	const parts = token('ani').split('.');
	parts[1] = token('budi').split('.')[1];
	assert.equal(await verify(parts.join('.'), env), null, 'isi ditukar');
}

let serial = 0;
/** uids berurutan dari juara; null untuk tamu, awalan '-' untuk yang meninggalkan permainan. */
const game = (uids, at) => ({
	id: `g${serial++}`, at, mode: 'cepat', limit: 20, reason: 'Uji',
	players: uids.map((u, i) => ({ name: `Nama ${u}`, bot: false, char: i, place: i + 1, worth: 100 - i, out: false, uid: u?.replace('-', ''), away: !!u?.startsWith('-') })),
});

async function points() {
	const at = Date.now();
	const play = async (uids, when = at) => Object.fromEntries(await recordGame(env.DB, game(uids, when)));
	assert.deepEqual(await play(['ani', 'budi', 'cici']), { ani: 20, budi: 13, cici: 6 });
	assert.deepEqual(await play(['ani', null]), { ani: 0 }, 'tamu tidak memberi poin');
	assert.deepEqual(await play(['-dodi', 'ani']), { dodi: 0, ani: 3 }, 'yang pergi tidak mendapat poin');
	const tie = game(['evi', 'feri', 'gani'], at);
	tie.players[0].talent = 3;
	tie.map_id = 'kerajaan';
	tie.players[2].place = 2;
	assert.deepEqual(Object.fromEntries(await recordGame(env.DB, tie)), { evi: 20, feri: 6, gani: 6 }, 'seri');
	assert.deepEqual(Object.fromEntries(await recordGame(env.DB, tie)), { evi: 20, feri: 6, gani: 6 }, 'diulang');
	assert.equal((await api('/api/me', 'evi')).total.games, 1, 'pengulangan tidak dihitung dua kali');
	assert.equal((await api('/api/me', 'evi')).history[0].map_id, 'kerajaan');
	for (let i = 0; i < 5; i++) assert.deepEqual(await play(['hana', 'iwan']), { hana: 10, iwan: 3 });
	assert.deepEqual(await play(['hana', 'iwan', 'joko']), { hana: 10, iwan: 10, joko: 6 }, 'batas harian per lawan');
	const past = at - 40 * 24 * 60 * 60_000;
	assert.deepEqual(await play(['hana', 'iwan'], past), { hana: 10, iwan: 3 }, 'hari lain dihitung lagi');
}

async function progressionLimits() {
	const midnight = Date.parse('2026-01-01T00:00:00+07:00');
	for (const offset of [-1, 0]) await recordGame(env.DB, game(['reset', 'rival'], midnight + offset));
	assert.equal((await api('/api/me', 'reset')).progress.xp, 130, 'bonus baru mulai tengah malam WIB');
	for (let i = 1; i <= 80; i++) {
		await recordGame(env.DB, game(['reset', 'rival'], midnight + i * 86400000));
	}
	const { progress, history } = await api('/api/me', 'reset');
	assert.equal(history.length, 20);
	assert.deepEqual([progress.level, progress.next, progress.xp], [50, null, 82 * 65]);
}

async function data() {
	assert.equal((await api('/api/me')).status, 401);
	assert.equal((await api('/api/lain', 'ani')).status, 404);
	const fresh = await api('/api/me', 'baru');
	assert.deepEqual([fresh.name, fresh.total, fresh.month, fresh.history], ['', null, null, []]);
	assert.equal(fresh.progress.level, 1);
	assert.equal(fresh.progress.xp, 0);
	const evi = await api('/api/me', 'evi');
	assert.equal(evi.progress.xp, 65);
	assert.deepEqual(evi.progress.mastery, [0, 1, 0]);
	assert.deepEqual(evi.progress.talentWins, [0, 1, 0]);
	assert.deepEqual(evi.progress.modes.cepat, { games: 1, wins: 1 });
	assert.equal((await api('/api/me', 'dodi')).progress.xp, 0);
	const hana = await api('/api/me', 'hana');
	assert.equal(hana.progress.xp, 6 * 30 + 60 + 65);
	assert.equal(hana.progress.level, 4);
	assert.equal(hana.progress.missions[0].count, 6);
	const ani = await api('/api/me', 'ani');
	assert.equal(ani.progress.xp, 85);
	assert.equal(ani.name, 'Nama ani');
	assert.deepEqual([ani.total.points, ani.total.games, ani.total.wins], [23, 3, 2]);
	assert.equal(ani.history.length, 3);
	assert.equal(ani.history[0].map_id, 'modern');
	assert.equal(ani.history[0].players[ani.history[0].seat].name, 'Nama ani');
	assert.equal((await api('/api/me', null, { method: 'PUT', body: '{"name":"X"}' })).status, 401);
	const put = (body) => api('/api/me', 'ani', { method: 'PUT', body });
	assert.equal((await put('{"name":"  "}')).status, 400);
	assert.equal((await put('bukan json')).status, 400);
	assert.equal((await put('{"name":" Ani  yang sangat panjang"}')).name, 'Ani yang san');
	assert.equal((await put('{"talent":6}')).status, 400);
	assert.equal((await put('{"talent":1.5}')).status, 400);
	assert.equal((await put('{"talent":5,"xp":999999}')).status, 200);
	const saved = await api('/api/me', 'ani');
	assert.deepEqual([saved.name, saved.talent, saved.progress.xp], ['Ani yang san', 5, 85]);
	assert.equal(cleanName('a\u0000\u202eb'), 'a b');

	const month = await api('/api/ranks?period=bulan', 'budi');
	assert.deepEqual(month.rows.slice(0, 2).map((r) => [r.place, r.name, r.points]), [[1, 'Nama hana', 60], [2, 'Nama iwan', 25]]);
	assert.ok(month.rows.every((r) => r.points > 0), 'tanpa poin tidak tampil');
	assert.deepEqual(month.rows.filter((r) => r.me).map((r) => r.name), ['Nama budi']);
	assert.equal(month.me.place, month.rows.find((r) => r.me).place);
	const same = month.rows.filter((r) => r.points === 6);
	assert.equal(new Set(same.map((r) => r.place)).size, 1, 'poin sama berbagi peringkat');
	const all = await api('/api/ranks?period=semua');
	assert.equal(all.rows[0].points, 70);
	assert.equal(all.me, null);
	assert.doesNotMatch(JSON.stringify([all, month, ani]), /"uid"/, 'ID akun tidak dikirim');
	console.error = () => {}; // galat berikut disengaja
	const broken = await accounts(new Request('http://uji/api/ranks'), { ...env, DB: null }, new URL('http://uji/api/ranks'));
	assert.equal(broken.status, 503);
}

/** Dua akun dan satu tamu bermain di server sungguhan sampai hasilnya tercatat. */
async function online(base) {
	const run = Date.now().toString(36);
	const [ani, budi] = [`ani-${run}`, `budi-${run}`];
	const http = base.replace(/^ws/, 'http');
	const preset = await fetch(http + '/api/me', { method: 'PUT', headers: { authorization: `Bearer ${token(ani)}` }, body: '{"talent":3}' });
	assert.equal(preset.status, 200);
	const a = await new Client('Ani', base).open('new');
	const b = await new Client('Budi', base).open(a.code);
	const c = await new Client('Tamu', base).open(a.code);
	const members = () => a.room.seats.map((s) => !!s?.member);
	c.send({ t: 'auth', token: token(ani, {}, { forged: true }) });
	a.send({ t: 'auth', token: token(ani) });
	await a.until(() => members()[0]);
	assert.equal(a.room.seats[0].talent, 3);
	c.send({ t: 'auth', token: token(ani) }); // akun yang sama di kursi lain ditolak
	b.send({ t: 'auth', token: token(budi) });
	await a.until(() => members()[1]);
	a.send({ t: 'limit', limit: 12 });
	a.send({ t: 'map', map_id: 'kerajaan' });
	a.send({ t: 'start' });
	const all = [a, b, c];
	await Promise.all(all.map((x) => x.until(() => x.game)));
	assert.deepEqual(members(), [true, true, false, false]);
	assert.doesNotMatch(JSON.stringify(all.map((x) => x.inbox)), new RegExp(run), 'ID akun tidak bocor ke pemain lain');
	while (a.game.state.phase !== Phase.OVER) {
		const { n } = a.game;
		await Promise.all(all.map((x) => x.until(() => x.game.n >= n)));
		const actor = a.rules.actor();
		const me = all.find((x) => x.game.you === actor);
		me.act(choose(me.rules));
		await a.until(() => a.game.n > n);
	}
	await Promise.all(all.map((x) => x.until(() => x.points !== undefined)));
	assert.equal(c.points, -1);
	assert.deepEqual([a.points, b.points].sort(), [10, 3]);
	const get = async (path, uid) => (await fetch(http + path, { headers: { authorization: `Bearer ${token(uid)}` } })).json();
	const me = await get('/api/me', ani);
	assert.equal(me.month.points, a.points);
	assert.equal(me.history[0].players[me.history[0].seat].talent, 3);
	assert.deepEqual(me.progress.mastery, [0, 1, 0]);
	assert.equal(me.progress.xp, me.history[0].place === 1 ? 65 : 35);
	assert.equal(me.history[0].map_id, 'kerajaan');
	assert.equal(me.history[0].players.length, 3);
	assert.equal(me.history[0].players[me.history[0].seat].name, 'Ani');
	assert.equal(me.history[0].players[0].name, a.game.state.players[a.game.state.winner].name);
	const ranks = await get('/api/ranks', budi);
	assert.equal(ranks.me.points, b.points);
	// Main lagi di ruangan yang sama: akun tetap terhubung.
	b.send({ t: 'again' });
	await a.until(() => a.room.state === 'lobby');
	assert.deepEqual(members(), [true, true, false, false]);
	console.log(`permainan online tercatat: ${a.points} dan ${b.points} poin`);
}

await login();
await points();
await data();
await progressionLimits();
if (process.argv[2]) await online(process.argv[2]);
console.log('semua uji akun lolos');
process.exit(0);
