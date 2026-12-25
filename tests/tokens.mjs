// Token login tiruan untuk uji, dengan kunci yang dibuat saat itu juga.
import { createSign, generateKeyPairSync } from 'node:crypto';

export const PROJECT = 'ginteck-12513';
const pair = () => generateKeyPairSync('rsa', { modulusLength: 2048 });
const { publicKey, privateKey } = pair();
const stranger = pair().privateKey;

export const KEYS = JSON.stringify({ keys: [{ ...publicKey.export({ format: 'jwk' }), kid: 'uji', alg: 'RS256', use: 'sig' }] });

/** change: isi token yang ingin dibuat berbeda. forged: ditandatangani kunci lain. */
export function token(uid, change = {}, { alg = 'RS256', forged = false } = {}) {
	const now = Math.floor(Date.now() / 1000);
	const body = { iss: `https://securetoken.google.com/${PROJECT}`, aud: PROJECT, sub: uid, iat: now, exp: now + 3600, firebase: { sign_in_provider: 'google.com' }, ...change };
	const text = [{ alg, kid: 'uji', typ: 'JWT' }, body].map((x) => Buffer.from(JSON.stringify(x)).toString('base64url')).join('.');
	return `${text}.${createSign('RSA-SHA256').update(text).sign(forged ? stranger : privateKey, 'base64url')}`;
}
