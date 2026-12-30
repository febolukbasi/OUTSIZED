class_name CamTools
extends CanvasLayer
## Photo mode (P) and instant replay with slow motion (O).

const KEEP := 8.0            ## Seconds remembered.
const RATE := 20.0
const SPEED := 0.4

var info: Label
var frames: Array = []       ## {t, players: {peer: [xf, h, pose, stride]}, props: {id: [xf, spec]}}
var ghosts := {}
var playing := -1.0
var cam: Camera3D
var _acc := 0.0
var _hidden: Array = []
var _root: Node3D
var _focus := false


func _ready() -> void:
	layer = 6
	info = Hud.label(18)
	info.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 24)
	info.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(info)
	info.visible = false


func _unhandled_input(e: InputEvent) -> void:
	var p := Game.me()
	if p == null or Game.world.opening:
		return
	if e.is_action_pressed("photo") and playing < 0.0 and (p.cam.photo or not p.frozen):
		_photo(not p.cam.photo)
	elif e.is_action_pressed("replay") and not p.cam.photo:
		if playing >= 0.0: stop()
		elif not p.frozen: play()
	elif p.cam.photo and e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: p.cam.fly_fov = maxf(p.cam.fly_fov - 3, 12)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: p.cam.fly_fov = minf(p.cam.fly_fov + 3, 110)
		elif e.button_index == MOUSE_BUTTON_LEFT: snap()
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			_focus = not _focus
			var a := p.cam.fly.origin
			var hit := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, a - p.cam.fly.basis.z * 400.0))
			p.cam.focus = a.distance_to(hit.position) if _focus and not hit.is_empty() else 0.0
		get_viewport().set_input_as_handled()
	elif (p.cam.photo or playing >= 0.0) and e.is_action_pressed("menu"):
		if p.cam.photo: _photo(false)
		else: stop()
		get_viewport().set_input_as_handled()


func _photo(on: bool) -> void:
	var p := Game.me()
	if on: p.cam.start_photo()
	else: p.cam.stop_photo()
	p.frozen = on
	p.cam.focus = 0.0
	_focus = false
	Game.world.hud.hidden = on
	info.visible = on
	info.text = "Photo mode     Move: WASD, Space, Ctrl     Lens: wheel     Focus: right click     Take: left click     [P] Leave"


func snap() -> String:
	info.visible = false
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://photos")
	var path := "user://photos/outsized_%s.png" % Time.get_datetime_string_from_system().replace(":", "-")
	get_viewport().get_texture().get_image().save_png(path)
	info.visible = true
	info.text = "Saved to " + ProjectSettings.globalize_path(path)
	Sfx.click("ping", -4, 1.5)
	return path


# --- Replay --------------------------------------------------------------------------------------

func _physics_process(d: float) -> void:
	if playing >= 0.0 or not Game.world.started or Game.me() == null:
		return
	_acc += d
	if _acc < 1.0 / RATE:
		return
	_acc = 0.0
	var me := Game.me()
	var f := {"t": Game.time, "players": {}, "props": {}}
	for p: Player in Game.world.players.all():
		var pose: String = Player.POSE[p.mode]
		if pose == "walk" and p.air_t > 0.15: pose = "air"
		f.players[p.peer] = [p.body.global_transform.orthonormalized(), p.shown_h, pose, Vector2(p.velocity.x, p.velocity.z).length() / maxf(p.shown_h, 0.001), p.ride_id]
		if p.ride_id and p.ride_vis:
			f.props[p.ride_id] = [p.ride_vis.global_transform.orthonormalized() * Transform3D(Basis(), Vector3.UP * p.ride_vis.global_basis.get_scale().y * p.ride().get("dims", Vector3.ZERO).y * 0.5), p.ride()]
	var n := 0
	for id: int in Game.world.props.nodes:
		var q: Prop = Game.world.props.nodes[id]
		if n < 90 and q.global_position.distance_to(me.global_position) < me.h() * 30.0 + 20.0 and not PropDefs.is_building(q.spec.kind):
			f.props[id] = [q.global_transform, q.spec]
			n += 1
	frames.append(f)
	while frames.size() > int(KEEP * RATE):
		frames.pop_front()


