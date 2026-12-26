import { accounts } from './accounts.js';

export { Room } from './room.js';

export default {
	async fetch(request, env) {
		const url = new URL(request.url);
		if (url.pathname === '/api/me' || url.pathname === '/api/ranks') return accounts(request, env, url);
		if (url.pathname.startsWith('/api/')) return room(request, env, url);
		return wasm(request, env, url);
	},
};

/** /api/rooms/new/ws membuat ruangan, /api/rooms/123456/ws masuk ke ruangan. */
async function room(request, env, url) {
	const match = url.pathname.match(/^\/api\/rooms\/(new|\d{6})\/ws$/);
	if (!match) return new Response('Tidak ditemukan', { status: 404 });
	if (request.headers.get('upgrade') !== 'websocket') return new Response('Butuh WebSocket', { status: 426 });
	const { success } = await env.ROOM_LIMIT.limit({ key: request.headers.get('cf-connecting-ip') ?? '' });
	if (!success) return new Response('Terlalu sering, coba lagi sebentar', { status: 429 });
	if (match[1] !== 'new') return env.ROOMS.getByName(match[1]).fetch(request);
	for (let i = 0; i < 5; i++) {
		const code = String(crypto.getRandomValues(new Uint32Array(1))[0] % 1_000_000).padStart(6, '0');
		const answer = await env.ROOMS.getByName(code).fetch(new Request(new URL(`/create/${code}`, url), request));
		if (answer.status !== 409) return answer;
	}
	return new Response('Ruangan penuh', { status: 503 });
}

// Cloudflare menolak berkas statis di atas 25 MB, sedangkan index.wasm 32 MB.
// Karena itu yang diunggah adalah index.wasm.gz, dan browser yang membukanya.
async function wasm(request, env, url) {
	if (url.pathname !== '/index.wasm') return new Response('Tidak ditemukan', { status: 404 });
	if (request.method !== 'GET' && request.method !== 'HEAD') return new Response(null, { status: 405 });
	url.pathname = '/index.wasm.gz';
	const file = await env.ASSETS.fetch(new Request(url, request));
	if (!file.ok) return file;
	const headers = new Headers(file.headers);
	headers.set('content-type', 'application/wasm');
	headers.set('content-encoding', 'gzip');
	return new Response(file.body, { headers, encodeBody: 'manual' });
}
