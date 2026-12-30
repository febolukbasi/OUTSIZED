// Soft wrapped light with no highlights: simple shapes, gentle shading.
void light() {
	float l = smoothstep(-0.25, 0.65, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += l * mix(ATTENUATION, 1.0, 0.12 * float(LIGHT_IS_DIRECTIONAL)) * LIGHT_COLOR / PI;
}
