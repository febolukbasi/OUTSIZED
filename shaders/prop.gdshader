shader_type spatial;
// One flat-colour shader for every prop. COLOR.a masks the tint; UV2.y above 1 means it glows.
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
instance uniform vec4 tint : source_color, instance_index(1) = vec4(0.0);
instance uniform float highlight : instance_index(0) = 0.0;
varying vec4 v_tint;
void vertex() { v_tint = INSTANCE_CUSTOM.a > 0.01 ? INSTANCE_CUSTOM : tint; }
void fragment() {
	vec3 a = pow(COLOR.rgb, vec3(1.7));
	if (v_tint.a > 0.01 && COLOR.a < 0.5) a = pow(v_tint.rgb, vec3(0.8)) * (0.25 + 0.75 * a);
	a = mix(vec3(dot(a, vec3(0.3, 0.6, 0.1))), a, 1.12);
	ALBEDO = min(a, vec3(0.78));
	ROUGHNESS = 1.0;
	EMISSION = a * clamp(UV2.y - 1.0, 0.0, 1.2) * 0.8;
	EMISSION += vec3(1.0, 0.6, 0.25) * highlight * (0.08 + 0.7 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0));
}
