class_name Player
extends CharacterBody3D
## A person of any size. The owning peer simulates movement; the host owns size, tank and possessions.
## This body is never scaled: the capsule, camera, speed and reach are recomputed from height.

const NORMAL := 1800
const MIN_MM := 60
const MAX_MM := 60000
const G := 15.0

enum M { WALK, SLIDE, CLIMB, GLIDE, RAG, DRIVE, SWIM, RIDER }
const POSE := ["walk", "slide", "climb", "glide", "rag", "sit", "swim", "sit"]

var peer := 1
var is_local := false
# Host-owned, replicated through _vitals.
var size_mm := NORMAL
var tank_mm := 0
var cap_mm := 40000
var gadgets: Array = []
var gadget := ""
var coins := 0
# Shared movement state.
var mode := M.WALK
var yaw := 0.0
var pitch := -0.12
var ride_id := 0
var carry_id := 0
var passenger_of := 0           ## Peer id of the driver or carrier; negative means in their pocket.
var grapple := Vector3.INF
var aiming := 0.0
var emote := ""
var emote_t := 0.0
var shown_h := 1.8
var fig: Figure
var body: Node3D
var ride_vis: Node3D
var col: CollisionShape3D
var label: Label3D
var rope: MeshInstance3D
var cam: PlayerCam
var frozen := false             ## Cutscenes, menus, photo mode.
var zone := ""
var last_door := Vector3(40, 1, 40)  ## City position to return to from an interior.
var bounce := 0.0
var _plat: Node3D               ## Moving thing underfoot: a bus, a tram, a cat.
var _plat_xf := Transform3D()
var _plat_v := Vector3.ZERO
var bubble := 0.0               ## Seconds of floating left.
var air_jump := false
var bird: Critters.Pigeon
var air_t := 0.0
var step_acc := 0.0
var spin := Vector3.ZERO
var rag_t := 0.0
var steer := 0.0
var speed_now := 0.0
var net_pos := Vector3.ZERO
var net_vel := Vector3.ZERO
var net_yaw := 0.0
var _send := 0.0
var _dressed := ""
var _grow := -1.0
var _grow_from := 1.8
var _coyote := 0.0
var _jumpbuf := 0.0
var _climb_cd := 0.0
var _flap := 0.0
var _last_ok := Vector3.ZERO
var _last_t := 0.0
var _rider_off := Vector3.ZERO
var flow: Flow                  ## Only for the local player.
var slamming := false
var _slam_y := 0.0
var _slam_t := -9.0             ## Seconds since a slam landed; negative long ago.
var flip := -1.0                ## 0..1 through a somersault, or -1.
var flips := 0
var sq := 0.0                   ## Squash (+) and stretch (-), a spring.
var _sqv := 0.0
var _swooped := false
var _yaw_shown := 0.0


func setup(id: int) -> void:
	peer = id
	name = str(id)
	is_local = id == Net.me()
	collision_layer = 4
	collision_mask = 1 | 2 | 8
	floor_max_angle = deg_to_rad(50)
	platform_floor_layers = 2 | 1
	platform_on_leave = CharacterBody3D.PLATFORM_ON_LEAVE_DO_NOTHING
	col = CollisionShape3D.new()
	add_child(col)
	body = Node3D.new()
	add_child(body)
	fig = Figure.new()
	body.add_child(fig)
	fig.build(look_for(id))
	_dressed = str(look_for(id))
	Net.roster_changed.connect(redress)
	fig.add_sizer()
	label = Label3D.new()
	label.text = Net.name_of(id)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.fixed_size = true
	label.pixel_size = 0.0011
	label.font_size = 30
	label.outline_size = 8
	label.visible = not is_local
	add_child(label)
	rope = MeshInstance3D.new()
	rope.top_level = true
	var cy := CylinderMesh.new()
	cy.top_radius = 0.5
	cy.bottom_radius = 0.5
	cy.height = 1.0
	cy.radial_segments = 6
	rope.mesh = cy
	rope.material_override = Mats.std(Color(1.0, 0.7, 0.3), 0.4, 0.0, 1.5)
	rope.visible = false
	add_child(rope)
	_resize_body()
	if is_local:
		cam = PlayerCam.new()
		cam.player = self
		add_child(cam)
		flow = Flow.new()
		flow.player = self
		add_child(flow)


## Height in simulated metres (interiors are magnified).
func h() -> float:
	return size_mm / 1000.0 * Zones.mag(position)


func sc() -> float:
	return h() / 1.8


func reach() -> float:
	return 22.0 * pow(sc(), 0.6)


func spd() -> float:
	return pow(sc(), 0.55)


func eye() -> Vector3:
	return global_position + Vector3.UP * h() * 0.92


## Where this player is in the city, even while inside a fridge.
func city_pos() -> Vector3:
	return last_door if global_position.y < Zones.DEPTH + 300.0 else global_position


func forward() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


func look() -> Vector3:
	return Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3.FORWARD


func ride() -> Dictionary:
	return Game.world.props.spec(ride_id) if ride_id else {}


# --- Size ---------------------------------------------------------------------

func _resize_body() -> void:
	var sh: Shape3D
	var hh := h()
	safe_margin = clampf(0.004 * hh, 0.0004, 0.08)
	if mode == M.DRIVE and ride_id:
		var sp := ride()
		var e: Vector3 = sp.dims * PropDefs.scale_of(sp) * Zones.mag(position)
		if sp.kind == "stickyball":
			sh = SphereShape3D.new()
			sh.radius = e.y * 0.45
		else:
			sh = BoxShape3D.new()
			sh.size = Vector3(e.x, maxf(e.y, 0.02), e.z) * 0.9
		col.position = Vector3.UP * (e.y * 0.5 + e.y * 0.06)
	else:
		sh = CapsuleShape3D.new()
		var low := 0.55 if mode in [M.SLIDE, M.RAG] else 1.0
		sh.radius = hh * 0.17
		sh.height = maxf(hh * low, hh * 0.35)
		col.position = Vector3.UP * sh.height * 0.5
	col.shape = sh
	floor_snap_length = 0.12 * hh
	# Giants wade through street furniture instead of tripping on it.
	collision_mask = 1 | 8 | (2 if sc() < 6.0 else 0)


## Host: move size between this player and their tank.
func host_tank(delta: int) -> void:
	tank_mm += delta
	host_sync()


