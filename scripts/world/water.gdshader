shader_type spatial;
render_mode unshaded, shadows_disabled;
// Laut bergaya kartun: dua warna datar dan buih di tepi pulau serta daratan.

uniform vec2 island;
uniform vec2 land;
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
	float wob = sin(p.x * 1.7 + TIME) * 0.12 + sin(p.y * 2.3 - TIME * 1.3) * 0.1 + sin((p.x + p.y) * 4.1 + TIME * 0.7) * 0.05;
	float shore = min(box(p, island), -box(p, land));
	vec3 c = mix(vec3(0.42, 0.93, 0.97), vec3(0.16, 0.78, 0.93), smoothstep(0.6, 0.64, shore * 0.5 + wob * 0.6));
	c = mix(vec3(1.0), c, smoothstep(0.36, 0.40, shore + wob));
	float line = abs(shore - 0.95 - 0.25 * sin(TIME * 0.8) + wob);
	c = mix(vec3(0.93, 1.0, 1.0), c, smoothstep(0.04, 0.07, line));
	ALBEDO = pow(c, vec3(2.2));
}
