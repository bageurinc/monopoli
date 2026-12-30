// Aturan Petak Rintis untuk server. Padanan scripts/core/rintis_game.gd dan
// fair_random.gd; tests/parity.gd dan parity.test.mjs memastikan hasilnya sama
// persis. Ubah aturan di GDScript dulu, lalu di sini.
import { createHash } from 'node:crypto';
import board from './board.json' with { type: 'json' };

export const BOARD = board;
export const SIZE = board.boards.klasik.length;
export const MODES = Object.keys(board.boards);
export const TALENTS = ['Proteksi', 'Tabungan', 'Kontraktor'];
export const validTalent = (id) => Number.isInteger(id) && id >= 0 && id < TALENTS.length * 2;
export const CHARACTERS = board.characters.length;
export const Phase = { ROLL: 0, BUY: 1, AUCTION: 2, DEBT: 3, MANAGE: 4, TRADE: 5, OVER: 6, TAKEOVER: 7 };
const { CITY, NET, CARD, FEE, HACKED } = board.kind;
const QUICK = 'cepat';
const START_CASH = 1000;
const QUICK_START_CASH = 1500;
const SEAT_BONUS = 50;
const AUCTION_STEP = 10;
const MAX_SERVER_TURNS = 3;
const BROKEN_DIE_ODDS = 15;

const mod = (a, n) => ((a % n) + n) % n;
/** Persentase dibulatkan ke 5 jt, sama dengan Board.percent. */
const percent = (v, pct) => Math.trunc((v * pct + 250) / 500) * 5;
const half = (v) => Math.trunc(v / 2);
export const sha256 = (text) => createHash('sha256').update(text).digest('hex');

export class FairRandom {
	constructor(seed, counter = 0) {
		this.seed = seed;
		this.counter = counter;
	}

	nextInt(n) {
		const limit = 0x100000000 - (0x100000000 % n);
		for (;;) {
			const v = parseInt(sha256(`${this.seed}:${this.counter++}`).slice(0, 8), 16);
			if (v < limit) return v % n;
		}
	}

	die() {
		return this.nextInt(6) + 1;
	}

	shuffled(n) {
		const a = Array.from({ length: n }, (_, i) => i);
		for (let i = n - 1; i > 0; i--) {
			const j = this.nextInt(i + 1);
			[a[i], a[j]] = [a[j], a[i]];
		}
		return a;
	}
}

export function money(v, map = 'modern') {
	let s = String(Math.abs(v));
	if (s.length > 3) s = `${s.slice(0, -3)}.${s.slice(-3)}`;
	return `${v < 0 ? '-' : ''}${s} ${map === 'kerajaan' ? 'emas' : 'jt'}`;
}

export const MAPS = ['modern', 'kerajaan'];
const royalBoards = Object.fromEntries(Object.entries(board.boards).map(([mode, tiles]) =>
	[mode, tiles.map((tile, i) => ({ ...tile, name: board.royal.names[mode][i] }))]));

const SAVED = ['map_id', 'mode', 'players', 'tiles', 'decks', 'phase', 'current', 'round_no', 'round_limit', 'doubles',
	'can_reroll', 'built_this_turn', 'trade_used', 'auction', 'trade', 'takeover', 'missions', 'frequency', 'closed_cluster', 'challenge', 'last_challenge', 'payments', 'rolls', 'winner', 'end_reason'];
const TILE_ACTIONS = new Set(['build', 'sell_level', 'pawn', 'redeem', 'offer', 'auction']);
const AMOUNT_ACTIONS = new Set(['bid', 'offer']);

export class Game {
	constructor() {
		this.events = [];
	}

	static start(setup, roundLimit, seed, mode, map_id = 'modern', frequency = 2, missions = true) {
		if (!MAPS.includes(map_id)) throw new RangeError('Peta tidak dikenal');
		const g = new Game();
		g.rng = new FairRandom(seed);
		Object.assign(g, {
			mode, map_id, missions, frequency, closed_cluster: -1, players: [], tiles: [], decks: {}, phase: Phase.ROLL, current: 0, round_no: 1, round_limit: roundLimit,
			doubles: 0, can_reroll: false, built_this_turn: [], trade_used: false, auction: {}, trade: {}, takeover: -1,
			challenge: -1, last_challenge: 0, payments: [], rolls: [], winner: -1, end_reason: '',
		});
		for (const idx of g.rng.shuffled(setup.length)) {
			g.players.push({
				name: setup[idx].name, bot: setup[idx].bot, token: setup[idx].token ?? idx, char: setup[idx].char ?? idx,
				talent: setup[idx].talent ?? 0, uses: 0,
				cash: (g.quick() ? QUICK_START_CASH : START_CASH) + SEAT_BONUS * g.players.length, pos: 0, server: -1, hand: [], out: false,
			});
		}
		const choices = Object.keys(board.missions).filter((id) => !g.quick() || id !== 'transport');
		const order = new FairRandom(g.rng.seed + ':misi').shuffled(choices.length);
		g.players.forEach((pl, p) => {
			Object.assign(pl, board.finances);
			if (missions) pl.quest = { id: choices[order[p]], done: false };
		});
		for (let i = 0; i < SIZE; i++) g.tiles.push({ owner: -1, level: 0, pawned: false });
		for (const deck in board.decks) g.decks[deck] = { order: g.rng.shuffled(board.decks[deck].length), next: 0 };
		g.emit({ t: 'turn', p: 0 });
		return g;
	}

