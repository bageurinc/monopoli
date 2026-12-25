shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
// Buih di belakang kapal: dua garis yang melebar dan pudar menjauh.
// UV.x 0 di buntut, 1 di haluan.

void fragment() {
	float back = 1.0 - UV.x;
	float side = abs(UV.y - 0.5) * 2.0;
	float ripple = sin(back * 26.0 + TIME * 5.0) * 0.035;
	float arm = 1.0 - smoothstep(0.05, 0.13, abs(side - 0.16 - back * 0.62 - ripple));
	float middle = (1.0 - smoothstep(0.0, 0.22, side)) * (0.5 + 0.5 * sin(back * 34.0 + TIME * 6.0)) * 0.6;
	float fade = smoothstep(1.0, 0.35, back) * smoothstep(0.0, 0.12, back);
	ALBEDO = vec3(0.95, 0.97, 0.93);
	ALPHA = clamp(max(arm, middle), 0.0, 1.0) * fade * 0.75;
}
