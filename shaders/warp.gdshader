shader_type spatial;
// Space bending around a resize: a camera-facing sphere that refracts the screen behind it.
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float power = 0.0;    // >0 sucks inward, <0 pushes out
uniform float ring = -1.0;    // 0..1 radius of the travelling shock ring
uniform float flash = 0.0;
void fragment() {
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float r = sqrt(1.0 - ndv * ndv);
	vec2 dir = NORMAL.xy;
	float edge = smoothstep(1.0, 0.7, r);
	float bend = power * (1.0 - r) * r * 2.0;
	float rg = ring < 0.0 ? 0.0 : smoothstep(0.16, 0.0, abs(r - ring)) * (1.0 - ring);
	vec2 off = dir * (bend - rg * 0.11) * edge;
	off.y = -off.y;
	float ca = (abs(bend) + rg * 0.1) * 0.12;
	vec3 c;
	c.r = textureLod(screen_tex, SCREEN_UV + off * (1.0 + ca), 0.0).r;
	c.g = textureLod(screen_tex, SCREEN_UV + off, 0.0).g;
	c.b = textureLod(screen_tex, SCREEN_UV + off * (1.0 - ca), 0.0).b;
	c += vec3(1.0, 0.72, 0.42) * (rg * 0.35 + flash * pow(ndv, 3.0)) * edge;
	c *= 1.0 - 0.35 * max(power, 0.0) * (1.0 - r);
	ALBEDO = c;
	ALPHA = edge;
}