func play() -> void:
	if frames.size() < 20:
		return
	playing = 0.0
	Game.me().frozen = true
	Game.world.hud.hidden = true
	info.visible = true
	info.text = "Replay, slow motion     [O] Back to now"
	_root = Node3D.new()
	Game.world.add_child(_root)
	cam = Camera3D.new()
	cam.fov = 58
	_root.add_child(cam)
	cam.make_current()
	for p: Player in Game.world.players.all():
		_hidden.append(p)
		var g := Figure.new().build(Player.look_for(p.peer))
		_root.add_child(g)
		ghosts["p%d" % p.peer] = g
	for f: Dictionary in frames:
		for id: int in f.props:
			if not ghosts.has(id):
				var sp: Dictionary = f.props[id][1]
				if sp.is_empty():
					continue
				var h := Node3D.new()
				var mi := MeshInstance3D.new()
				if DisplayServer.get_name() != "headless":
					mi.mesh = PropDefs.mesh(sp.kind, sp.v, sp.dims)
					mi.set_instance_shader_parameter("tint", PropDefs.tint_of(sp.kind, sp.v))
				h.add_child(mi)
				VehicleKit.dress(h, sp)
				_root.add_child(h)
				ghosts[id] = h
				var node := Game.world.props.node(id)
				if node: _hidden.append(node)
	for n: Node3D in _hidden:
		n.visible = false
	Sfx.click("whomp_small", -8, 0.6)


func stop() -> void:
	playing = -1.0
	for n: Variant in _hidden:
		if is_instance_valid(n): (n as Node3D).visible = true
	_hidden.clear()
	ghosts.clear()
	_root.queue_free()
	info.visible = false
	Game.world.hud.hidden = false
	var p := Game.me()
	if p:
		p.frozen = false
		p.cam.cam.make_current()
	frames.clear()


func _process(d: float) -> void:
	if playing < 0.0:
		return
	playing += d * SPEED * RATE
	var i := int(playing)
	if i >= frames.size() - 1:
		stop()
		return
	var a: Dictionary = frames[i]
	var b: Dictionary = frames[i + 1]
	var k := playing - i
	for key: Variant in ghosts:
		var g: Node3D = ghosts[key]
		if key is String:
			var peer := int(key.substr(1))
			g.visible = a.players.has(peer) and b.players.has(peer)
			if g.visible:
				var x: Array = a.players[peer]
				var y: Array = b.players[peer]
				g.global_transform = (x[0] as Transform3D).interpolate_with(y[0], k)
				g.scale = Vector3.ONE * lerpf(x[1], y[1], k) / 1.8
				(g as Figure).animate(d * SPEED, x[3], x[2], a.t + k / RATE)
		else:
			g.visible = a.props.has(key) and b.props.has(key)
			if g.visible:
				var x: Array = a.props[key]
				var y: Array = b.props[key]
				g.global_transform = (x[0] as Transform3D).interpolate_with(y[0], k)
				g.scale = Vector3.ONE * lerpf(PropDefs.scale_of(x[1]), PropDefs.scale_of(y[1]), k) * Zones.mag(g.global_position)
	var me := Net.me()
	if a.players.has(me):
		var c: Vector3 = (a.players[me][0] as Transform3D).origin.lerp((b.players[me][0] as Transform3D).origin, k)
		var s: float = maxf(a.players[me][1], 0.05)
		var ang := playing * 0.012 + 0.7
		cam.global_position = cam.global_position.lerp(c + Vector3(sin(ang) * 3.4, 1.5, cos(ang) * 3.4) * s, 1.0 if playing < 1.0 else 1.0 - exp(-3.0 * d))
		cam.near = clampf(s * 0.03, 0.002, 0.5)
		cam.look_at(c + Vector3.UP * s * 0.55)
