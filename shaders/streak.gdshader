shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float t = 0.0;
uniform float dir = 1.0;
instance uniform float seed = 0.0;
void fragment() {
	float x = UV.y;
	float head = dir > 0.0 ? x : 1.0 - x;
	float run = smoothstep(t * 1.6 - 0.7, t * 1.6, head) * step(head, t * 1.6);
	float core = pow(1.0 - abs(UV.x * 2.0 - 1.0), 2.0);
	float flick = 0.6 + 0.4 * sin(x * 60.0 - t * 40.0 + seed * 9.0);
	ALBEDO = mix(vec3(1.0, 0.42, 0.12), vec3(1.0, 0.9, 0.7), core) * 5.0;
	ALPHA = run * core * flick;
}
