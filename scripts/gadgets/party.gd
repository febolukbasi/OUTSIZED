class_name Party
extends Node3D
## A disco ball, some slow coloured light, and nobody within twenty metres able to stand still.

static var _now: Array[Party] = []
var tall := 1.8
var left := 10.0
var ball: MeshInstance3D
var lights: Array[SpotLight3D] = []
var _beat := 0.0


static func at(p: Vector3) -> bool:
	for x in _now:
		if x.global_position.distance_to(p) < x.reach():
			return true
	return false


func reach() -> float:
	return 14.0 + tall * 4.0


static func pose(f: Figure, t: float) -> void:
	var b := t * TAU
	f.hips.rotation.y = sin(b * 0.5) * 0.5
	f.hips.position.y = 0.86 + absf(sin(b)) * 0.09
	f.chest.rotation.z = sin(b * 0.5) * 0.18
	f.head.rotation.x = absf(sin(b)) * 0.25
	for i in 2:
		(f.arm[i][0] as Node3D).rotation = Vector3(2.5 + sin(b * 0.5 + i * PI) * 0.7, 0, (i * 2 - 1) * 0.35)
		(f.arm[i][1] as Node3D).rotation.x = 0.5
		(f.leg[i][0] as Node3D).rotation.x = 0.25 + sin(b * 0.5 + i * PI) * 0.35
		(f.leg[i][1] as Node3D).rotation.x = -0.4


func _ready() -> void:
	_now.append(self)
	Sfx.play("party", global_position, 0, 1.0, 70)
	if DisplayServer.get_name() == "headless":
		return
	var k := MeshKit.new()
	k.ball(Vector3.ZERO, Vector3.ONE, Color("d8dce6"), Vector2(0.2, 1.05), 16)
	for i in 26:
		var v := Vector3.FORWARD.rotated(Vector3.RIGHT, asin(clampf(-0.95 + i * 0.075, -1, 1))).rotated(Vector3.UP, i * 2.4)
		k.box(v * 0.97, Vector3.ONE * 0.24, [Color("ffd98a"), Color("9ad4e8"), Color("f2a3c0")][i % 3], Vector2(0.2, 1.7), 0.02)
	ball = MeshInstance3D.new()
	ball.mesh = k.mesh()
	add_child(ball)
	for i in 3:
		var s := SpotLight3D.new()
		s.light_color = [Color("ff9a8a"), Color("8ad0ff"), Color("ffe08a")][i]
		s.spot_range = reach() * 1.4
		s.spot_angle = 26
		s.light_energy = 4.0 * lerpf(0.4, 1.0, Settings.f("flashes"))
		s.shadow_enabled = false
		add_child(s)
		lights.append(s)


func _exit_tree() -> void:
	_now.erase(self)
	RenderingServer.global_shader_parameter_set("g_party", Vector4(0, -9999, 0, 0))


func _process(d: float) -> void:
	left -= d
	_beat += d
	Sfx.intensity = maxf(Sfx.intensity, 0.5)
	RenderingServer.global_shader_parameter_set("g_party", Vector4(global_position.x, global_position.y, global_position.z, reach()))
	if left < 6.0 and left + d >= 6.0 or left < 2.0 and left + d >= 2.0:
		Sfx.play("party", global_position, 0, 1.0, 70)
	if ball:
		var up := clampf((10.0 - left) * 2.0, 0.0, 1.0) * clampf(left * 2.0, 0.0, 1.0)
		ball.position.y = tall * (1.2 + up * 1.2)
		ball.scale = Vector3.ONE * tall * 0.24 * maxf(up, 0.01)
		ball.rotation.y += d * 1.6
		for i in 3:
			lights[i].position = ball.position
			lights[i].rotation = Vector3(-0.75 + sin(_beat * 0.9 + i * 2.0) * 0.3, _beat * 0.8 + i * TAU / 3, 0)
	if Net.is_host() and _beat > 0.5:
		_beat -= 0.5
		for n: Prop in Game.world.props.nodes.values():   # Even the furniture taps its feet.
			if not n.freeze and n.global_position.distance_to(global_position) < reach() and n.linear_velocity.length() < 1.5:
				n.sleeping = false
				n.apply_central_impulse(Vector3.UP * 1.7 * n.mass)
	if left <= 0.0:
		queue_free()
