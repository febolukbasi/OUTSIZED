shader_type spatial;
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
// Crowds: one mesh per look, walking in the vertex shader. UV.x = limb id, UV.y = pivot height.
global uniform float g_time;
global uniform vec4 g_party; // xyz = where, w = radius of compulsory dancing
varying vec4 tintv;
void vertex() {
	tintv = INSTANCE_CUSTOM;
	float ph = g_time * INSTANCE_CUSTOM.a * 7.4 + float(INSTANCE_ID) * 1.7;
	float mv = clamp(INSTANCE_CUSTOM.a, 0.0, 1.0);
	float limb = UV.x; float piv = UV.y; float a = 0.0;
	if (limb > 0.5 && limb < 1.5) a = sin(ph) * 0.55;
	else if (limb < 2.5 && limb > 1.5) a = -sin(ph) * 0.55;
	else if (limb < 3.5 && limb > 2.5) a = -sin(ph) * 0.45;
	else if (limb > 3.5) a = sin(ph) * 0.45;
	a *= mv;
	float dance = step(distance(MODEL_MATRIX[3].xyz, g_party.xyz), g_party.w);
	float bt = g_time * 6.2832 + float(INSTANCE_ID);
	if (dance > 0.5 && limb > 2.5) a = 2.6 + sin(bt + limb * 3.14159) * 0.5;
	float c = cos(a), s = sin(a);
	vec3 p = VERTEX; p.y -= piv;
	if (limb > 0.5) { p = vec3(p.x, p.y * c - p.z * s, p.y * s + p.z * c); NORMAL = vec3(NORMAL.x, NORMAL.y * c - NORMAL.z * s, NORMAL.y * s + NORMAL.z * c); }
	p.y += piv + abs(cos(ph)) * 0.07 * mv;
	p.y += dance * abs(sin(bt)) * 0.12;
	p.x += dance * sin(bt) * 0.08 * p.y;
	p.x += sin(ph) * 0.05 * mv * p.y; // waddle
	VERTEX = p;
}
void fragment() {
	vec3 a = pow(COLOR.rgb, vec3(1.7));
	if (COLOR.a < 0.25) a = tintv.rgb; else if (COLOR.a < 0.6) a = tintv.brg * 0.3 + 0.02;
	ALBEDO = a; ROUGHNESS = 0.88;
}