	static fromDict(d) {
		const g = new Game();
		g.rng = new FairRandom(d.seed, d.counter);
		// Ruangan sebelum versi 0.8 belum mengenal tantangan.
		Object.assign(g, { map_id: 'modern', missions: false, frequency: 2, closed_cluster: -1, challenge: -1, last_challenge: 0 });
		for (const key of SAVED) if (key in d) g[key] = d[key];
		for (const pl of g.players) {
			for (const [key, value] of Object.entries(board.finances)) pl[key] ??= value;
			if (pl.hand) continue;
			pl.hand = [];
			for (const key of ['passes', 'shields']) {
				const count = pl[key] ?? 0;
				const keep = Math.min(count, board.hand_limit - pl.hand.length);
				pl.cash += (count - keep) * 50;
				for (let n = 0; n < keep; n++) pl.hand.push(key === 'passes' ? 'pass' : 'shield');
				delete pl[key];
			}
		}
		if (d.v === 1) {
			// Simpanan versi 0.4 hanya mengenal aturan Klasik.
			g.mode = 'klasik';
			g.takeover = -1;
			for (const pl of g.players) pl.char = pl.token;
		}
		return g;
	}

	get defs() {
		return (this.map_id === 'kerajaan' ? royalBoards : board.boards)[this.mode];
	}

	quick() {
		return this.mode === QUICK;
	}

	perk(p, what) {
		const c = board.characters[this.players[p].char];
		return this.quick() && c.perk === what ? c.value : 100;
	}

	challengePercent(what) {
		return board.challenges[this.challenge]?.[what] ?? 100;
	}

	toDict() {
		const d = { v: 2, seed: this.rng.seed, counter: this.rng.counter };
		for (const key of SAVED) d[key] = this[key];
		return d;
	}

	/** Keadaan yang boleh dilihat pemain: tanpa kunci acak dan urutan kartu. */
	view(viewer = -1) {
		const d = { v: 2, seed: this.phase === Phase.OVER ? this.rng.seed : '', commitment: sha256(this.rng.seed), counter: 0 };
		for (const key of SAVED) d[key] = key === 'decks' ? {} : this[key];
		if (this.phase !== Phase.OVER) {
			d.players = this.players.map((pl, p) => {
				if (p === viewer) return pl;
				const { quest, ...publicPlayer } = pl;
				return publicPlayer;
			});
		}
		return d;
	}

	takeEvents() {
		const out = this.events;
		this.events = [];
		return out;
	}

	actor() {
		switch (this.phase) {
			case Phase.DEBT: return this.payments[0].from;
			case Phase.AUCTION: return this.auction.turn;
			case Phase.TRADE: return this.trade.to;
		}
		return this.current;
	}

	alive() {
		return this.players.flatMap((p, i) => (p.out ? [] : [i]));
	}

	/** Aksi datang dari jaringan, jadi bentuknya diperiksa dulu. */
	apply(a) {
		if (this.phase === Phase.OVER || !this.act(a)) return false;
		this.checkMissions();
		if (this.phase === Phase.DEBT && this.rescueLimit(this.actor()) < this.payments[0].amount) this.processPayments();
		return true;
	}

	act(a) {
		if (TILE_ACTIONS.has(a.do) && !(Number.isInteger(a.tile) && a.tile >= 0 && a.tile < SIZE)) return false;
		if (AMOUNT_ACTIONS.has(a.do) && !Number.isSafeInteger(a.amount)) return false;
		switch (a.do) {
			case 'roll': return this.roll();
			case 'pay_server': return this.leaveServer(false);
			case 'use_pass': return this.leaveServer(true);
			case 'use_card': return this.useCard(a.card, a.tile);
			case 'buy': return this.buy();
			case 'decline': return this.decline();
			case 'bid': return this.bid(a.amount);
			case 'pass_bid': return this.passBid();
			case 'build': return this.build(a.tile);
			case 'sell_level': return this.sellLevel(a.tile);
			case 'pawn': return this.pawn(a.tile);
			case 'redeem': return this.redeem(a.tile);
			case 'settle': return this.settle();
			case 'aid':
			case 'repay':
			case 'borrow': return this.bank(a.do);
			case 'auction':
				if (!this.canAuction(this.actor(), a.tile)) return false;
				this.startAuction(a.tile, this.actor());
				return true;
			case 'offer': return this.offer(a.tile, a.amount);
			case 'accept': return this.answerOffer(true);
			case 'reject': return this.answerOffer(false);
			case 'takeover': return this.takeOver();
			case 'skip_takeover': return this.skipTakeover();
			case 'end_turn': return this.endTurn();
		}
		return false;
	}

