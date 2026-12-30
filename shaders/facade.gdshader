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
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void vertex() {
	m = UV; seed = UV2.x; style = COLOR.a; top = step(0.7, NORMAL.y);
	if (far) {
		vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
		vec3 p = (VERTEX + 0.5) * s;
		m = abs(NORMAL.x) > 0.5 ? p.zy : p.xy;
		seed = INSTANCE_CUSTOM.x; style = INSTANCE_CUSTOM.y;
	}
}
void fragment() {
	vec3 col = pow(COLOR.rgb, vec3(1.7));
	vec3 emi = vec3(0.0);
	if (top < 0.5 && style > 0.05) {
		vec2 cell = vec2(4.4, 4.4);
		vec2 w = m + vec2(sin(TIME * 25.0 + m.y), cos(TIME * 21.0 + m.x)) * g_shake * 0.06;
		vec2 id = floor(w / cell);
		vec2 q = abs(fract(w / cell) - 0.5) - vec2(0.2, 0.24);
		float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.05;
		float fw = fwidth(w.x / cell.x) + fwidth(w.y / cell.y);
		float win = 1.0 - smoothstep(-fw * 0.5, fw * 0.5, d);
		float frame = (1.0 - smoothstep(-fw * 0.5, fw * 0.5, d - 0.035)) - win;
		float on = step(0.72, h21(id + seed * 17.0)) * g_night;
		col = mix(col, min(col * 1.35, vec3(0.9)), frame);
		col = mix(col, mix(vec3(0.27, 0.42, 0.5), vec3(0.08, 0.12, 0.2), g_night), win);
		emi = vec3(1.0, 0.72, 0.38) * win * on * 0.75;
	}
	ALBEDO = col; ROUGHNESS = 1.0;
	EMISSION = emi + vec3(1.0, 0.6, 0.25) * highlight * 0.15;
}
