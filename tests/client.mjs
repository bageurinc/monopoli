// Pemain online tiruan untuk uji server ruangan.
import { Game } from '../cloudflare/rules.js';

export class Client {
	constructor(name, base) {
		Object.assign(this, { name, base });
		this.inbox = [];
	}

	async open(code, key = '') {
		this.ws = new WebSocket(`${this.base}/api/rooms/${code}/ws`);
		this.closed = new Promise((resolve) => { this.ws.onclose = resolve; });
		this.ws.onmessage = (e) => {
			const m = JSON.parse(e.data);
			if (m.t === 'room') this.room = m;
			if (m.t === 'game') this.game = m;
			if (m.t === 'chat') this.chat = m.sync ? m.list : [...this.chat, ...m.list];
			if (m.t === 'chat_no') this.refused = m;
			if (m.t === 'points') this.points = m.points;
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