	missionProgress(p) {
		const pl = this.players[p];
		const q = pl.quest;
		if (!q) return 0;
		if (q.done) return board.missions[q.id];
		if (q.id === 'cash') return Math.max(0, pl.cash - pl.loan);
		if (q.id === 'safe') return q.streak ?? 0;
		return this.tiles.filter((t, i) => this.holds(p, i) && (q.id === 'buildings'
			? t.level >= 3 : this.defs[i].kind === (q.id === 'cities' ? CITY : NET))).length;
	}

	checkMissions() {
		if (!this.missions) return;
		for (const p of this.alive()) {
			const q = this.players[p].quest;
			if (!q || q.done || this.missionProgress(p) < board.missions[q.id]) continue;
			q.done = true;
			this.log(`${this.players[p].name} menyelesaikan misi rahasia!`);
			this.cash(-1, p, board.reward);
		}
	}

	bank(action) {
		const p = this.actor();
		if (!this.canManage()) return false;
		const pl = this.players[p];
		if (action === 'aid') {
			if (this.phase !== Phase.DEBT || pl.aid || pl.cash >= this.payments[0].amount) return false;
			pl.aid = true;
			this.log(`${pl.name} menerima bantuan darurat`);
			this.cash(-1, p, board.aid);
		} else if (action === 'borrow') {
			if (pl.borrowed) return false;
			pl.borrowed = true;
			pl.loan = board.loan_due;
			this.log(`${pl.name} meminjam dari bank`);
			this.cash(-1, p, board.loan);
		} else {
			if (this.phase === Phase.DEBT || pl.loan <= 0 || pl.cash < pl.loan) return false;
			this.payLoan(p, pl.loan);
		}
		return true;
	}

	payLoan(p, amount) {
		this.players[p].loan -= amount;
		this.cash(p, -1, amount);
		this.log(`${this.players[p].name} membayar pinjaman ${money(amount, this.map_id)}`);
	}

	rescueCard(p) {
		const pl = this.players[p];
		if (this.round_no < 3 || pl.rescue) return;
		const order = this.ranking().filter((i) => !this.players[i].out);
		if (order.at(-1) !== p || this.netWorth(order[0]) - this.netWorth(p) < 200 || this.rng.nextInt(4) !== 0) return;
		pl.rescue = true;
		this.emit({ t: 'card', p, deck: 'rescue', text: `Dana pemulihan untuk mengejar ketertinggalan. Terima ${money(board.reward, this.map_id)}.` });
		this.cash(-1, p, board.reward);
	}

	canUseCard(card, i) {
		const pl = this.players[this.current];
		if (this.phase !== Phase.ROLL || pl.server >= 0 || !pl.hand.includes(card)
			|| !Number.isInteger(i) || i < 0 || i >= SIZE) return false;
		if (card === 'travel') return this.defs[i].kind === CITY && i !== pl.pos;
		return (card === 'free' || card === 'half') && this.canBuild(this.current, i, card);
	}

	useCard(card, i) {
		if (!this.canUseCard(card, i)) return false;
		const pl = this.players[this.current];
		pl.hand.splice(pl.hand.indexOf(card), 1);
		this.emit({ t: 'used', p: this.current, card });
		if (card === 'travel') {
			this.can_reroll = false;
			this.moveBy(this.current, mod(i - pl.pos, SIZE));
			this.land();
			return true;
		}
		return this.build(i, card);
	}

	protect(p, card) {
		const { hand } = this.players[p];
		if (card === 'shield' && !hand.includes(card) && hand.includes('insurance')) {
			hand[hand.indexOf('insurance')] = 'shield';
		} else if (hand.includes(card)) hand.splice(hand.indexOf(card), 1);
		else return false;
		this.emit({ t: 'used', p, card });
		return true;
	}

	canBuild(p, i, card) {
		const t = this.tiles[i];
		const def = this.defs[i];
		return def.kind === CITY && t.owner === p && !t.pawned && t.level < board.max_level
			&& (this.quick() ? !this.built_this_turn.length : this.clusterCount(p, def.cluster) >= 2) && p === this.current
			&& (this.phase === Phase.ROLL || this.phase === Phase.MANAGE) && !board.challenges[this.challenge]?.no_build
			&& !this.built_this_turn.includes(i) && this.players[p].cash >= this.buildCost(p, i, card);
	}

	buildCost(p, i, card) {
		if (card === 'free') return 0;
		const cost = percent(percent(this.defs[i].build, this.perk(p, 'build')), this.challengePercent('build'));
		return card === 'half' ? percent(cost, 50) : cost;
	}

	canOffer(p, i) {
		const t = this.tiles[i];
		return !this.quick() && (this.phase === Phase.ROLL || this.phase === Phase.MANAGE) && p === this.current && !this.trade_used
			&& t.owner >= 0 && t.owner !== p && t.level === 0 && this.players[p].cash >= 10;
	}