func host_sync() -> void:
	_vitals.rpc(size_mm, tank_mm, cap_mm, gadgets, coins)


@rpc("authority", "call_local", "reliable")
func _vitals(sz: int, tank: int, cap: int, g: Array, money: int) -> void:
	tank_mm = tank
	cap_mm = cap
	gadgets = g
	coins = money
	if gadget == "" and not g.is_empty():
		gadget = g[0]
	if sz != size_mm:
		size_mm = sz
		if _grow < 0.0:
			_resize_body()
			shown_h = h()


func host_tell(t: String) -> void:
	_tell.rpc_id(peer, t)


@rpc("authority", "call_local", "reliable")
func _tell(t: String) -> void:
	Events.say(t)
	Sfx.click("deny", -14)


## Host: change this player's size by moving size to or from `bank` (a player whose tank pays or receives).
func host_resize(target: int, bank: Player) -> void:
	target = clampi(target, MIN_MM if Zones.at(global_position) != "shelf" else 12000, MAX_MM)
	if target > size_mm:
		target = mini(target, size_mm + bank.tank_mm)
		target = _headroom(target)
	else:
		target = maxi(target, size_mm - (bank.cap_mm - bank.tank_mm))
	if absi(target - size_mm) < 1:
		bank.host_tell("The Sizer is empty." if bank.tank_mm <= 0 else ("The Sizer is full." if bank.tank_mm >= bank.cap_mm else "No room to grow there."))
		return
	var before := size_mm
	size_mm = target
	bank.tank_mm += before - target
	_grow_fx.rpc(before, target, bank.global_position + Vector3.UP * bank.h() * 0.6, bank.peer)
	host_sync()
	if bank != self:
		bank.host_sync()
	Events.emit_event("grow" if target > before else "shrink", {"peer": peer, "by": bank.peer, "from": before, "to": target, "pos": global_position})


func _headroom(target: int) -> int:
	var sh := CapsuleShape3D.new()
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sh
	q.collision_mask = 1
	q.exclude = [get_rid()]
	var m := Zones.mag(position)
	for i in 14:
		var hh := target / 1000.0 * m
		sh.radius = hh * 0.15
		sh.height = hh * 0.8
		q.transform = Transform3D(Basis(), global_position + Vector3.UP * hh * 0.57)
		var blocked := false
		for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 10):
			var id := Game.world.city.id_from_shape(hit.collider, hit.shape)
			if id == 0 or PropDefs.is_building(Game.world.props.spec(id).kind):
				blocked = true
		if not blocked:
			return target
		target = maxi(size_mm, int(lerpf(target, size_mm, 0.3)))
	return size_mm


@rpc("authority", "call_local", "reliable")
func _grow_fx(before: int, after: int, src: Vector3, by: int) -> void:
	var m := Zones.mag(position)
	_grow_from = before / 1000.0 * m
	shown_h = _grow_from
	_grow = 0.0
	Game.world.fx.resize_begin(global_position + Vector3.UP * _grow_from * 0.5, src, maxi(before, after) / 1000.0 * m, after > before, by)
	await get_tree().create_timer(Props.WHOMP, false).timeout
	size_mm = after
	_resize_body()
	Game.world.fx.resize_land(global_position + Vector3.UP * h() * 0.5, maxi(before, after) / 1000.0 * m, Vector3(0.35, 1, 0.35), after > before)
	Events.resized.emit({"id": 0, "from": before, "to": after, "pos": global_position, "peer": peer})
	if is_local and after > before:
		velocity.y = maxf(velocity.y, 2.0 * sqrt(sc()))


# --- Simulation ------------------------------------------------------------------

func _physics_process(d: float) -> void:
	if not Game.world.started:
		return
	if passenger_of != 0:
		_ride_along(d)
	elif is_local:
		_simulate(d)
	else:
		net_pos += net_vel * d
		var w := 1.0 - exp(-16.0 * d)
		global_position = net_pos if global_position.distance_to(net_pos) > 12.0 * maxf(1.0, sc()) else global_position.lerp(net_pos, w)
		yaw = lerp_angle(yaw, net_yaw, w)
		velocity = net_vel
	if is_local:
		_send -= d
		if _send <= 0.0:
			_send = 1.0 / 20.0
			var gr := grapple if grapple != Vector3.INF else Vector3.ZERO
			if Net.is_host():
				_spread(global_position, yaw, pitch, velocity, mode, gr, aiming)
			else:
				_state_up.rpc_id(1, global_position, yaw, pitch, velocity, mode, gr, aiming)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _state_up(p: Vector3, y: float, pt: float, v: Vector3, m: int, gr: Vector3, am: float) -> void:
	if not Net.is_host() or multiplayer.get_remote_sender_id() != peer or not p.is_finite() or not v.is_finite():
		return
	# Sanity check, not anti-cheat: the clock and top speed bound how far anyone can have moved.
	var now := Time.get_ticks_msec() * 0.001
	var dt := clampf(now - _last_t, 0.02, 2.0)
	_last_t = now
	if _last_ok != Vector3.ZERO and p.distance_to(_last_ok) > (90.0 + 75.0 * spd()) * dt + 6.0 + h() * 2.0 and passenger_of == 0:
		teleport.rpc_id(peer, _last_ok)
		return
	_last_ok = p
	_apply_state(p, y, pt, v, clampi(m, 0, 7), gr, am)
	_spread(p, y, pt, v, m, gr, am)


## Host: only to peers whose world has finished loading.
func _spread(p: Vector3, y: float, pt: float, v: Vector3, m: int, gr: Vector3, am: float) -> void:
	for id: int in Game.world.players.list:
		if id != 1:
			_state_down.rpc_id(id, p, y, pt, v, m, gr, am)


@rpc("authority", "call_remote", "unreliable_ordered")
func _state_down(p: Vector3, y: float, pt: float, v: Vector3, m: int, gr: Vector3, am: float) -> void:
	if not is_local:
		_apply_state(p, y, pt, v, m, gr, am)


func _apply_state(p: Vector3, y: float, pt: float, v: Vector3, m: int, gr: Vector3, am: float) -> void:
	net_pos = p
	net_yaw = y
	pitch = pt
	net_vel = v
	if m != mode:
		mode = m
		_resize_body()
	grapple = gr if gr != Vector3.ZERO else Vector3.INF
	aiming = am


