// Menguji server ruangan yang sedang berjalan, misalnya lewat `wrangler dev`:
// node tests/online.test.mjs ws://localhost:8787
// Uji batas waktu hanya dijalankan dengan argumen "cepat", untuk server yang
// konstanta THINK dan GONE-nya dipendekkan.
import assert from 'node:assert/strict';
import { Game, Phase, sha256 } from '../cloudflare/rules.js';
import { choose } from '../cloudflare/bot.js';
import { Client } from './client.mjs';

const base = process.argv[2] ?? 'ws://localhost:8787';
const quick = process.argv.includes('cepat');

const client = (name) => new Client(name, base);
const seats = (c) => c.room.seats.map((s) => s?.name ?? null);

async function lobby(mode, map) {
	const a = await client('Ani').open('new');
	assert.match(a.code, /^\d{6}$/);
	if (map === 'modern') {
		const lost = await client('X').open(a.code === '000000' ? '000001' : '000000');
		assert.equal(lost.error.reason, 'missing');
	}
	const b = await client('  Ani\u0007 ').open(a.code);
	const c = await client('Nama yang panjang sekali').open(a.code);
	await a.until(() => a.room?.seats[2]);
	assert.deepEqual(seats(a), ['Ani', 'Ani 2', 'Nama yang pa', null]);
	b.send({ t: 'missions', missions: false });
	a.send({ t: 'missions', missions: 0 });
	b.send({ t: 'frequency', frequency: 0 });
	a.send({ t: 'frequency', frequency: -1 });
	b.send({ t: 'start' });
	b.send({ t: 'bot', slot: 3 });
	b.send({ t: 'remove', slot: 0 });
	a.send({ t: 'bot', slot: 3 });
	await a.until(() => a.room.seats[3]);
	assert.equal(a.room.state, 'lobby', 'hanya pembuat ruangan yang bisa memulai');
	if (map === 'modern') {
		const late = await client('D').open(a.code);
		assert.equal(late.error.reason, 'full');
	}
	a.send({ t: 'remove', slot: 3 });
	a.send({ t: 'limit', limit: 7 });
	a.send({ t: 'limit', limit: 12 });
	await a.until(() => a.room.limit === 12 && !a.room.seats[3]);
	// Ganti mode, lalu karakter: yang sudah dipakai pemain lain ditolak.
	assert.equal(a.room.mode, 'cepat');
	assert.equal(a.room.frequency, 2);
	assert.equal(a.room.missions, true);
	const missions = !(map === 'modern' && mode === 'cepat');
	a.send({ t: 'missions', missions });
	await Promise.all([a, b, c].map((x) => x.until(() => x.room.missions === missions)));
	const frequency = (map === 'kerajaan' ? 2 : 0) + (mode === 'cepat' ? 1 : 0);
	a.send({ t: 'frequency', frequency });
	await Promise.all([a, b, c].map((x) => x.until(() => x.room.frequency === frequency)));
	assert.equal(a.room.map_id, 'modern');
	b.send({ t: 'map', map_id: 'kerajaan' });
	a.send({ t: 'map', map_id: 'unknown' });
	b.send({ t: 'mode', mode: 'klasik' });
	a.send({ t: 'mode', mode: 'aneh' });
	a.send({ t: 'mode', mode: 'klasik' });
	await a.until(() => a.room.mode === 'klasik' && a.room.limit === 15);
	assert.deepEqual(a.room.seats.slice(0, 3).map((s) => s.char), [0, 1, 2]);
	b.send({ t: 'talent', id: 5 });
	b.send({ t: 'talent', id: -1 });
	b.send({ t: 'talent', id: 6 });
	b.send({ t: 'talent', id: '2' });
	b.send({ t: 'char', char: 0 });
	b.send({ t: 'char', char: 99 });
	b.send({ t: 'char', char: 5 });
	await a.until(() => a.room.seats[1].char === 5);
	assert.equal(a.room.map_id, 'modern');
	a.send({ t: 'map', map_id: map });
	await Promise.all([a, b, c].map((x) => x.until(() => x.room.map_id === map)));
	if (mode === 'cepat') a.send({ t: 'mode', mode });
	await a.until(() => a.room.mode === mode);
	if (map === 'modern') {
		const old = client('Lama');
		old.version = 1;
		await old.open(a.code);
		assert.equal(old.error.reason, 'old');
	}
	a.send({ t: 'start' });
	await Promise.all([a, b, c].map((x) => x.until(() => x.game)));
	assert.equal(a.game.state.mode, mode);
	assert.equal(a.game.state.frequency, frequency);
	assert.equal(a.game.state.missions, missions);
	for (const x of [a, b, c]) secret(x);
	assert.equal(a.game.state.map_id, map);
	a.send({ t: 'map', map_id: map === 'modern' ? 'kerajaan' : 'modern' });
	assert.equal(a.game.state.players.find((p) => p.token === 1).char, 5);
	assert.equal(a.game.state.players.find((p) => p.token === 1).talent, 5);
	b.send({ t: 'talent', id: 1 });
	if (map === 'modern') {
		const outsider = await client('E').open(a.code);
		assert.equal(outsider.error.reason, 'started');
	}
	return [a, b, c];
}

