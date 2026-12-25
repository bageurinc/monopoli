shader_type spatial;
render_mode specular_disabled;
// Kertas karton: serat halus, dan garis potongan yang lebih terang di tepi tiap
// sisi. UV2 berisi panjang dan lebar sisi; nol berarti tanpa garis tepi.

uniform sampler2D paper : repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
// 1.0 menampilkan model sebagai maket polos yang belum dicat.
uniform float blank = 0.0;
// Kemajuan merakit, 0 sampai 1. CUSTOM0 berisi titik tumpu dan jadwal bagian.
uniform float grow = 1.0;
varying vec3 at;
varying vec3 face;

void vertex() {
	if (grow < 1.0) {
		float time = fract(CUSTOM0.w) / 0.99;
		float t = clamp((grow - floor(CUSTOM0.w) / 255.0) / time, 0.0, 1.0);
		vec3 off = VERTEX - CUSTOM0.xyz;
		if (time > 0.21) {
			// Dinding tinggi naik dari fondasinya.
			off *= vec3(smoothstep(0.0, 0.12, t), t, smoothstep(0.0, 0.12, t));
		} else {
			// Bagian kecil turun dan mengembang di tempatnya.
			off *= t * (1.0 + 1.4 * (1.0 - t) * t);
			off.y += (1.0 - t) * (1.0 - t) * 0.6;
		}
		VERTEX = CUSTOM0.xyz + off;
	}
	at = VERTEX;
	face = abs(NORMAL);
}

void fragment() {
	// Perender Compatibility menghitung cahaya langsung di ruang sRGB.
	vec3 c = COLOR.rgb;
	float light = dot(c, vec3(0.3, 0.6, 0.1));
	c = mix(c, vec3(0.88, 0.76, 0.58) * mix(0.72, 1.05, light), blank) * tint.rgb;
	vec2 p = face.y > 0.6 ? at.xz : (face.x > face.z ? at.zy : at.xy);
	c *= mix(0.80, 1.16, texture(paper, p * 0.23).r);
	float kind = COLOR.a;
	if (kind < 0.9 && face.y > 0.6 && blank < 0.5) {
		vec2 q = at.xz;
		float t = TIME;
		if (kind < 0.4) {
			// Sungai: garis arus terang hanyut searah x, sedikit berkelok.
			float bend = sin(q.y * 9.0 + t * 1.2) * 0.05;
			float u = (q.x + bend) * 3.2 - t * 0.45;
			float lane = 0.5 + 0.5 * sin(q.y * 15.0 + floor(u) * 2.3);
			float streak = smoothstep(0.0, 0.06, fract(u)) * (1.0 - smoothstep(0.1, 0.24, fract(u)));
			c = mix(c, c * 1.12 + 0.08, streak * lane * 0.75);
		} else if (kind < 0.6) {
			// Teluk: ombak kecil yang bergeser diagonal.
			float w = sin((q.x + q.y) * 7.0 - t * 1.1) + sin((q.x - q.y) * 5.0 + t * 0.8);
			c = mix(c, c * 1.12 + 0.07, smoothstep(1.2, 1.7, w) * 0.7);
		} else {
			// Kolam: riak lembut yang naik turun di tempat.
			float w = sin(q.x * 8.0 + t * 0.9) * sin(q.y * 7.0 - t * 0.7);
			c = mix(c, c * 1.08 + 0.05, smoothstep(0.45, 0.9, w) * 0.6);
		}
		// Kilau kecil yang berkedip.
		float g = sin(q.x * 19.0 + t * 2.0) * sin(q.y * 17.0 - t * 1.6);
		c += smoothstep(0.88, 1.0, g) * 0.10;
	}
	if (UV2.x > 0.0) {
		vec2 d = min(UV, 1.0 - UV) * UV2;
		float e = min(d.x, d.y);
		float w = fwidth(e);
		float line = 1.0 - smoothstep(0.018 - w * 0.5, 0.018 + w, e);
		// Garis menghilang saat terlalu tipis untuk layar.
		c = mix(c, c * 1.12 + 0.06, line * 0.8 * clamp(0.05 / max(w, 0.001) - 0.6, 0.0, 1.0));
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
