shader_type spatial;
// Buildings: one flat wall colour and big simple windows. COLOR.a = style, UV = metres, UV2.x = seed.
// far = true draws the distant skyline from unit boxes in a MultiMesh.
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
global uniform float g_night;
global uniform float g_shake;
uniform bool far = false;
uniform sampler2D noise_tex;
instance uniform float highlight : instance_index(0) = 0.0;
varying vec2 m;
varying flat float seed;
varying flat float style;
varying float top;
varying flat vec2 rf;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void vertex() {
	m = UV; seed = UV2.x; style = COLOR.a; top = step(0.7, NORMAL.y);
	if (far) {
		vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
		vec3 p = (VERTEX + 0.5) * s;
		m = abs(NORMAL.x) > 0.5 ? p.zy : p.xy;
		seed = INSTANCE_CUSTOM.x; rf = INSTANCE_CUSTOM.zw; style = INSTANCE_CUSTOM.y;
	}
}
void fragment() {
	vec3 col = pow(COLOR.rgb, vec3(1.7));
	vec3 emi = vec3(0.0);
	if (far && top > 0.5) { // Hue and value of the roof.
		vec3 hue = clamp(abs(fract(rf.x + vec3(1.0, 0.6667, 0.3333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
		col = pow(rf.y * mix(vec3(1.0), hue, 0.45), vec3(1.7));
	}
	// One house in eight is painted: bold bands, and a different idea about restraint.
	float paint = fract(seed * 91.7);
	if (style > 0.05 && top < 0.5 && paint < 0.13) {
		float band = step(0.5, fract((m.y + (paint < 0.06 ? m.x : 0.0)) / 8.8));
		col = mix(col, min(col * 1.45, vec3(0.92)), band * 0.75);
	}
	if (top < 0.5 && style > 0.05) {
		vec2 cell = vec2(4.4, 4.4);
		vec2 w = m + vec2(sin(TIME * 25.0 + m.y), cos(TIME * 21.0 + m.x)) * g_shake * 0.06;
		vec2 id = floor(w / cell);
		vec2 q = abs(fract(w / cell) - 0.5) - vec2(0.2, 0.24);
		float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.05;
		float fw = fwidth(w.x / cell.x) + fwidth(w.y / cell.y);
		float win = 1.0 - smoothstep(-fw * 0.5, fw * 0.5, d);
		float frame = (1.0 - smoothstep(-fw * 0.5, fw * 0.5, d - 0.035)) - win;
		// A little detail, faded out with distance so the skyline stays calm.
		float near_ = 1.0 - smoothstep(45.0, 120.0, length(VERTEX));
		vec2 f = fract(w / cell);
		if (style < 0.5) {
			vec2 b = w / vec2(0.62, 0.26); b.x += mod(floor(b.y), 2.0) * 0.5;
			vec2 bf = abs(fract(b) - 0.5);
			float brick = step(0.955, h21(floor(b) + seed * 5.0)) * step(bf.x, 0.44) * step(bf.y, 0.38);
			col *= 1.0 - 0.13 * brick * near_;
		} else {
			col *= 1.0 - 0.1 * step(0.985, f.y) * near_;
		}
		float sill = step(abs(f.x - 0.5), 0.29) * step(abs(f.y - 0.185), 0.018);
		col = mix(col, min(col * 1.35, vec3(0.9)), sill);
		col *= 1.0 - 0.16 * step(abs(f.x - 0.5), 0.28) * step(abs(f.y - 0.15), 0.014) * near_;
		float r = h21(id * 1.7 + seed * 3.0);
		float on = step(0.72, h21(id + seed * 17.0)) * g_night;
		col = mix(col, min(col * 1.35, vec3(0.9)), frame);
		col = mix(col, mix(vec3(0.27, 0.42, 0.5), vec3(0.08, 0.12, 0.2), g_night), win);
		float pane = max(step(abs(f.x - 0.5), 0.011), step(abs(f.y - 0.58), 0.01));
		float drape = step(0.55, r) * step(0.13 + 0.05 * sin(f.y * 9.0), abs(f.x - 0.5));
		float blind = step(r, 0.18) * step(0.62, f.y);
		col = mix(col, mix(vec3(0.75, 0.5, 0.42), vec3(0.8, 0.76, 0.62), h21(id + 4.0)) * mix(1.0, 0.35, g_night), win * max(drape, blind) * 0.8);
		col = mix(col, vec3(0.85, 0.83, 0.76) * mix(1.0, 0.4, g_night), win * pane * near_);
		emi = vec3(1.0, 0.72, 0.38) * win * on * 0.75;
	}
	ALBEDO = col; ROUGHNESS = 1.0;
	EMISSION = emi + vec3(1.0, 0.6, 0.25) * highlight * 0.15;
}
