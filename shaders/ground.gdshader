shader_type spatial;
// City floor in flat colours, drawn from world position.
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
global uniform float g_wet;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
instance uniform float kind = 0.0; // 0 road, 1 paving, 2 grass, 3 plaza
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float line(float x, float c, float w) { float f = fwidth(x) * 0.75; return 1.0 - smoothstep(w - f, w + f, abs(x - c)); }
void fragment() {
	vec2 p = wp.xz;
	vec3 col;
	if (kind < 0.5) {
		col = vec3(0.13, 0.14, 0.17);
		float near_ = 1.0 - smoothstep(20.0, 60.0, length(VERTEX));
		col *= 1.0 - 0.1 * step(0.62, texture(noise_tex, p * 0.02).r) * near_; // repair patches
		vec2 q = mod(p, 100.0);
		bool rx = q.x < 14.0, rz = q.y < 14.0;
		if (rx != rz) {
			float a = rx ? q.x : q.y; float l = rx ? q.y : q.x;
			float paint = line(a, 7.0, 0.12) * step(0.45, fract(l / 6.0));
			float dz = min(l - 14.0, 100.0 - l);
			if (dz < 4.4 && dz > 1.2) paint = step(fract(a / 2.0), 0.5);
			else if (dz <= 1.2) paint = 0.0;
			col = mix(col, vec3(0.7, 0.69, 0.62), paint);
		}
	} else if (kind > 1.5 && kind < 2.5) {
		col = mix(vec3(0.2, 0.4, 0.13), vec3(0.24, 0.46, 0.16), step(0.5, texture(noise_tex, p * 0.012).r));
		col *= 1.0 + 0.16 * step(0.86, texture(noise_tex, p * 0.35).b); // tufts
		// Daisies, up close.
		vec2 fc = floor(p / 0.9);
		vec3 rnd = texture(noise_tex, (fc + 0.5) * 0.0713).rgb;
		float fd = length(fract(p / 0.9) - 0.5 - (rnd.xy - 0.5) * 0.9);
		float flower = step(0.56, rnd.b) * (1.0 - smoothstep(28.0, 60.0, length(VERTEX)));
		vec3 petal = rnd.r > 0.55 ? vec3(0.85, 0.5, 0.55) : (rnd.r > 0.45 ? vec3(0.88, 0.85, 0.75) : vec3(0.9, 0.68, 0.2));
		col = mix(col, petal, flower * step(fd, 0.11));
		col = mix(col, vec3(0.8, 0.5, 0.1), flower * step(fd, 0.04));
	} else {
		float sz = kind > 2.5 ? 4.0 : 2.0;
		vec2 t = floor(p / sz);
		col = kind > 2.5 ? vec3(0.56, 0.47, 0.36) : vec3(0.46, 0.45, 0.42);
		col *= 1.0 - 0.06 * mod(t.x + t.y, 2.0);
		if (kind > 2.5) { // The plaza is a very large tape measure, coiled around the Founder.
			vec2 o = p - vec2(57.0);
			float rad = length(o), an = atan(o.y, o.x) / 6.28318 + 0.5;
			float ring = step(10.5, rad) * step(rad, 13.0) + step(33.0, rad) * step(rad, 36.0);
			col = mix(col, vec3(0.82, 0.55, 0.17), ring);
			float tick = step(fract(an * 72.0), 0.1) * step(0.0, rad - (rad < 20.0 ? 11.9 : 34.6)) + step(fract(an * 18.0), 0.035);
			col = mix(col, vec3(0.2, 0.15, 0.17), ring * min(tick, 1.0));
			col = mix(col, vec3(0.6, 0.42, 0.33), step(rad, 10.5) * 0.7);
		}
		vec2 e = 0.5 - abs(fract(p / sz) - 0.5);
		vec2 ew = fwidth(p / sz);
		float seam = 1.0 - smoothstep(0.012, 0.012 + max(ew.x, ew.y), min(e.x, e.y));
		col *= 1.0 - 0.16 * seam * (1.0 - smoothstep(20.0, 60.0, length(VERTEX)));
		if (kind < 1.5) {
			vec2 k = mod(p, 100.0);
			float kerb = step(min(min(k.x, k.y) - 14.0, 100.0 - max(k.x, k.y)), 0.3);
			col = mix(col, vec3(0.62, 0.61, 0.57), kerb);
		}
	}
	// Up close, when you are the size of a crumb: grit, and the odd pebble.
	float tiny = 1.0 - smoothstep(1.5, 5.0, length(VERTEX));
	if (tiny > 0.0 && (kind < 1.5 || kind > 2.5)) {
		vec2 g = p / 0.045;
		vec2 gi = floor(g);
		vec3 gr = fract(sin(vec3(dot(gi, vec2(12.99, 78.23)), dot(gi, vec2(39.35, 11.14)), dot(gi, vec2(73.16, 52.24)))) * 43758.5);
		float peb = length((fract(g) - 0.5 - (gr.xy - 0.5) * 0.6) * vec2(1.0, 1.0 + gr.y * 0.6));
		float rr = 0.05 + 0.14 * gr.x;
		float on = step(0.8, gr.z) * tiny;
		col *= 1.0 - 0.28 * on * step(length(fract(g) - 0.5 - (gr.xy - 0.5) * 0.6 - vec2(0.04)), rr);
		col = mix(col, mix(vec3(0.7, 0.64, 0.55), vec3(0.42, 0.42, 0.46), gr.x), on * step(peb, rr));
		col *= 1.0 - 0.1 * tiny * step(0.6, texture(noise_tex, p * 0.9).r);
	}
	ALBEDO = col * (1.0 - 0.22 * g_wet);
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz) * 1.0;
}
