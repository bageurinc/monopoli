// Satu ruangan online. Server memegang kunci acak dan seluruh keadaan; pemain
// hanya mengirim pilihan. Keadaan disimpan tiap langkah karena objek ini
// dikeluarkan dari memori saat tidak ada pesan.
import { DurableObject } from 'cloudflare:workers';
import { BOARD, CHARACTERS, validTalent, Game, MAPS, MODES, Phase } from './rules.js';
import { choose } from './bot.js';
import { cleanName, preference, recordGame, verify } from './accounts.js';

const SEATS = 4;
const PROTOCOL = 5; // dinaikkan bila aplikasi lama tidak bisa ikut lagi
const LIMITS = { cepat: [12, 20, 0], klasik: [15, 25, 0] };
const BOT_NAMES = ['Bot Sari', 'Bot Bima', 'Bot Laras', 'Bot Raka'];
const THINK = 60_000; // waktu untuk satu keputusan
const GONE = 20_000; // tenggang bagi pemain yang sambungannya putus
const BOT_PAUSE = 600;
const IDLE = 60 * 60_000; // ruang tunggu dan permainan yang sudah selesai
const CHAT_LENGTH = 120; // sama dengan MAX_LENGTH di scripts/ui/chat_box.gd
const CHAT_KEPT = 40; // pesan terakhir yang dikirim ke pemain yang baru tersambung
const CHAT_BURST = 5; // pesan per pemain dalam CHAT_WINDOW
const CHAT_WINDOW = 10_000;
const PAUSED = 24 * 60 * 60_000; // permainan yang ditinggal semua pemain

const ERRORS = {
	missing: 'Ruangan tidak ditemukan. Periksa lagi kodenya.',
	full: 'Ruangan sudah penuh.',
	started: 'Permainan di ruangan ini sudah dimulai.',
	removed: 'Kamu dikeluarkan dari ruangan.',
	closed: 'Ruangan ditutup karena lama tidak dipakai.',
	old: 'Versi game kamu sudah lama. Pasang atau muat ulang versi terbaru dulu.',
	replaced: 'Kamu masuk ke ruangan ini dari tempat lain.',
};

/** Perkiraan lama animasi di layar pemain, supaya bot tidak mendahului. */
function playTime(events) {
	const seconds = { turn: 1.4, roll: 2.2, server: 1.8, cash: 0.6, takeover: 1.9, card: 2.8, used: 1.2, challenge: 3.4, build: 3.6, auction: 0.7, bid: 0.5, offer: 0.9, bankrupt: 1.2, log: 0.75 };
	return 1000 * events.reduce((sum, e) => sum + (e.t === 'move' ? 0.3 + 0.41 * Math.abs(e.steps) : seconds[e.t] ?? 0), 0);
}

/** Emoji dibuang karena huruf di versi Chrome tidak punya gambarnya. */
function cleanChat(raw) {
	const text = raw.replace(/[\p{Extended_Pictographic}\p{Emoji_Modifier}\p{RI}\u20e3\ufe0f]/gu, '').replace(/[\p{C}\p{Z}]+/gu, ' ').trim();
	return [...text].slice(0, CHAT_LENGTH).join('').trim();
}

function randomHex(bytes) {
	return [...crypto.getRandomValues(new Uint8Array(bytes))].map((b) => b.toString(16).padStart(2, '0')).join('');
}

