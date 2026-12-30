class_name Figure
extends Node3D
## A procedurally animated person, 1.8 units tall. Used by players and named residents.

var hips: Node3D
var chest: Node3D
var head: Node3D
var arm := []      ## [left, right] -> [shoulder, elbow]
var leg := []
var glider: MeshInstance3D
var sizer: MeshInstance3D
var phase := 0.0
var _parts: Array[MeshInstance3D] = []
var _shade := true
var _w := {}       ## smoothed pose weights


static func look_from(sd: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = sd * 77 + 3
	return {"skin": Color.from_hsv(r.randf_range(0.05, 0.085), r.randf_range(0.35, 0.62), r.randf_range(0.45, 0.95)),
		"coat": Color.from_hsv(r.randf(), r.randf_range(0.35, 0.6), r.randf_range(0.6, 0.85)),
		"trousers": Color.from_hsv(r.randf(), 0.35, r.randf_range(0.35, 0.6)),
		"hair": Color.from_hsv(0.07, r.randf_range(0.1, 0.6), r.randf_range(0.06, 0.55)),
		"hat": r.randi() % 6, "belly": r.randf_range(0.9, 1.35), "scarf": Color.from_hsv(r.randf(), 0.6, 0.6)}


func build(l: Dictionary) -> Figure:
	var skin: Color = l.skin
	var coat: Color = l.coat
	var tr: Color = l.trousers
	var cm := Vector2(0.88, 0)
	var b: float = l.get("belly", 1.0)
	hips = _node(self, Vector3(0, 0.92, 0))
	chest = _node(hips, Vector3(0, 0.08, 0))
	head = _node(chest, Vector3(0, 0.52, 0))
	var k := MeshKit.new()
	k.loft([[Vector3(0, -0.1, 0), 0.19 * b, 0.13 * b], [Vector3(0, 0.02, 0), 0.18 * b, 0.13 * b]], tr, cm)
	_part(hips, k)
	k = MeshKit.new()
	k.loft([[Vector3(0, -0.22, 0), 0.2 * b, 0.16 * b], [Vector3(0, -0.05, 0), 0.25 * b, 0.2 * b], [Vector3(0, 0.2, 0), 0.24, 0.18], [Vector3(0, 0.4, 0), 0.19, 0.15], [Vector3(0, 0.5, 0), 0.09, 0.08]], coat, cm, 18)
	k.lathe(Vector3(0, -0.2, 0), [Vector2(0.215 * b, -0.025), Vector2(0.225 * b, 0.025)], tr.darkened(0.35), cm, 18)
	for i in 3:
		k.ball(Vector3(0, 0.02 + i * 0.12, -0.19 + i * 0.006 - 0.02 * maxf(b - 1.0, 0.0) * (3 - i) * 2.0), Vector3.ONE * 0.017, coat.lightened(0.5), cm, 8)
	for sx: int in [-1, 1]:
		k.box(Vector3(sx * 0.12, -0.04, -0.185 * b), Vector3(0.09, 0.02, 0.03), coat.darkened(0.25), cm, 0.006)
	k.lathe(Vector3(0, 0.44, 0), [Vector2(0.13, -0.02), Vector2(0.17, 0.03), Vector2(0.12, 0.09)], l.scarf, Vector2(1, 0), 14)
	_part(chest, k)
	k = MeshKit.new()
	k.ball(Vector3(0, 0.17, 0), Vector3(0.185, 0.195, 0.18), skin, cm, 20)
	for sx: int in [-1, 1]:
		# Googly, and never quite looking the same way.
		k.ball(Vector3(sx * 0.072, 0.2, -0.145), Vector3.ONE * (0.058 if sx > 0 else 0.05), Color.WHITE, cm, 14)
		k.ball(Vector3(sx * 0.066, 0.195 + sx * 0.008, -0.193), Vector3.ONE * 0.024, Color(0.03, 0.03, 0.04), cm, 10)
		k.at(Vector3(sx * 0.072, 0.274, -0.155), Vector3(0, 0, sx * -9)).box(Vector3.ZERO, Vector3(0.07, 0.016, 0.03), l.hair, cm, 0.006).home()
		k.ball(Vector3(sx * 0.18, 0.17, 0.0), Vector3(0.025, 0.042, 0.032), skin * 0.95, cm, 8)
	k.ball(Vector3(0, 0.145, -0.185), Vector3(0.026, 0.024, 0.03), skin * 0.93, cm, 10)
	k.box(Vector3(0, 0.095, -0.165), Vector3(0.06, 0.014, 0.02), skin * 0.5, cm, 0.005)
	head.scale = Vector3.ONE * 1.3
	var hc: Color = l.hair
	k.at(Vector3(0, 0.02, 0.0), Vector3.ZERO, Vector3.ONE * 1.0)
	var wear: Dictionary = l.get("wear", {})
	Hats.face(k.home(), wear.get("face", ""))
	if wear.get("hat", "") != "":
		Hats.hat(k, wear.hat)
		k.ball(Vector3(0, 0.2, 0.07), Vector3(0.2, 0.17, 0.15), hc, cm, 14)
	else: match int(l.hat):
		0: k.ball(Vector3(0, 0.27, 0.03), Vector3(0.17, 0.1, 0.165), hc, cm, 14)
		1: k.cyl(Vector3(0, 0.3, 0), 0.27, 0.03, coat * 0.75, cm, 18).cyl(Vector3(0, 0.39, 0), 0.16, 0.17, coat * 0.75, cm, 18, 0.14)
		2: k.ball(Vector3(0, 0.26, 0.01), Vector3(0.185, 0.11, 0.185), l.scarf, cm, 14).box(Vector3(0, 0.26, -0.2), Vector3(0.22, 0.02, 0.15), l.scarf, cm, 0.008)
		3: k.ball(Vector3(0, 0.27, 0.03), Vector3(0.17, 0.1, 0.165), hc, cm, 14).ball(Vector3(0, 0.38, 0.06), Vector3.ONE * 0.075, hc, cm, 10)
		4: k.lathe(Vector3(0, 0.24, 0), [Vector2(0.18, 0), Vector2(0.185, 0.04), Vector2(0.13, 0.15), Vector2(0, 0.2)], l.scarf, cm, 16).ball(Vector3(0, 0.45, 0), Vector3.ONE * 0.05, Color.WHITE, cm, 8)
		5: k.ball(Vector3(0, 0.2, 0.07), Vector3(0.21, 0.2, 0.16), hc, cm, 16)
	k.home()
	_part(head, k)
	for sx: int in [-1, 1]:
		var sh := _node(chest, Vector3(sx * 0.235, 0.41, 0))
		var el := _node(sh, Vector3(0, -0.29, 0))
		k = MeshKit.new()
		k.loft([[Vector3(0, 0.03, 0), 0.055, 0.06], [Vector3(0, -0.05, 0), 0.062, 0.064], [Vector3(0, -0.3, 0), 0.048, 0.05]], coat, cm, 12)
		_part(sh, k)
		k = MeshKit.new()
		k.loft([[Vector3(0, 0.03, 0), 0.047, 0.05], [Vector3(0, -0.21, 0), 0.045, 0.047]], coat, cm, 12)
		k.ball(Vector3(0, -0.265, 0), Vector3.ONE * 0.075, skin, cm, 12)
		_part(el, k)
		arm.append([sh, el])
		var hp := _node(hips, Vector3(sx * 0.1, -0.05, 0))
		var kn := _node(hp, Vector3(0, -0.42, 0))
		k = MeshKit.new()
		k.loft([[Vector3(0, 0.06, 0), 0.085, 0.09], [Vector3(0, -0.12, 0), 0.085, 0.09], [Vector3(0, -0.43, 0), 0.06, 0.065]], tr, cm, 12)
		_part(hp, k)
		k = MeshKit.new()
		k.loft([[Vector3(0, 0.03, 0), 0.06, 0.063], [Vector3(0, -0.12, 0.01), 0.06, 0.066], [Vector3(0, -0.38, 0), 0.048, 0.052]], tr, cm, 12)
		k.box(Vector3(0, -0.41, -0.035), Vector3(0.15, 0.12, 0.29), Color(0.25, 0.18, 0.15), cm, 0.05)
		_part(kn, k)
		leg.append([hp, kn])
	return self


func _node(p: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	p.add_child(n)
	return n


## People far away keep their shape but stop casting shadows, which cost four draws a limb.
func shadows(on: bool) -> void:
	if on == _shade:
		return
	_shade = on
	for mi: MeshInstance3D in _parts:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _part(p: Node3D, k: MeshKit) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mi := MeshInstance3D.new()
	mi.mesh = k.mesh()
	p.add_child(mi)
	_parts.append(mi)


## The Sizer: a brass-and-glass hand device whose core glows with stored size.
func add_sizer() -> void:
	var k := MeshKit.new()
	k.at(Vector3(0, -0.3, -0.06), Vector3(90, 0, 0))
	k.lathe(Vector3.ZERO, [Vector2(0.018, 0.1), Vector2(0.036, 0.08), Vector2(0.036, -0.04), Vector2(0.026, -0.06), Vector2(0.026, -0.13), Vector2(0.05, -0.2), Vector2(0.044, -0.2), Vector2(0.018, -0.13)], Color(0.8, 0.58, 0.25), Vector2(0.22, 1.0), 16)
	k.ball(Vector3(0, -0.1, 0), Vector3(0.024, 0.045, 0.024), Color(1.0, 0.5, 0.15), Vector2(0.1, 3.0), 12)
	k.home()
	_part(arm[1][1], k)
	glider = MeshInstance3D.new()
	if DisplayServer.get_name() != "headless":
		glider.mesh = PropDefs.mesh("umbrella", 1, PropDefs.dims_of("umbrella"))
		glider.set_instance_shader_parameter("tint", Color(0.75, 0.25, 0.12))
	glider.scale = Vector3.ONE * 1.5
	glider.position = Vector3(0.24, 2.35, 0)
	glider.visible = false
	add_child(glider)


func _k(n: String, target: float, d: float, rate := 10.0) -> float:
	_w[n] = lerpf(_w.get(n, 0.0), target, 1.0 - exp(-rate * d))
	return _w[n]


## pose: walk, air, climb, glide, sit, slide, swim, rag, carry, aim. stride is the speed in body lengths per second.
func animate(d: float, stride: float, pose: String, t: float, pitch := 0.0, aim := 0.0, heavy := 0.0) -> void:
	phase += stride * d * 3.3 / (1.0 + stride * 0.09)
	var mv := _k("mv", clampf(stride / 2.2, 0.0, 1.0) if pose in ["walk", "carry"] else 0.0, d)
	var run := _k("run", clampf((stride - 2.2) / 2.5, 0.0, 1.0) if pose == "walk" else 0.0, d)
	var air := _k("air", 1.0 if pose == "air" else 0.0, d)
	var climb := _k("climb", 1.0 if pose == "climb" else 0.0, d)
	var gl := _k("glide", 1.0 if pose == "glide" else 0.0, d)
	var sit := _k("sit", 1.0 if pose == "sit" else 0.0, d)
	var sl := _k("slide", 1.0 if pose == "slide" else 0.0, d)
	var sw := _k("swim", 1.0 if pose == "swim" else 0.0, d)
	var rag := _k("rag", 1.0 if pose == "rag" else 0.0, d, 20.0)
	var carry := _k("carry", 1.0 if pose == "carry" else 0.0, d)
	var am := _k("aim", aim, d, 16.0)
	var s := sin(phase)
	var c := cos(phase)
	if glider:
		glider.visible = gl > 0.3
	hips.position.y = 0.92 + absf(c) * 0.07 * mv * (1.0 + run) - sit * 0.05 - sl * 0.55 + sin(t * 1.6) * 0.004
	hips.rotation = Vector3(-0.1 * run - 0.12 * heavy * mv + sl * 0.95 - sw * 1.2, 0, s * 0.13 * mv)
	chest.rotation = Vector3(-0.08 * run + sin(t * 1.6) * 0.012 - sl * 0.35, -s * 0.28 * mv, sin(phase - 0.7) * 0.15 * mv)
	head.rotation = Vector3(clampf(pitch * 0.7, -0.7, 0.7) + 0.1 * run + sw * 0.8, s * 0.1 * mv, sin(phase - 1.5) * 0.18 * mv)
	for i in 2:
		var g := -1.0 if i == 0 else 1.0
		var ph := s * g
		var swing := (0.55 + 0.45 * run) * mv
		var lx := ph * swing
		var kx := maxf(0.0, -cos(phase + (0.0 if g > 0 else PI)) ) * (0.8 + 0.8 * run) * mv
		var hip := lx + air * (0.5 if i == 0 else -0.15) + climb * (0.7 + 0.45 * sin(t * 9.0 + i * PI)) + sit * 1.45 + sw * 0.35 * sin(t * 8.0 + i * PI) - gl * 0.25 + sl * (0.55 if i == 0 else 0.2)
		var knee := -kx - air * (0.9 if i == 0 else 0.45) - climb * (1.1 + 0.4 * sin(t * 9.0 + i * PI)) - sit * 1.35 - gl * 0.5 - sl * (0.2 if i == 0 else 1.0)
		var az := g * (0.1 + 0.06 * run + 0.55 * air) + rag * g * (1.1 + 0.5 * sin(t * 11.0 + i))
		var ax := -lx * 0.85 + climb * (2.5 + 0.45 * sin(t * 9.0 + (1 - i) * PI)) + sit * 0.75 + carry * 1.25 + sw * (1.6 + 1.2 * sin(t * 4.0)) - sl * 0.5
		var ex := 0.15 + run * 1.25 * mv + climb * 0.5 + sit * 0.3 + carry * 0.35 + air * 0.4
		if i == 1:
			ax = lerpf(ax, 1.5 + pitch, am)
			ax = lerpf(ax, 3.0, gl)
			ex = lerpf(ex, 0.08, maxf(am, gl))
			az = lerpf(az, 0.0, maxf(am, gl))
		(leg[i][0] as Node3D).rotation = Vector3(hip + rag * sin(t * 9.0 + i * 2.0) * 0.8, 0, g * 0.03 + rag * g * 0.4)
		(leg[i][1] as Node3D).rotation.x = knee - rag * 0.6
		(arm[i][0] as Node3D).rotation = Vector3(ax, 0, az)
		(arm[i][1] as Node3D).rotation.x = ex


func wave(t: float) -> void:
	(arm[0][0] as Node3D).rotation = Vector3(0, 0, -2.6 + sin(t * 10.0) * 0.35)