## Host: put someone somewhere (doors, corrections, spectacles).
@rpc("authority", "call_local", "reliable")
func teleport(p: Vector3) -> void:
	if global_position.y > Zones.DEPTH + 300.0:
		last_door = global_position
	global_position = p
	net_pos = p
	net_vel = Vector3.ZERO
	velocity = Vector3.ZERO
	_last_ok = p
	_last_t = Time.get_ticks_msec() * 0.001
	grapple = Vector3.INF
	_plat = null
	_plat_v = Vector3.ZERO
	slamming = false
	shown_h = h()
	_resize_body()
	if cam:
		cam.snap()


@rpc("authority", "call_local", "reliable")
func launch(from: Vector3, v: Vector3) -> void:
	if from != Vector3.ZERO:
		global_position = from
		net_pos = from
	_last_ok = Vector3.ZERO
	velocity = v
	if mode in [M.CLIMB, M.SLIDE, M.SWIM]:
		set_mode(M.WALK)


func set_mode(m: M) -> void:
	if m == mode:
		return
	mode = m
	_resize_body()


func act(a: String) -> bool:
	return is_local and not frozen and Input.is_action_pressed(a)


func hit(a: String) -> bool:
	return is_local and not frozen and Input.is_action_just_pressed(a)


func stick() -> Vector2:
	return Vector2.ZERO if frozen else Input.get_vector("left", "right", "fwd", "back")


func _simulate(d: float) -> void:
	var s := sc()
	var k := spd()
	var rt := sqrt(s)
	var st := stick()
	var wish := Vector3(st.x, 0, st.y).rotated(Vector3.UP, yaw)
	var wy := Game.world.water_y(global_position)
	if not Game.world.city.is_loaded_at(city_pos()):
		return
	if mode == M.RAG:
		_ragdoll(d)
		return
	if mode == M.DRIVE:
		_drive(d, st, wy)
		return
	if hit("ragdoll"):
		start_rag(velocity)
		return
	if wy > global_position.y + h() * 0.62:
		set_mode(M.SWIM)
	elif mode == M.SWIM:
		set_mode(M.WALK)
		velocity.y = maxf(velocity.y, 4.5 * rt)
	if grapple != Vector3.INF:
		if not act("grapple"):
			grapple = Vector3.INF
			velocity.y += 2.5 * rt
			if velocity.length() > 13.0 * rt: flow.add("Swing")
		else:
			var to := grapple - (global_position + Vector3.UP * h() * 0.6)
			if to.length() < h() * 0.9:
				grapple = Vector3.INF
				velocity.y = maxf(velocity.y, 6.5 * rt)
			else:
				velocity += to.normalized() * 46.0 * rt * d + wish * 14.0 * rt * d
				velocity = velocity.limit_length(30.0 * maxf(rt, 0.4))
				if mode != M.SWIM:
					set_mode(M.WALK)
	_climb_cd -= d
	_jumpbuf = 0.13 if hit("jump") else _jumpbuf - d
	bubble -= d
	if bubble > 0.0:
		velocity.y = lerpf(velocity.y + G * Game.world.grav * d, 3.6 * rt, 1.0 - exp(-5.0 * d))
		if hit("jump"):
			bubble = 0.0
	if gadget == "jet" and act("gadget"):
		velocity = (velocity + look() * 44.0 * rt * d + Vector3.UP * 12.0 * rt * d).limit_length(38.0 * maxf(rt, 0.4))
		if Engine.get_physics_frames() % 6 == 0:
			Game.world.fx.burst("dust", global_position, h() * 0.35)
			Sfx.play("engine", global_position, -8, 1.6 / maxf(rt, 0.5), h() * 6)
	if mode in [M.WALK, M.SLIDE, M.GLIDE, M.CLIMB]:
		_carry_along(d)
	else:
		_plat = null
	match mode:
		M.SWIM: _swim(d, wish, wy, k)
		M.CLIMB: _climb(d, st, k, rt)
		_: _ground(d, wish, st, s, k, rt)
	if mode != M.CLIMB:
		_step_up(d)
	var fall := velocity.y
	move_and_slide()
	_bouncy(fall)
	_find_platform()
	_push(d)


