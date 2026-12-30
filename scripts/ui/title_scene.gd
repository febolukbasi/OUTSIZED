class_name TitleScene
extends Node3D
## The diorama behind the title: a tiny corner of the city where three residents cannot stop resizing things.
## It obeys the rule of the game: whatever one thing gains, another loses.

const STAGE := [["building", Vector3(5.6, 0, 5.5), 2.6], ["duck", Vector3(2.7, 0, 0.6), 1.5], ["lamp", Vector3(0.7, 0, 3.4), 3.0], ["car", Vector3(4.9, 0, 0.9), 1.0], ["hotdog", Vector3(1.2, 0, 1.6), 0.5],
	["phonebox", Vector3(7.2, 0, 1.4), 1.5], ["tree", Vector3(8.6, 0, 3.6), 2.6], ["donut", Vector3(6.4, 0, -0.8), 0.6], ["hydrant", Vector3(3.6, 0, -1.0), 0.6]]

var cam: Camera3D
var things: Array = []        ## {node, kind, h, to, pop}
var folk: Array[Figure] = []
var bird: Critters.Pigeon
var beam: MeshInstance3D
var ring: MeshInstance3D
var _t := 0.0
var _next := 2.6
var _beam_t := -1.0
var _a := {}
var _b := {}


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/sky.gdshader")
	sm.set_shader_parameter("noise_tex", Mats.noise())
	var sd := Vector3(-0.55, 0.13, 0.8).normalized()
	sm.set_shader_parameter("sun_dir", sd)
	sm.set_shader_parameter("cover", 0.5)
	env.sky = Sky.new()
	env.sky.sky_material = sm
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.92, 0.78, 0.86)
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_light_color = Color(0.98, 0.76, 0.62)
	env.fog_density = 0.011
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	RenderingServer.global_shader_parameter_set("g_night", 0.45)
	var sun := DirectionalLight3D.new()
	sun.look_at_from_position(Vector3(-6, 5.5, -7), Vector3.ZERO)
	sun.light_color = Color(1.0, 0.84, 0.66)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40
	add_child(sun)
	var k := MeshKit.new()
	k.box(Vector3(5, -0.26, 2), Vector3(60, 0.5, 60), Color("7f8794"))
	k.box(Vector3(5, -0.04, 5.4), Vector3(60, 0.16, 7.2), Color("d8ccb6"), Vector2(1, 0), 0.03)
	for i in 14: k.box(Vector3(-14 + i * 2.6, 0.0, -0.1), Vector3(1.3, 0.012, 0.09), Color("f3ead6"))
	_mesh(k, Vector3.ZERO)
	# A skyline of other people's problems.
	k = MeshKit.new()
	var r := RandomNumberGenerator.new()
	r.seed = 12
	for i in 34:
		var h := r.randf_range(2.5, 11.0)
		var c := Color(["d98a6a", "e6d9b8", "8fb8c4", "e3b98c", "c9d3c0", "9aaed0"][i % 6])
		var at := Vector3(-24 + i * 1.9, h * 0.5, r.randf_range(12, 24))
		k.box(at, Vector3(1.7, h, 1.7), c, Vector2(1, 0), 0.05)
		for y in int(h / 0.8):
			for x in 2:
				if r.randf() < 0.5: k.box(at + Vector3(-0.38 + x * 0.76, -h * 0.5 + 0.5 + y * 0.8, -0.86), Vector3(0.34, 0.42, 0.02), Color("ffe2a0"), Vector2(1, 1.8))
	_mesh(k, Vector3.ZERO)
	for s: Array in STAGE:
		_thing(s[0], s[1], s[2])
	for i in 3:
		var f := Figure.new().build(Figure.look_from([4, 21, 33][i]))
		f.add_sizer()
		add_child(f)
		f.position = [Vector3(2.0, 0.04, 2.6), Vector3(6.2, 0, 0.4), Vector3(7.6, 0.04, 2.9)][i]
		f.scale = Vector3.ONE * 0.5
		f.rotation.y = [0.5, 2.4, 1.1][i]
		folk.append(f)
	bird = Critters.Pigeon.new().build(5, "boss")
	add_child(bird)
	beam = MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.035
	cy.bottom_radius = 0.035
	cy.height = 1.0
	cy.radial_segments = 8
	beam.mesh = cy
	beam.material_override = Mats.std(Color("ffb84d"), 0.5, 0, 2.5)
	beam.visible = false
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)
	cam = Camera3D.new()
	cam.fov = 44
	add_child(cam)
	cam.make_current()
	RenderingServer.global_shader_parameter_set("g_wet", 0.0)


