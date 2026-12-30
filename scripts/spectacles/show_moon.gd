class_name ShowMoon
extends Show
## The moon comes down for a closer look. Everything gets light. Somebody has written on it.

const AT := Vector3(57, 96, 57)
const BEAM := Vector3(20, 0, 57)     ## West of the statue; Bernard sits to the north.
var moon: Beast
var column: MeshInstance3D
var _hum := 0.0


func begin() -> void:
	length = 260.0
	moon = beast("moon", 0, "The moon", 400, 56000, AT + Vector3(0, 260, 0))
	target = AT + Vector3.UP * 30.0
	status = "The moon is very low, and so is gravity. Ride the moonbeam on the plaza, land on top, and look for the cord."
	if DisplayServer.get_name() != "headless":
		column = MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 5.0
		c.bottom_radius = 5.0
		c.height = 142
		c.cap_top = false
		c.cap_bottom = false
		column.mesh = c
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(0.95, 0.95, 0.8, 0.09)
		column.material_override = m
		column.position = BEAM + Vector3.UP * 71
		add_child(column)


func host_begin() -> void:
	Game.world.sky.force = "clear"
	Game.world.push_env()
	for i in 3:
		var sp := Game.world.props.spawn("cheese", Transform3D(Basis(), AT + Vector3(-3 + i * 1.5, 29.0, -4)), 700)
		data["cheese%d" % i] = sp.id


func tick(d: float) -> void:
	Game.world.grav = lerpf(1.0, 0.3, smoothstep(2.0, 12.0, age()))
	var p := Game.me()
	if p == null or p.zone != "" or not p.is_local:
		return
	var m := (moon.global_position - p.global_position) * Vector3(1, 0, 1)
	if p.global_position.y > moon.global_position.y and m.length() < 40.0 and not p.is_on_floor():
		if m.length() < 24.0:
			var slow := exp(-1.3 * d)
			p.velocity.x *= slow
			p.velocity.z *= slow
		p.velocity += m.normalized() * minf(m.length() * 0.5, 9.0) * d     # It has a little gravity of its own.
	var v := p.global_position - BEAM
	if Vector2(v.x, v.z).length() < 5.4 + p.h() * 0.2 and p.global_position.y < 137.0 and p.mode in [Player.M.WALK, Player.M.GLIDE, Player.M.SLIDE] and age() > 9.0:
		p.velocity.y = lerpf(p.velocity.y, clampf((138.0 - p.global_position.y) * 0.8, 1.5, 16.0 + sqrt(p.sc()) * 2.0), 1.0 - exp(-3.0 * d))
		_hum -= d
		if _hum < 0.0:
			_hum = 0.5
			Sfx.play("sparkle", p.global_position, -18, 0.8 + p.global_position.y * 0.006, 20)


func host_tick(d: float) -> void:
	moon.global_position = moon.global_position.lerp(AT + Vector3.UP * sin(age() * 0.35) * 1.2, 1.0 - exp(-0.55 * d))
	moon.goal = AT
	for p: Player in Game.world.players.all():
		if p.global_position.distance_to(moon.global_position) < 31.0 and p.global_position.y > moon.global_position.y + 22.0:
			if not data.has("walked%d" % p.peer):
				data["walked%d" % p.peer] = true
				p.host_tell("You are standing on the moon. It is warm, like a lamp.")
				Events.emit_event("moonwalk", {"peer": p.peer, "pos": p.global_position, "title": "the moon"})
			if not Collect.found().has("moon"):
				Game.world.collect.give("moon", p)


func on_use(_i: int, p: Player) -> void:
	if p.global_position.y < moon.global_position.y + moon.shown * 0.42 or moon.shown < 20.0:
		p.host_tell("There is a cord on top, where the string is.")
		return
	Events.emit_event("moon_off", {"peer": p.peer, "pos": p.global_position, "title": "the moon"})
	boss.sound.rpc("ui", moon.global_position, 0.5, 300.0)
	boss.say.rpc("The moon", "(Click.)")
	boss.finish(true, "It has a switch. Somebody, somewhere, will have to turn it on again.")


func on_zap(b: Beast) -> void:
	if b.size < 3000:
		boss.finish(true, "The moon fits in a drawer. It still says NIGHT LIGHT.")


func host_end(_won: bool) -> void:
	for p: Player in Game.world.players.all():
		if p.global_position.y > 40.0:
			Game.world.gadgets._bubble.rpc(p.peer)   # Nobody falls a hundred metres for being curious.
	Game.world.sky.force = ""
	Game.world.push_env()


func end() -> void:
	Game.world.grav = 1.0
