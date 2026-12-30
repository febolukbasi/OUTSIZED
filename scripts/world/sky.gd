class_name SkyDome
extends Node3D
## Sun, moon, clouds, fog, rain, puddles and the exposure that ties them together.

const KINDS := ["clear", "haze", "rain", "storm"]

var env: Environment
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var sky_mat: ShaderMaterial
var rain: GPUParticles3D
var motes: GPUParticles3D
var wind_dir := Vector3(1, 0, 0.3)
var weather := "clear"
var wet := 0.0
var rainy := 0.0
var stormy := 0.0
var haze := 0.0
var flash := 0.0
var force := ""             ## Spectacles and tests can pin the weather.
var _head := false


func _ready() -> void:
	_head = DisplayServer.get_name() == "headless"
	env = Environment.new()
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.light_angular_distance = 0.6
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.4
	add_child(sun)
	moon = DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.68, 1.0)
	moon.shadow_enabled = false
	moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(moon)
	if _head:
		return
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	sky_mat.set_shader_parameter("noise_tex", Mats.noise())
	var sk := Sky.new()
	sk.sky_material = sky_mat
	sk.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sk.radiance_size = Sky.RADIANCE_SIZE_128
	env.background_mode = Environment.BG_SKY
	env.sky = sk
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.glow_enabled = true
	env.glow_normalized = false
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.glow_hdr_threshold = 1.1
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.1
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_aerial_perspective = 0.75
	env.fog_sky_affect = 0.0
	_particles()
	quality()
	Settings.changed.connect(quality)


func quality() -> void:
	var q := Settings.q()
	env.volumetric_fog_enabled = q >= 1
	env.volumetric_fog_length = 90.0
	env.volumetric_fog_gi_inject = 0.6
	env.volumetric_fog_anisotropy = 0.55
	env.ssao_enabled = q >= 1
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.2
	env.ssil_enabled = q >= 3
	env.ssr_enabled = q >= 2
	env.ssr_max_steps = 48 if q == 2 else 96
	env.sdfgi_enabled = q >= 2
	env.sdfgi_use_occlusion = q >= 3
	env.sdfgi_cascades = 4 if q == 2 else 6
	env.sdfgi_min_cell_size = 0.35
	env.sdfgi_bounce_feedback = 0.4
	sun.directional_shadow_max_distance = [120.0, 180.0, 260.0, 420.0][q]


func _particles() -> void:
	rain = GPUParticles3D.new()
	rain.amount = 2600
	rain.lifetime = 0.9
	rain.visibility_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(14, 1, 14)
	pm.direction = Vector3(0.12, -1, 0.04)
	pm.spread = 2.0
	pm.initial_velocity_min = 16.0
	pm.initial_velocity_max = 20.0
	pm.particle_flag_align_y = true
	rain.process_material = pm
	var b := BoxMesh.new()
	b.size = Vector3(0.008, 0.5, 0.008)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.75, 0.82, 0.9, 0.22)
	m.metallic = 0.2
	m.roughness = 0.1
	b.material = m
	rain.draw_pass_1 = b
	rain.emitting = false
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)
	# Dust in the light when you are tiny, cloud wisps at shoulder height when you are huge.
	motes = GPUParticles3D.new()
	motes.amount = 160
	motes.lifetime = 7.0
	motes.preprocess = 4.0
	motes.visibility_aabb = AABB(Vector3(-12, -12, -12), Vector3(24, 24, 24))
	var mm := ParticleProcessMaterial.new()
	mm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mm.emission_box_extents = Vector3(7, 4, 7)
	mm.gravity = Vector3.ZERO
	mm.direction = Vector3(1, 0.2, 0.3)
	mm.spread = 180.0
	mm.initial_velocity_min = 0.03
	mm.initial_velocity_max = 0.16
	mm.scale_min = 0.4
	motes.process_material = mm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.035
	var qm := StandardMaterial3D.new()
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.albedo_texture = Fx._puff()
	qm.albedo_color = Color(1, 0.94, 0.82, 0.55)
	q.material = qm
	motes.draw_pass_1 = q
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.emitting = false
	add_child(motes)


## Weather is a pure function of the clock, so every peer sees the same sky.
func forecast(t: float) -> String:
	if force != "":
		return force
	var slot := int(t / 210.0)
	if slot <= int(Game.DAY * 0.735 / 210.0) + 1:
		return "clear"   # The first evening is always golden.
	var r := absi(hash([Game.seed_value, slot])) % 10
	return "clear" if r < 4 else ("haze" if r < 6 else ("rain" if r < 9 else "storm"))


