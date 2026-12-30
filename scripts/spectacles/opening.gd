class_name Opening
extends Node3D
## The opening. A tram at sunset, a shadow, a pigeon the size of a jet. Then the truth: the pigeon is ordinary.
## The trick: tram, pigeon and camera all scale down together, so on screen only the city changes size.

const K0 := 1.0             ## The tram as it seems: 14 m long.
const K1 := 0.0334          ## The tram as it is: 47 cm.
const RIDE := 7.0
const FLY := 13.0
const DROP := Vector3(50, 9, 33.1)

var player: Player
var cam: Camera3D
var rig: Node3D
var pigeon: Critters.Pigeon
var riders: Array[Figure] = []
var curve := Curve3D.new()
var t := 0.0
var done := false
var _said := {}
var _dir := Vector3.FORWARD


func begin(p: Player) -> void:
	player = p
	p.frozen = true
	p.body.visible = false
	p.set_physics_process(false)
	rig = Node3D.new()
	add_child(rig)
	var head := DisplayServer.get_name() == "headless"
	var tram := MeshInstance3D.new()
	if not head:
		tram.mesh = PropDefs.mesh("tram", 0, PropDefs.dims_of("tram"))
		tram.set_instance_shader_parameter("tint", Color("d9534a"))
	tram.position.y = 1.65
	rig.add_child(tram)
	for i in 6:
		var f := Figure.new()
		f.build(Figure.look_from(60 + i))
		f.position = Vector3(-0.6 if i % 2 else 0.6, 0.62, -4.5 + i * 1.7)
		f.rotation.y = PI * 0.5 * (1 if i % 2 else -1)
		rig.add_child(f)
		riders.append(f)
	pigeon = Critters.Pigeon.new().build(4)
	pigeon.scale = Vector3.ONE * 11.0
	pigeon.position = Vector3(0, 60, 40)
	rig.add_child(pigeon)
	cam = Camera3D.new()
	cam.fov = 62
	cam.near = 0.02
	cam.far = 4000
	add_child(cam)
	cam.make_current()
	for q: Vector3 in [Vector3(7, 0.1, 165), Vector3(7, 22, 120), Vector3(25, 58, 60), Vector3(95, 74, -10), Vector3(150, 62, 30), Vector3(125, 40, 80), Vector3(80, 18, 62), DROP]:
		curve.add_point(q)
	for i in range(1, curve.point_count - 1):
		var tan_ := (curve.get_point_position(i + 1) - curve.get_point_position(i - 1)) * 0.2
		curve.set_point_in(i, -tan_)
		curve.set_point_out(i, tan_)


func _line(k: String, who: String, text: String) -> void:
	if not _said.has(k):
		_said[k] = true
		Events.caption.emit(who, text)


func _process(d: float) -> void:
	if done:
		return
	t += d
	if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("interact") and t > 0.5:
		finish()
		return
	var pos: Vector3
	var k := K0
	var f := clampf((t - RIDE) / FLY, 0.0, 1.0)
	if t < RIDE:
		pos = Vector3(7, 0.1, 235).lerp(Vector3(7, 0.1, 165), t / RIDE)
		_dir = Vector3.FORWARD
	else:
		var s := smoothstep(0.0, 1.0, f) * 0.5 + f * 0.5
		pos = curve.sample_baked(s * curve.get_baked_length(), true)
		var ahead := curve.sample_baked(minf(s + 0.02, 1.0) * curve.get_baked_length(), true)
		if ahead.distance_to(pos) > 0.1:
			_dir = _dir.lerp((ahead - pos).normalized(), 1.0 - exp(-3.0 * d)).normalized()
	# The reveal, in one unbroken move.
	k = exp(lerpf(log(K0), log(K1), smoothstep(0.62, 0.86, f)))
	rig.position = pos
	rig.basis = Basis.looking_at(Vector3(_dir.x, _dir.y * 0.4, _dir.z).normalized()).scaled(Vector3.ONE * k)
	var land := smoothstep(RIDE - 1.9, RIDE - 0.1, t)
	pigeon.position = Vector3(0, 70, 45).lerp(Vector3(0, 2.3, 0.5), land)
	pigeon.animate(d, true, 0.0, lerpf(0.3, 1.0, smoothstep(0.62, 0.86, f)))
	for i in riders.size():
		riders[i].animate(d, 0.0, "sit" if i % 3 else "walk", t + i, -0.3 if t > RIDE - 1.5 else 0.0)
	var a := 0.55 + t * 0.07
	var off := Vector3(sin(a) * 17.0, 4.5 + 5.0 * f, cos(a) * 19.0)
	if t < RIDE:
		off = Vector3(8.5, 2.6 + 0.2 * t, -13.0 + t * 1.6)
	var want := pos + off * k
	var w := 1.0 if t < 0.1 else 1.0 - exp(-(2.2 + 6.0 * smoothstep(0.6, 0.7, f)) * d)
	var rel := (cam.position - pos).lerp(want - pos, w) if t > 0.1 else off
	if t >= RIDE:
		rel = rel.normalized() * minf(rel.length(), off.length() * k * 1.15)
	cam.position = pos + rel
	cam.position.y = maxf(cam.position.y, 0.3)
	cam.look_at(pos + Vector3.UP * 3.0 * k)
	if t > 1.0: _line("a", "Passenger", "Quiet evening.")
	if t > 4.4: _line("b", "Passenger", "Did it just get dark?")
	if t > RIDE - 0.2 and not _said.has("grab"):
		_said["grab"] = true
		Sfx.play("coo", pos, 8, 0.4, 80)
		Sfx.play("boom_step", pos, 4, 0.8, 80)
	if f > 0.08: _line("c", "Driver", "We apologise for the pigeon. It is the size of an aeroplane.")
	if f > 0.45: _line("d", "Passenger", "This is not my stop.")
	if f > 0.72: _line("e", "Driver", "Correction. The pigeon is normal. We are small.")
	if f >= 1.0:
		finish()


func finish() -> void:
	if done:
		return
	done = true
	Game.world.req_opening_done.rpc_id(1)
	player.frozen = false
	player.body.visible = true
	player.set_physics_process(true)
	player.cam.cam.make_current()
	player.yaw = 0.0
	player.pitch = -0.12
	player.cam.snap()
	Game.world.opening = null
	Events.caption.emit("", "Hold SPACE to glide down.")
	Game.world.hud.title_card("OUTSIZED", "You are six centimetres tall. Something took the rest.")
	queue_free()
