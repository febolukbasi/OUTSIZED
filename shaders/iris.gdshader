shader_type canvas_item;
// Loading wall with a round hole that opens onto the city.
uniform float hole = 0.0;
uniform float aspect = 1.78;
void fragment() {
	vec2 p = (UV - 0.5) * vec2(aspect, 1.0);
	float d = length(p);
	vec3 a = vec3(0.23, 0.165, 0.29), b = vec3(0.27, 0.195, 0.335);
	vec2 g = (UV * vec2(aspect, 1.0) + vec2(TIME * 0.012, TIME * 0.008)) * 9.0;
	float dotp = smoothstep(0.17, 0.15, length(fract(g) - 0.5));
	vec3 c = mix(a, b, dotp);
	c = mix(c, vec3(0.957, 0.482, 0.247), smoothstep(0.03, 0.026, abs(d - hole * 1.05 - 0.02)) * step(0.001, hole));
	COLOR = vec4(c, step(hole * 1.05, d));
}