func _ground(d: float, wish: Vector3, st: Vector2, s: float, k: float, rt: float) -> void:
	var on := is_on_floor()
	var hv := Vector3(velocity.x, 0, velocity.z)
	var sprint := act("sprint")
	var top := (8.4 if sprint else 4.6) * k * gadget_mul("speed")
	_slam_t += d
	if on:
		if air_t > 0.25 or slamming:
			_land(air_t)
		air_t = 0.0
		flips = 0
		air_jump = true
		_coyote = 0.12
		if mode == M.GLIDE:
			set_mode(M.WALK)
		if act("crouch") and hv.length() > 3.4 * k:
			if mode != M.SLIDE:
				set_mode(M.SLIDE)
				hv *= 1.32
				flow.add("Slide")
			var slope := get_floor_normal()
			hv += Vector3(slope.x, 0, slope.z) * 26.0 * rt * d
			hv = hv.move_toward(Vector3.ZERO, 2.6 * k * d) + wish * 3.5 * k * d
		else:
			if mode == M.SLIDE:
				set_mode(M.WALK)
			if act("crouch"):
				top *= 0.45
			# Giants take time to get going and time to stop.
			var acc := 11.0 / (1.0 + maxf(s - 1.0, 0.0) * 0.09)
			hv = hv.lerp(wish * top, 1.0 - exp(-acc * d)) if hv.length() < top * 1.25 or wish == Vector3.ZERO else hv.lerp(wish * top, 1.0 - exp(-2.2 * d))
	else:
		air_t += d
		_coyote -= d
		if mode == M.SLIDE:
			set_mode(M.WALK)
		velocity.y -= G * Game.world.grav * d
		if hit("crouch") and air_t > 0.12 and not slamming and grapple == Vector3.INF:
			_slam_start(rt)
		if slamming:
			velocity.y = minf(velocity.y - G * 2.2 * d, -4.0 * rt)
			hv *= exp(-3.0 * d)
		elif hit("sprint") and air_t > 0.1 and flip < 0.0 and mode == M.WALK:
			_flip_start()
		var ctl := 14.0 * k * d
		if hv.length() < top or hv.dot(wish) < 0:
			hv += wish * ctl
		if mode != M.GLIDE and not slamming and act("jump") and velocity.y < -0.5 * rt and air_t > 0.22:
			set_mode(M.GLIDE)
			Sfx.play("flap", global_position, -8, 1.0 / rt, h() * 6)
		if mode == M.GLIDE:
			_glide(d, rt)
			hv = Vector3(velocity.x, 0, velocity.z)
			if velocity.length() > 19.0 * rt and not _swooped:
				_swooped = true
				flow.add("Swoop")
			if not act("jump"):
				set_mode(M.WALK)
		else:
			_swooped = false
		if st.y < -0.3 or act("jump"):
			_try_climb(st, rt)
	velocity.x = hv.x
	velocity.z = hv.z
	if not on and _plat != null:
		velocity += _plat_v
		_plat = null
	if _jumpbuf > 0.0 and _coyote > 0.0:
		_jumpbuf = 0.0
		_coyote = 0.0
		var boost := 1.18 if mode == M.SLIDE else 1.0
		if _slam_t < 0.35:
			boost = 1.55
			flow.add("Slam jump")
		elif mode == M.SLIDE:
			flow.add("Long jump")
		velocity.y = maxf(velocity.y, 0) + 7.2 * rt * boost * gadget_mul("jump")
		_sqv = -7.0
		if s > 4.0:
			# Giants leap across blocks.
			velocity += wish * 9.0 * rt
			if wish != Vector3.ZERO: flow.add("Giant leap")
		if mode == M.SLIDE:
			set_mode(M.WALK)
		Sfx.play("jump", global_position, -6, 1.0 / pow(s, 0.3), h() * 6)
	elif _jumpbuf > 0.0 and not on and air_jump and air_t > 0.15 and Gadgets.has(self, "chute"):
		air_jump = false
		_jumpbuf = 0.0
		velocity.y = 8.0 * rt
		Sfx.play("flap", global_position, -2, 1.2 / rt, h() * 6)
		Game.world.fx.burst("dust", global_position, h() * 0.4)
	elif on and _jumpbuf > 0.0:
		_try_climb(Vector2(0, -1), rt)


func gadget_mul(what: String) -> float:
	return Gadgets.multiplier(self, what)


func _glide(d: float, rt: float) -> void:
	var f := look()
	var sp := velocity.length()
	# Trade height for speed: dive to go fast, look up to turn that speed back into height.
	var want := Vector3(f.x, 0, f.z).normalized() * clampf(maxf(7.0 * rt, Vector2(velocity.x, velocity.z).length() + (-f.y * 13.0 - 1.2) * rt * d), 0, 34.0 * rt)
	velocity.x = lerpf(velocity.x, want.x, 1.0 - exp(-3.5 * d))
	velocity.z = lerpf(velocity.z, want.z, 1.0 - exp(-3.5 * d))
	var sink := -1.7 * rt * gadget_mul("sink") + minf(f.y + 0.1, 0.0) * 15.0 * rt
	if f.y > 0.1 and sp > 10.0 * rt:
		sink = f.y * sp * 0.6
		velocity.x *= 1.0 - 0.7 * d * f.y
		velocity.z *= 1.0 - 0.7 * d * f.y
	sink += Game.world.updraft(global_position) * rt
	velocity.y = lerpf(velocity.y, sink, 1.0 - exp(-3.0 * d))


func _wall(dir: Vector3, height := 0.55) -> Dictionary:
	var from := global_position + Vector3.UP * h() * height
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * h() * 0.42, 1 | 2 | 8, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q)


func _try_climb(_st: Vector2, _rt: float) -> void:
	if _climb_cd > 0.0 or grapple != Vector3.INF:
		return
	var w := _wall(forward())
	if not w.is_empty() and absf(w.normal.y) < 0.5:
		set_mode(M.CLIMB)
		velocity = Vector3.ZERO


func _climb(d: float, st: Vector2, k: float, rt: float) -> void:
	var w := _wall(forward())
	if w.is_empty() or absf(w.normal.y) > 0.6:
		var foot := _wall(forward(), 0.12)
		set_mode(M.WALK)
		_climb_cd = 0.15
		if not foot.is_empty() and st.y < 0.0:
			# Mantle over the edge.
			velocity = Vector3.UP * 5.6 * rt + forward() * 3.4 * k
			flow.add("Vault")
		return
	if w.collider is AnimatableBody3D:      # Climbing something that walks: go where it goes.
		_plat = w.collider
		_plat_xf = _plat.global_transform
	elif _plat:
		_plat = null
	var n: Vector3 = w.normal
	var side := Vector3.UP.cross(n).normalized()
	var up := n.cross(side).normalized()
	var fast := 1.5 if act("sprint") else 1.0
	velocity = (up * -st.y + side * st.x) * 5.4 * k * fast * gadget_mul("climb") - n * 1.4 * k
	air_t = 0.0
	if _jumpbuf > 0.0:
		_jumpbuf = 0.0
		set_mode(M.WALK)
		_climb_cd = 0.3
		if st.y < -0.2:
			velocity = Vector3.UP * 8.4 * rt
		else:
			velocity = n * 6.5 * k + Vector3.UP * 6.8 * rt
			flow.add("Wall kick")
	elif act("crouch"):
		set_mode(M.WALK)
		_climb_cd = 0.4
		velocity = n * 1.5 * k


func _swim(d: float, wish: Vector3, wy: float, k: float) -> void:
	air_t = 0.0
	var v := wish * (6.0 if act("sprint") else 3.8) * k * gadget_mul("swim")
	var depth := wy - (global_position.y + h() * 0.7)
	v.y = clampf(depth * 3.0, -3.0 * k, 3.0 * k)
	if act("jump"): v.y = 3.5 * k
	if act("crouch"): v.y = -3.5 * k
	velocity = velocity.lerp(v + Game.world.current_at(global_position) * 0.6, 1.0 - exp(-4.0 * d))