	roll() {
		if (this.phase !== Phase.ROLL) return false;
		const pl = this.players[this.current];
		const broken = pl.server < 0 && this.rng.nextInt(100) < BROKEN_DIE_ODDS;
		const d1 = this.rng.die();
		const d2 = broken ? 0 : this.rng.die();
		this.rolls.push({ p: this.current, d1, d2, round: this.round_no });
		this.emit({ t: 'roll', p: this.current, d1, d2 });
		const isDouble = d2 > 0 && d1 === d2;
		this.can_reroll = false;
		if (pl.server >= 0) {
			pl.server += 1;
			if (!isDouble && pl.server < MAX_SERVER_TURNS) {
				this.log(`${pl.name} masih di ${this.defs[board.server_pos].name.toLowerCase()}`);
				this.phase = Phase.MANAGE;
				return true;
			}
			pl.server = -1;
			this.log(`${pl.name} keluar dari ${this.defs[board.server_pos].name.toLowerCase()}`);
		} else if (isDouble) {
			this.doubles += 1;
			if (this.doubles === 3) {
				this.log(`Tiga kali dadu kembar, ${pl.name} masuk ${this.defs[board.server_pos].name.toLowerCase()}`);
				this.sendToServer(this.current);
				this.phase = Phase.MANAGE;
				return true;
			}
			this.can_reroll = true;
		}
		this.moveBy(this.current, d1 + d2);
		this.land();
		return true;
	}

	leaveServer(withPass) {
		const pl = this.players[this.current];
		if (this.phase !== Phase.ROLL || pl.server < 0) return false;
		if (withPass) {
			if (!pl.hand.includes('pass')) return false;
			pl.hand.splice(pl.hand.indexOf('pass'), 1);
		} else {
			if (pl.cash < board.server_fee) return false;
			this.cash(this.current, -1, board.server_fee);
		}
		pl.server = -1;
		this.log(`${pl.name} keluar dari ${this.defs[board.server_pos].name.toLowerCase()}`);
		return true;
	}

	buy() {
		const i = this.players[this.current].pos;
		if (this.phase !== Phase.BUY || this.players[this.current].cash < this.defs[i].price) return false;
		this.cash(this.current, -1, this.defs[i].price);
		this.giveTile(i, this.current);
		this.proceed();
		return true;
	}

	decline() {
		if (this.phase !== Phase.BUY) return false;
		if (this.quick()) this.proceed();
		else this.startAuction(this.players[this.current].pos);
		return true;
	}

	canAuction(p, i) {
		return this.canManage() && p === this.actor() && this.holds(p, i)
			&& this.tiles[i].level === 0 && this.players[p].sale_round !== this.round_no;
	}

	startAuction(tile, seller = -1) {
		const order = [];
		const first = seller < 0 ? this.current : seller;
		for (let k = 0; k < this.players.length; k++) {
			const p = (first + 1 + k) % this.players.length;
			if (p !== seller && !this.players[p].out) order.push(p);
		}
		this.auction = { tile, bid: 0, leader: -1, active: order, turn: order[0] };
		if (seller >= 0) {
			this.players[seller].sale_round = this.round_no;
			Object.assign(this.auction, { seller, back: this.phase, bid: this.defs[tile].pawn });
		}
		this.phase = Phase.AUCTION;
		this.emit({ t: 'auction', tile: this.auction.tile });
		this.skipBrokeBidders();
	}

	minBid() {
		return this.auction.bid + AUCTION_STEP;
	}

	bid(amount) {
		if (this.phase !== Phase.AUCTION || amount < this.minBid() || amount > this.players[this.auction.turn].cash) return false;
		this.auction.bid = amount;
		this.auction.leader = this.auction.turn;
		this.emit({ t: 'bid', p: this.auction.turn, amount });
		this.advanceAuction(false);
		return true;
	}

	passBid() {
		if (this.phase !== Phase.AUCTION) return false;
		this.emit({ t: 'bid', p: this.auction.turn, amount: 0 });
		this.advanceAuction(true);
		return true;
	}

	advanceAuction(remove) {
		const { active } = this.auction;
		let idx = active.indexOf(this.auction.turn);
		if (remove) active.splice(idx, 1);
		else idx += 1;
		if (active.length) this.auction.turn = active[idx % active.length];
		this.skipBrokeBidders();
	}

	skipBrokeBidders() {
		const au = this.auction;
		const { active } = au;
		while (active.length) {
			if (active.length === 1 && au.leader === active[0]) break;
			if (au.turn !== au.leader && this.players[au.turn].cash < this.minBid()) {
				const idx = active.indexOf(au.turn);
				active.splice(idx, 1);
				if (active.length) au.turn = active[idx % active.length];
				continue;
			}
			return;
		}
		if (au.leader >= 0) {
			this.cash(au.leader, au.seller ?? -1, au.bid);
			this.giveTile(au.tile, au.leader);
		} else {
			this.log(`Lelang ${this.defs[au.tile].name} sepi peminat`);
		}
		this.auction = {};
		if (au.back === undefined) this.proceed();
		else if (this.phase !== Phase.OVER) this.phase = au.back;
	}

