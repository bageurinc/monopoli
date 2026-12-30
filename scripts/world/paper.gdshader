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
// Orang berjalan: INSTANCE_CUSTOM berisi putaran langkah, ayunan, dan lambaian.
uniform bool walker = false;
varying vec3 at;
varying vec3 face;

vec3 swing(vec3 p, float hip, float a) {
	float c = cos(a);
	float s = sin(a);
	float y = p.y - hip;
	return vec3(p.x, hip + y * c - p.z * s, y * s + p.z * c);
}

void vertex() {
	// MeshKit menyimpan warna sRGB. Pertahankan alpha sebagai penanda animasi.
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThanEqual(COLOR.rgb, vec3(0.04045)));
	}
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
	float part = COLOR.a;
	if (part > 0.92 && part < 0.99) {
		bool loose = part > 0.965;
		if (walker) {
			float side = VERTEX.x > 0.0 ? 1.0 : -1.0;
			float a = sin(INSTANCE_CUSTOM.x) * side * INSTANCE_CUSTOM.y;
			if (loose) {
				a *= -0.7;
				if (side > 0.0) {
					a = mix(a, 2.7 + 0.35 * sin(TIME * 9.0), INSTANCE_CUSTOM.z);
				}
				VERTEX = swing(VERTEX, 0.4, -a);
			} else {
				VERTEX = swing(VERTEX, 0.2, a * 0.62);
			}
		} else {
			vec3 home = MODEL_MATRIX[3].xyz;
			if (loose) {
				// Angin datang bergelombang melintasi papan.
				vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
				float gust = 0.6 + 0.4 * sin(TIME * 0.5 - w.x * 0.12);
				float h = max(VERTEX.y, 0.0) * 0.045 * gust;
				VERTEX.x += h * sin(TIME * 1.5 - w.x * 0.45 + w.z * 0.2);
				VERTEX.z += h * 0.7 * sin(TIME * 1.2 + w.z * 0.5);
				VERTEX.y += h * 0.35 * sin(TIME * 2.3 + w.x * 1.7 + w.z * 1.3);
			} else {
				// Perahu tertambat: maju mundur, naik turun, dan oleng.
				float t = TIME + home.x * 0.7 + home.z * 0.5;
				float tall = VERTEX.y;
				VERTEX.x += 0.13 * sin(t * 0.55) + tall * 0.07 * sin(t * 1.4 + 0.8);
				VERTEX.z += tall * 0.09 * sin(t * 1.05);
				VERTEX.y += 0.028 * sin(t * 1.4);
			}
		}
	}
	face = abs(NORMAL);
}

void fragment() {
	vec3 c = COLOR.rgb;
	float light = dot(c, vec3(0.3, 0.6, 0.1));
	c = mix(c, vec3(0.92, 0.81, 0.63) * mix(0.72, 1.05, light), blank * 0.55) * tint.rgb;
	vec2 p = face.y > 0.6 ? at.xz : (face.x > face.z ? at.zy : at.xy);
	float grain = texture(paper, p * 0.23).r;
	c *= mix(0.86, 1.13, grain);
	// Relief serat dari gradien layar, tanpa tekstur normal tambahan.
	vec2 slope = clamp(vec2(dFdx(grain), dFdy(grain)), vec2(-0.2), vec2(0.2));
	NORMAL = normalize(NORMAL - vec3(slope, 0.0) * 0.28);
	float kind = COLOR.a;
	if (!walker && kind > 0.965 && kind < 0.99) {
		// Sorot hangat pada tepi daun yang membelakangi matahari.
		float rim = 1.0 - abs(dot(NORMAL, VIEW));
		EMISSION = c * vec3(0.38, 0.29, 0.08) * rim * rim * (1.0 - blank);
	}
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
		c += smoothstep(0.82, 1.0, g) * vec3(0.35, 0.26, 0.14);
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