function secret(c) {
	const { state } = c.game;
	if (state.phase === Phase.OVER) return;
	assert.equal(state.seed, '');
	assert.deepEqual(state.decks, {});
	state.players.forEach((pl, i) => assert.equal('quest' in pl, state.missions && i === c.game.you));
}

async function play(clients) {
	let steps = 0;
	const mark = clients.map((c) => c.inbox.length);
	while (clients[0].game.state.phase !== Phase.OVER) {
		const { n } = clients[0].game;
		await Promise.all(clients.map((c) => c.until(() => c.game.n >= n)));
		const actor = clients[0].rules.actor();
		const me = clients.find((c) => c.game.you === actor);
		const other = clients.find((c) => c.game.you !== actor);
		if (steps % 10 === 0) {
			// Bukan giliran, nomor lama, dan aksi rusak: semuanya ditolak tanpa mengubah keadaan.
			const before = other.inbox.length;
			other.act({ do: 'roll' });
			await other.until(() => other.inbox.length > before);
			for (const [a, at] of [[{ do: 'roll' }, n - 1], [{ do: 'bid', amount: '5' }, n], [{ do: 'offer', tile: 1.5, amount: 1 }, n], [{ do: 'use_card', card: 'travel', tile: -1 }, n], [{ do: 'constructor' }, n]]) {
				const count = me.inbox.length;
				me.act(a, at);
				await me.until(() => me.inbox.length > count);
				assert.equal(me.game.n, n);
			}
		}
		me.act(choose(me.rules));
		await Promise.all(clients.map((c) => c.until(() => c.game.n > n)));
		clients.forEach(secret);
		steps++;
	}
	const { state } = clients[0].game;
	assert.equal(sha256(state.seed), state.commitment);
	assert.equal(sha256(state.seed), clients[1].inbox.find((m) => m.t === 'game').state.commitment);
	const again = Game.start(state.players.map(() => ({ name: 'x', bot: false })), state.round_limit, state.seed, state.mode);
	again.apply({ do: 'roll' });
	assert.deepEqual([again.rolls[0].d1, again.rolls[0].d2], [state.rolls[0].d1, state.rolls[0].d2], 'lemparan pertama bisa dihitung ulang');
	assert.equal(state.players.find((p) => p.token === 1).talent, 5);
	for (const pl of state.players) assert.equal('quest' in pl, state.missions);
	const games = clients.map((c, i) => c.inbox.slice(mark[i]).filter((m) => m.t === 'game' && m.events.length).map((m) => JSON.stringify([m.n, m.events, m.state], (key, value) => key === "quest" ? undefined : value)));
	assert.deepEqual(games[1].slice(-50), games[0].slice(-50), 'semua pemain menerima hal yang sama');
	return steps;
}

async function rejoin([a, b, c]) {
	const n = b.game.n;
	b.ws.close();
	await a.until(() => a.room.seats[1].online === false);
	const back = await client('siapa saja').open(b.code, b.key);
	await back.until(() => back.game && back.room);
	assert.equal(back.game.n, n);
	assert.equal(back.game.state.map_id, b.game.state.map_id);
	assert.equal(back.room.map_id, b.game.state.map_id);
	assert.equal(back.game.sync, true);
	secret(back);
	assert.deepEqual(back.game.state.players[back.game.you].quest, b.game.state.players[b.game.you].quest);
	assert.equal(back.room.you, 1);
	assert.equal(back.room.seats[1].name, 'Ani 2');
	const thief = await client('Z').open(b.code, 'kunci-palsu');
	assert.equal(thief.error.reason, 'started');
	return [a, back, c];
}

