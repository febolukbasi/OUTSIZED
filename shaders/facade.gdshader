shader_type spatial;
// Buildings. COLOR.rgb = wall, COLOR.a = style, UV = metres on the facade, UV2.x = seed.
// far = true draws the distant skyline from unit boxes in a MultiMesh.
global uniform float g_wet;
global uniform float g_night;
global uniform float g_shake;
uniform bool far = false;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap_anisotropic;
instance uniform float highlight : instance_index(0) = 0.0;
instance uniform float lit : instance_index(2) = 1.0;
varying vec2 m;
varying float seed;
varying flat float style;
varying vec3 vdir;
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
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 vw = CAMERA_POSITION_WORLD - wp;
	vec3 N = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 T = normalize(cross(vec3(0.0, 1.0, 0.0), N) + vec3(0.00001));
	vdir = vec3(dot(vw, T), vw.y, dot(vw, N));
}

void fragment() {
	vec4 nz = texture(noise_tex, m * 0.11);
	vec4 fine = texture(noise_tex, m * 0.9);
	vec3 wall = pow(COLOR.rgb, vec3(2.2));
	float rough = 0.85, metal = 0.0;
	vec3 emi = vec3(0.0);
	vec3 col = wall * (0.8 + 0.35 * nz.r) * (0.92 + 0.16 * fine.b);
	vec3 nrm = vec3(0.5, 0.5, 1.0);
	float dist = length(VERTEX);
	float det = 1.0 - smoothstep(30.0, 110.0, dist);
	if (top < 0.5 && style > 0.05) {
		bool glass = style > 0.5 && style < 0.7;
		bool brick = style < 0.3;
		vec2 cell = glass ? vec2(1.8, 3.6) : (brick ? vec2(2.7, 3.2) : vec2(3.3, 3.5));
		vec2 id = floor(m / cell);
		vec2 f = fract(m / cell);
		vec2 lo = glass ? vec2(0.035, 0.03) : (brick ? vec2(0.3, 0.26) : vec2(0.14, 0.24));
		vec2 hi = glass ? vec2(0.965, 0.8) : (brick ? vec2(0.7, 0.82) : vec2(0.86, 0.84));
		if (brick) {
			vec2 b = m / vec2(0.24, 0.08); b.x += mod(floor(b.y), 2.0) * 0.5;
			vec2 bf = fract(b);
			float mortar = max(smoothstep(0.93, 0.97, bf.x), smoothstep(0.86, 0.92, bf.y));
			float bv = h21(floor(b));
			col *= mix(1.0, mix(0.72 + 0.5 * bv, 1.5, mortar), det);
			nrm.xy += (vec2(smoothstep(0.85, 1.0, bf.x), smoothstep(0.75, 1.0, bf.y))) * 0.3 * det;
		} else if (!glass) {
			vec2 pf = fract(m / vec2(cell.x, cell.y)); float seam = max(step(0.988, pf.x), step(0.985, pf.y));
			col *= 1.0 - 0.45 * seam * det;
			col *= 1.0 - 0.25 * smoothstep(0.55, 1.0, nz.g) * smoothstep(0.0, 0.3, 1.0 - f.y);
		}
		vec2 fw = fwidth(m / cell) * 0.8;
		vec2 inw = smoothstep(lo - fw, lo + fw, f) * (1.0 - smoothstep(hi - fw, hi + fw, f));
		float win = inw.x * inw.y;
		vec2 e = smoothstep(lo, lo + 0.05, f) * (1.0 - smoothstep(hi - 0.05, hi, f));
		float frame = win * (1.0 - e.x * e.y);
		if (!glass) { float mull = step(abs(f.x - 0.5), 0.012) * win; frame = max(frame, mull); }
		// Parallax room behind the glass.
		vec3 d = -normalize(vdir + vec3(0.0001));
		vec3 rp = vec3(f, 0.0);
		vec3 rd = vec3(d.x / cell.x, d.y / cell.y, max(-d.z * -1.0, 0.05) / 3.6);
		rd.z = max(abs(d.z), 0.05) / 3.6;
		vec3 inv = 1.0 / (rd + vec3(0.00001));
		vec3 tm = max(-rp * inv, (1.0 - rp) * inv);
		float tt = min(tm.x, min(tm.y, tm.z));
		vec3 hit = rp + rd * tt;
		float r = h21(id + seed * 17.0);
		float r2 = h21(id.yx + seed * 7.0 + 3.0);
		vec3 room = mix(vec3(0.75, 0.6, 0.45), vec3(0.5, 0.6, 0.7), r2);
		room *= hit.y > 0.98 ? 1.3 : (hit.y < 0.02 ? 0.35 : 0.75);
		room *= 1.0 - 0.45 * hit.z;
		float furn = step(hit.y, 0.25 + 0.3 * h21(floor(hit.xz * 4.0) + id)) * step(0.7, hit.z);
		room *= 1.0 - 0.6 * furn;
		float on = step(mix(0.93, 0.52, g_night), r) * lit;
		vec3 lamp = mix(vec3(1.0, 0.68, 0.36), vec3(0.75, 0.88, 1.0), step(0.78, r2));
		float curtain = step(0.6, h21(id * 3.1 + seed)) * step(0.35 + r * 0.5, hit.y) ;
		vec3 gl = mix(vec3(0.02, 0.028, 0.035), vec3(0.03, 0.06, 0.07), r2) + room * 0.05 * (1.0 - g_night);
		vec3 inside = mix(room, vec3(0.9, 0.82, 0.7) * 0.8, curtain * 0.7);
		float w = win * (1.0 - frame);
		col = mix(col, gl, w);
		col = mix(col, glass ? vec3(0.12) : wall * 0.35 + 0.05, frame);
		rough = mix(rough, 0.05 + 0.05 * r, w);
		metal = mix(metal, 0.45, w);
		emi = inside * lamp * w * on * mix(0.25, 1.9, g_night) * (0.5 + r2);
		nrm.xy += vec2(r - 0.5, r2 - 0.5) * 0.035 * w + vec2(sin(TIME * 31.0 + m.y * 9.0), cos(TIME * 27.0 + m.x * 9.0)) * g_shake * 0.12 * w;
	}
	ALBEDO = col * (1.0 - 0.25 * g_wet);
	ROUGHNESS = mix(rough, rough * 0.55, g_wet);
	METALLIC = metal;
	EMISSION = emi + vec3(1.0, 0.55, 0.2) * highlight * (0.05 + pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5));
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = 1.0;
}
