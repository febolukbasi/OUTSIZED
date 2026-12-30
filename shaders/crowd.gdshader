shader_type spatial;
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
// Crowds: one mesh per look, animated in the vertex shader. UV.x = limb id, UV.y = pivot height.
// INSTANCE_CUSTOM.a = pace + 10 * pose. Poses: 0 walk, 1 wave, 2 alarm, 3 photograph, 4 cheer, 5 point, 6 umbrella, 7 dance, 8 sit, 9 still arms down.
global uniform float g_time;
global uniform vec4 g_party; // xyz = where, w = radius of compulsory dancing
varying vec4 tintv;
void vertex() {
	tintv = INSTANCE_CUSTOM;
	float pose = floor(INSTANCE_CUSTOM.a * 0.1 + 0.001);
	float pace = INSTANCE_CUSTOM.a - pose * 10.0;
	float seed = fract(INSTANCE_CUSTOM.r * 37.0 + INSTANCE_CUSTOM.g * 91.0) * 6.2832;
	float ph = g_time * pace * 7.4 + seed;
	float mv = clamp(pace, 0.0, 1.0);
	float limb = UV.x; float piv = UV.y; float a = 0.0;
	bool left = limb > 2.5 && limb < 3.5;
	bool right = limb > 3.5;
	if (limb > 0.5 && limb < 1.5) a = sin(ph) * 0.55;
	else if (limb < 2.5 && limb > 1.5) a = -sin(ph) * 0.55;
	else if (left) a = -sin(ph) * 0.45;
	else if (right) a = sin(ph) * 0.45;
	a *= mv;
	float dance = max(step(distance(MODEL_MATRIX[3].xyz, g_party.xyz), g_party.w), pose == 7.0 ? 1.0 : 0.0);
	float bt = g_time * 6.2832 + seed;
	float hop = 0.0;
	if (pose == 1.0 && right) a = 2.75 + sin(g_time * 9.0 + seed) * 0.4;
	if (pose == 2.0 && (left || right)) a = 2.5 + sin(g_time * 17.0 + seed + limb) * 0.16;
	if (pose == 3.0 && (left || right)) a = 1.55;
	if (pose == 4.0) { if (left || right) a = 2.9 + sin(g_time * 11.0 + seed + limb * 3.0) * 0.25; hop = abs(sin(g_time * 6.5 + seed)) * 0.16; }
	if (pose == 5.0 && right) a = 1.75 + sin(g_time * 5.0) * 0.06;
	if (pose == 6.0 && right) a = 1.9;
	if (pose == 8.0 && limb > 0.5) a = limb < 2.5 ? 1.45 : 0.6;
	if (dance > 0.5 && limb > 2.5) a = 2.6 + sin(bt + limb * 3.14159) * 0.5;
	float c = cos(a), s = sin(a);
	vec3 p = VERTEX; p.y -= piv;
	if (limb > 0.5) { p = vec3(p.x, p.y * c - p.z * s, p.y * s + p.z * c); NORMAL = vec3(NORMAL.x, NORMAL.y * c - NORMAL.z * s, NORMAL.y * s + NORMAL.z * c); }
	p.y += piv + abs(cos(ph)) * 0.07 * mv + hop;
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