export class Room extends DurableObject {
	constructor(ctx, env) {
		super(ctx, env);
		this.said = new Map(); // kunci kursi ke waktu pesan-pesan terakhirnya
		ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair('ping', 'pong'));
		ctx.blockConcurrencyWhile(async () => {
			this.room = await ctx.storage.get('room');
			if (this.room && !this.room.mode) {
				// Ruangan dari versi 0.4.
				this.room.mode = 'klasik';
				this.room.seats.forEach((s, i) => { if (s) s.char = i; });
			}
			if (this.room) this.room.map_id ??= 'modern';
			if (this.room?.game) this.game = Game.fromDict(this.room.game);
		});
	}

	async fetch(request) {
		const create = new URL(request.url).pathname.match(/^\/create\/(\d{6})$/);
		if (create) {
			if (this.room) return new Response(null, { status: 409 });
			this.room = { code: create[1], state: 'lobby', host: 0, map_id: 'modern', mode: 'cepat', limit: LIMITS.cepat[1], seats: Array(SEATS).fill(null), n: 0, at: 0, kind: 'idle' };
			this.game = null;
			await this.save();
		}
		const [client, server] = Object.values(new WebSocketPair());
		if (this.room) {
			this.ctx.acceptWebSocket(server);
		} else {
			server.accept();
			server.send(JSON.stringify({ t: 'error', reason: 'missing', text: ERRORS.missing }));
			server.close(4001, 'missing');
		}
		return new Response(null, { status: 101, webSocket: client });
	}

	// --- Sambungan ---

	async webSocketMessage(ws, raw) {
		let m;
		try {
			if (typeof raw !== 'string' || raw.length > 4000) throw 0;
			m = JSON.parse(raw);
			if (m === null || typeof m !== 'object') throw 0;
		} catch {
			ws.close(4000, 'pesan');
			return;
		}
		if (!this.room) return this.refuse(ws, 'closed');
		const key = ws.deserializeAttachment();
		if (m.t === 'join') {
			if (!key) await this.join(ws, m);
			return;
		}
		const slot = key ? this.room.seats.findIndex((s) => s?.key === key) : -1;
		if (slot < 0) return;
		switch (m.t) {
			case 'act': return this.act(ws, slot, m);
			case 'back': return this.back(ws, slot);
			case 'auth': return this.auth(ws, m.token);
			case 'leave': return this.leave(ws, slot);
			case 'again': return this.again();
			case 'talent':
				if (this.room.state !== 'lobby' || !validTalent(m.id)) return;
				this.room.seats[slot].talent = m.id;
				await this.save();
				return this.sendRoom();
			case 'char': return this.pickChar(slot, m.char);
			case 'chat': return this.chat(ws, slot, m.text);
		}
		if (this.room.state !== 'lobby' || slot !== this.hostSlot()) return;
		switch (m.t) {
			case 'missions':
				if (typeof m.missions !== 'boolean') return;
				this.room.missions = m.missions;
				break;
			case 'frequency':
				if (!Number.isInteger(m.frequency) || !BOARD.frequencies[m.frequency]) return;
				this.room.frequency = m.frequency;
				break;
			case 'limit':
				if (!LIMITS[this.room.mode].includes(m.limit)) return;
				this.room.limit = m.limit;
				break;
			case 'map':
				if (!MAPS.includes(m.map_id)) return;
				this.room.map_id = m.map_id;
				break;
			case 'mode':
				if (!MODES.includes(m.mode)) return;
				// Pilihan lama permainan yang setara tetap terpakai.
				this.room.limit = LIMITS[m.mode][LIMITS[this.room.mode].indexOf(this.room.limit)];
				this.room.mode = m.mode;
				break;
			case 'bot':
				if (!this.freeSlot(m.slot)) return;
				this.room.seats[m.slot] = { name: BOT_NAMES[m.slot], bot: true, char: this.freeChar() };
				break;
			case 'remove': {
				const seat = Number.isInteger(m.slot) && m.slot !== slot ? this.room.seats[m.slot] : null;
				if (!seat) return;
				this.room.seats[m.slot] = null;
				for (const other of this.sockets(seat.key)) this.refuse(other, 'removed');
				break;
			}
			case 'start': return this.start();
			default: return;
		}
		await this.save();
		this.sendRoom();
	}

	async webSocketClose(ws) {
		await this.gone(ws);
	}

	async webSocketError(ws) {
		await this.gone(ws);
	}

	async gone(ws) {
		const key = ws.deserializeAttachment();
		const { room, game } = this;
		if (!room || !key) return;
		const slot = room.seats.findIndex((s) => s?.key === key);
		if (slot < 0 || this.sockets(key, ws).length) return;
		if (room.state === 'play' && !this.anyone(ws)) {
			await this.save(ws);
		} else if (room.state === 'play' && room.kind === 'think' && game.players[game.actor()].token === slot) {
			room.at = Math.min(room.at, Date.now() + GONE);
			await this.save(ws);
		}
		this.sendRoom(ws);
	}

	async join(ws, m) {
		const { room } = this;
		if (m.v !== PROTOCOL) return this.refuse(ws, 'old');
		let slot = typeof m.key === 'string' && m.key ? room.seats.findIndex((s) => s?.key === m.key) : -1;
		if (slot >= 0) {
			for (const old of this.sockets(m.key)) this.refuse(old, 'replaced');
		} else {
			if (room.state === 'play') return this.refuse(ws, 'started');
			slot = room.seats.indexOf(null);
			if (slot < 0) return this.refuse(ws, 'full');
			let name = cleanName(m.name) || `Pemain ${slot + 1}`;
			for (let k = 2; room.seats.some((s) => s?.name === name); k++) name = `${[...name].slice(0, 10).join('')} ${k}`;
			room.seats[slot] = { name, bot: false, char: this.freeChar(), key: randomHex(16), away: false, miss: 0 };
		}
		const seat = room.seats[slot];
		const paused = room.state === 'play' && !this.anyone();
		ws.serializeAttachment(seat.key);
		if (paused || seat.away) this.wake(seat, slot, paused);
		else if (room.kind === 'think' && this.game.players[this.game.actor()].token === slot) room.at = Math.max(room.at, Date.now() + GONE);
		await this.save();
		ws.send(JSON.stringify({ t: 'joined', code: room.code, key: seat.key }));
		this.sendRoom();
		this.sendChat(ws, room.chat ?? [], true);
		if (this.game) this.sendGame(ws, [], true);
	}

	/** Pesan untuk semua orang di ruangan. Ikut terhapus saat ruangan ditutup. */
	async chat(ws, slot, raw) {
		if (typeof raw !== 'string') return;
		const { room } = this;
		const { key, name, char } = room.seats[slot];
		const text = cleanChat(raw);
		const now = Date.now();
		const recent = (this.said.get(key) ?? []).filter((at) => now - at < CHAT_WINDOW);
		const note = !text ? 'Tulis pesannya dulu. Emoji belum bisa dikirim.' : recent.length >= CHAT_BURST ? 'Pelan-pelan, tunggu beberapa detik.' : '';
		if (note) return this.send(ws, { t: 'chat_no', text: raw, note });
		this.said.set(key, [...recent, now]);
		const message = { id: (room.chat?.at(-1)?.id ?? 0) + 1, key, slot, name, char, text };
		room.chat = [...(room.chat ?? []), message].slice(-CHAT_KEPT);
		await this.save();
		for (const other of this.ctx.getWebSockets()) this.sendChat(other, [message]);
	}

	/** Kunci kursi pengirim tidak ikut dikirim, karena bisa dipakai merebut kursinya. */
	sendChat(ws, messages, sync = false) {
		const mine = ws.deserializeAttachment();
		if (mine) this.send(ws, { t: 'chat', sync, list: messages.map(({ key, ...m }) => ({ ...m, mine: key === mine })) });
	}

	/** Menghubungkan kursi dengan akun Google, supaya hasilnya masuk riwayat dan peringkat. */
	async auth(ws, token) {
		if (typeof token !== 'string') return;
		let uid = null;
		let preferred = 0;
		try {
			uid = await verify(token, this.env);
			if (uid) preferred = (await preference(this.env.DB, uid).all()).results[0]?.talent ?? 0;
		} catch (err) {
			console.error(err); // tetap main sebagai tamu
		}
		// Keadaan ruangan bisa sudah berubah selama token diperiksa.
		const { room } = this;
		const key = ws.deserializeAttachment();
		const seat = key && room?.seats.find((s) => s?.key === key);
		if (!uid || !seat || seat.uid === uid || room.state === 'over') return;
		const other = room.seats.find((s) => s?.uid === uid);
		if (room.state === 'play' && (seat.uid || other)) return;
		// Satu akun hanya untuk satu kursi, kecuali kursi lamanya sudah ditinggal.
		if (other && this.sockets(other.key).length) return;
		if (other) delete other.uid;
		seat.uid = uid;
		if (room.state === 'lobby') seat.talent ??= preferred;
		await this.save();
		this.sendRoom();
	}

	/** Karakter pertama yang belum dipakai; jumlahnya selalu lebih banyak dari kursi. */
	freeChar() {
		for (let c = 0; ; c++) if (!this.room.seats.some((s) => s?.char === c)) return c;
	}

	async pickChar(slot, char) {
		const { room } = this;
		if (room.state !== 'lobby' || !Number.isInteger(char) || char < 0 || char >= CHARACTERS) return;
		if (room.seats.some((s) => s && !s.bot && s.char === char)) return;
		// Bot mengalah dan mengambil karakter yang ditinggalkan.
		const bot = room.seats.find((s) => s?.char === char);
		if (bot) bot.char = room.seats[slot].char;
		room.seats[slot].char = char;
		await this.save();
		this.sendRoom();
	}

	/** Pemain kembali memegang kursinya; bila sedang gilirannya, waktunya diulang. */
	wake(seat, slot, paused = false) {
		seat.away = false;
		seat.miss = 0;
		if (this.room.state !== 'play') return;
		if (paused || this.game.players[this.game.actor()].token === slot) this.plan(0);
	}

	async back(ws, slot) {
		const seat = this.room.seats[slot];
		if (this.room.state !== 'play' || !seat.away) return;
		this.wake(seat, slot);
		await this.save();
		this.sendRoom();
		this.sendGame(ws, []);
	}

	async leave(ws, slot) {
		const { room } = this;
		if (room.state === 'play') {
			// Yang sudah bangkrut boleh pergi tanpa dianggap meninggalkan permainan.
			if (!this.game.players.some((p) => p.token === slot && p.out)) room.seats[slot].away = true;
			if (this.anyone(ws) && this.game.players[this.game.actor()].token === slot) this.plan(0);
		} else {
			room.seats[slot] = null;
		}
		ws.serializeAttachment(null);
		ws.close(1000, 'keluar');
		await this.save(ws);
		this.sendRoom(ws);
	}

	// --- Permainan ---

	async start() {
		const { room } = this;
		const setup = room.seats.flatMap((s, token) => (s ? [{ name: s.name, bot: s.bot, token, talent: s.talent ?? 0, char: s.char }] : []));
		if (setup.length < 2) return;
		for (const s of room.seats) {
			if (s && !s.bot) Object.assign(s, { miss: 0, away: !this.sockets(s.key).length });
		}
		this.game = Game.start(setup, room.limit, randomHex(16), room.mode, room.map_id, room.frequency, room.missions);
		room.state = 'play';
		room.n += 1;
		await this.publish();
	}

	async act(ws, slot, m) {
		const { room, game } = this;
		if (room.state !== 'play') return;
		const seat = room.seats[slot];
		const mine = game.players[game.actor()].token === slot;
		// Nomor langkah mencegah ketukan lama berlaku untuk keadaan yang baru.
		if (!mine || m.n !== room.n || !m.a || typeof m.a !== 'object' || !game.apply(m.a)) {
			this.sendGame(ws, []);
			return;
		}
		const wasAway = seat.away;
		seat.away = false;
		seat.miss = 0;
		await this.publish(wasAway);
	}

	async again() {
		const { room } = this;
		if (room.state !== 'over') return;
		room.seats = room.seats.map((s) => (s && (s.bot || this.sockets(s.key).length) ? s : null));
		room.state = 'lobby';
		this.game = null;
		await this.save();
		this.sendRoom();
	}

	async alarm() {
		const { room, game } = this;
		if (!room) return;
		if (Date.now() < room.at - 50) return this.ctx.storage.setAlarm(room.at);
		if (room.kind === 'idle') {
			await this.record();
			if (this.room !== room || Date.now() < room.at - 50) return;
			if (room.unsaved?.length && (room.tries = (room.tries ?? 0) + 1) < 24) return this.save();
			for (const ws of this.ctx.getWebSockets()) this.refuse(ws, 'closed');
			this.room = undefined;
			this.game = null;
			await this.ctx.storage.deleteAlarm();
			await this.ctx.storage.deleteAll();
			return;
		}
		let changed = false;
		if (room.kind === 'think') {
			const seat = room.seats[game.players[game.actor()].token];
			seat.miss += 1;
			seat.away = seat.miss >= 2 || !this.sockets(seat.key).length;
			changed = seat.away;
		}
		game.apply(choose(game));
		await this.publish(changed);
	}

	/** Menentukan kapan server bertindak lagi: bot jalan, waktu habis, atau tutup. */
	plan(busy, except) {
		const { room, game } = this;
		const now = Date.now();
		if (room.state !== 'play' || !this.anyone(except)) {
			room.kind = 'idle';
			room.at = now + (room.state === 'play' ? PAUSED : IDLE);
			return;
		}
		const seat = room.seats[game.players[game.actor()].token];
		room.kind = seat.bot || seat.away ? 'bot' : 'think';
		room.at = now + busy + (room.kind === 'bot' ? BOT_PAUSE : THINK);
	}

	async publish(seatsChanged = false) {
		const { room, game } = this;
		const events = game.takeEvents();
		room.n += 1;
		if (game.phase === Phase.OVER) {
			room.state = 'over';
			if (room.seats.some((s) => s?.uid)) room.unsaved = [...(room.unsaved ?? []), this.result()];
		}
		this.plan(playTime(events));
		await this.save();
		if (seatsChanged || room.state === 'over' || !game.rolls.length) this.sendRoom();
		for (const ws of this.ctx.getWebSockets()) this.sendGame(ws, events);
		if (room.state === 'over') await this.record();
	}

	/** Hasil permainan untuk riwayat. Pemain yang nilainya sama berbagi urutan. */
	result() {
		const { room, game } = this;
		const worth = game.players.map((p, i) => (p.out ? -Infinity : game.netWorth(i)));
		const beats = (a, b) => a !== b && b !== game.winner && (a === game.winner || worth[a] > worth[b]);
		const order = [game.winner, ...game.ranking().filter((p) => p !== game.winner)];
		return {
			id: randomHex(16), at: Date.now(), mode: game.mode, map_id: game.map_id, limit: room.limit, reason: game.end_reason,
			players: order.map((i) => {
				const { name, token, talent, char, out } = game.players[i];
				const { bot, uid, away } = room.seats[token];
				return { name, bot, talent, char, out, uid, away: !!away, place: 1 + order.filter((o) => beats(o, i)).length, worth: out ? 0 : worth[i] };
			}),
		};
	}

	/** Menyimpan hasil ke D1. Yang gagal dicoba lagi sebelum ruangan ditutup. */
	async record() {
		const { room } = this;
		for (const result of room.unsaved ?? []) {
			let points;
			try {
				points = await recordGame(this.env.DB, result);
			} catch (err) {
				console.error(err);
				continue;
			}
			if (this.room !== room) return;
			room.unsaved = room.unsaved.filter((x) => x !== result);
			await this.ctx.storage.put('room', room);
			this.each(null, (slot) => ({ t: 'points', points: points.get(room.seats[slot].uid) ?? -1 }));
		}
	}

	async save(except) {
		const { room } = this;
		if (room.state !== 'play' || !this.anyone(except)) this.plan(0, except);
		room.game = this.game?.toDict() ?? null;
		await Promise.all([this.ctx.storage.put('room', room), this.ctx.storage.setAlarm(room.at)]);
	}

	// --- Pembantu ---

	sockets(key, except) {
		return key ? this.ctx.getWebSockets().filter((ws) => ws !== except && ws.readyState === 1 && ws.deserializeAttachment() === key) : [];
	}

	anyone(except) {
		return this.room.seats.some((s) => this.sockets(s?.key, except).length > 0);
	}

	freeSlot(slot) {
		return Number.isInteger(slot) && slot >= 0 && slot < SEATS && this.room.seats[slot] === null;
	}

	/** Pembuat ruangan, atau pemain berikutnya bila ia pergi. */
	hostSlot(except) {
		const { seats, host } = this.room;
		const here = (s) => this.sockets(s?.key, except).length > 0;
		if (!here(seats[host])) {
			const next = seats.findIndex(here);
			if (next >= 0) this.room.host = next;
		}
		return this.room.host;
	}

	refuse(ws, reason) {
		try {
			ws.serializeAttachment(null);
			ws.send(JSON.stringify({ t: 'error', reason, text: ERRORS[reason] }));
			ws.close(4001, reason);
		} catch {
			// Sudah tertutup.
		}
	}

	sendRoom(except) {
		const { room } = this;
		const host = this.hostSlot(except);
		const seats = room.seats.map((s, i) => s && {
			name: s.name, bot: s.bot, talent: s.talent ?? 0, char: s.char, member: !!s.uid, host: i === host, away: !!s.away, online: s.bot || this.sockets(s.key, except).length > 0,
		});
		this.each(except, (slot) => ({ t: 'room', code: room.code, state: room.state, map_id: room.map_id, mode: room.mode, limit: room.limit, frequency: room.frequency ?? 2, missions: room.missions ?? true, seats, you: slot }));
	}

	each(except, make) {
		for (const ws of this.ctx.getWebSockets()) {
			const key = ws.deserializeAttachment();
			const slot = key ? this.room.seats.findIndex((s) => s?.key === key) : -1;
			if (slot >= 0 && ws !== except) this.send(ws, make(slot));
		}
	}

	sendGame(ws, events, sync = false) {
		const key = ws.deserializeAttachment();
		if (!key) return;
		const { room, game } = this;
		const slot = room.seats.findIndex((s) => s?.key === key);
		const you = game.players.findIndex((p) => p.token === slot);
		this.send(ws, {
			t: 'game', n: room.n, you, sync, events, state: game.view(you),
			left: room.state === 'play' && room.kind === 'think' ? Math.max(0, room.at - Date.now()) : -1,
		});
	}

	send(ws, message) {
		try {
			ws.send(JSON.stringify(message));
		} catch {
			// Sambungan ini sedang ditutup; webSocketClose yang mengurusnya.
		}
	}
}
