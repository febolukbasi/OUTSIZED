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
	} else {
		float sz = kind > 2.5 ? 4.0 : 2.0;
		vec2 t = floor(p / sz);
		col = kind > 2.5 ? vec3(0.56, 0.47, 0.36) : vec3(0.46, 0.45, 0.42);
		col *= 1.0 - 0.06 * mod(t.x + t.y, 2.0);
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
	ALBEDO = col * (1.0 - 0.22 * g_wet);
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz) * 1.0;
}
