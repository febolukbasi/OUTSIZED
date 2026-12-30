shader_type sky;
// Atmosphere tint plus two layers of moving cloud, sun, moon and stars.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 sun_dir = vec3(0.0, 0.3, -1.0);
uniform float cover = 0.45;
uniform float storm = 0.0;
uniform vec3 beyond = vec3(0.0); // glow of the larger room, once the player suspects
global uniform float g_time;
void sky() {
	vec3 d = EYEDIR;
	float sh = sun_dir.y;
	float day = smoothstep(-0.12, 0.25, sh);
	float dusk = exp(-pow(sh * 5.0 - 0.25, 2.0));
	float up = max(d.y, 0.0);
	vec3 zen = mix(vec3(0.004, 0.007, 0.018), vec3(0.1, 0.24, 0.52), day);
	vec3 hor = mix(vec3(0.02, 0.026, 0.045), vec3(0.55, 0.68, 0.8), day);
	float toward = pow(max(dot(normalize(vec3(d.x, 0.0, d.z) + 0.0001), normalize(vec3(sun_dir.x, 0.0, sun_dir.z) + 0.0001)), 0.0), 2.0);
	hor = mix(hor, mix(vec3(0.62, 0.32, 0.34), vec3(1.5, 0.62, 0.2), toward), dusk * 0.9);
	zen = mix(zen, vec3(0.13, 0.15, 0.34), dusk * 0.7);
	vec3 c = mix(hor, zen, pow(up, 0.45));
	float sd = max(dot(d, sun_dir), 0.0);
	c += vec3(1.0, 0.7, 0.4) * pow(sd, 24.0) * (0.25 + dusk * 0.7) * step(-0.1, sh);
	if (!AT_CUBEMAP_PASS) c += vec3(1.0, 0.85, 0.6) * smoothstep(0.9994, 0.9998, sd) * 25.0 * step(-0.05, sh);
	float night = 1.0 - day;
	if (night > 0.3 && d.y > 0.0) {
		vec2 sp = d.xz / (d.y + 0.35) * 5.0;
		float st = texture(noise_tex, sp * 0.9).b;
		c += vec3(0.8, 0.9, 1.0) * smoothstep(0.985, 1.0, st) * night * 0.7 * smoothstep(0.0, 0.3, d.y);
		vec3 md = normalize(vec3(-sun_dir.x, max(-sun_dir.y, 0.2), -sun_dir.z));
		float mm = dot(d, md);
		c += vec3(0.75, 0.82, 0.95) * (smoothstep(0.9992, 0.9995, mm) * 2.0 + pow(max(mm, 0.0), 200.0) * 0.12) * night;
	}
	if (d.y > 0.015) {
		vec2 uv = d.xz / (d.y + 0.12);
		float n1 = texture(noise_tex, uv * 0.055 + g_time * 0.0009).r;
		float n2 = texture(noise_tex, uv * 0.17 + g_time * 0.0016).g;
		float n3 = texture(noise_tex, uv * 0.6 - g_time * 0.002).b;
		float n = n1 * 0.62 + n2 * 0.28 + n3 * 0.1;
		float cv = mix(cover, 0.95, storm);
		float dens = smoothstep(1.0 - cv, 1.0 - cv + 0.32, n) * smoothstep(0.015, 0.16, d.y);
		float lit = clamp(texture(noise_tex, (uv + sun_dir.xz * 0.5) * 0.055 + g_time * 0.0009).r - n1 + 0.5, 0.0, 1.0);
		vec3 cc = mix(vec3(0.025, 0.03, 0.045), vec3(0.85, 0.88, 0.92), day);
		cc = mix(cc, mix(vec3(0.42, 0.28, 0.36), vec3(1.7, 0.68, 0.28), toward * 0.8 + 0.2 * lit), dusk * 0.9);
		cc *= mix(1.15, 0.5, dens * (1.0 - lit)) * mix(1.0, 0.3, storm);
		c = mix(c, cc, dens * 0.92);
	}
	c = mix(c, hor * 0.45, smoothstep(0.0, -0.08, d.y));
	c += beyond * smoothstep(0.2, 0.9, d.y);
	c += LIGHT1_ENABLED ? LIGHT1_COLOR * 0.0 : vec3(0.0);
	COLOR = c;
}
