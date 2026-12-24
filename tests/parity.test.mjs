// Memutar ulang rekaman tests/parity.gd dengan aturan server.
import { readFileSync } from 'node:fs';
import { Game, sha256 } from '../cloudflare/rules.js';
import { choose } from '../cloudflare/bot.js';

const sorted = (v) => (Array.isArray(v) ? v.map(sorted)
	: v && typeof v === 'object' ? Object.fromEntries(Object.keys(v).sort().map((k) => [k, sorted(v[k])])) : v);
const text = (v) => JSON.stringify(sorted(v));

let steps = 0;
let refused = 0;
for (const rec of JSON.parse(readFileSync(new URL('../build/parity.json', import.meta.url)))) {
	const setup = Array.from({ length: rec.players }, (_, i) => ({ name: `P${i}`, bot: i > 0, token: i }));
	const g = Game.start(setup, rec.limit, rec.seed);
	rec.steps.forEach(([bot, action, ok, digest], n) => {
		const where = `${rec.seed} langkah ${n}`;
		const mine = choose(g);
		if (text(mine) !== text(bot)) throw new Error(`${where}: bot ${text(mine)}, harusnya ${text(bot)}`);
		if (g.apply(action) !== ok) throw new Error(`${where}: ${text(action)} harusnya ${ok}`);
		if (sha256(text([g.toDict(), g.takeEvents()])).slice(0, 16) !== digest) throw new Error(`${where}: keadaan berbeda setelah ${text(action)}`);
		steps++;
		refused += !ok;
	});
}
console.log(`${steps} langkah sama persis, ${refused} di antaranya aksi tidak sah`);
