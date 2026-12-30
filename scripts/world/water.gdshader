shader_type spatial;

uniform bool simple = false;
uniform float radius = 0.0;
uniform vec2 island;
uniform float width; // lebar air di sekeliling pulau
varying vec2 pos;
uniform vec3 dark_wood : source_color = vec3(0.32, 0.15, 0.08);
uniform vec3 light_wood : source_color = vec3(0.78, 0.47, 0.25);
uniform vec3 shallow_water : source_color = vec3(0.32, 0.8, 0.74);
uniform vec3 deep_water : source_color = vec3(0.025, 0.34, 0.42);

float hash21(vec2 p) {
	vec3 h = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	h += dot(h, h.yzx + 33.33);
	return fract((h.x + h.y) * h.z);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + 1.0), f.x), f.y);
}

vec2 wave(vec2 p, vec2 k, float time, float strength) {
	float phase = dot(p, k) - time;
	float fade = 1.0 - smoothstep(1.0, 3.1, fwidth(phase));
	return normalize(k) * cos(phase) * strength * fade;
}

float box(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

float join(float a, float b) {
	float h = max(1.2 - abs(a - b), 0.0) / 1.2;
	return min(a, b) - h * h * 0.3;
}

// Kelokan sungai setelah lewat sudut pulau: simpangan dan kemiringannya.
// Harus sama dengan Fleet.bend supaya perahu tetap di tengah sungai.
vec2 bend(float past, float phase) {
	float ramp = smoothstep(0.0, 14.0, past);
	return ramp * vec2(sin(past * 0.17 + phase) * 2.2 + sin(past * 0.07 + phase * 1.7) * 2.0,
		cos(past * 0.17 + phase) * 0.374 + cos(past * 0.07 + phase * 1.7) * 0.14);
}

// Sungai sepanjang sumbu x. Hasil: jarak ke tepinya dan jarak melintang.
vec2 river(vec2 p, vec2 corner, float phase) {
	float past = max(abs(p.x) - corner.x, 0.0);
	vec2 b = bend(past, phase + (p.x < 0.0 ? 2.1 : 0.0) + (p.y < 0.0 ? 1.3 : 0.0));
	float across = abs(p.y) - corner.y - b.x;
	float narrow = smoothstep(0.0, 12.0, past) * (0.3 + 0.15 * sin(past * 0.4 + phase));
	return vec2(abs(across) / sqrt(1.0 + b.y * b.y) - width * 0.5 + narrow, across);
}

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 base = radius > 0.0 ? vec2(radius) : island;
	float ring = radius > 0.0 ? length(pos) - radius - width : box(pos, base + width - 1.2) - 1.2;
	// Empat sungai melintasi meja, masing-masing menyusuri satu sisi pulau.
	vec2 ew = river(pos, base + width * 0.5, 0.0);
	vec2 ns = river(pos.yx, base.yx + width * 0.5, 3.4);
	float edge = join(ring, join(ew.x, ns.x));
	// Papan jati: serat melengkung, warna dan arah unik di setiap bilah.
	float board = floor(pos.y / 6.0);
	float offset = hash21(vec2(board, 5.7));
	vec2 p = pos * vec2(0.18, 1.8) + offset * 24.0;
	float grain = noise2d(p);
	float phase = p.y * 7.0 + grain * 4.0;
	if (!simple) {
		phase += noise2d(p * 0.32) * 9.0;
	}
	float rings = sin(phase) * (1.0 - smoothstep(1.0, 3.1, fwidth(phase)));
	float seam = abs(fract(pos.y / 6.0 + 0.5) - 0.5) * 6.0;
	float bevel = smoothstep(0.0, 0.045 + fwidth(pos.y), seam);
	vec3 wood = mix(dark_wood, light_wood, 0.15 + grain * 0.55 + offset * 0.2 + rings * 0.09);
	wood *= (0.62 + 0.38 * bevel) * mix(0.55, 1.0, smoothstep(0.0, 0.85, edge));

	// Kemiringan gelombang dalam koordinat dunia, agar pantulan langit
	// dan kilau matahari mengikuti kamera saat pemain memutar papan.
	float t = TIME * 0.85;
	vec2 flow = mix(vec2(1.0, 0.0), vec2(0.0, 1.0), smoothstep(-1.2, 1.2, ew.x - ns.x));
	vec2 q = pos - flow * t * 0.38;
	vec2 slope = wave(q, vec2(2.7, 1.5), t, 0.08)
		+ wave(q, vec2(-3.2, 5.7), t * 1.4, 0.06);
	if (!simple) {
		slope += wave(q, vec2(9.3, 4.1), t * 2.2, 0.04)
			+ wave(q, vec2(5.6, -14.2), t * 2.7, 0.025);
	}
	float shore = min(radius > 0.0 ? length(pos) - radius : box(pos, island), -edge);
	float depth = shore + (simple ? slope.x : 0.24 * (noise2d(q * 3.0) - 0.5));
	vec3 sea = mix(shallow_water, deep_water, smoothstep(0.0, 1.65, depth));
	float foam = 1.0 - smoothstep(0.02, 0.17, depth);
	sea = mix(sea, vec3(0.82, 0.88, 0.83), 0.7 * foam);

	float land = smoothstep(-0.04, 0.04, edge);
	vec2 tilt = mix(slope, vec2(0.0, rings * 0.018), land);
	NORMAL = normalize(mat3(VIEW_MATRIX) * vec3(-tilt.x, 1.0, -tilt.y));
	ALBEDO = mix(sea, wood, land);
	ROUGHNESS = mix(0.14 + foam * 0.32, 0.48 + 0.22 * grain, land);
	SPECULAR = mix(0.32, 0.45, land);
}