func _mesh(k: MeshKit, at: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = k.mesh()
	mi.position = at
	add_child(mi)


func _thing(kind: String, at: Vector3, h: float) -> void:
	var dims := Vector3(1.9, 3.4, 1.9) if kind == "building" else PropDefs.dims_of(kind)
	var n := Node3D.new()
	n.position = at + Vector3.UP * (0.04 if at.z > 1.7 else 0.0)
	n.rotation.y = hash(kind) % 7 * 0.3 if kind != "building" else 0.0
	add_child(n)
	var mi := MeshInstance3D.new()
	if kind == "building":
		dims = Vector3(12, 21, 12)
		mi.mesh = Buildings.build("building", 31, dims)
	else:
		mi.mesh = PropDefs.mesh(kind, 3, dims)
		mi.set_instance_shader_parameter("tint", PropDefs.tint_of(kind, 3))
	mi.position.y = dims.y * 0.5
	n.add_child(mi)
	things.append({"node": n, "kind": kind, "h": h, "to": h, "from": h, "pop": 9.0, "u": 1.0 / dims.y if kind != "hotdog" else 1.0 / dims.z})


func _process(d: float) -> void:
	_t += d
	var sway := Settings.f("motion")
	cam.position = Vector3(4.2 + sin(_t * 0.11) * 0.7 * sway, 1.55 + sin(_t * 0.17) * 0.12 * sway, -7.4)
	cam.look_at(Vector3(3.0, 1.65, 3.0))
	for i in folk.size():
		var busy: bool = _beam_t >= 0.0 and i == int(_a.get("who", -1))
		folk[i].animate(d, 0.0, "walk", _t + i, 0.15 if busy else 0.0, 1.0 if busy else 0.0)
		if i == 2 and not busy and fmod(_t, 11.0) < 3.0:
			folk[i].wave(_t)
	# The pigeon has somewhere to be.
	var a := fmod(_t * 0.42, TAU)
	bird.position = Vector3(4.0 + cos(a) * 8.0, 4.3 + sin(_t * 0.7) * 0.4, 6.0 + sin(a) * 5.0)
	bird.rotation.y = -a + PI
	bird.scale = Vector3.ONE * 1.1
	bird.animate(d, true, 1.0, 0.8)
	for th: Dictionary in things:
		th.pop += d
		var t: float = clampf(th.pop / 0.7, 0.0, 1.0)
		var e := 1.0 - exp(-6.0 * t) * cos(t * 16.0) if t < 1.0 else 1.0
		th.h = lerpf(th.from, th.to, e)
		th.node.scale = Vector3.ONE * th.h * th.u
	_next -= d
	if _next <= 0.0 and _beam_t < 0.0:
		_pick()
	if _beam_t >= 0.0:
		_beam_t += d
		var k := clampf(_beam_t / 0.6, 0.0, 1.0)
		var p: Vector3 = _a.node.position + Vector3.UP * _a.h * 0.5
		var q: Vector3 = _b.node.position + Vector3.UP * _b.h * 0.5
		var v := q - p
		var up := v.normalized()
		var side := up.cross(Vector3.FORWARD).normalized()
		var w := 1.0 + sin(_t * 40.0) * 0.25
		beam.visible = true
		beam.global_transform = Transform3D(Basis(side * w, v * k, side.cross(up) * w), p + v * k * 0.5)
		if _beam_t > 0.75:
			beam.visible = false
			_beam_t = -1.0
			var m: float = _a.to * randf_range(0.35, 0.6)
			for x: Array in [[_a, -m], [_b, m]]:
				x[0].from = x[0].h
				x[0].to += x[1]
				x[0].pop = 0.0
			Sfx.click("whomp_small", -16, randf_range(0.8, 1.1))


## Take from whatever is biggest, more or less, and give to something small.
func _pick() -> void:
	_next = randf_range(3.0, 4.6)
	var s := things.duplicate()
	s.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.to > y.to)
	_a = s[randi() % 3]
	_b = s[s.size() - 1 - randi() % 4]
	var best := 9e9
	for i in folk.size():
		var g := folk[i].position.distance_to(_a.node.position)
		if g < best and g > 0.5:
			best = g
			_a.who = i
	var to: Vector3 = _a.node.position - folk[_a.who].position
	folk[_a.who].rotation.y = atan2(-to.x, -to.z)
	_beam_t = 0.0
	Sfx.click("charge", -24, 1.3)
