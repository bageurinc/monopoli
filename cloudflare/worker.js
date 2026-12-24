// Cloudflare menolak berkas statis di atas 25 MB, sedangkan index.wasm 32 MB.
// Karena itu yang diunggah adalah index.wasm.gz, dan browser yang membukanya.
export default {
	async fetch(request, env) {
		const url = new URL(request.url);
		if (url.pathname !== '/index.wasm') return new Response('Tidak ditemukan', { status: 404 });
		if (request.method !== 'GET' && request.method !== 'HEAD') return new Response(null, { status: 405 });
		url.pathname = '/index.wasm.gz';
		const file = await env.ASSETS.fetch(new Request(url, request));
		if (!file.ok) return file;
		const headers = new Headers(file.headers);
		headers.set('content-type', 'application/wasm');
		headers.set('content-encoding', 'gzip');
		return new Response(file.body, { headers, encodeBody: 'manual' });
	},
};