	build(i, card) {
		if (!this.canBuild(this.current, i, card)) return false;
		const cost = this.buildCost(this.current, i, card);
		this.cash(this.current, -1, cost);
		this.grantTalent(this.current, 2, cost);
		this.tiles[i].level += 1;
		this.built_this_turn.push(i);
		const { level } = this.tiles[i];
		this.emit({ t: 'build', p: this.current, tile: i, level });
		this.log(`${this.players[this.current].name} membangun ${(this.map_id === 'kerajaan' ? board.royal.levels : board.level_names)[level]} di ${this.defs[i].name}`);
		return true;
	}

	canManage() {
		return [Phase.ROLL, Phase.BUY, Phase.MANAGE, Phase.DEBT].includes(this.phase);
	}

	sellLevel(i) {
		const p = this.actor();
		const t = this.tiles[i];
		if (!this.canManage() || t.owner !== p || t.level < 1) return false;
		t.level -= 1;
		this.cash(-1, p, half(this.defs[i].build));
		this.emit({ t: 'build', p, tile: i, level: t.level });
		return true;
	}

	pawn(i) {
		const p = this.actor();
		const t = this.tiles[i];
		if (!this.canManage() || t.owner !== p || t.level > 0 || t.pawned) return false;
		t.pawned = true;
		this.cash(-1, p, this.defs[i].pawn);
		this.emit({ t: 'own', tile: i });
		return true;
	}

	redeem(i) {
		const p = this.actor();
		const t = this.tiles[i];
		if (!this.canManage() || this.phase === Phase.DEBT || t.owner !== p || !t.pawned) return false;
		if (this.players[p].cash < this.defs[i].redeem) return false;
		t.pawned = false;
		this.cash(p, -1, this.defs[i].redeem);
		this.emit({ t: 'own', tile: i });
		this.checkQuickWin(p);
		return true;
	}

	settle() {
		if (this.phase !== Phase.DEBT || this.players[this.payments[0].from].cash < this.payments[0].amount) return false;
		this.processPayments();
		return true;
	}

	takeoverCost(p, i) {
		const def = this.defs[i];
		return percent(board.takeover_factor * (def.price + this.tiles[i].level * def.build), this.perk(p, 'takeover'));
	}

	canTakeOver(p, i) {
		const t = this.tiles[i];
		return this.quick() && this.defs[i].kind === CITY && t.owner >= 0 && t.owner !== p
			&& !t.pawned && t.level < board.max_level && this.players[p].cash >= this.takeoverCost(p, i);
	}

	takeOver() {
		if (this.phase !== Phase.TAKEOVER) return false;
		const cur = this.current;
		const i = this.takeover;
		const from = this.tiles[i].owner;
		this.takeover = -1;
		this.cash(cur, from, this.takeoverCost(cur, i));
		this.tiles[i].owner = cur;
		this.emit({ t: 'takeover', p: cur, from, tile: i });
		this.log(`${this.players[cur].name} mengambil alih ${this.defs[i].name} dari ${this.players[from].name}`);
		this.checkQuickWin(cur);
		this.proceed();
		return true;
	}

	skipTakeover() {
		if (this.phase !== Phase.TAKEOVER) return false;
		this.takeover = -1;
		this.proceed();
		return true;
	}

	offer(i, amount) {
		if (!this.canOffer(this.current, i) || amount < 1 || amount > this.players[this.current].cash) return false;
		this.trade_used = true;
		this.trade = { from: this.current, to: this.tiles[i].owner, tile: i, amount, back: this.phase };
		this.phase = Phase.TRADE;
		this.emit({ t: 'offer', p: this.current, tile: i, amount });
		return true;
	}

	answerOffer(yes) {
		if (this.phase !== Phase.TRADE) return false;
		const tr = this.trade;
		this.trade = {};
		this.phase = tr.back;
		if (yes) {
			this.cash(tr.from, tr.to, tr.amount);
			this.giveTile(tr.tile, tr.from);
		} else {
			this.log(`${this.players[tr.to].name} menolak tawaran`);
		}
		this.emit({ t: 'answer', yes, p: tr.to });
		return true;
	}

	endTurn() {
		if (this.phase !== Phase.MANAGE) return false;
		this.nextTurn();
		return true;
	}

	nextTurn() {
		const pl = this.players[this.current];
		const q = pl.quest;
		if (q?.id === 'safe' && !q.done && !pl.out) {
			q.streak = q.paid ? 0 : (q.streak ?? 0) + 1;
			delete q.paid;
			this.checkMissions();
		}
		this.doubles = 0;
		this.can_reroll = false;
		this.trade_used = false;
		this.takeover = -1;
		this.built_this_turn = [];
		let n = this.current;
		let newRound = false;
		do {
			n += 1;
			if (n >= this.players.length) {
				n = 0;
				if (this.round_limit > 0 && this.round_no >= this.round_limit) {
					this.finish(this.ranking()[0], `Kekayaan terbesar setelah ${this.round_limit} putaran`);
					return;
				}
				this.round_no += 1;
				newRound = true;
			}
		} while (this.players[n].out);
		this.current = n;
		this.phase = Phase.ROLL;
		if (newRound) this.newRound();
		this.rescueCard(n);
		this.emit({ t: 'turn', p: n });
	}