func _process(d: float) -> void:
	weather = forecast(Game.time)
	rainy = move_toward(rainy, {"clear": 0.0, "haze": 0.0, "rain": 0.75, "storm": 1.0}[weather], d * 0.12)
	stormy = move_toward(stormy, 1.0 if weather == "storm" else (0.35 if weather == "rain" else 0.0), d * 0.1)
	haze = move_toward(haze, 1.0 if weather == "haze" else 0.0, d * 0.08)
	wet = move_toward(wet, 1.0 if rainy > 0.3 else 0.0, d * (0.06 if rainy > 0.3 else 0.012))
	var a := (Game.hour() / 24.0 - 0.25) * TAU
	var dir := Vector3(cos(a) * 0.86, sin(a), cos(a) * 0.35 - 0.28).normalized()
	var day := smoothstep(-0.08, 0.22, dir.y)
	var dusk := exp(-pow(dir.y * 5.0 - 0.25, 2.0))
	RenderingServer.global_shader_parameter_set("g_night", 1.0 - smoothstep(-0.02, 0.24, dir.y))
	RenderingServer.global_shader_parameter_set("g_wet", wet)
	sun.look_at_from_position(Vector3.ZERO, -dir, Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT)
	sun.light_energy = maxf(0.0, 2.7 * smoothstep(-0.03, 0.2, dir.y)) * (1.0 - 0.8 * stormy) + flash * 3.0 * Settings.f("flashes")
	sun.light_color = Color(1, 0.95, 0.88).lerp(Color(1.0, 0.55, 0.26), clampf(dusk * 1.2, 0, 1)).lerp(Color(0.8, 0.88, 1), clampf(flash, 0, 1))
	sun.visible = sun.light_energy > 0.01
	moon.look_at_from_position(Vector3.ZERO, Vector3(dir.x, -maxf(-dir.y, 0.25), dir.z))
	moon.light_energy = 0.28 * (1.0 - day) * (1.0 - stormy * 0.6)
	moon.visible = moon.light_energy > 0.01
	flash = maxf(flash - d * 4.0, 0.0)
	if _head:
		return
	var p := Game.me()
	var s := p.sc() if p else 1.0
	var inside := p != null and p.zone != ""
	sky_mat.set_shader_parameter("sun_dir", dir)
	sky_mat.set_shader_parameter("cover", 0.42 + 0.3 * haze)
	sky_mat.set_shader_parameter("storm", stormy)
	env.background_energy_multiplier = lerpf(0.75, 1.0, day)
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = lerpf(1.5, 1.0, day)
	env.tonemap_exposure = lerpf(1.35, 1.0, day)
	var fogc := Color(0.62, 0.7, 0.78).lerp(Color(0.95, 0.6, 0.4), dusk * 0.8) * lerpf(0.05, 1.0, day) * (1.0 - stormy * 0.5)
	env.fog_light_color = fogc
	env.fog_density = (0.00085 + 0.0035 * haze + 0.0022 * rainy) / clampf(s * 0.25, 1.0, 3.0)
	env.fog_height = -2.0
	env.fog_height_density = 0.0
	env.volumetric_fog_density = (0.006 + 0.02 * haze + 0.012 * rainy + 0.008 * dusk + 0.006 * (1.0 - day))
	env.volumetric_fog_albedo = Color(0.9, 0.9, 0.95)
	env.volumetric_fog_emission = fogc * 0.03
	env.volumetric_fog_length = clampf(80.0 * maxf(s, 0.3), 20.0, 400.0)
	if inside:
		Game.world.interiors.light(env, sun, moon)
	else:
		env.background_mode = Environment.BG_SKY
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	var rs := clampf(p.view_scale() if p else 1.0, 0.05, 8.0)
	rain.emitting = rainy > 0.1 and not inside
	rain.amount_ratio = rainy
	rain.global_position = c.global_position + Vector3(0, 8.0 * rs, 0) - c.global_basis.z * Vector3(1, 0, 1) * 5.0 * rs
	rain.scale = Vector3.ONE * rs
	# Rain is loud and slow at ant scale: huge drops, seen one at a time.
	rain.speed_scale = clampf(1.0 / sqrt(rs), 0.4, 1.6)
	motes.emitting = rs < 0.45 or rs > 6.0 or inside
	motes.global_position = c.global_position - c.global_basis.z * 4.0 * rs
	motes.scale = Vector3.ONE * rs * (1.0 if rs < 6.0 else 2.4)
	Sfx.ambient("rain", rainy * 0.5 * (0.15 if inside else 1.0))
	Sfx.ambient("wind", clampf(0.06 + 0.12 * stormy + (c.global_position.y / 220.0) * 0.5, 0, 0.7) * (0.3 if inside else 1.0))
	Sfx.ambient("city", 0.0 if inside else clampf(0.3 - c.global_position.y / 400.0, 0.03, 0.3))
