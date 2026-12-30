shader_type spatial;
// One shader for every prop. COLOR.a masks the tint; UV2 = (roughness, metal) or (roughness, 1 + glow).
global uniform float g_wet;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap_anisotropic;
instance uniform vec4 tint : source_color, instance_index(1) = vec4(0.0);
instance uniform float highlight : instance_index(0) = 0.0;
varying vec4 v_tint;
varying vec3 v_obj;
varying vec3 v_n;
varying float v_up;

void vertex() {
	v_tint = INSTANCE_CUSTOM.a > 0.01 ? INSTANCE_CUSTOM : tint;
	v_obj = VERTEX;
	v_n = NORMAL;
	v_up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).y / max(length(MODEL_MATRIX[1].xyz), 0.0001);
}

void fragment() {
	vec3 w = abs(v_n); w /= (w.x + w.y + w.z);
	vec4 nz = texture(noise_tex, v_obj.zy * 0.7) * w.x + texture(noise_tex, v_obj.xz * 0.7) * w.y + texture(noise_tex, v_obj.xy * 0.7) * w.z;
	vec3 a = pow(COLOR.rgb, vec3(2.2));
	if (v_tint.a > 0.01) a = mix(a, v_tint.rgb * (0.4 + a), COLOR.a < 0.5 ? 1.0 : 0.0);
	float grime = smoothstep(0.35, 0.9, nz.r) * 0.22;
	ALBEDO = a * (1.0 - grime) * (0.94 + 0.12 * nz.b);
	float glow = max(UV2.y - 1.0, 0.0);
	METALLIC = UV2.y > 1.0 ? 0.0 : UV2.y;
	float wetness = g_wet * smoothstep(-0.1, 0.7, v_up);
	ROUGHNESS = mix(clamp(UV2.x + (nz.g - 0.5) * 0.25, 0.04, 1.0), 0.12, wetness * 0.8);
	ALBEDO *= 1.0 - 0.3 * wetness;
	EMISSION = a * glow * 3.0;
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION += vec3(1.0, 0.55, 0.2) * highlight * (0.06 + fr * 1.6);
}
