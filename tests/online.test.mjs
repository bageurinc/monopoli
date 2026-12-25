// Menguji server ruangan yang sedang berjalan, misalnya lewat `wrangler dev`:
// node tests/online.test.mjs ws://localhost:8787
// Uji batas waktu hanya dijalankan dengan argumen "cepat", untuk server yang
// konstanta THINK dan GONE-nya dipendekkan.
import assert from 'node:assert/strict';
import { FairRandom, Game, Phase, sha256 } from '../cloudflare/rules.js';
import { choose } from '../cloudflare/bot.js';

const base = process.argv[2] ?? 'ws://localhost:8787';
const quick = process.argv.includes('cepat');

class Client {
	constructor(name) {
		this.name = name;
		this.inbox = [];
	}

	async open(code, key = '') {
		this.ws = new WebSocket(`${base}/api/rooms/${code}/ws`);
		this.closed = new Promise((resolve) => { this.ws.onclose = resolve; });
		this.ws.onmessage = (e) => {
			const m = JSON.parse(e.data);
			if (m.t === 'room') this.room = m;
			if (m.t === 'game') this.game = m;
			if (m.t === 'joined') Object.assign(this, { code: m.code, key: m.key });
			if (m.t === 'error') this.error = m;
			this.inbox.push(m);
			this.poke?.();
		};
		await new Promise((resolve, reject) => { this.ws.onopen = resolve; this.ws.onerror = () => reject(new Error('gagal tersambung')); });
		this.send({ t: 'join', v: this.version ?? 2, name: this.name, key });
		await this.until(() => this.key || this.error);
		return this;
	}

	send(m) {
		this.ws.send(typeof m === 'string' ? m : JSON.stringify(m));
	}

	async until(cond, ms = 15000) {
		const end = Date.now() + ms;
		while (!cond()) {
			if (Date.now() > end) throw new Error(`${this.name} menunggu terlalu lama: ${cond}`);
			await new Promise((resolve) => { this.poke = resolve; setTimeout(resolve, 200); });
		}
	}

	act(a, n = this.game.n) {
		this.send({ t: 'act', n, a });
	}

	get rules() {
		return Game.fromDict(structuredClone(this.game.state));
	}
}

const seats = (c) => c.room.seats.map((s) => s?.name ?? null);

async function lobby(mode) {
	const a = await new Client('Ani').open('new');
	assert.match(a.code, /^\d{6}$/);
	const lost = await new Client('X').open(a.code === '000000' ? '000001' : '000000');
	assert.equal(lost.error.reason, 'missing');
	const b = await new Client('  Ani\u0007 ').open(a.code);
	const c = await new Client('Nama yang panjang sekali').open(a.code);
	await a.until(() => a.room?.seats[2]);
	assert.deepEqual(seats(a), ['Ani', 'Ani 2', 'Nama yang pa', null]);
	b.send({ t: 'start' });
	b.send({ t: 'bot', slot: 3 });
	b.send({ t: 'remove', slot: 0 });
	a.send({ t: 'bot', slot: 3 });
	await a.until(() => a.room.seats[3]);
	assert.equal(a.room.state, 'lobby', 'hanya pembuat ruangan yang bisa memulai');
	const late = await new Client('D').open(a.code);
	assert.equal(late.error.reason, 'full');
	a.send({ t: 'remove', slot: 3 });
	a.send({ t: 'limit', limit: 7 });
	a.send({ t: 'limit', limit: 12 });
	await a.until(() => a.room.limit === 12 && !a.room.seats[3]);
	// Ganti mode, lalu karakter: yang sudah dipakai pemain lain ditolak.
	assert.equal(a.room.mode, 'cepat');
	b.send({ t: 'mode', mode: 'klasik' });
	a.send({ t: 'mode', mode: 'aneh' });
	a.send({ t: 'mode', mode: 'klasik' });
	await a.until(() => a.room.mode === 'klasik' && a.room.limit === 15);
	assert.deepEqual(a.room.seats.slice(0, 3).map((s) => s.char), [0, 1, 2]);
	b.send({ t: 'char', char: 0 });
	b.send({ t: 'char', char: 99 });
	b.send({ t: 'char', char: 5 });
	await a.until(() => a.room.seats[1].char === 5);
	if (mode === 'cepat') a.send({ t: 'mode', mode });
	await a.until(() => a.room.mode === mode);
	const old = new Client('Lama');
	old.version = 1;
	await old.open(a.code);
	assert.equal(old.error.reason, 'old');
	a.send({ t: 'start' });
	await Promise.all([a, b, c].map((x) => x.until(() => x.game)));
	assert.equal(a.game.state.mode, mode);
	assert.equal(a.game.state.players.find((p) => p.token === 1).char, 5);
	const outsider = await new Client('E').open(a.code);
	assert.equal(outsider.error.reason, 'started');
	return [a, b, c];
}

function secret(c) {
	const { state } = c.game;
	if (state.phase === Phase.OVER) return;
	assert.equal(state.seed, '');
	assert.deepEqual(state.decks, {});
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
			for (const [a, at] of [[{ do: 'roll' }, n - 1], [{ do: 'bid', amount: '5' }, n], [{ do: 'offer', tile: 1.5, amount: 1 }, n], [{ do: 'constructor' }, n]]) {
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
	assert.equal(new FairRandom(state.seed, again.rng.counter).die(), state.rolls[0].d1, 'dadu pertama bisa dihitung ulang');
	const games = clients.map((c, i) => c.inbox.slice(mark[i]).filter((m) => m.t === 'game' && m.events.length).map((m) => JSON.stringify([m.n, m.events, m.state])));
	assert.deepEqual(games[1].slice(-50), games[0].slice(-50), 'semua pemain menerima hal yang sama');
	return steps;
}

async function rejoin([a, b, c]) {
	const n = b.game.n;
	b.ws.close();
	await a.until(() => a.room.seats[1].online === false);
	const back = await new Client('siapa saja').open(b.code, b.key);
	await back.until(() => back.game && back.room);
	assert.equal(back.game.n, n);
	assert.equal(back.game.sync, true);
	assert.equal(back.room.you, 1);
	assert.equal(back.room.seats[1].name, 'Ani 2');
	const thief = await new Client('Z').open(b.code, 'kunci-palsu');
	assert.equal(thief.error.reason, 'started');
	return [a, back, c];
}

async function timeouts() {
	const a = await new Client('Ani').open('new');
	const b = await new Client('Budi').open(a.code);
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
	const back = await new Client('').open(me.code, me.key);
	await back.until(() => back.game && back.room && !back.room.seats[back.room.you].away);
	// Semua pergi: permainan berhenti menunggu.
	const n = back.game.n;
	other.ws.close();
	await back.until(() => !back.room.seats[other.room.you].online);
	back.ws.close();
	await new Promise((resolve) => { setTimeout(resolve, 9000); });
	const last = await new Client('').open(me.code, me.key);
	await last.until(() => last.game);
	assert.ok(last.game.n <= n + 1, `berhenti di ${last.game.n}, tadinya ${n}`);
	last.ws.close();
}

let clients;
for (const mode of ['klasik', 'cepat']) {
	clients = await rejoin(await lobby(mode));
	const steps = await play(clients);
	const { state } = clients[0].game;
	console.log(`permainan ${mode} selesai dalam ${steps} langkah: ${state.end_reason}`);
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
b.send('bukan json');
await b.closed;
if (quick) await timeouts();
console.log('semua uji ruangan lolos');
process.exit(0);
