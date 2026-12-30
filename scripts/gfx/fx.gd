class_name Fx
extends Node3D
## The signature resize effect and all particles. Everything here is pooled and purely cosmetic.

var warps: Array[MeshInstance3D] = []
var streaks: Array[MeshInstance3D] = []
var bursts := {}         ## name -> Array of GPUParticles3D
var _wi := 0
var _si := 0
var _bi := {}
var _head := false


func _ready() -> void:
	_head = DisplayServer.get_name() == "headless"
	if _head:
		return
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 40
	sm.rings = 20
	for i in 6:
		var w := MeshInstance3D.new()
		w.mesh = sm
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/warp.gdshader")
		m.render_priority = 10
		w.material_override = m
		w.visible = false
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(w)
		warps.append(w)
	for i in 24:
		var s := MeshInstance3D.new()
		var q := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 1.0
		cy.bottom_radius = 1.0
		cy.height = 1.0
		cy.radial_segments = 6
		cy.rings = 1
		cy.cap_top = false
		cy.cap_bottom = false
		s.mesh = cy
		q.free()
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/streak.gdshader")
		s.material_override = m
		s.visible = false
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(s)
		streaks.append(s)
	_make("dust", 60, 1.6, Color(0.72, 0.66, 0.58, 0.5), true, 0.0)
	_make("ring", 48, 0.9, Color(0.8, 0.74, 0.66, 0.4), true, 1.0)
	_make("spark", 40, 0.7, Color(1.0, 0.6, 0.2), false, 0.0)
	_make("confetti", 80, 2.6, Color(1, 1, 1), false, 0.0)
	_make("chunk", 28, 1.8, Color(0.5, 0.46, 0.42), false, 0.0)
	_make("splash", 60, 1.1, Color(0.8, 0.9, 0.95, 0.6), true, 0.0)


func _make(n: String, amount: int, life: float, colr: Color, soft: bool, flat: float) -> void:
	var a: Array[GPUParticles3D] = []
	for i in 5:
		var p := GPUParticles3D.new()
		p.amount = amount
		p.lifetime = life
		p.one_shot = true
		p.explosiveness = 0.95
		p.emitting = false
		p.local_coords = true
		p.visibility_aabb = AABB(Vector3.ONE * -8, Vector3.ONE * 16)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0, 1 - flat, 0) if flat < 1 else Vector3.RIGHT
		pm.spread = 80.0 if flat < 1 else 180.0
		pm.flatness = flat
		pm.initial_velocity_min = 0.9
		pm.initial_velocity_max = 2.4 if flat < 1 else 2.6
		pm.damping_min = 1.4 if soft else 0.0
		pm.damping_max = 2.4 if soft else 0.1
		pm.gravity = Vector3(0, 0.15 if soft and n != "splash" else -3.6, 0)
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 0.35
		pm.angle_max = 360.0
		pm.angular_velocity_min = -200.0 if not soft else -30.0
		pm.angular_velocity_max = 200.0 if not soft else 30.0
		pm.scale_min = 0.5
		pm.scale_max = 1.3
		var ct := CurveTexture.new()
		var c := Curve.new()
		c.add_point(Vector2(0, 0.4 if soft else 1.0))
		c.add_point(Vector2(1, 1.0 if soft else 0.0))
		ct.curve = c
		pm.scale_curve = ct
		var g := Gradient.new()
		g.set_color(0, colr)
		g.set_color(1, Color(colr, 0.0) if soft else colr)
		var gt := GradientTexture1D.new()
		gt.gradient = g
		pm.color_ramp = gt
		if n == "confetti":
			pm.gravity = Vector3(0, -1.2, 0)
			pm.initial_velocity_max = 4.0
			var rainbow := Gradient.new()
			rainbow.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
			rainbow.colors = PackedColorArray([Color("d9534a"), Color("f2b84b"), Color("7fb069"), Color("4f86c6"), Color("b57ba6")])
			var rt := GradientTexture1D.new()
			rt.gradient = rainbow
			pm.color_initial_ramp = rt
		p.process_material = pm
		if soft:
			var q := QuadMesh.new()
			q.size = Vector2.ONE * (0.75 if n != "splash" else 0.22)
			var m := StandardMaterial3D.new()
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			m.vertex_color_use_as_albedo = true
			m.albedo_texture = _puff()
			m.proximity_fade_enabled = true
			m.proximity_fade_distance = 0.3
			q.material = m
			p.draw_pass_1 = q
		else:
			var b := BoxMesh.new()
			b.size = Vector3(0.12, 0.05, 0.09) if n == "chunk" else Vector3(0.018, 0.018, 0.11)
			var m := StandardMaterial3D.new()
			m.vertex_color_use_as_albedo = true
			if n == "spark":
				m.emission_enabled = true
				m.emission = colr
				m.emission_energy_multiplier = 6.0
				pm.particle_flag_align_y = true
			b.material = m
			p.draw_pass_1 = b
		add_child(p)
		a.append(p)
	bursts[n] = a
	_bi[n] = 0