## Walks up kerbs and steps smaller than about a third of body height.
func _step_up(d: float) -> void:
	if not is_on_floor():
		return
	var hv := Vector3(velocity.x, 0, velocity.z) * d
	if hv.length() < 0.0005 * h():
		return
	var lift := Vector3.UP * h() * 0.32
	if test_move(global_transform, hv) and not test_move(global_transform, lift) and not test_move(global_transform.translated(lift), hv + hv.normalized() * 0.04 * h()):
		var r := KinematicCollision3D.new()
		if test_move(global_transform.translated(lift + hv + hv.normalized() * 0.04 * h()), -lift, r):
			if r.get_normal().y > 0.7:
				global_position += lift + r.get_travel() + Vector3.UP * 0.002


## Trampolines and big rubber ducks throw you back up.
func _bouncy(fall: float) -> void:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y > 0.6 and c.get_collider() is Prop:
			var pr := c.get_collider() as Prop
			var pad: bool = pr.spec.kind == "pad"
			if pad or (pr.spec.kind in ["duck", "bigduck"] and fall < -5.0 * sqrt(sc())):
				velocity.y = clampf(maxf(-fall * (1.08 if pad else 0.8), 11.0 * sqrt(sc()) if pad else 0.0), 0.0, 32.0 * sqrt(sc()))
				air_t = 0.0
				if slamming:
					# Slamming into something springy sends it all back.
					velocity.y = minf(velocity.y * 1.35, 40.0 * sqrt(sc()))
					slamming = false
				flip = -1.0
				_sqv = -9.0
				flow.add("Bounce")
				Sfx.play("squeak", global_position, -4, (0.7 if pad else 1.2) / pow(sc(), 0.2), h() * 8)
				return


## Shoulder loose things out of the way; giants send them flying.
func _push(_d: float) -> void:
	var s := sc()
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var o := c.get_collider()
		if o is Prop and not (o as Prop).freeze or o is Prop and not Net.is_host():
			var pr := o as Prop
			if c.get_normal().y < 0.6:
				Game.world.players.req_push.rpc_id(1, pr.id, -c.get_normal() * clampf(velocity.length() * 0.6 + 1.0 * s, 0.2, 30.0))


func _slam_start(rt: float) -> void:
	slamming = true
	flip = -1.0
	_slam_y = global_position.y
	set_mode(M.WALK)
	# A small hop first: the moment of hanging there is what makes the drop feel heavy.
	velocity = Vector3(velocity.x * 0.4, 3.2 * rt, velocity.z * 0.4)
	_sqv = -8.0
	Sfx.play("dash", global_position, -10, 1.0 / pow(sc(), 0.3), h() * 6)
	Game.world.players.req_move.rpc_id(1, 1)


func _flip_start() -> void:
	flip = 0.0
	flips = 0
	velocity.y = maxf(velocity.y, 1.5 * sqrt(sc()))
	Sfx.play("dash", global_position, -14, 1.4 / pow(sc(), 0.3), h() * 5)
	Game.world.players.req_move.rpc_id(1, 2)


## Everybody else sees the same move.
func show_move(m: int) -> void:
	match m:
		0:
			slamming = false
			_sqv = 9.0
		1: slamming = true
		2:
			flip = 0.0
			flips = 0


func _slam_land() -> void:
	slamming = false
	_slam_t = 0.0
	var rt := sqrt(sc())
	var drop := clampf((_slam_y - global_position.y) / h(), 0.3, 12.0)
	_sqv = 15.0
	velocity.x *= 0.3
	velocity.z *= 0.3
	flow.add("Slam")
	Game.world.fx.shake(clampf(0.25 + drop * 0.05, 0, 0.7))
	if cam: cam.kick -= 5.0
	Game.world.hud.tutor.mark("slam")
	Game.world.players.req_slam.rpc_id(1, drop)
	if rt > 2.0:
		Game.world.players.req_stomp.rpc_id(1, clampf(drop * 0.5, 0.5, 4.0))


func _land(t: float) -> void:
	var s := sc()
	if slamming:
		_slam_land()
		return
	_sqv = clampf(3.0 + t * 7.0, 3.0, 13.0)
	if t > 0.5:
		Game.world.fx.burst("dust", global_position, h() * clampf(t * 0.25, 0.1, 0.4))
	if flip >= 0.0:
		var bad := flip > 0.22 and flip < 0.72
		flip = -1.0
		if bad:
			start_rag(Vector3(velocity.x, 1.5, velocity.z))
			Events.say("Under-rotated.")
			return
	Sfx.play("land", global_position, clampf(-8.0 + t * 6.0, -8, 4), 1.0 / pow(s, 0.35), h() * 10)
	if s > 4.0:
		Game.world.players.req_stomp.rpc_id(1, clampf(t, 0.3, 4.0))
	elif t > 1.7 and Game.world.grav > 0.6 and flips == 0 and velocity.y > -1.0 and mode != M.GLIDE and gadget_mul("jump") < 1.1:
		start_rag(Vector3(velocity.x, 2.0, velocity.z))


# --- Ragdoll -----------------------------------------------------------------------

func start_rag(v: Vector3) -> void:
	if mode == M.DRIVE:
		Game.world.players.req_dismount.rpc_id(1)
	grapple = Vector3.INF
	slamming = false
	flip = -1.0
	set_mode(M.RAG)
	velocity = v + Vector3.UP * 1.5 * sqrt(sc())
	spin = Vector3(randf_range(-7, 7), randf_range(-3, 3), randf_range(-7, 7))
	rag_t = 0.0


@rpc("authority", "call_local", "reliable")
func knock(v: Vector3) -> void:
	if is_local and passenger_of == 0 and not Gadgets.has(self, "anchor"):
		start_rag(v)


func _ragdoll(d: float) -> void:
	rag_t += d
	velocity.y -= G * Game.world.grav * d
	var pre := velocity
	move_and_slide()
	for i in get_slide_collision_count():
		var n := get_slide_collision(i).get_normal()
		var into := pre.dot(n)
		if into < -1.0 * sqrt(sc()):
			velocity = pre - n * into * 1.45
			velocity *= 0.8
			spin = n.cross(velocity) * 1.6 / maxf(h(), 0.1) + Vector3(randf(), randf(), randf())
			if into < -4.0 * sqrt(sc()):
				Sfx.play("land", global_position, -2, 1.1 / pow(sc(), 0.3), h() * 8)
	if is_on_floor():
		velocity.x *= exp(-1.6 * d)
		velocity.z *= exp(-1.6 * d)
		spin *= exp(-3.0 * d)
	var slow := velocity.length() < 1.2 * sqrt(sc())
	if rag_t > 0.6 and (hit("ragdoll") or hit("jump") or (slow and rag_t > 1.8 and not act("ragdoll"))):
		set_mode(M.WALK)
		velocity.y = 3.0 * sqrt(sc())


