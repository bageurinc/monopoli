// Padanan scripts/core/bot.gd. Bot mengisi kursi kosong dan menggantikan pemain
// yang terputus, dengan informasi dan aksi yang sama seperti pemain manusia.
import { BOARD, Phase, SIZE } from './rules.js';

const { CITY } = BOARD.kind;
const { sides } = BOARD;

export function choose(g) {
	const p = g.actor();
	switch (g.phase) {
		case Phase.ROLL: return beforeRoll(g, p);
		case Phase.BUY: return buy(g, p);
		case Phase.AUCTION: return auction(g, p);
		case Phase.DEBT: return debt(g, p);
		case Phase.TRADE: return answer(g, p);
		case Phase.TAKEOVER: return { do: wantsTakeover(g, p) ? 'takeover' : 'skip_takeover' };
		case Phase.MANAGE: return invest(g, p) ?? { do: 'end_turn' };
	}
	return {};
}

function reserve(g, p) {
	let worst = 0;
	for (let i = 0; i < SIZE; i++) {
		if (g.tiles[i].owner >= 0 && g.tiles[i].owner !== p) worst = Math.max(worst, g.toll(p, i));
	}
	return 80 + Math.trunc(worst * 0.5);
}

function beforeRoll(g, p) {
	const pl = g.players[p];
	if (pl.server >= 0) {
		const free = g.tiles.filter((t, i) => 'price' in g.defs[i] && t.owner < 0).length;
		if (free >= 6) {
			if (pl.hand.includes('pass')) return { do: 'use_pass' };
			if (pl.cash >= 250) return { do: 'pay_server' };
		}
	} else {
		for (const card of ['free', 'half', 'travel']) {
			if (!pl.hand.includes(card)) continue;
			for (let i = SIZE - 1; i > 0; i--) {
				if (!g.canUseCard(card, i)) continue;
				if (card === 'travel' && (g.tiles[i].owner >= 0 || g.defs[i].price > pl.cash)) continue;
				return { do: 'use_card', card, tile: i };
			}
		}
	}
	return invest(g, p) ?? { do: 'roll' };
}

function invest(g, p) {
	const { cash } = g.players[p];
	// Mode Cepat menyisakan uang untuk membeli dan mengambil alih kota berikutnya.
	const spare = cash - reserve(g, p) - (g.quick() ? 200 : 0);
	let best = -1;
	let bestScore = 0;
	for (let i = 0; i < SIZE; i++) {
		if (g.canBuild(p, i) && g.buildCost(p, i) <= spare) {
			const score = (g.defs[i].rent[g.tiles[i].level + 1] - g.rent(i)) / g.buildCost(p, i);
			if (score > bestScore) {
				bestScore = score;
				best = i;
			}
		}
	}
	if (best >= 0) return { do: 'build', tile: best };
	for (const i of g.winningTiles(p)) {
		if (g.tiles[i].owner === p && cash >= g.defs[i].redeem) return { do: 'redeem', tile: i };
	}
	for (let i = 0; i < SIZE; i++) {
		if (g.tiles[i].owner === p && g.tiles[i].pawned && g.defs[i].redeem <= spare - 100) return { do: 'redeem', tile: i };
	}
	if (g.round_no >= 4 && g.round_no % 3 === 0) {
		for (let i = 0; i < SIZE; i++) {
			if (!g.canOffer(p, i) || g.defs[i].kind !== CITY) continue;
			const c = g.defs[i].cluster;
			if (g.clusterCount(p, c) === 1 && g.clusterCount(g.tiles[i].owner, c) === 1) {
				const amount = g.defs[i].price * 2;
				if (amount <= spare) return { do: 'offer', tile: i, amount };
			}
		}
	}
	return null;
}

function threatens(g, o, i) {
	const need = g.winningTiles(o);
	if (!need.length) return false;
	const c = g.defs[i].cluster;
	return need.some((k) => k === i || g.defs[k].cluster === c) || g.clusterCount(o, c) === 3;
}

function wantsTakeover(g, p) {
	const i = g.takeover;
	if (g.winningTiles(p).includes(i)) return true;
	const left = g.players[p].cash - g.takeoverCost(p, i);
	if (threatens(g, g.tiles[i].owner, i)) return left >= 0;
	return left >= 60 && progress(g, p, i) > 0;
}

function progress(g, p, i) {
	const side = g.sideCities(sides.find(([from, to]) => i >= from && i <= to)).filter((k) => g.holds(p, k)).length;
	return Math.max(g.clusterCount(p, g.defs[i].cluster), side - 1);
}

function valueOf(g, p, i) {
	const v = g.defs[i].price;
	if (g.defs[i].kind !== CITY) return v;
	const c = g.defs[i].cluster;
	if (g.clusterCount(p, c) >= 1) return v * 1.5;
	return g.alive().some((o) => o !== p && g.clusterCount(o, c) === 1) ? v * 1.2 : v;
}

function buy(g, p) {
	const { pos, cash } = g.players[p];
	const { price } = g.defs[pos];
	if (g.quick() && cash >= price && g.alive().some((o) => g.winningTiles(o).includes(pos))) return { do: 'buy' };
	const keep = valueOf(g, p, pos) > price ? 0 : 60;
	return { do: cash - price >= keep ? 'buy' : 'decline' };
}

function auction(g, p) {
	const limit = Math.min(Math.trunc(valueOf(g, p, g.auction.tile)), g.players[p].cash - 60);
	const next = g.minBid();
	if (g.auction.leader === p || next > limit) return { do: 'pass_bid' };
	return { do: 'bid', amount: Math.min(limit, Math.max(next, g.auction.bid + 20)) };
}

function debt(g, p) {
	if (g.players[p].cash >= g.payments[0].amount) return { do: 'settle' };
	const pl = g.players[p];
	if (!pl.aid) return { do: 'aid' };
	if (g.raisable(p) < g.payments[0].amount) {
		if (!pl.borrowed) return { do: 'borrow' };
		for (let i = 0; i < SIZE; i++) {
			if (g.canAuction(p, i)) return { do: 'auction', tile: i };
		}
	}
	for (const onlyLoose of [true, false]) {
		for (let i = 0; i < SIZE; i++) {
			const t = g.tiles[i];
			if (t.owner !== p || t.pawned || t.level > 0) continue;
			const c = g.defs[i].cluster ?? -1;
			if (onlyLoose && c >= 0 && g.clusterCount(p, c) >= 2) continue;
			return { do: 'pawn', tile: i };
		}
	}
	let pick = -1;
	for (let i = 0; i < SIZE; i++) {
		if (g.tiles[i].owner === p && g.tiles[i].level > 0 && (pick < 0 || g.rent(i) < g.rent(pick))) pick = i;
	}
	return { do: 'sell_level', tile: pick };
}

function answer(g, p) {
	const tr = g.trade;
	let ask = g.defs[tr.tile].price * 1.4;
	if (g.defs[tr.tile].kind === CITY) {
		const c = g.defs[tr.tile].cluster;
		if (g.clusterCount(p, c) >= 2) ask = g.defs[tr.tile].price * 3;
		else if (g.clusterCount(tr.from, c) >= 1) ask = g.defs[tr.tile].price * 2;
	}
	return { do: tr.amount >= ask ? 'accept' : 'reject' };
}