static var _pt: Texture2D


static func _puff() -> Texture2D:
	if _pt == null:
		var g := GradientTexture2D.new()
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(0.5, 0.0)
		var gr := Gradient.new()
		gr.set_color(0, Color.WHITE)
		gr.set_color(1, Color(1, 1, 1, 0))
		g.gradient = gr
		_pt = g
	return _pt


func burst(n: String, at: Vector3, size: float) -> void:
	if _head:
		return
	var a: Array = bursts[n]
	var p: GPUParticles3D = a[_bi[n]]
	_bi[n] = (_bi[n] + 1) % a.size()
	p.global_position = at
	p.scale = Vector3.ONE * clampf(size, 0.005, 60.0)
	p.restart()


func shake(amount: float) -> void:
	var p := Game.me()
	if p and p.cam:
		p.cam.trauma = clampf(p.cam.trauma + amount, 0.0, 1.0)


func _near(at: Vector3, big: float) -> float:
	var p := Game.me()
	if p == null:
		return 0.0
	return clampf(1.0 - p.global_position.distance_to(at) / (12.0 * big + 14.0 * p.h()), 0.0, 1.0)


## Phase 1, the held breath: sound drops out, space is sucked inward, light runs between the two objects.
func resize_begin(at: Vector3, src: Vector3, big: float, giving: bool, _by: int) -> void:
	var near := _near(at, big)
	if near > 0.05:
		Sfx.hush(Props.WHOMP + 0.04)
	if _head:
		return
	var w := warps[_wi]
	_wi = (_wi + 1) % warps.size()
	var m := w.material_override as ShaderMaterial
	w.global_position = at
	w.scale = Vector3.ONE * clampf(big * 0.95, 0.03, 60.0)
	w.visible = true
	m.set_shader_parameter("ring", -1.0)
	m.set_shader_parameter("flash", 0.0)
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("power", v), 0.0, 0.75 * Settings.f("motion") + 0.15, Props.WHOMP).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	w.set_meta("tw", tw)
	if at.distance_to(src) > 0.02:
		for i in 4:
			_streak(src, at, giving, big, i)


func _streak(a: Vector3, b: Vector3, giving: bool, big: float, i: int) -> void:
	var s := streaks[_si]
	_si = (_si + 1) % streaks.size()
	var v := b - a
	var up := v.normalized()
	var side := up.cross(Vector3.UP if absf(up.y) < 0.95 else Vector3.RIGHT).normalized()
	var off := (side * cos(i * 1.7) + side.cross(up) * sin(i * 1.7)) * minf(big * 0.12, v.length() * 0.05)
	var r := clampf(minf(big, v.length()) * 0.012, 0.0008, 0.4)
	s.global_transform = Transform3D(Basis(side * r, v + off, side.cross(up) * r), a + (v + off) * 0.5)
	s.visible = true
	var m := s.material_override as ShaderMaterial
	m.set_shader_parameter("dir", -1.0 if giving else 1.0)
	var tw := create_tween()
	tw.tween_method(func(x: float) -> void: m.set_shader_parameter("t", x), 0.0, 1.25, 0.34 + i * 0.03)
	tw.tween_callback(func() -> void: s.visible = false)