/** Chat sampai ke semua orang, dibersihkan, dibatasi, dan masih ada setelah menyambung lagi. */
async function chat([a, b, c]) {
	const said = (x) => x.chat.map((m) => m.text);
	b.send({ t: 'chat', text: '  Halo\u0007\n semua \u{1F44D}\u{1F3FD} ' });
	await Promise.all([a, b, c].map((x) => x.until(() => x.chat.length === 1)));
	assert.deepEqual(a.chat[0], { id: 1, slot: 1, name: 'Ani 2', char: 5, text: 'Halo semua', mine: false });
	assert.equal(b.chat[0].mine, true);
	assert.ok(!JSON.stringify([...a.inbox, ...c.inbox]).includes(b.key), 'kunci kursi tidak boleh bocor');
	a.send({ t: 'chat', text: 5 });
	a.send({ t: 'chat', text: '\u{1F602}' });
	await a.until(() => a.refused);
	assert.equal(a.refused.text, '\u{1F602}');
	a.refused = null;
	a.send({ t: 'chat', text: 'x'.repeat(500) });
	for (let i = 2; i <= 6; i++) a.send({ t: 'chat', text: `pesan ${i}` });
	await a.until(() => a.refused);
	assert.equal(a.refused.text, 'pesan 6');
	await c.until(() => c.chat.length === 6);
	assert.deepEqual(said(c), ['Halo semua', 'x'.repeat(120), 'pesan 2', 'pesan 3', 'pesan 4', 'pesan 5']);
	const outsider = new WebSocket(`${base}/api/rooms/${a.code}/ws`);
	await new Promise((resolve) => { outsider.onopen = resolve; });
	outsider.send(JSON.stringify({ t: 'chat', text: 'penyusup' }));
	outsider.close();
	b.ws.close();
	const back = await client('').open(b.code, b.key);
	await back.until(() => back.chat && back.game);
	assert.deepEqual(said(back), said(c));
	assert.deepEqual(back.chat.map((m) => m.mine), [true, false, false, false, false, false]);
	return [a, back, c];
}

async function timeouts() {
	const a = await client('Ani').open('new');
	const b = await client('Budi').open(a.code);
	a.send({ t: 'start' });
	await a.until(() => a.game && b.game);
	const [me, other] = a.game.you === 0 ? [a, b] : [b, a];
	assert.ok(me.game.left > 0);
	// Diam: bot mengambil keputusan, lalu menggantikan sampai pemain kembali.
	await other.until(() => other.room.seats[me.room.you].away, 40000);
	assert.ok(other.game.state.rolls.length > 0);
	me.send({ t: 'back' });
	await me.until(() => !me.room.seats[me.room.you].away);
	// Keluar: bot menggantikan, dan kursinya masih bisa diambil lagi.
	me.send({ t: 'leave' });
	await me.closed;
	await other.until(() => other.room.seats[me.room.you].away);
	const back = await client('').open(me.code, me.key);
	await back.until(() => back.game && back.room && !back.room.seats[back.room.you].away);
	// Semua pergi: permainan berhenti menunggu.
	const n = back.game.n;
	other.ws.close();
	await back.until(() => !back.room.seats[other.room.you].online);
	back.ws.close();
	await new Promise((resolve) => { setTimeout(resolve, 9000); });
	const last = await client('').open(me.code, me.key);
	await last.until(() => last.game);
	assert.ok(last.game.n <= n + 1, `berhenti di ${last.game.n}, tadinya ${n}`);
	last.ws.close();
}

let clients;
for (const map of ['modern', 'kerajaan']) for (const mode of ['klasik', 'cepat']) {
	const seated = await rejoin(await lobby(mode, map));
	clients = map === "kerajaan" ? await chat(seated) : seated;
	const steps = await play(clients);
	const { state } = clients[0].game;
	console.log(`permainan ${map} ${mode} selesai dalam ${steps} langkah: ${state.end_reason}`);
}
const [a, b] = clients;
b.send({ t: 'again' });
await a.until(() => a.room.state === 'lobby');
assert.equal(a.room.seats.filter(Boolean).length, 3);
a.send({ t: 'remove', slot: 2 });
await clients[2].until(() => clients[2].error);
assert.equal(clients[2].error.reason, 'removed');
a.send({ t: 'leave' });
await b.until(() => b.room.seats[0] === null);
assert.equal(b.room.seats[1].host, true, 'pembuat ruangan berpindah');
b.send({ t: 'map', map_id: 'modern' });
await b.until(() => b.room.map_id === 'modern');
b.send('bukan json');
await b.closed;
if (quick) await timeouts();
console.log('semua uji ruangan lolos');
process.exit(0);
