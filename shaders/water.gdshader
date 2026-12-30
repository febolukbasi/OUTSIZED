shader_type spatial;
// Flat cartoon water: one calm colour, a few slow light streaks, soft foam where it meets things.
render_mode cull_disabled, specular_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 deep : source_color = vec3(0.16, 0.42, 0.5);
uniform vec3 light_col : source_color = vec3(0.3, 0.58, 0.64);
uniform float flow = 0.35;
global uniform float g_time;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += (sin(wp.x * 0.13 + g_time * 1.1) + sin(wp.z * 0.21 - g_time * 1.4)) * 0.12;
}
void fragment() {
	vec2 p = wp.xz * vec2(0.006, 0.012);
	float a = texture(noise_tex, p + vec2(g_time * 0.004, g_time * flow * 0.008)).r;
	float b = texture(noise_tex, p * 1.7 - vec2(g_time * 0.005, 0.0)).g;
	float dist = length(VERTEX);
	float streak = smoothstep(0.56, 0.6, (a + b) * 0.5) * (1.0 - smoothstep(40.0, 160.0, dist));
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float thick = VERTEX.z - q.z / q.w;
	float foam = smoothstep(0.45, 0.35, thick);
	ALBEDO = mix(mix(deep, light_col, streak * 0.6), vec3(0.8, 0.88, 0.88), foam * 0.8);
	ALPHA = clamp(0.8 + thick * 0.1 + foam, 0.0, 1.0);
	ROUGHNESS = 1.0;
}
