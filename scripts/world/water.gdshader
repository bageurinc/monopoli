shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform float radius = 0.0;
uniform vec2 island;
uniform float width; // lebar air di sekeliling pulau
uniform sampler2D paper : repeat_enable, filter_linear_mipmap;
varying vec2 pos;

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
	// Meja jati dengan alur mengikuti panjang papan kayu.
	vec2 uv = pos * vec2(0.026, 0.28);
	uv.y += 0.12 * sin(pos.x * 0.4 + sin(pos.y));
	float grain = texture(paper, uv).r;
	float plank = fract(pos.y / 6.0);
	vec3 wood = mix(vec3(0.28, 0.13, 0.08), vec3(0.84, 0.54, 0.31), grain);
	wood *= 0.96 + 0.05 * sin(floor(pos.y / 6.0) * 4.1);
	wood *= mix(0.77, 1.0, smoothstep(0.0, 0.012, min(plank, 1.0 - plank)));
	wood *= mix(0.56, 1.0, smoothstep(0.0, 1.0, edge));
	wood *= 1.0 - 0.38 * smoothstep(3.0, 16.0, ring);

	float shore = min(radius > 0.0 ? length(pos) - radius : box(pos, island), -edge);
	// Riak memanjang yang hanyut searah arus: ke x+ dan ke z+.
	float along = texture(paper, vec2(pos.x * 0.085 - TIME * 0.075, ew.y * 0.24)).r;
	float down = texture(paper, vec2(pos.y * 0.085 - TIME * 0.075, ns.y * 0.24 + 0.5)).r;
	float ripple = (mix(along, down, smoothstep(-1.2, 1.2, ew.x - ns.x)) - 0.5) * 1.6;
	float depth = shore + ripple * 0.68;
	vec3 sea = mix(vec3(0.38, 0.80, 0.73), vec3(0.09, 0.42, 0.47), smoothstep(0.1, 2.15, depth));
	sea += ripple * 0.22;
	// Pantulan mengikuti arah matahari 122 derajat di bidang XZ.
	float sunward = smoothstep(0.55, 0.99, dot(pos, vec2(0.848, -0.53)) / max(length(pos), 0.1));
	vec3 gold = radius > 0.0 ? vec3(1.0, 0.64, 0.28) : vec3(1.0, 0.81, 0.49);
	sea += gold * sunward * (0.08 + 0.55 * smoothstep(0.28, 0.59, ripple));
	sea += smoothstep(0.33, 0.55, ripple) * 0.18;
	sea = mix(vec3(1.0, 0.96, 0.82), sea, smoothstep(0.06, 0.38, depth));
	sea *= mix(0.67, 1.0, smoothstep(0.0, 0.62, shore));
	ALBEDO = mix(sea, wood, smoothstep(-0.04, 0.04, edge));
}