	newRound() {
		if (this.challenge >= 0 && this.round_no - this.last_challenge < (board.challenges[this.challenge].duration ?? 1)) return;
		this.challenge = -1;
		this.closed_cluster = -1;
		if (this.frequency === 0 || this.round_no < board.challenge_from || this.round_no === this.round_limit) return;
		if (this.frequency !== 3 && (this.round_no - this.last_challenge < board.challenge_gap || this.rng.nextInt(2) === 0)) return;
		if (this.frequency === 1 && this.rng.nextInt(2) === 0) return;
		this.last_challenge = this.round_no;
		this.challenge = this.nextCard('tantangan', board.challenges.length);
		const def = board.challenges[this.challenge];
		if (def.region) this.closed_cluster = this.rng.nextInt(this.quick() ? 8 : 6);
		this.emit({ t: 'challenge', id: this.challenge });
		this.log(`Tantangan: ${this.map_id === 'kerajaan' ? board.royal.challenges[this.challenge]?.[0] ?? def.name : def.name}`);
		for (const p of this.alive()) {
			if (def.bonus) this.cash(-1, p, def.bonus);
			if ('levy' in def) this.cash(p, -1, percent(this.players[p].cash, def.levy));
			if ('ruin' in def) this.ruin(p, def.ruin, def.damage ?? 1);
		}
	}

	ruin(p, which, damage) {
		const own = this.tiles.flatMap((t, i) => (t.owner === p && t.level > 0 && t.level < board.max_level ? [i] : []));
		if (!own.length) return;
		if (this.protect(p, 'shield')) return;
		const top = Math.max(...own.map((i) => this.tiles[i].level));
		const hit = which === 'tinggi' ? own.filter((i) => this.tiles[i].level === top) : own;
		const i = hit[this.rng.nextInt(hit.length)];
		damage = Math.min(damage, this.tiles[i].level);
		this.tiles[i].level -= damage;
		this.emit({ t: 'build', p, tile: i, level: this.tiles[i].level });
		this.cash(-1, p, damage * half(this.defs[i].build));
		this.log(`Bangunan ${this.players[p].name} di ${this.defs[i].name} rusak`);
	}

	proceed() {
		if (this.phase === Phase.OVER) return;
		if (this.players[this.current].out) this.nextTurn();
		else if (this.takeover >= 0 && this.canTakeOver(this.current, this.takeover)) this.phase = Phase.TAKEOVER;
		else this.phase = this.can_reroll ? Phase.ROLL : Phase.MANAGE;
	}

	grantTalent(p, branch, amount) {
		const pl = this.players[p];
		const id = pl.talent;
		if (!validTalent(id) || (id >> 1) !== branch || amount <= 0 || pl.uses >= 1 + id % 2) return;
		const reward = Math.min(amount, id % 2 ? 6 : 10);
		pl.uses++;
		this.cash(-1, p, reward);
		this.log(`${pl.name} · ${TALENTS[branch]} ${id % 2 ? 'II' : 'I'} +${money(reward, this.map_id)}`);
	}

	moveBy(p, steps) {
		const from = this.players[p].pos;
		this.players[p].pos = mod(from + steps, SIZE);
		this.emit({ t: 'move', p, from, steps });
		if (steps > 0 && from + steps >= SIZE) {
			const bonus = percent(this.quick() ? board.quick_start_bonus : board.start_bonus, this.perk(p, 'start'));
			this.cash(-1, p, bonus);
			this.grantTalent(p, 1, bonus);
			this.log(`${this.players[p].name} melewati Mulai, dapat ${money(bonus, this.map_id)}`);
			if (this.players[p].loan > 0) this.payLoan(p, Math.min(this.players[p].loan, board.installment));
		}
	}

	sendToServer(p) {
		this.players[p].pos = board.server_pos;
		this.players[p].server = 0;
		this.can_reroll = false;
		this.emit({ t: 'server', p });
	}

