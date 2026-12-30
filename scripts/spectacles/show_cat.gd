class_name ShowCat
extends Show
## A cat the size of a tower hunts a red dot. Players hold the dot. Lead it to the sunny patch in the park, or shrink it.

const SUN := Vector3(357, 0, 257)
var cat: Beast
var state := "walk"
var timer := 0.0
var from := Vector3.ZERO
var to := Vector3.ZERO
var mark: MeshInstance3D


func begin() -> void:
	length = 330.0
	cat = beast("cat", 0, "Biscuit, a cat", 300, 45000, Vector3(207, 0, 7))
	target = SUN
	status = "Lead Biscuit to the sunny patch in the park with a laser pointer (G). Or shrink her."
	if DisplayServer.get_name() != "headless":
		mark = MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 26
		c.bottom_radius = 26
		c.height = 160
		c.cap_top = false
		c.cap_bottom = false
		mark.mesh = c
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(1, 0.85, 0.45, 0.16)
		mark.material_override = m
		mark.position = SUN + Vector3.UP * 80
		add_child(mark)


func host_begin() -> void:
	for p: Player in Game.world.players.all():
		Gadgets.grant(p, "laser")
		p.host_tell("Everybody has been issued a laser pointer. Select it in your bag.")


func host_tick(d: float) -> void:
	var g := Game.world.gadgets
	var dot := g.dot
	timer -= d
	var pace := 5.0 * sqrt(cat.shown)
	if cat.global_position.distance_to(SUN) < 45.0 and state == "walk":
		boss.finish(true, "Biscuit found the sun and fell asleep.")
		return
	match state:
		"walk":
			var goal := dot
			if dot == Vector3.INF:
				var p := nearest(cat.global_position)
				goal = p.city_pos() if p else cat.global_position
				pace *= 0.45
				if p and goal.distance_to(cat.global_position) < cat.shown * 1.4: pace = 0.0
			cat.goal = goal
			var was := cat.global_position
			var next := was.move_toward(Vector3(goal.x, 0, goal.z), pace * d) if _open(goal) and was.distance_to(goal) < (130.0 if _open(was) else 75.0) else street_step(was, goal, pace * d)
			cat.global_position = Vector3(next.x, maxf(was.y - 40.0 * d, 0.0), next.z)
			var v := cat.global_position - was
			cat.speed = Vector2(v.x, v.z).length() / maxf(d, 0.001) / (3.0 * sqrt(cat.shown))
			if Vector2(v.x, v.z).length() > 0.001: cat.yaw = atan2(-v.x, -v.z)
			cat.mode = "walk"
			_feet(d)
			if dot != Vector3.INF and was.distance_to(dot) < cat.shown * 2.6 and was.distance_to(dot) > cat.shown * 0.5 and timer < 0.0:
				state = "crouch"
				timer = 1.5
				boss.sound.rpc("meow", was + Vector3.UP * cat.shown, clampf(1.6 / pow(cat.shown, 0.35), 0.35, 1.5), 160.0)
		"crouch":
			cat.mode = "crouch"
			cat.speed = 0.0
			if dot != Vector3.INF:
				cat.goal = dot
				cat.yaw = lerp_angle(cat.yaw, atan2(-(dot.x - cat.global_position.x), -(dot.z - cat.global_position.z)), 1.0 - exp(-4.0 * d))
			if timer < 0.0:
				from = cat.global_position
				to = _landing(cat.goal)
				state = "pounce"
				timer = 1.1
		"pounce":
			var f := clampf(1.0 - timer / 1.1, 0, 1)
			cat.mode = "pounce"
			cat.global_position = from.lerp(to, f) + Vector3.UP * sin(f * PI) * maxf(cat.shown * 0.9, from.distance_to(to) * 0.4)
			if f >= 1.0:
				cat.global_position = to
				slam(to, cat.shown * 0.7, 6.0 * sqrt(sqrt(cat.shown)))
				Events.emit_event("pounce", {"peer": g.dot_by, "pos": to, "title": "cat"})
				state = "walk"
				timer = 2.2


var _step := 0.0


func _feet(d: float) -> void:
	_step += d * cat.speed
	if _step > 0.9:
		_step = 0.0
		boss.sound.rpc("boom_step", cat.global_position, 1.1 / pow(maxf(cat.shown, 0.3), 0.12), cat.shown * 4.0)
		Game.world.props.disturb(AABB(cat.global_position - Vector3(8, 1, 8), Vector3(16, 9, 16)), Vector3.UP * 3.0)


func _open(p: Vector3) -> bool:
	var c := CityGen.chunk_of(p)
	return c == CityGen.PLAZA or c in CityGen.PARKS


func _landing(p: Vector3) -> Vector3:
	return Vector3(p.x, 0, p.z) if _open(p) else road(p)


func on_zap(b: Beast) -> void:
	if b.size < 2000:
		boss.finish(true, "Biscuit is cat-sized again, and furious.")


func on_use(_i: int, p: Player) -> void:
	p.host_tell("Biscuit permits one (1) stroke.")
	boss.sound.rpc("meow", cat.global_position, 0.5, 120.0)
