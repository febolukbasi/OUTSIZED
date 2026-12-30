class_name Beast
extends Node3D
## A huge animal or toy: animated model plus climbable moving bodies. The host moves it; everybody else follows.

var kind := "cat"
var id := 0                    ## Interaction id, so the Sizer and the E key work on it.
var title := ""
var natural := 300             ## True height in mm.
var size := 45000              ## Current height in mm.
var shown := 45.0
var yaw := 0.0
var mode := "walk"
var speed := 0.0
var goal := Vector3.ZERO       ## What it looks at.
var net_pos := Vector3.ZERO
var model: Node3D
var body: AnimatableBody3D
var parts: Array = []          ## [CollisionShape3D, centre, half extents] in units of height


func build(k: String, i: int, t: String, nat: int, mm: int) -> Beast:
	kind = k
	id = i
	title = t
	natural = nat
	size = mm
	shown = mm / 1000.0
	match k:
		"hand": model = Oddities.Hand.new().build()
		"moon": model = Oddities.Moon.new().build()
		"domino": model = ShowDominoes.Piece.new().build(i - 600)
		"founder": model = FounderModel.new().build()
		"gnome": model = Oddities.Gnome.new().build(i)
		_: model = Critters.Cat.new().build() if k == "cat" else Critters.Robot.new().build([Color("d9534a"), Color("4f86c6"), Color("7fb069")][i % 3])
	add_child(model)
	body = AnimatableBody3D.new()
	body.collision_layer = 8
	body.collision_mask = 0
	body.sync_to_physics = false
	body.set_meta("actor", id)
	body.set_meta("title", t)
	add_child(body)
	var bx: Array = [[Vector3(0, 0.58, 0.05), Vector3(0.32, 0.36, 1.0)], [Vector3(0, 0.87, -0.68), Vector3(0.3, 0.27, 0.28)]] if k == "cat" else [[Vector3(0, 0.55, 0), Vector3(0.4, 0.36, 0.3)], [Vector3(0, 0.84, 0), Vector3(0.28, 0.22, 0.22)], [Vector3(-0.1, 0.18, -0.02), Vector3(0.15, 0.36, 0.26)], [Vector3(0.1, 0.18, -0.02), Vector3(0.15, 0.36, 0.26)]]
	if k == "cat":
		for p: Vector3 in [Vector3(-0.1, 0.2, -0.4), Vector3(0.1, 0.2, -0.4), Vector3(-0.1, 0.2, 0.42), Vector3(0.1, 0.2, 0.42)]:
			bx.append([p, Vector3(0.11, 0.42, 0.14)])
	match k:
		"hand": bx = [[Vector3(0, 0, 0.02), Vector3(0.44, 0.19, 0.52)], [Vector3(0, 0.2, 0.6), Vector3(0.3, 0.26, 0.3)], [Vector3(0, 0.7, 0.98), Vector3(0.44, 0.5, 0.44)], [Vector3(0, -0.06, -0.3), Vector3(0.42, 0.14, 0.2)]]
		"moon": bx = [[Vector3.ZERO, Vector3.ONE]]
		"founder": bx = [[Vector3(-0.034, 0.23, 0), Vector3(0.066, 0.38, 0.075)], [Vector3(0.034, 0.23, 0), Vector3(0.066, 0.38, 0.075)],
			[Vector3(-0.034, 0.02, -0.01), Vector3(0.062, 0.045, 0.1)], [Vector3(0.034, 0.02, -0.01), Vector3(0.062, 0.045, 0.1)],
			[Vector3(0, 0.44, 0), Vector3(0.22, 0.16, 0.17)], [Vector3(0, 0.6, 0), Vector3(0.24, 0.18, 0.165)], [Vector3(0, 0.685, 0), Vector3(0.33, 0.035, 0.1)],
			[Vector3(-0.15, 0.55, -0.01), Vector3(0.065, 0.25, 0.07)], [Vector3(0.15, 0.55, -0.01), Vector3(0.065, 0.25, 0.07)],
			[Vector3(0, 0.79, 0), Vector3(0.115, 0.15, 0.115)], [Vector3(0, 0.862, 0), Vector3(0.18, 0.012, 0.18)], [Vector3(0, 0.93, 0), Vector3(0.125, 0.13, 0.125)]]
		"domino": bx = [[Vector3(0, 0.5, 0), Vector3(0.5, 1.0, 0.16)]]
		"gnome": bx = [[Vector3(0, 0.45, 0), Vector3(0.4, 0.9, 0.36)]]
	for q: Array in bx:
		var c := CollisionShape3D.new()
		c.shape = SphereShape3D.new() if k == "moon" else BoxShape3D.new()
		body.add_child(c)
		parts.append([c, q[0], q[1]])
	_fit()
	return self


func _fit() -> void:
	for q: Array in parts:
		(q[0] as CollisionShape3D).position = q[1] * shown
		if kind == "moon": ((q[0] as CollisionShape3D).shape as SphereShape3D).radius = shown * 0.5
		else: ((q[0] as CollisionShape3D).shape as BoxShape3D).size = q[2] * shown


func _process(d: float) -> void:
	var want := size / 1000.0
	if absf(shown - want) > want * 0.001:
		shown = lerpf(shown, want, 1.0 - exp(-7.0 * d))
		_fit()
	model.scale = Vector3.ONE * shown
	if model.has_method("pose"):
		model.call("pose", d, self)
		return
	var rate := clampf(1.6 / sqrt(maxf(shown, 0.1)), 0.12, 2.0)
	var l := goal - global_position - Vector3.UP * shown * 0.85
	var look := Vector2(wrapf(atan2(-l.x, -l.z) - yaw, -PI, PI), atan2(l.y, Vector2(l.x, l.z).length()))
	if kind == "cat":
		(model as Critters.Cat).animate(d, clampf(speed, 0, 1), mode, look, rate)
	else:
		(model as Critters.Robot).animate(d, clampf(speed, 0, 1), mode == "frozen", rate * 1.4)
		if mode == "sit":
			model.rotation.x = lerpf(model.rotation.x, -0.5, d * 2.0)


func _physics_process(d: float) -> void:
	if not Net.is_host():
		var to := net_pos
		global_position = to if global_position.distance_to(to) > shown * 3.0 + 10.0 else global_position.lerp(to, 1.0 - exp(-8.0 * d))
	rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-4.0 * d))