	land() {
		const cur = this.current;
		const i = this.players[cur].pos;
		const def = this.defs[i];
		switch (def.kind) {
			case CITY:
			case NET: {
				const o = this.tiles[i].owner;
				if (o < 0) {
					this.phase = Phase.BUY;
					return;
				}
				if (o !== cur && !this.tiles[i].pawned) {
					const due = this.toll(cur, i);
					if (due > 0 && !this.protect(cur, 'rent')) {
						if (this.players[cur].quest?.id === 'safe') this.players[cur].quest.paid = true;
						this.grantTalent(cur, 0, due);
						this.owe(cur, o, due, `Sewa ${def.name}`);
					}
					this.takeover = this.quick() ? i : -1;
				}
				break;
			}
			case FEE:
				if (this.perk(cur, 'fee') > 0 && !this.protect(cur, 'tax')) this.owe(cur, -1, def.fee, def.name);
				else this.log(`${this.players[cur].name} bebas ${def.name}`);
				break;
			case HACKED:
				if (this.perk(cur, 'fee') === 0) {
					this.log(`${this.players[cur].name} lolos dari ${this.defs[board.server_pos].name.toLowerCase()}`);
					break;
				}
				this.log(`${this.players[cur].name} masuk ${this.defs[board.server_pos].name.toLowerCase()}`);
				this.sendToServer(cur);
				break;
			case CARD:
				if (this.drawCard(def.deck)) return;
		}
		this.processPayments();
	}

	nextCard(deck, count) {
		const d = (this.decks[deck] ??= { order: [], next: 0 });
		if (d.next >= d.order.length) {
			d.order = this.rng.shuffled(count);
			d.next = 0;
		}
		d.next += 1;
		return d.order[d.next - 1];
	}

	drawCard(deck) {
		const cur = this.current;
		const index = this.nextCard(deck, board.decks[deck].length);
		const card = board.decks[deck][index];
		const royal = this.map_id === 'kerajaan';
		const exchange = this.frequency === 0 && ['shield', 'insurance'].includes(card.keep) ? 'Bencana dimatikan'
			: card.keep && this.players[cur].hand.length >= board.hand_limit ? 'Inventori penuh' : '';
		const name = royal && card.keep === 'pass' ? 'Bebas Kurungan' : board.hand_names[card.keep];
		const text = exchange ? `${exchange}. ${name} ditukar dengan 50 ${royal ? 'emas' : 'jt'}.`
			: royal ? board.royal.cards[deck][index] : card.text;
		this.emit({ t: 'card', p: cur, deck, text });
		if ('cash' in card) {
			if (card.cash > 0) this.cash(-1, cur, card.cash);
			else this.owe(cur, -1, -card.cash, 'Kartu');
		} else if ('each' in card) {
			for (const p of this.alive()) {
				if (p === cur) continue;
				if (card.each > 0) this.owe(p, cur, card.each, 'Patungan');
				else this.owe(cur, p, -card.each, 'Traktiran');
			}
		} else if (card.loss) {
			this.cash(cur, -1, percent(this.players[cur].cash, card.loss));
		} else if (card.reroll) {
			this.can_reroll = true;
		} else if (card.per_level || card.income) {
			const levels = this.tiles.reduce((n, t) => n + (t.owner === cur ? t.level : 0), 0);
			if (card.income) this.cash(-1, cur, levels * card.income);
			else if (levels > 0) this.owe(cur, -1, levels * card.per_level, 'Perawatan');
		} else if (card.keep) {
			if (exchange) this.cash(-1, cur, 50);
			else this.players[cur].hand.push(card.keep);
		} else if ('server' in card) {
			this.sendToServer(cur);
		} else {
			this.moveBy(cur, 'goto' in card ? mod(card.goto - this.players[cur].pos, SIZE) : card.move);
			this.land();
			return true;
		}
		return false;
	}

	rent(i) {
		const t = this.tiles[i];
		const def = this.defs[i];
		if (t.owner < 0 || t.pawned) return 0;
		if (def.kind === NET) {
			return percent(board.net_rent[this.tiles.filter((x, k) => this.defs[k].kind === NET && x.owner === t.owner).length], this.challengePercent('rent'));
		}
		if (def.cluster === this.closed_cluster) return 0;
		const full = t.level === 0 && this.clusterCount(t.owner, def.cluster) === 3;
		return percent(percent(def.rent[t.level] * (full ? 2 : 1), this.challengePercent('rent')), this.perk(t.owner, 'rent_in'));
	}

	toll(p, i) {
		return percent(this.rent(i), this.perk(p, 'rent_out'));
	}

	holds(p, i) {
		return this.tiles[i].owner === p && !this.tiles[i].pawned;
	}

	clusterTiles(c) {
		return this.defs.flatMap((d, i) => (d.cluster === c ? [i] : []));
	}

	sideCities([from, to]) {
		return this.defs.flatMap((d, i) => (d.kind === CITY && i >= from && i <= to ? [i] : []));
	}

	fullClusters(p) {
		let n = 0;
		for (let c = 0; c < board.clusters; c++) {
			const list = this.clusterTiles(c);
			if (list.length && list.every((i) => this.holds(p, i))) n++;
		}
		return n;
	}

	/** Kota yang membuat pemain p langsung menang bila didapatkannya. */
	winningTiles(p) {
		if (!this.quick() || this.players[p].out) return [];
		const full = this.fullClusters(p);
		return this.defs.flatMap((d, i) => {
			if (d.kind !== CITY || this.holds(p, i)) return [];
			const missing = (list) => list.every((k) => k === i || this.holds(p, k));
			const side = board.sides.find(([from, to]) => i >= from && i <= to);
			return (full === board.win_clusters - 1 && missing(this.clusterTiles(d.cluster))) || missing(this.sideCities(side)) ? [i] : [];
		});
	}

