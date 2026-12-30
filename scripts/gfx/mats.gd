class_name Mats
extends RefCounted
## Shared materials, created once.

static var _m := {}


static func sh(shader_name: String, params := {}) -> ShaderMaterial:
	var key := shader_name + str(params)
	if not _m.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % shader_name)
		if shader_name in ["prop", "facade", "ground", "water"]:
			m.set_shader_parameter("noise_tex", noise())
		for k: String in params:
			m.set_shader_parameter(k, params[k])
		_m[key] = m
	return _m[key]


static func prop() -> ShaderMaterial:
	return sh("prop")


static func noise() -> Texture2D:
	if not _m.has("_noise"):
		_m["_noise"] = load("res://assets/noise.png")
	return _m["_noise"]


static func std(col: Color, rough := 0.7, metal := 0.0, glow := 0.0, alpha := false) -> StandardMaterial3D:
	var key := "std%s%s%s%s" % [col.to_html(), rough, metal, glow]
	if not _m.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = rough
		m.metallic = metal
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = col
			m.emission_energy_multiplier = glow
		if alpha:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_m[key] = m
	return _m[key]
