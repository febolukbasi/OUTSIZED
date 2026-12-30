shader_type sky;
// Two-colour gradient, a plain round sun and a few slow puffy clouds.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 sun_dir = vec3(0.0, 0.3, -1.0);
uniform float cover = 0.45;
uniform float storm = 0.0;
uniform vec3 beyond = vec3(0.0);
global uniform float g_time;
void sky() {
	vec3 d = EYEDIR;
	float day = smoothstep(-0.12, 0.2, sun_dir.y);
	float dusk = exp(-pow(sun_dir.y * 3.2 - 0.38, 2.0));
	vec3 zen = mix(vec3(0.035, 0.05, 0.13), vec3(0.24, 0.52, 0.8), day);
	vec3 hor = mix(vec3(0.09, 0.11, 0.22), vec3(0.68, 0.84, 0.9), day);
	hor = mix(hor, vec3(0.98, 0.66, 0.42), dusk * 0.8);
	zen = mix(zen, vec3(0.4, 0.46, 0.66), dusk * 0.6);
	vec3 c = mix(hor, zen, smoothstep(0.0, 0.7, max(d.y, 0.0)));
	c = mix(c, vec3(1.0, 0.9, 0.66), smoothstep(0.9965, 0.997, dot(d, sun_dir)) * step(-0.05, sun_dir.y));
	c = mix(c, vec3(0.8, 0.84, 0.9), smoothstep(0.9975, 0.998, dot(d, normalize(vec3(-sun_dir.x, max(-sun_dir.y, 0.25), -sun_dir.z)))) * (1.0 - day));
	if (d.y > 0.02) {
		vec2 uv = d.xz / (d.y + 0.25);
		float n = textureLod(noise_tex, uv * 0.045 + g_time * 0.0006, 3.0).r;
		float k = 1.0 - mix(cover * 0.8, 0.9, storm);
		float puff = smoothstep(k, k + 0.06, n) * smoothstep(0.02, 0.15, d.y);
		vec3 cc = mix(vec3(0.14, 0.16, 0.27), mix(vec3(0.95), vec3(1.0, 0.84, 0.72), dusk), day) * mix(1.0, 0.55, storm);
		c = mix(c, cc, puff * 0.8);
	}
	COLOR = c + beyond * smoothstep(0.2, 0.9, d.y);
}
