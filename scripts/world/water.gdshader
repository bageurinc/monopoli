shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform float radius = 0.0;
uniform vec2 island;
uniform vec2 land;
uniform sampler2D paper : repeat_enable, filter_linear_mipmap;
varying vec2 pos;

float box(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float edge = radius > 0.0 ? length(pos) - radius - 4.2 : box(pos, land - 1.2) - 1.2;
	// Meja jati dengan alur mengikuti panjang papan kayu.
	vec2 uv = pos * vec2(0.026, 0.28);
	uv.y += 0.12 * sin(pos.x * 0.4 + sin(pos.y));
	float grain = texture(paper, uv).r;
	float plank = fract(pos.y / 6.0);
	vec3 wood = mix(vec3(0.28, 0.13, 0.08), vec3(0.84, 0.54, 0.31), grain);
	wood *= 0.96 + 0.05 * sin(floor(pos.y / 6.0) * 4.1);
	wood *= mix(0.77, 1.0, smoothstep(0.0, 0.012, min(plank, 1.0 - plank)));
	wood *= mix(0.56, 1.0, smoothstep(0.0, 1.0, edge));
	wood *= 1.0 - 0.38 * smoothstep(3.0, 16.0, edge);

	float shore = min(radius > 0.0 ? length(pos) - radius : box(pos, island), -edge);
	vec2 flow = vec2(TIME * 0.035, TIME * 0.02);
	float ripple = texture(paper, pos * 0.19 + flow).r + texture(paper, pos.yx * 0.37 - flow).r - 1.0;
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