# --- Vehicles -----------------------------------------------------------------------

func _drive(d: float, st: Vector2, wy: float) -> void:
	var sp := ride()
	if sp.is_empty():
		set_mode(M.WALK)
		return
	var o := VehicleKit.stats(sp)
	var size := PropDefs.scale_of(sp) * Zones.mag(position)
	var k := pow(size, 0.5)
	var on := is_on_floor()
	var afloat := wy > global_position.y + 0.05 * size
	var f := forward()
	var fwd_v := velocity.dot(f)
	var side_v := velocity - f * fwd_v - Vector3.UP * velocity.y
	var top: float = o.speed * k * (1.0 if not afloat or o.boat or o.fly else 0.35)
	var burn: bool = o.rocket and act("sprint")
	if burn:
		top *= 1.9
	var throttle := -st.y
	var drive_ok: bool = on or afloat or o.fly
	if drive_ok:
		fwd_v = move_toward(fwd_v, throttle * top * (1.0 if throttle > 0 else 0.45), o.accel * k * d * (2.6 if burn else 1.0) * (1.6 if throttle * fwd_v < 0 else 1.0))
		if throttle == 0.0:
			fwd_v *= exp(-0.7 * d)
	steer = lerpf(steer, -st.x, 1.0 - exp(-7.0 * d))
	var drift := act("crouch")
	var ang: float = steer * o.turn * clampf(absf(fwd_v) / (4.0 * k), 0.0, 1.0) * signf(fwd_v + 0.01) * (1.45 if drift else 1.0)
	yaw += ang * d
	side_v *= exp(-(o.grip * (0.25 if drift else 1.0)) * d) if on or afloat else 1.0
	f = forward()
	var vy := velocity.y
	if o.fly:
		var lift := clampf(absf(fwd_v) / (0.55 * o.speed * k), 0.0, 1.0)
		if o.get("hover", false) and (act("jump") or not on):
			lift = maxf(lift, 1.0 if act("jump") else 0.7)
		var climb := (1.0 if act("jump") else 0.0) - (1.0 if act("crouch") else 0.0)
		vy = lerpf(vy, (climb * 9.0 - 1.0) * k * lift - 14.0 * k * (1.0 - lift), 1.0 - exp(-2.5 * d)) if not on or climb > 0 else vy - G * Game.world.grav * d
		vy += Game.world.updraft(global_position) * k * d * 2.0
	else:
		vy -= G * Game.world.grav * d
		if burn and act("jump"):
			vy += 26.0 * k * d
		elif hit("jump") and (on or afloat):
			vy = o.hop * k
	if afloat and (o.boat or not o.fly):
		vy = lerpf(vy, (wy - global_position.y - 0.12 * sp.dims.y * size) * 4.0, 1.0 - exp(-6.0 * d))
		velocity += Game.world.current_at(global_position) * d
	velocity = f * fwd_v + side_v + Vector3.UP * vy
	speed_now = absf(fwd_v)
	var pre := velocity
	_step_up(d)
	move_and_slide()
	rotation.y = 0.0
	col.rotation.y = yaw
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var into := -pre.dot(c.get_normal())
		if absf(c.get_normal().y) < 0.5 and into > 9.0 * k:
			Game.world.players.req_crash.rpc_id(1, c.get_position(), pre.limit_length(80.0))
			velocity = velocity * 0.5 + c.get_normal() * into * 0.25
			Game.world.fx.shake(0.3)
	_push(d)
	if hit("horn"):
		Game.world.players.req_horn.rpc_id(1)
	if hit("interact"):
		Game.world.players.req_dismount.rpc_id(1)


func _ride_along(d: float) -> void:
	var p := Game.world.players.get_player(absi(passenger_of))
	if p == null:
		passenger_of = 0
		return
	if passenger_of < 0:
		global_position = p.global_position + Vector3.UP * p.h() * 0.62 + p.forward().rotated(Vector3.UP, -1.2) * p.h() * 0.14
	else:
		global_position = p.global_position + p.seat_pos(1)
	velocity = p.velocity
	net_pos = global_position
	if is_local and (hit("interact") or hit("jump")):
		Game.world.players.req_dismount.rpc_id(1)


## Seat offset in world space: 0 is the driver, 1 a passenger.
func seat_pos(i: int) -> Vector3:
	var sp := ride()
	if sp.is_empty():
		return Vector3.UP * h()
	var k := PropDefs.scale_of(sp) * Zones.mag(position)
	var v := VehicleKit.seat(sp) * k
	if i == 1:
		v += Vector3(sp.dims.x * 0.32 * k, 0, 0.0) if sp.dims.x > 0.6 else Vector3(0, h() * 0.5, 0)
	return v.rotated(Vector3.UP, yaw)


# --- Looks ---------------------------------------------------------------------------

func refresh_ride() -> void:
	if ride_vis and ride().get("kind", "") == "stickyball" and ride_vis.get_meta("id", 0) == ride_id:
		return      # It only grew. Keep what is stuck to it.
	if ride_vis:
		ride_vis.queue_free()
		ride_vis = null
	if ride_id == 0:
		return
	var sp := ride()
	ride_vis = Node3D.new()
	ride_vis.set_meta("id", ride_id)
	var mi := MeshInstance3D.new()
	if DisplayServer.get_name() != "headless":
		mi.mesh = PropDefs.mesh(sp.kind, sp.v, sp.dims)
		mi.set_instance_shader_parameter("tint", PropDefs.tint_of(sp.kind, sp.v))
	mi.position.y = sp.dims.y * 0.5
	ride_vis.add_child(mi)
	var ex := Node3D.new()
	ex.position.y = sp.dims.y * 0.5
	ride_vis.add_child(ex)
	VehicleKit.dress(ex, sp)
	bird = null
	if sp.kind == "pigeon":
		mi.visible = false
		bird = Critters.Pigeon.new().build(sp.v)
		bird.scale = Vector3.ONE * 0.344
		ride_vis.add_child(bird)
	add_child(ride_vis)


