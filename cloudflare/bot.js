// Padanan scripts/core/bot.gd. Bot mengisi kursi kosong dan menggantikan pemain
// yang terputus, dengan informasi dan aksi yang sama seperti pemain manusia.
import { BOARD, Phase, SIZE } from './rules.js';

const { CITY } = BOARD.kind;
const tiles = BOARD.tiles;

export function choose(g) {
	const p = g.actor();
	switch (g.phase) {
		case Phase.ROLL: return beforeRoll(g, p);
		case Phase.BUY: return buy(g, p);
		case Phase.AUCTION: return auction(g, p);
		case Phase.DEBT: return debt(g, p);
		case Phase.TRADE: return answer(g, p);
		case Phase.MANAGE: return invest(g, p) ?? { do: 'end_turn' };
	}
	return {};
}

function reserve(g, p) {
	let worst = 0;
	for (let i = 0; i < SIZE; i++) {
		if (g.tiles[i].owner >= 0 && g.tiles[i].owner !== p) worst = Math.max(worst, g.rent(i));
	}
	return 80 + Math.trunc(worst * 0.5);
}

function beforeRoll(g, p) {
	const pl = g.players[p];
	if (pl.server >= 0) {
		const free = g.tiles.filter((t, i) => 'price' in tiles[i] && t.owner < 0).length;
		if (free >= 6) {
			if (pl.passes > 0) return { do: 'use_pass' };
			if (pl.cash >= 250) return { do: 'pay_server' };
		}
	}
	return invest(g, p) ?? { do: 'roll' };
}

function invest(g, p) {
	const spare = g.players[p].cash - reserve(g, p);
	let best = -1;
	let bestScore = 0;
	for (let i = 0; i < SIZE; i++) {
		if (g.canBuild(p, i) && tiles[i].build <= spare) {
			const score = (tiles[i].rent[g.tiles[i].level + 1] - g.rent(i)) / tiles[i].build;
			if (score > bestScore) {
				bestScore = score;
				best = i;
			}
		}
	}
	if (best >= 0) return { do: 'build', tile: best };
	for (let i = 0; i < SIZE; i++) {
		if (g.tiles[i].owner === p && g.tiles[i].pawned && tiles[i].redeem <= spare - 100) return { do: 'redeem', tile: i };
	}
	if (g.round_no >= 4 && g.round_no % 3 === 0) {
		for (let i = 0; i < SIZE; i++) {
			if (!g.canOffer(p, i) || tiles[i].kind !== CITY) continue;
			const c = tiles[i].cluster;
			if (g.clusterCount(p, c) === 1 && g.clusterCount(g.tiles[i].owner, c) === 1) {
				const amount = tiles[i].price * 2;
				if (amount <= spare) return { do: 'offer', tile: i, amount };
			}
		}
	}
	return null;
}

function valueOf(g, p, i) {
	const v = tiles[i].price;
	if (tiles[i].kind !== CITY) return v;
	const c = tiles[i].cluster;
	if (g.clusterCount(p, c) >= 1) return v * 1.5;
	return g.alive().some((o) => o !== p && g.clusterCount(o, c) === 1) ? v * 1.2 : v;
}

function buy(g, p) {
	const { pos, cash } = g.players[p];
	const { price } = tiles[pos];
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
	for (const onlyLoose of [true, false]) {
		for (let i = 0; i < SIZE; i++) {
			const t = g.tiles[i];
			if (t.owner !== p || t.pawned || t.level > 0) continue;
			const c = tiles[i].cluster ?? -1;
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
	let ask = tiles[tr.tile].price * 1.4;
	if (tiles[tr.tile].kind === CITY) {
		const c = tiles[tr.tile].cluster;
		if (g.clusterCount(p, c) >= 2) ask = tiles[tr.tile].price * 3;
		else if (g.clusterCount(tr.from, c) >= 1) ask = tiles[tr.tile].price * 2;
	}
	return { do: tr.amount >= ask ? 'accept' : 'reject' };
}