	checkQuickWin(p) {
		if (!this.quick() || this.phase === Phase.OVER) return;
		if (this.fullClusters(p) >= board.win_clusters) this.finish(p, `Menguasai ${board.win_clusters} warna`);
		else if (board.sides.some((s) => this.sideCities(s).every((i) => this.holds(p, i)))) this.finish(p, this.map_id === 'kerajaan' ? 'Menguasai satu wilayah' : 'Menguasai satu sisi papan');
	}

	clusterCount(p, cluster) {
		return this.tiles.filter((t, i) => t.owner === p && this.defs[i].cluster === cluster).length;
	}

	netWorth(p) {
		if (this.players[p].out) return 0;
		return this.tiles.reduce((w, t, i) => {
			if (t.owner !== p) return w;
			const def = this.defs[i];
			return w + (t.pawned ? def.pawn : def.price) + t.level * def.build;
		}, this.players[p].cash - this.players[p].loan);
	}

	raisable(p) {
		return this.tiles.reduce((w, t, i) => {
			if (t.owner !== p) return w;
			const def = this.defs[i];
			return w + t.level * half(def.build) + (t.pawned ? 0 : def.pawn);
		}, this.players[p].cash);
	}

	rescueLimit(p) {
		const pl = this.players[p];
		const total = this.raisable(p) + (pl.borrowed ? 0 : board.loan) + (pl.aid ? 0 : board.aid);
		if (pl.sale_round === this.round_no) return total;
		const best = Math.max(0, ...this.alive().filter((i) => i !== p).map((i) => this.players[i].cash));
		let extra = 0;
		for (let i = 0; i < SIZE; i++) {
			if (this.holds(p, i) && best >= this.defs[i].pawn + AUCTION_STEP) extra = Math.max(extra, best - this.defs[i].pawn);
		}
		return total + extra;
	}

	owe(from, to, amount, why) {
		this.payments.push({ from, to, amount, why });
	}

	processPayments() {
		while (this.payments.length) {
			const pay = this.payments[0];
			if (this.players[pay.from].cash >= pay.amount) {
				this.payments.shift();
				this.cash(pay.from, pay.to, pay.amount);
				this.log(`${pay.why}: ${this.players[pay.from].name} bayar ${money(pay.amount, this.map_id)}`);
			} else if (this.rescueLimit(pay.from) < pay.amount) {
				this.payments.shift();
				this.bankrupt(pay.from, pay.to);
				if (this.phase === Phase.OVER) return;
			} else {
				if (this.phase !== Phase.DEBT) this.emit({ t: 'debt', p: pay.from, amount: pay.amount });
				this.phase = Phase.DEBT;
				return;
			}
		}
		this.proceed();
	}

	bankrupt(p, creditor) {
		const pl = this.players[p];
		this.tiles.forEach((t, i) => {
			if (t.owner !== p) return;
			this.cash(-1, p, t.level * half(this.defs[i].build ?? 0));
			t.level = 0;
			t.owner = creditor;
			if (creditor < 0) t.pawned = false;
			this.emit({ t: 'own', tile: i });
		});
		if (creditor >= 0) {
			const { hand } = this.players[creditor];
			hand.push(...pl.hand.slice(0, board.hand_limit - hand.length));
		}
		this.cash(p, creditor, pl.cash);
		pl.hand.length = 0;
		pl.out = true;
		this.payments = this.payments.filter((x) => x.from !== p && x.to !== p);
		this.emit({ t: 'bankrupt', p });
		this.log(`${pl.name} bangkrut`);
		const left = this.alive();
		if (left.length === 1) this.finish(left[0], 'Pemain terakhir yang bertahan');
		else if (creditor >= 0) this.checkQuickWin(creditor);
	}

	ranking() {
		return this.players.map((_, i) => i).sort((a, b) => Number(this.players[a].out) - Number(this.players[b].out) || this.netWorth(b) - this.netWorth(a)
			|| this.players[b].cash - this.players[a].cash || a - b);
	}

	finish(p, reason) {
		this.winner = p;
		this.end_reason = reason;
		this.payments = [];
		this.phase = Phase.OVER;
		this.emit({ t: 'over', p });
	}

	giveTile(i, p) {
		this.tiles[i].owner = p;
		this.emit({ t: 'own', tile: i });
		this.log(`${this.players[p].name} memiliki ${this.defs[i].name}`);
		this.checkQuickWin(p);
	}

	cash(from, to, amount) {
		if (amount <= 0) return;
		if (from >= 0) this.players[from].cash -= amount;
		if (to >= 0) this.players[to].cash += amount;
		this.emit({ t: 'cash', from, to, amount });
	}

	log(text) {
		this.emit({ t: 'log', text });
	}

	emit(e) {
		this.events.push(e);
	}
}