## Phase 2, the WHOMP: shock ring, dust, camera kick, low hit pitched by size.
func resize_land(at: Vector3, big: float, dims: Vector3, _grew: bool, quiet := false) -> void:
	var near := _near(at, big)
	var small := big < 0.35
	Sfx.play("whomp_small" if small else "whomp", at, clampf(2.0 + log(maxf(big, 0.05)) * 1.6, -4.0, 9.0), clampf(1.25 / pow(maxf(big, 0.05), 0.16), 0.55, 2.2), 14.0 + big * 5.0, "Sfx")
	var p := Game.me()
	var rel := big / maxf(p.h(), 0.01) if p else 1.0
	shake(near * clampf(0.18 + rel * 0.12, 0.1, 0.75))
	if p and p.cam:
		p.cam.kick += near * clampf(3.0 + rel * 2.0, 0, 11)
	if big > 6.0:
		RenderingServer.global_shader_parameter_set("g_shake", near)
		create_tween().tween_method(func(v: float) -> void: RenderingServer.global_shader_parameter_set("g_shake", v), near, 0.0, 1.4)
	if _head:
		return
	burst("ring", at - Vector3.UP * dims.y / maxf(dims.x, maxf(dims.y, dims.z)) * big * 0.42, big * 0.7)
	burst("dust", at, big * 0.45)
	if not quiet:
		burst("spark", at, big * 0.5)
	var w: MeshInstance3D = null
	for q in warps:
		if q.visible and q.global_position.distance_to(at) < big + 0.2:
			w = q
	if w == null:
		w = warps[_wi]
		_wi = (_wi + 1) % warps.size()
	if w.has_meta("tw") and w.get_meta("tw"):
		(w.get_meta("tw") as Tween).kill()
	w.global_position = at
	w.visible = true
	var m := w.material_override as ShaderMaterial
	var fl := Settings.f("flashes")
	var s0 := clampf(big * 0.95, 0.03, 60.0)
	var tw := create_tween()
	w.set_meta("tw", tw)
	tw.tween_method(func(x: float) -> void:
		m.set_shader_parameter("power", -0.5 * (1.0 - x) * (1.0 - x) * Settings.f("motion"))
		m.set_shader_parameter("ring", x)
		m.set_shader_parameter("flash", maxf(0.0, 0.8 - x * 5.0) * fl)
		w.scale = Vector3.ONE * s0 * (1.0 + x * 1.6), 0.0, 1.0, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void: w.visible = false)


func thud(at: Vector3, big: float, speed: float) -> void:
	Sfx.play("land" if big < 3.0 else "crash", at, clampf(-14.0 + speed, -14, 2), clampf(1.4 / pow(maxf(big, 0.02), 0.3), 0.4, 3.0), 8 + big * 4)
	if speed > 6.0:
		burst("dust", at, big * 0.25)
		if speed > 12.0:
			burst("spark", at, big * 0.3)


func debris(at: Vector3, big: float) -> void:
	Sfx.play("crash", at, 2, clampf(1.2 / pow(big, 0.25), 0.4, 2.0), 20)
	burst("chunk", at, big * 0.9)
	burst("dust", at, big * 0.5)


func stomp(at: Vector3, s: float, _v: Vector3) -> void:
	burst("ring", at, s * 0.55)
	var p := Game.me()
	if p:
		var d := p.global_position.distance_to(at)
		shake(clampf(s * 0.045, 0, 0.5) * clampf(1.0 - d / (s * 22.0), 0, 1))


func splash(at: Vector3, big: float) -> void:
	burst("splash", at, big)
	Sfx.play("splash", at, clampf(-6 + big, -8, 4), clampf(1.3 / pow(maxf(big, 0.02), 0.3), 0.4, 2.5), 12 + big * 4)
