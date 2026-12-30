shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 deep : source_color = vec3(0.01, 0.045, 0.05);
uniform float flow = 0.35;
global uniform float g_time;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += (sin(wp.x * 0.13 + g_time * 1.1) + sin(wp.z * 0.21 - g_time * 1.4)) * 0.12;
}
void fragment() {
	vec2 p = wp.xz * 0.05;
	vec4 a = texture(noise_tex, p + vec2(g_time * 0.02, g_time * flow * 0.1));
	vec4 b = texture(noise_tex, p * 2.7 - vec2(g_time * 0.03, g_time * flow * 0.05));
	vec2 n = (a.rg - 0.5) * 0.5 + (b.gb - 0.5) * 0.35;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(n.x, 1.6, n.y)), 0.0)).xyz);
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float thick = VERTEX.z - q.z / q.w;
	float foam = smoothstep(0.5, 0.0, thick) * step(0.45, a.b) + smoothstep(0.8, 0.95, a.g * b.r * 1.6) * 0.4;
	ALBEDO = mix(deep, vec3(0.7, 0.75, 0.75), clamp(foam, 0.0, 1.0));
	ALPHA = clamp(0.72 + thick * 0.12 + foam, 0.0, 1.0);
	ROUGHNESS = mix(0.04, 0.6, clamp(foam, 0.0, 1.0));
	METALLIC = 0.0; SPECULAR = 0.7;
}