func _process(d: float) -> void:
	if _grow >= 0.0:
		_grow += d
		var t := (_grow - Props.WHOMP) / 0.5
		if t >= 1.0:
			_grow = -1.0
		elif t > 0.0:
			var e := 1.0 - exp(-7.0 * t) * cos(t * 15.0)
			shown_h = exp(lerpf(log(_grow_from), log(h()), clampf(e, -0.2, 1.3)))
	else:
		shown_h = h()
	var s := shown_h / 1.8
	# Squash and stretch: a stiff spring that settles in about a third of a second.
	var sd := minf(d, 0.03)
	_sqv += (-190.0 * sq - 15.0 * _sqv) * sd
	sq = clampf(sq + _sqv * sd, -0.3, 0.42)
	var sv := Vector3(1.0 + sq * 0.55, 1.0 - sq, 1.0 + sq * 0.55) * s
	if flip >= 0.0:
		flip += d / (0.62 * clampf(sqrt(s), 0.6, 2.2))
		if flip >= 1.0:
			flips += 1
			if flow: flow.add("Flip" if flips == 1 else "Double flip")
			flip = flip - 1.0 if is_local and act("sprint") and air_t > 0.0 else -1.0
	if mode != M.WALK:
		flip = -1.0
		if mode != M.WALK and not is_local: slamming = false
	var stride := Vector2(velocity.x, velocity.z).length() / maxf(shown_h, 0.001)
	var pose: String = POSE[mode]
	if mode == M.WALK and (air_t > 0.15 if is_local else absf(velocity.y) > 2.5 * sqrt(s)):
		pose = "sit" if slamming or flip > 0.08 and flip < 0.85 else "air"
	if mode == M.WALK and pose == "walk" and carrying():
		pose = "carry"
	var on_ball: bool = mode == M.DRIVE and ride().get("kind", "") == "stickyball"
	if on_ball:      # Lumberjack rules: run backwards on top.
		pose = "walk"
		stride = clampf(Vector2(velocity.x, velocity.z).length() * 0.35, 0.0, 7.0)
	fig.animate(d, stride, pose, Game.time * (1.0 / maxf(sqrt(s), 0.4)), pitch, aiming, clampf((s - 3.0) * 0.1, 0, 1))
	emote_t -= d
	if emote_t > 0.0:
		_emote_pose()
	elif mode == M.WALK and stride < 0.4 and Party.at(global_position):
		Party.pose(fig, Game.time)
	var face := yaw
	if mode in [M.WALK, M.SLIDE, M.GLIDE] and aiming < 0.1 and stride > 0.4:
		face = atan2(-velocity.x, -velocity.z)
	if mode == M.RAG:
		body.basis = (Basis(spin.normalized(), spin.length() * d) * body.basis.orthonormalized()).scaled(Vector3.ONE * s) if spin.length() > 0.01 else body.basis
		body.position = Vector3.UP * shown_h * 0.2 - body.basis.orthonormalized().y * shown_h * 0.45
	else:
		var b := Basis(Vector3.UP, lerp_angle(_yaw_shown, face, 1.0 - exp(-14.0 * d)))
		body.position = Vector3.ZERO
		if flip >= 0.0:
			var fb := b * Basis(Vector3.RIGHT, -TAU * smoothstep(0.0, 1.0, flip))
			var mid := Vector3.UP * shown_h * 0.5
			body.position = mid - fb * mid
			body.basis = fb.scaled(sv)
			_yaw_shown = b.get_euler().y
		else:
			body.basis = b.scaled(sv)
			_yaw_shown = b.get_euler().y
	if mode == M.DRIVE and ride_vis:
		var sp := ride()
		if not sp.is_empty():
			var k := PropDefs.scale_of(sp) * Zones.mag(position)
			var bob := sin(Game.time * 14.0) * 0.06 * clampf(velocity.length() * 0.1, 0, 1) if "legs" in sp.get("mods", []) else 0.0
			var bs := Basis(Vector3.UP, yaw) * Basis.from_euler(Vector3(clampf(velocity.y * 0.03, -0.4, 0.4), 0, clampf(steer * speed_now * 0.012, -0.3, 0.3) + bob))
			ride_vis.basis = bs.scaled(Vector3.ONE * k)
			ride_vis.position = Vector3.UP * absf(bob) * sp.dims.y * k
			if on_ball:
				ride_vis.basis = Basis.from_scale(Vector3.ONE * k)
				var core := ride_vis.get_child(0) as Node3D
				var hv := Vector3(velocity.x, 0, velocity.z)
				if hv.length() > 0.05:
					core.basis = (Basis(Vector3.UP.cross(hv).normalized(), hv.length() * d / (0.5 * k)) * core.basis).orthonormalized()
			if bird:
				bird.animate(d, not is_on_floor() if is_local else absf(velocity.y) > 0.3 or global_position.y > 1.0, velocity.length() * 0.3, clampf(1.0 / sqrt(k), 0.3, 2.5))
			body.position = seat_pos(0) - Vector3.UP * shown_h * (0.42 if not on_ball else 0.02)
			body.basis = Basis(Vector3.UP, yaw + (PI if on_ball else 0.0)).scaled(Vector3.ONE * s)
	elif mode == M.RIDER or passenger_of != 0:
		body.basis = Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s)
		if passenger_of > 0:
			body.position = -Vector3.UP * shown_h * 0.42
			fig.animate(d, 0, "sit", Game.time, pitch)
	_bubble_vis(d)
	label.position = Vector3.UP * shown_h * 1.16
	rope.visible = grapple != Vector3.INF
	if rope.visible:
		var a := global_position + Vector3.UP * shown_h * 0.62
		var v := grapple - a
		if v.length() > 0.001:
			var up := v.normalized()
			var side := up.cross(Vector3.UP if absf(up.y) < 0.95 else Vector3.RIGHT).normalized()
			rope.global_transform = Transform3D(Basis(side * 0.02 * s, up * v.length(), side.cross(up) * 0.02 * s), a + v * 0.5)
	if pose == "walk" and stride > 0.4:
		step_acc += stride * d * 3.3 / (1.0 + stride * 0.09)
		if step_acc > PI:
			step_acc = 0.0
			_footstep(s)
			if stride > 3.6 and Settings.q() > 0:
				Game.world.fx.burst("dust", global_position, shown_h * 0.09)
	if mode == M.SLIDE:
		step_acc += d * 9.0
		if step_acc > 1.0:
			step_acc = 0.0
			Game.world.fx.burst("dust", global_position, shown_h * 0.16)
	if is_local:
		_zone_check()


