shader_type spatial;
// City floor drawn from world position: asphalt, markings, paving, grass, puddles.
global uniform float g_wet;
global uniform float g_time;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap_anisotropic;
instance uniform float kind = 0.0; // 0 road, 1 paving, 2 grass, 3 plaza tiles
varying vec3 wp;

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

float line(float x, float c, float w) { float f = fwidth(x) * 0.75; return 1.0 - smoothstep(w - f, w + f, abs(x - c)); }

void fragment() {
	vec2 p = wp.xz;
	vec4 big = texture(noise_tex, p * 0.013);
	vec4 mid = texture(noise_tex, p * 0.17);
	vec4 fine = texture(noise_tex, p * 1.9);
	vec4 micro = texture(noise_tex, p * 17.0);
	vec3 col; float rough = 0.92; float puddle = 0.0;
	vec2 bump = (vec2(fine.b, fine.a) - 0.5) * 0.5 + (micro.rg - 0.5) * 0.4;
	if (kind < 0.5) {
		col = vec3(0.045, 0.045, 0.05) * (0.7 + 0.7 * mid.r) * (0.75 + 0.5 * fine.b) * (0.8 + 0.4 * micro.b);
		vec2 q = mod(p, 100.0); // roads run along the chunk edges: 0..14
		bool rx = q.x < 14.0, rz = q.y < 14.0;
		float paint = 0.0;
		if (rx != rz) {
			float a = rx ? q.x : q.y; float l = rx ? q.y : q.x;
			paint = max(line(a, 6.85, 0.06), line(a, 7.15, 0.06));
			paint = max(paint, line(a, 3.6, 0.06) * step(0.5, fract(l / 6.0)));
			paint = max(paint, line(a, 10.4, 0.06) * step(0.5, fract(l / 6.0)));
			float dz = min(l - 14.0, 100.0 - l);
			if (dz < 4.6 && dz > 1.2) paint = max(0.0, smoothstep(0.0, 0.02, fract(a / 1.0) - 0.0) * step(fract(a), 0.5));
			if (dz < 6.0 && dz > 5.5) paint = 1.0;
		}
		paint *= smoothstep(0.12, 0.35, mid.g) * (0.75 + 0.25 * fine.r);
		col = mix(col, vec3(0.62, 0.61, 0.55), paint * 0.85);
		rough = mix(0.9, 0.6, paint);
		puddle = smoothstep(0.62, 0.78, big.g * 0.6 + mid.r * 0.4);
	} else if (kind < 1.5 || kind > 2.5) {
		float sz = kind > 2.5 ? 1.2 : 0.6;
		vec2 t = p / sz; if (kind < 1.5) t.x += mod(floor(t.y), 2.0) * 0.5;
		vec2 f = fract(t); vec2 fwz = fwidth(t);
		float g = max(smoothstep(0.96 - fwz.x, 0.98, f.x), smoothstep(0.96 - fwz.y, 0.98, f.y)) * clamp(1.0 - max(fwz.x, fwz.y) * 2.0, 0.0, 1.0);
		float v = fract(sin(dot(floor(t), vec2(12.98, 78.23))) * 43758.5);
		col = (kind > 2.5 ? vec3(0.3, 0.25, 0.2) : vec3(0.23, 0.225, 0.21)) * (0.8 + 0.3 * v) * (0.75 + 0.5 * mid.r) * (0.9 + 0.2 * micro.b);
		col *= 1.0 - 0.55 * g; bump += g * 0.4;
		rough = 0.82;
		puddle = smoothstep(0.72, 0.85, big.g * 0.6 + mid.r * 0.4) * 0.8;
	} else {
		col = mix(vec3(0.05, 0.095, 0.022), vec3(0.11, 0.15, 0.04), mid.r) * (0.55 + 0.9 * fine.b) * (0.7 + 0.6 * micro.r);
		col = mix(col, vec3(0.14, 0.1, 0.06), smoothstep(0.78, 0.95, big.r) * 0.6);
		rough = 1.0; bump *= 1.8;
	}
	float wet = g_wet * (kind > 1.5 && kind < 2.5 ? 0.3 : 1.0);
	puddle *= smoothstep(0.1, 0.7, wet);
	col *= mix(1.0, 0.5, wet);
	rough = mix(rough, 0.28, wet * 0.75);
	rough = mix(rough, 0.02, puddle);
	bump *= (1.0 - puddle) * (1.0 - 0.5 * wet);
	if (puddle > 0.05 && wet > 0.3) {
		vec2 rp = p * 1.6; vec2 ri = floor(rp); float h = fract(sin(dot(ri, vec2(41.3, 289.1))) * 9583.5);
		float tt = fract(g_time * 0.9 + h); vec2 dv = fract(rp) - 0.5; float d = length(dv);
		bump += normalize(dv + 0.001) * sin((d - tt * 0.5) * 60.0) * smoothstep(0.08, 0.0, abs(d - tt * 0.5)) * (1.0 - tt) * 0.5 * puddle;
	}
	ALBEDO = col; ROUGHNESS = rough; SPECULAR = mix(0.4, 0.6, wet);
	vec3 nn = normalize(vec3(bump.x * 0.35, 1.0, bump.y * 0.35));
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
}
