// node tests/balance.mjs [blok] [--strict] > build/balance.json
import assert from 'node:assert/strict';
import { CHARACTERS, Game, MAPS, MODES, Phase, TALENTS } from '../cloudflare/rules.js';
import { choose } from '../cloudflare/bot.js';

const blocks = Number(process.argv[2] ?? 1);
assert(Number.isSafeInteger(blocks) && blocks > 0);
const count = TALENTS.length * 2;
const report = [];
let games = 0;
let warnings = 0;
function result(key, { wins, played }, n) {
	const rate = wins / played;
	const z = 1.96, z2 = z * z;
	const center = (wins + z2 / 2) / (played + z2);
	const margin = z * Math.sqrt(played * rate * (1 - rate) + z2 / 4) / (played + z2);
	const low = center - margin, high = center + margin;
	const min = 1 / n - 0.02, max = 1 / n + 0.02;
	const status = high < min || low > max ? 'timpang' : low >= min && high <= max ? 'sesuai' : 'belum pasti';
	if (status === 'timpang') warnings++;
	return { key, wins, played, rate, low, high, status };
}
function play(g, seed) {
	let steps = 0;
	while (g.phase !== Phase.OVER) {
		assert(++steps <= 5000 && g.apply(choose(g)), 'Bot macet ' + seed);
		g.takeEvents();
	}
	assert(g.players[g.winner], seed);
}

// Ulangi kondisi awal identik, hanya mengubah talent bot bernomor 0.
function paired() {
	const rows = [];
	for (const map of MAPS) for (const mode of MODES) for (const n of [2, 3, 4]) {
		const stats = Array.from({ length: count }, () => ({ wins: 0, gained: 0, lost: 0 }));
		for (let trial = 0; trial < blocks; trial++) {
			const seed = ['pasangan', map, mode, n, trial].join('/');
			const setup = Array.from({ length: n }, (_, i) => ({
				name: 'Bot' + i, bot: true, char: (trial + i) % CHARACTERS, talent: (Math.floor(trial / CHARACTERS) + i) % count,
			}));
			let baseline;
			for (let id = 0; id < count; id++) {
				setup[0].talent = id;
				const g = Game.start(setup, mode === 'cepat' ? 20 : 25, seed, mode, map);
				play(g, seed);
				const won = g.players[g.winner].token === 0;
				if (id === 0) baseline = won;
				if (won) stats[id].wins++;
				if (won && !baseline) stats[id].gained++;
				if (!won && baseline) stats[id].lost++;
			}
		}
		rows.push({ map, mode, n, stats });
	}
	const total = statsKey => rows.reduce((sum, r) => sum + r.stats[statsKey].wins, 0);
	const trials = rows.length * blocks;
	const summary = Array.from({ length: count }, (_, id) => ({
		id, wins: total(id), delta: (total(id) - total(0)) / trials,
	}));
	console.log(JSON.stringify({ trials, games: trials * count, summary, rows }, null, 2));
}

if (process.argv.includes('--paired')) {
	paired();
} else {
	simulate();
}

function simulate() {
	for (const map of MAPS) for (const mode of MODES) for (const n of [2, 3, 4]) {
		const rows = new Map();
		for (let block = 0; block < blocks; block++) {
			// Tiap kursi mencoba setiap pasangan karakter dan talent tepat sekali per blok.
			const prefix = [map, mode, n, block].join('/');
			const setup = Array.from({ length: n }, (_, i) => ({ name: 'Bot' + i, bot: true }));
			const limit = mode === 'cepat' ? 20 : 25;
			const rng = Game.start(setup, limit, prefix, mode, map).rng;
			const chars = rng.shuffled(CHARACTERS), talents = rng.shuffled(count);
			for (let c = 0; c < CHARACTERS; c++) for (let t = 0; t < count; t++) {
				const seed = [prefix, c, t].join('/');
				const g = Game.start(setup, limit, seed, mode, map);
				g.players.forEach((p, seat) => {
					p.char = chars[(c + seat) % CHARACTERS];
					p.talent = talents[(t + seat) % count];
				});
				play(g, seed);
				games++;
				g.players.forEach(({ char, talent, uses }, seat) => {
					assert(uses <= 1 + talent % 2);
					for (const key of ['kursi/' + seat, 'karakter/' + char, 'talent/' + talent, 'kombinasi/' + char + '/' + talent]) {
						if (!rows.has(key)) rows.set(key, { played: 0, wins: 0 });
						const row = rows.get(key);
						row.played++;
						if (g.winner === seat) row.wins++;
					}
				});
			}
		}
		const stats = Array.from(rows, ([key, row]) => result(key, row, n));
		assert.equal(stats.filter(r => r.key.startsWith('kombinasi/') && r.played === blocks * n).length, CHARACTERS * count);
		report.push({ map, mode, n, target: 1 / n, stats });
	}
	console.log(JSON.stringify({ blocks, games, warnings, report }, null, 2));
	console.error(games, 'permainan selesai,', warnings, 'indikasi ketimpangan');
	if (process.argv.includes('--strict') && warnings) process.exitCode = 1;
}