func _footstep(s: float) -> void:
	if Game.world.button.squeaky.get(peer, 0.0) > Game.time:
		Sfx.play("squeak", global_position, -4, randf_range(0.85, 1.25), h() * 10)
		return
	if s > 3.0:
		Sfx.play("boom_step", global_position, clampf(log(s) * 3.0 - 6.0, -6, 6), 1.3 / pow(s, 0.15), h() * 8)
		Game.world.fx.stomp(global_position, s, velocity)
	else:
		# Tiny footsteps sound big to whoever is tiny.
		Sfx.play("boom_step" if s < 0.2 and is_local else "step", global_position, -16 if is_local else -12, 1.7 if s < 0.2 else 1.0 / pow(s, 0.2), h() * 5)


func _zone_check() -> void:
	var z := Zones.at(global_position)
	if z != zone:
		zone = z
		Game.world.zone_entered(z)
		_resize_body()


func carrying() -> bool:
	return carry_id != 0


func do_emote(e: String) -> void:
	emote = e
	emote_t = 3.0


func _emote_pose() -> void:
	var t := Game.time
	match emote:
		"wave": fig.wave(t)
		"dance":
			fig.hips.rotation.y = sin(t * 7.0) * 0.6
			fig.hips.position.y = 0.88 + absf(sin(t * 7.0)) * 0.07
			for i in 2: (fig.arm[i][0] as Node3D).rotation = Vector3(1.6 + sin(t * 7.0 + i * PI) * 0.9, 0, (i * 2 - 1) * 0.4)
		"bow": fig.hips.rotation.x = -0.9 * sin(clampf((3.0 - emote_t) / 1.4, 0, 1) * PI)
		"point": (fig.arm[1][0] as Node3D).rotation = Vector3(1.55 + pitch, 0, 0)
		"sit":
			fig.animate(0.1, 0, "sit", t)
			fig.hips.position.y = 0.42
		"flex":
			fig.chest.rotation.y = sin(t * 2.2) * 0.35
			for i in 2:
				(fig.arm[i][0] as Node3D).rotation = Vector3(0.2, 0, (i * 2 - 1) * (1.5 + sin(t * 4.4) * 0.12))
				(fig.arm[i][1] as Node3D).rotation = Vector3(0, 0, (i * 2 - 1) * (1.9 + sin(t * 4.4) * 0.25))
		"spin":
			fig.hips.rotation.y = t * 13.0
			for i in 2: (fig.arm[i][0] as Node3D).rotation = Vector3(0, 0, (i * 2 - 1) * 1.5)
		"panic":
			for i in 2: (fig.arm[i][0] as Node3D).rotation = Vector3(3.0 + sin(t * 22.0 + i) * 0.4, 0, (i * 2 - 1) * 0.3)


func view_scale() -> float:
	return (cam.view_h if cam else shown_h) / 1.8


var _bub: MeshInstance3D


func _bubble_vis(d: float) -> void:
	if not is_local:
		bubble -= d
	if bubble > 0.0 and _bub == null and DisplayServer.get_name() != "headless":
		_bub = MeshInstance3D.new()
		var s := SphereMesh.new()
		_bub.mesh = s
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.75, 0.92, 1.0, 0.22)
		m.rim_enabled = true
		_bub.material_override = m
		add_child(_bub)
	if _bub:
		_bub.visible = bubble > 0.0
		_bub.scale = Vector3.ONE * shown_h * 1.3
		_bub.position = Vector3.UP * shown_h * 0.5


static func look_for(id: int) -> Dictionary:
	var hue: float = Net.roster.get(id, {}).get("hue", 0.1)
	var l := Figure.look_from(id)
	l.coat = Color.from_hsv(hue, 0.5, 0.85)
	l.scarf = Color.from_hsv(fmod(hue + 0.45, 1.0), 0.45, 0.95)
	var w: Dictionary = Net.roster.get(id, {}).get("wear", {})
	return dressed(l, w)


## Wardrobe choices over the default look. skin, trousers and belly are 0..1 dials.
static func dressed(l: Dictionary, w: Dictionary) -> Dictionary:
	l.wear = w
	if w.has("skin"): l.skin = Color.from_hsv(lerpf(0.05, 0.085, w.skin), lerpf(0.62, 0.36, w.skin), lerpf(0.36, 0.97, w.skin))
	if w.has("legs"): l.trousers = Color.from_hsv(w.legs, 0.4, 0.55)
	if w.has("belly"): l.belly = lerpf(0.85, 1.5, w.belly)
	if w.has("hair"): l.hair = Color.from_hsv(w.hair, 0.55, 0.7)
	return l


## New clothes: rebuild the figure in place.
func redress() -> void:
	var now := str(look_for(peer))
	if now == _dressed:
		return
	_dressed = now
	var old := fig
	fig = Figure.new()
	body.add_child(fig)
	fig.build(look_for(peer))
	fig.add_sizer()
	for c in old.get_children():   # Keep whatever is being carried.
		if c.has_meta("carried"):
			c.reparent(fig, false)
	old.queue_free()


## Buses, trams, cats and lifts carry whoever stands on them, round corners too.
func _carry_along(d: float) -> void:
	if _plat and is_instance_valid(_plat):
		var now := _plat.global_transform
		var to := now * (_plat_xf.affine_inverse() * global_position)
		var step := to - global_position
		if step.length() < maxf(3.0, h()):
			global_position = to
			_plat_v = step / d
			var turn := wrapf(now.basis.get_euler().y - _plat_xf.basis.get_euler().y, -PI, PI)
			if absf(turn) < 0.3:
				yaw += turn
		else:
			_plat = null
	else:
		_plat = null


func _find_platform() -> void:
	if not is_on_floor():
		return
	var found: Node3D = null
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y > 0.6 and c.get_collider() is AnimatableBody3D:
			found = c.get_collider()
	if found == null:
		var q := KinematicCollision3D.new()
		if test_move(global_transform, Vector3.DOWN * 0.15 * h(), q) and q.get_collider() is AnimatableBody3D:
			found = q.get_collider()
	_plat = found
	if found:
		_plat_xf = found.global_transform
	else:
		_plat_v = Vector3.ZERO
