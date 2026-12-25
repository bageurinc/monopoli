shader_type spatial;
render_mode unshaded, shadows_disabled;
// Laut dari lembaran kertas biru: garis ombak sejajar seperti pada peta lama,
// lipatan kertas, dan tepian krem di sekeliling pulau.

uniform vec2 island;
uniform vec2 land;
uniform sampler2D paper : repeat_enable, filter_linear_mipmap;
varying vec3 wpos;

float box(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float shore = min(box(p, island), -box(p, land));
	float wob = sin((p.x + p.y) * 1.6 + TIME * 1.1) * 0.12 + sin((p.x - p.y) * 1.1 - TIME * 0.8) * 0.09;
	vec3 c = mix(vec3(0.47, 0.75, 0.76), vec3(0.27, 0.58, 0.66), smoothstep(1.02, 1.06, shore + wob));
	// Garis ombak mengikuti pantai.
	float k = shore + wob * 0.6 - TIME * 0.2;
	float line = abs(fract(k / 0.62) - 0.5) * 0.62;
	c = mix(c, c + vec3(0.14, 0.12, 0.09), 1.0 - smoothstep(0.02, 0.048, line));
	// Buih tepi pantai yang berdenyut pelan.
	float foam = 0.28 + 0.05 * sin(TIME * 1.6 + (p.x - p.y) * 0.7);
	c = mix(vec3(0.98, 0.93, 0.83), c, smoothstep(foam - 0.02, foam + 0.02, shore + wob));
	// Kilau kecil di permukaan air.
	float g = sin(p.x * 2.9 + TIME * 1.8) * sin(p.y * 2.5 - TIME * 1.4);
	c += smoothstep(0.88, 1.0, g) * 0.09;
	// Lipatan kertas tiap beberapa petak.
	vec2 f = abs(fract(p / 7.0) - 0.5) * 7.0;
	c *= 1.0 - 0.10 * (1.0 - smoothstep(0.0, 0.5, min(f.x, f.y)));
	c *= mix(0.86, 1.10, texture(paper, p * 0.16).r);
	ALBEDO = c;
}
