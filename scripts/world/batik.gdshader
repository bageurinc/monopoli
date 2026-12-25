shader_type spatial;
render_mode specular_disabled;
// Pita batik kawung di atas kertas.

uniform sampler2D motif : repeat_enable, filter_linear_mipmap;
uniform vec4 cloth : source_color = vec4(0.35, 0.2, 0.12, 1.0);
uniform vec4 thread : source_color = vec4(0.95, 0.86, 0.68, 1.0);
uniform float size = 0.9;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = mix(cloth.rgb, thread.rgb, texture(motif, at.xz / size).a);
	ROUGHNESS = 1.0;
}
