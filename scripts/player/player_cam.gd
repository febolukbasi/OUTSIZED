class_name PlayerCam
extends Node3D
## Third-person camera that sells scale: distance, lens, focus and weight all follow body height.

var player: Player
var cam: Camera3D
var attrs: CameraAttributesPractical
var dist := 4.0
var view_h := 1.8
var trauma := 0.0
var kick := 0.0
var photo := false
var fly := Transform3D()
var fly_fov := 60.0
var focus := 0.0
var roll := 0.0
var over := 0.0               ## Seconds left of the view being upside down.
var _over := 0.0
var override: Camera3D       ## Cutscenes and replays take over by setting this.
var _look := Vector2.ZERO


func _ready() -> void:
	top_level = true
	cam = Camera3D.new()
	cam.fov = Settings.f("fov")
	attrs = CameraAttributesPractical.new()
	cam.attributes = attrs
	add_child(cam)
	cam.make_current()
	view_h = player.h()


func snap() -> void:
	view_h = player.h()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s := Settings.f("sens") * 0.01
		var dy: float = e.relative.y * s * (-1.0 if Settings.data.invert_y else 1.0)
		if photo:
			fly.basis = Basis(Vector3.UP, -e.relative.x * s) * fly.basis * Basis(Vector3.RIGHT, -dy)
			return
		if player.frozen:
			return
		player.yaw -= e.relative.x * s
		player.pitch = clampf(player.pitch - dy, -1.45, 1.35)


func _process(d: float) -> void:
	if photo:
		_photo(d)
		return
	if not player.frozen:
		var ls := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
		if ls.length() > 0.15:
			player.yaw -= ls.x * d * 3.0
			player.pitch = clampf(player.pitch - ls.y * d * 2.2, -1.45, 1.35)
	var motion := Settings.f("motion")
	view_h = lerpf(view_h, player.shown_h, 1.0 - exp(-9.0 * d))
	var want := view_h * 1.95 + 0.5 * minf(view_h, 1.0)
	if player.mode == Player.M.DRIVE and player.ride_id:
		var sp := player.ride()
		if not sp.is_empty():
			want = maxf(want, float(sp.size) / 1000.0 * Zones.mag(player.global_position) * 1.25 + view_h)
	if player.passenger_of != 0:
		var p := Game.world.players.get_player(absi(player.passenger_of))
		if p:
			want = maxf(want, p.h() * 1.6)
	if player.aiming > 0.1:
		want *= 0.72
	var b := Basis.from_euler(Vector3(player.pitch, player.yaw, 0))
	var pivot := player.global_position + Vector3.UP * view_h * (0.95 if player.mode != Player.M.SLIDE else 0.55) + b.x * view_h * 0.26
	var q := PhysicsRayQueryParameters3D.create(pivot, pivot + b.z * want * 1.08, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var free: float = want if hit.is_empty() else maxf(pivot.distance_to(hit.position) * 0.9, view_h * 0.25)
	dist = minf(lerpf(dist, free, 1.0 - exp(-7.0 * d)), free)
	cam.global_transform = Transform3D(b, pivot + b.z * dist)
	# Weight and noise.
	trauma = maxf(trauma - d * 1.5, 0.0)
	var sh := trauma * trauma * Settings.f("shake")
	var t := Time.get_ticks_msec() * 0.001
	cam.rotate_object_local(Vector3.FORWARD, sh * 0.06 * sin(t * 37.0))
	cam.rotate_object_local(Vector3.RIGHT, sh * 0.05 * sin(t * 31.0 + 1.0))
	cam.global_position += Vector3(sin(t * 41.0), sin(t * 47.0), 0) * sh * 0.05 * view_h
	var lateral := player.velocity.dot(b.x) / (12.0 * maxf(player.spd(), 0.1))
	roll = lerpf(roll, clampf(-lateral * 0.035, -0.06, 0.06) * motion, 1.0 - exp(-5.0 * d))
	over = maxf(over - d, 0.0)
	_over = move_toward(_over, 1.0 if over > 0.0 else 0.0, d * 0.7)
	cam.rotate_object_local(Vector3.FORWARD, roll + PI * smoothstep(0.0, 1.0, _over))
	kick = lerpf(kick, 0.0, 1.0 - exp(-6.0 * d))
	var fast := clampf(player.velocity.length() / (26.0 * maxf(player.spd(), 0.1)), 0.0, 1.0)
	cam.fov = clampf(Settings.f("fov") + (fast * 13.0 + kick) * motion, 40, 115)
	cam.near = clampf(view_h * 0.03, 0.002, 0.6)
	cam.far = clampf(view_h * 9000.0, 900.0, 5000.0)
	_lens(d)


func _lens(_d: float) -> void:
	var s := view_h / 1.8
	var small := clampf(-log(s) / log(2.0) / 3.0, 0.0, 1.0) if player.zone == "" else 0.55
	attrs.dof_blur_far_enabled = small > 0.05 and Settings.q() > 0
	attrs.dof_blur_near_enabled = small > 0.3 and Settings.q() > 1
	attrs.dof_blur_far_distance = dist + view_h * lerpf(40.0, 13.0, small)
	attrs.dof_blur_far_transition = view_h * 60.0
	attrs.dof_blur_near_distance = dist * 0.45
	attrs.dof_blur_near_transition = dist * 0.3
	attrs.dof_blur_amount = 0.02 * small


func _photo(d: float) -> void:
	var v := Vector3(Input.get_axis("left", "right"), Input.get_axis("crouch", "jump"), Input.get_axis("fwd", "back"))
	fly.origin += fly.basis * v * d * view_h * (12.0 if Input.is_action_pressed("sprint") else 3.0)
	fly.basis = fly.basis.orthonormalized()
	cam.global_transform = fly
	cam.rotate_object_local(Vector3.FORWARD, roll)
	cam.fov = fly_fov
	if focus > 0.0:
		attrs.dof_blur_far_enabled = true
		attrs.dof_blur_near_enabled = true
		attrs.dof_blur_far_distance = focus * 1.2
		attrs.dof_blur_far_transition = focus * 2.0
		attrs.dof_blur_near_distance = focus * 0.8
		attrs.dof_blur_near_transition = focus * 0.4
		attrs.dof_blur_amount = 0.12
	else:
		attrs.dof_blur_far_enabled = false
		attrs.dof_blur_near_enabled = false


func start_photo() -> void:
	photo = true
	fly = cam.global_transform
	fly_fov = cam.fov
	roll = 0.0


func stop_photo() -> void:
	photo = false
	roll = 0.0
