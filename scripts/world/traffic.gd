class_name Traffic
extends Node3D
## Cars, pedestrians and the metro as pure functions of shared time. They cost no bandwidth until someone steals one.

const LOOPS := 46
const PER := 6
const SPEED := 10.5
const PEDS := 16             ## Walkers per block.
const METRO_X := Vector2(-6, 5)
const METRO_Z := Vector2(-6, 5)
const RAIL_Y := 7.4
const STOP := 14.0           ## Seconds at each station.
const TRAINS := 3

var loops: Array = []        ## [x0, z0, w, h, clockwise, phase]
var gone := {}
var mm := {}
var slots := {}
var bodies: Array[AnimatableBody3D] = []
var body_id: Array[int] = []
var peds: Array[MultiMesh] = []
var trains: Array = []
var rails: Array = []
var _near: Array = []
var _scan := 0.0
var _bark := 0.0
var hush := 0.0             ## Seconds during which traffic holds still (spectacles).
var _head := false
var _hit := {}


func _ready() -> void:
	_head = DisplayServer.get_name() == "headless"
	var r := RandomNumberGenerator.new()
	r.seed = Game.seed_value + 99
	for i in LOOPS:
		var w := r.randi_range(1, 5)
		var h := r.randi_range(1, 5)
		var x := r.randi_range(-11, 11 - w)
		var z := r.randi_range(-11, CityGen.SEA_Z - 1 - h)
		if i < 10:   # Keep downtown busy.
			w = r.randi_range(1, 3)
			h = r.randi_range(1, 3)
			x = r.randi_range(-3, 1)
			z = r.randi_range(-3, 1)
		loops.append([x * 100.0 + 7.0, z * 100.0 + 7.0, w * 100.0, h * 100.0, i % 2 == 0, r.randf() * 400.0])
	for i in 14:
		var b := AnimatableBody3D.new()
		b.collision_layer = 8
		b.collision_mask = 0
		b.sync_to_physics = false
		var c := CollisionShape3D.new()
		c.shape = BoxShape3D.new()
		b.add_child(c)
		b.position = Vector3(0, -300, 0)
		add_child(b)
		bodies.append(b)
		body_id.append(0)
	_build_metro()
	if _head:
		return
	for k: String in ["car", "taxi", "van", "bus"]:
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_custom_data = true
		m.mesh = PropDefs.mesh(k, 0, PropDefs.dims_of(k))
		m.instance_count = 90
		m.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = m
		mi.custom_aabb = AABB(Vector3(-1300, -5, -1300), Vector3(2600, 60, 2600))
		add_child(mi)
		mm[k] = m
	for i in 6:   # Three looks up close, then the same three simplified and shadowless for distance.
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_custom_data = true
		m.mesh = _person(i % 3, 1.0 if i < 3 else 0.42)
		m.instance_count = 220
		m.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = m
		mi.custom_aabb = AABB(Vector3(-1300, -5, -1300), Vector3(2600, 60, 2600))
		if i >= 3:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		peds.append(m)


## One-piece walker mesh; the shader swings the limbs. COLOR.a: 0 coat, .5 trousers, 1 as painted.
func _person(i: int, detail := 1.0) -> Mesh:
	var k := MeshKit.new()
	k.detail = detail
	var skin: Color = [Color(0.85, 0.65, 0.5), Color(0.45, 0.3, 0.2), Color(0.65, 0.45, 0.32)][i]
	var coat := Color(1, 1, 1, 0.0)
	var tr := Color(1, 1, 1, 0.5)
	var limb := func(id: float, piv: float, from: int) -> void:
		for j in range(from, k.uv.size()): k.uv[j] = Vector2(id, piv)
	k.loft([[Vector3(0, 0.78, 0), 0.22, 0.15], [Vector3(0, 1.0, 0), 0.19, 0.14], [Vector3(0, 1.38, 0), 0.215, 0.135], [Vector3(0, 1.48, 0), 0.09, 0.08]], coat, Vector2.ZERO, 12)
	k.ball(Vector3(0, 1.66, 0), Vector3(0.18, 0.19, 0.18), skin, Vector2.ZERO, 14)
	for sx: int in [-1, 1]: k.ball(Vector3(sx * 0.07, 1.7, -0.145), Vector3.ONE * 0.055, Color.WHITE, Vector2.ZERO, 10).ball(Vector3(sx * 0.066, 1.695, -0.19), Vector3.ONE * 0.025, Color(0.03, 0.03, 0.04), Vector2.ZERO, 8)
	if i == 0: k.cyl(Vector3(0, 1.81, 0), 0.24, 0.03, tr).cyl(Vector3(0, 1.89, 0), 0.15, 0.15, tr)
	if i == 1: k.box(Vector3(0.33, 0.62, 0), Vector3(0.09, 0.28, 0.36), Color(0.3, 0.18, 0.1), Vector2.ZERO, 0.02)
	limb.call(0.0, 0.0, 0)
	for sx: int in [-1, 1]:
		var f := k.uv.size()
		k.loft([[Vector3(sx * 0.1, 0.9, 0), 0.08, 0.085], [Vector3(sx * 0.1, 0.45, 0), 0.06, 0.063], [Vector3(sx * 0.1, 0.08, 0), 0.05, 0.053]], tr, Vector2.ZERO, 8).box(Vector3(sx * 0.1, 0.045, -0.035), Vector3(0.1, 0.09, 0.26), Color(0.1, 0.07, 0.05), Vector2.ZERO, 0.03)
		limb.call(1.0 if sx < 0 else 2.0, 0.9, f)
		f = k.uv.size()
		k.loft([[Vector3(sx * 0.24, 1.38, 0), 0.055, 0.06], [Vector3(sx * 0.27, 1.1, 0), 0.05, 0.05], [Vector3(sx * 0.27, 0.86, -0.04), 0.042, 0.042]], coat, Vector2.ZERO, 8).ball(Vector3(sx * 0.27, 0.81, -0.05), Vector3(0.03, 0.05, 0.04), skin, Vector2.ZERO, 8)
		limb.call(3.0 if sx < 0 else 4.0, 1.38, f)
	return k.mesh(Mats.sh("crowd"))


static func kind_of(i: int) -> String:
	return ["car", "car", "taxi", "car", "van", "car", "car", "taxi", "car", "bus", "car"][i % 11]


## Position on a rounded rectangular loop.
func car_xf(i: int, t: float) -> Transform3D:
	var l: Array = loops[i / PER]
	var cw: bool = l[4]
	var o := -1.75 if cw else 1.75   # Keep right.
	var x0: float = l[0] - o
	var z0: float = l[1] - o
	var w: float = l[2] + o * 2.0
	var h: float = l[3] + o * 2.0
	var per := 2.0 * (w + h)
	var s := fposmod(t * SPEED + l[5] + per * (i % PER) / PER, per)
	if not cw:
		s = per - s
	var p := _rect(s, w, h)
	var q := _rect(fposmod(s + (3.0 if cw else -3.0), per), w, h)
	var b := _rect(fposmod(s - (3.0 if cw else -3.0), per), w, h)
	var dir := (q - b).normalized()
	var pos := (p * 2.0 + q + b) / 4.0
	return Transform3D(Basis(Vector3.UP, atan2(-dir.x, -dir.y)), Vector3(x0 + pos.x, 0, z0 + pos.y))


static func _rect(s: float, w: float, h: float) -> Vector2:
	if s < w: return Vector2(s, 0)
	s -= w
	if s < h: return Vector2(w, s)
	s -= h
	if s < w: return Vector2(w - s, h)
	return Vector2(0, h - (s - w))


func clock() -> float:
	return Game.time


func spec(id: int) -> Dictionary:
	var i := id & 0xffff
	if i >= LOOPS * PER:
		return {}
	var k := kind_of(i)
	var xf := car_xf(i, clock())
	xf.origin.y += PropDefs.dims_of(k).y * 0.5 + 0.02
	return CityGen.make_spec(id, k, i, xf)


func remove(id: int) -> void:
	gone[id & 0xffff] = true


func _process(d: float) -> void:
	if not Game.world.started or Game.me() == null:
		return
	_scan -= d
	var p := Game.me()
	var cp := p.city_pos()
	var t := clock()
	if _scan <= 0.0:
		_scan = 0.5
		_near = []
		var far := clampf(260.0 + p.h() * 14.0, 260.0, 900.0)
		for i in LOOPS * PER:
			if gone.has(i):
				continue
			var dd := car_xf(i, t).origin.distance_to(cp)
			if dd < far:
				_near.append([dd, i])
		_near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	if Game.world.flood > 0.2:
		_near = []
	if not _head:
		var n := {"car": 0, "taxi": 0, "van": 0, "bus": 0}
		_view()
		for e: Array in ([] if p.zone != "" else _near):
			var k := kind_of(e[1])
			if n[k] >= 90 or gone.has(e[1]):
				continue
			var xf := car_xf(e[1], t)
			if not _seen(xf.origin, 14.0):
				continue
			xf.origin.y += PropDefs.dims_of(k).y * 0.5
			var m: MultiMesh = mm[k]
			m.set_instance_transform(n[k], xf)
			m.set_instance_custom_data(n[k], PropDefs.tint_of(k, e[1]))
			n[k] += 1
		for k: String in n:
			(mm[k] as MultiMesh).visible_instance_count = n[k]
		_crowd(cp, t, p)



## Cheap view test for things drawn in one big batch, which the engine cannot cull one by one.
var _eye := Vector3.ZERO
var _fwd := Vector3.FORWARD
var _cone := 0.0


func _view() -> void:
	var c := get_viewport().get_camera_3d()
	if c:
		_eye = c.global_position
		_fwd = -c.global_basis.z
		_cone = cos(minf(deg_to_rad(c.fov) * 0.98 + 0.12, 1.5))


func _seen(at: Vector3, slack: float) -> bool:
	var v := at - _eye
	var l := v.length()
	return l < slack * 1.6 or v.dot(_fwd) > _cone * l - slack


func _physics_process(d: float) -> void:
	if not Game.world.started or Game.me() == null:
		return
	var t := clock()
	for b in bodies.size():
		var body := bodies[b]
		if b >= _near.size() or _near[b][0] > 90.0 or gone.has(_near[b][1]):
			body.position = Vector3(0, -300, 0)
			body_id[b] = 0
			continue
		var i: int = _near[b][1]
		var k := kind_of(i)
		var dm := PropDefs.dims_of(k)
		var id := Props.TRAFFIC | i
		if body_id[b] != id:
			body_id[b] = id
			(body.get_child(0) as CollisionShape3D).shape.size = dm * Vector3(0.94, 0.95, 0.97)
			body.set_meta("prop", id)
		var xf := car_xf(i, t)
		xf.origin.y += dm.y * 0.5
		body.transform = xf
		# Real velocity lets players surf on buses.
		body.constant_linear_velocity = -xf.basis.z * SPEED
		if Net.is_host():
			_bump(id, xf, dm)
		else:
			_bump_self(xf, dm)
	_metro_physics(d, t)


func _bump_self(xf: Transform3D, dm: Vector3) -> void:
	_knock(Game.me(), xf, dm)


## A car that meets a person knocks them over. A car that meets a giant's foot is no longer in traffic.
func _bump(id: int, xf: Transform3D, dm: Vector3) -> void:
	_knock(Game.me(), xf, dm)
	for p: Player in Game.world.players.all():
		if p.sc() > 3.5 and p.passenger_of == 0:
			var l := xf.affine_inverse() * p.global_position
			var r := p.h() * 0.13
			if absf(l.x) < dm.x * 0.5 + r and absf(l.z) < dm.z * 0.5 + r and p.global_position.y < 3.0:
				Game.world.props.wake(id)
				var n := Game.world.props.node(id)
				if n:
					var away := (xf.origin - p.global_position).normalized()
					n.linear_velocity = (away + Vector3.UP * 0.7) * (6.0 + p.sc()) + p.velocity * 0.4
					n.angular_velocity = Vector3(randf_range(-4, 4), randf_range(-2, 2), randf_range(-4, 4))
				Events.emit_event("kick_car", {"peer": p.peer, "pos": xf.origin})


func _knock(p: Player, xf: Transform3D, dm: Vector3) -> void:
	if p == null or p.sc() > 3.5 or p.mode in [Player.M.RAG, Player.M.DRIVE] or p.passenger_of != 0 or p.zone != "":
		return
	var l := xf.affine_inverse() * (p.global_position + Vector3.UP * p.h() * 0.3)
	if l.y > dm.y * 0.42 or l.y < -dm.y or absf(l.x) > dm.x * 0.5 + p.h() * 0.15 or l.z > 0.0 or l.z < -dm.z * 0.5 - p.h() * 0.3:
		return
	if p.sc() < 0.25 and l.y < -dm.y * 0.3 and absf(l.x) < dm.x * 0.38:
		return  # Small enough to pass underneath.
	p.start_rag(-xf.basis.z * SPEED * 1.1 + Vector3.UP * 4.5)
	Sfx.play("honk", xf.origin, 0, 1.0, 30)


# --- Crowds -----------------------------------------------------------------------------

const BARKS := ["Mind the crossing.", "Is that load-bearing?", "I have a two o'clock.", "Someone will be billed for this.", "Not on a Tuesday.", "Lovely shoes. Enormous.",
	"Do you have a permit for that height?", "The council will write a letter.", "I had just swept there.", "You are blocking the light.", "They let anyone be tall these days.", "Excuse me. Down here."]


func ped_state(c: Vector2i, i: int, t: float) -> Array:
	var h := absi(hash(Vector3i(c.x, c.y, i)))
	var side := 84.0 - (h % 5) * 0.55
	var o := 57.0 - side * 0.5
	var per := side * 4.0
	var sp := 1.15 + (h % 7) * 0.09
	var cw := (h / 7) % 2 == 0
	var stop := (h / 11) % 9 == 0
	var s := fposmod((0.0 if stop else t * sp) + per * i / PEDS + (h % 100) * 0.05, per)
	if not cw:
		s = per - s
	var a := _rect(s, side, side)
	var b := _rect(fposmod(s + (0.4 if cw else -0.4), per), side, side)
	var dir := (b - a).normalized()
	return [Vector3(c.x * 100.0 + o + a.x, CityGen.KERB, c.y * 100.0 + o + a.y), atan2(-dir.x, -dir.y), 0.0 if stop else sp / 1.3, h]


func _crowd(cp: Vector3, t: float, p: Player) -> void:
	var c0 := CityGen.chunk_of(cp)
	var n := [0, 0, 0, 0, 0, 0]
	var close: float = 16.0 * [0.6, 1.0, 1.5, 2.5][Settings.q()]
	var far: float = (110.0 + p.h() * 6.0) * [0.6, 0.85, 1.0, 1.4][Settings.q()]
	var hr := Game.hour()
	var busy := clampf(1.0 - absf(hr - 14.5) / 11.0, 0.12, 1.0) * (0.5 if Game.world.sky.rainy > 0.4 else 1.0)
	if Game.world.flood > 0.2 or p.zone != "":
		busy = 0.0
	for x in range(-1, 2):
		for z in range(-1, 2):
			var c := c0 + Vector2i(x, z)
			if not CityGen.in_city(c) or CityGen.is_sea(c):
				continue
			for i in int(PEDS * busy):
				var s := ped_state(c, i, t)
				var g: int = s[3] % 3
				var pos: Vector3 = s[0]
				var away_ := pos.distance_to(_eye)
				if away_ > far or not _seen(pos, 3.0):
					continue
				if away_ > close:
					g += 3
				if n[g] >= 220:
					continue
				var hop := 0.0
				if p.sc() > 3.0:
					var dd := pos.distance_to(p.global_position)
					# People step briskly out from under giants, without making a fuss.
					if dd < p.h() * 0.7:
						var away := (pos - p.global_position) * Vector3(1, 0, 1)
						pos += away.normalized() * (p.h() * 0.7 - dd)
						hop = absf(sin(t * 9.0 + i)) * 0.25
				var b := Basis(Vector3.UP, s[1]).scaled(Vector3.ONE * (0.92 + (s[3] % 13) * 0.012))
				peds[g].set_instance_transform(n[g], Transform3D(b, pos + Vector3.UP * hop))
				var col := Color.from_hsv((s[3] % 97) / 97.0, 0.5, 0.45 + (s[3] % 31) * 0.01)
				col.a = maxf(s[2], 0.02)
				peds[g].set_instance_custom_data(n[g], col)
				n[g] += 1
	for g in 6:
		peds[g].visible_instance_count = n[g]
	_bark -= get_process_delta_time()
	if _bark <= 0.0 and busy > 0.0 and p.zone == "":
		_bark = randf_range(9.0, 22.0)
		if absf(log(p.sc())) > 1.0 or randf() < 0.35:
			for i in PEDS:
				var s := ped_state(c0, i, t)
				if (s[0] as Vector3).distance_to(p.global_position) < 7.0 + p.h() * 2.0:
					Events.caption.emit("Passer-by", BARKS.pick_random())
					break


# --- Metro (elevated, because the tunnelling budget was shrunk) ---------------------------------

func _metro_len() -> float:
	return 2.0 * ((METRO_X.y - METRO_X.x) + (METRO_Z.y - METRO_Z.x)) * 100.0


## Track runs along the west and north roads of the ring; stations every quarter and corner.
func metro_xf(s: float) -> Transform3D:
	var w := (METRO_X.y - METRO_X.x) * 100.0
	var h := (METRO_Z.y - METRO_Z.x) * 100.0
	var per := _metro_len()
	var p := Vector2.ZERO
	var dir := Vector2.ZERO
	for i in 7:
		var o := (i - 3) * 5.0
		p += _rect(fposmod(s + o, per), w, h) / 7.0
	dir = (_rect(fposmod(s + 12.0, per), w, h) - _rect(fposmod(s - 12.0, per), w, h)).normalized()
	return Transform3D(Basis(Vector3.UP, atan2(-dir.x, -dir.y)), Vector3(METRO_X.x * 100 + 7 + p.x, RAIL_Y, METRO_Z.x * 100 + 7 + p.y))


## Stations sit mid-block on the vertical sides and by the corners of the horizontal ones.
func stops() -> Array:
	var out := []
	for c: Vector2i in CityGen.LANDMARKS:
		if CityGen.LANDMARKS[c] == "station":
			var best := 0.0
			var bd := 1e9
			var at := Vector3(c.x * 100 + 7, 0, c.y * 100 + 57)
			for i in int(_metro_len() / 5.0):
				var dd := (metro_xf(i * 5.0).origin * Vector3(1, 0, 1)).distance_to(at)
				if dd < bd:
					bd = dd
					best = i * 5.0
			if bd < 12.0:
				out.append(best)
	out.sort()
	return out


var _stops: Array = []
var _cycle := 0.0


## Distance along the track for train n: accelerate, cruise, brake, wait.
func train_s(n: int, t: float) -> float:
	var per := _metro_len()
	var tt := fposmod(t + n * _cycle / TRAINS, _cycle)
	for i in _stops.size():
		var a: float = _stops[i]
		var b: float = _stops[(i + 1) % _stops.size()] + (per if i == _stops.size() - 1 else 0.0)
		var run := (b - a) / 17.0 + 4.0
		if tt < STOP:
			return a
		tt -= STOP
		if tt < run:
			return lerpf(a, b, _ease(tt / run))
		tt -= run
	return _stops[0]


static func _ease(x: float) -> float:
	var k := 0.18
	if x < k: return x * x / (2.0 * k * (1.0 - k))
	if x > 1.0 - k: return 1.0 - (1.0 - x) * (1.0 - x) / (2.0 * k * (1.0 - k))
	return (x - k * 0.5) / (1.0 - k)


func _build_metro() -> void:
	_stops = stops()
	_cycle = 0.0
	for i in _stops.size():
		var gap: float = _stops[(i + 1) % _stops.size()] - _stops[i]
		if gap <= 0.0: gap += _metro_len()
		_cycle += STOP + gap / 17.0 + 4.0
	# Viaduct: a deck with real collision plus piers, in long pieces.
	var per := _metro_len()
	var n := int(per / 25.0)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	add_child(body)
	var k := MeshKit.new()
	var steel := Color(0.4, 0.55, 0.58)
	for i in n:
		var xf := metro_xf((i + 0.5) * per / n)
		var l := per / n + 0.6
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(4.6, 0.9, l)
		cs.shape = bs
		cs.transform = Transform3D(xf.basis, xf.origin - Vector3.UP * 0.95)
		body.add_child(cs)
		if _head:
			continue
		k.xf = Transform3D(xf.basis, xf.origin)
		k.box(Vector3(0, -0.95, 0), Vector3(4.6, 0.7, l), steel, Vector2(0.6, 0.5))
		for sx: int in [-1, 1]:
			k.box(Vector3(sx * 0.75, -0.52, 0), Vector3(0.1, 0.16, l), Color(0.55, 0.52, 0.5), Vector2(0.25, 0.9))
			k.box(Vector3(sx * 2.2, -0.3, 0), Vector3(0.12, 0.7, l), steel, Vector2(0.6, 0.5))
		k.box(Vector3(0, -4.5, 0), Vector3(0.7, 6.2, 0.7), steel, Vector2(0.6, 0.5), 0.08)
		k.box(Vector3(0, -1.6, 0), Vector3(4.8, 0.7, 0.7), steel, Vector2(0.6, 0.5), 0.05)
	if not _head:
		k.home()
		var mi := MeshInstance3D.new()
		mi.mesh = k.mesh()
		add_child(mi)
	for tr in TRAINS:
		var cars := []
		for c in 3:
			var b := AnimatableBody3D.new()
			b.collision_layer = 8
			b.collision_mask = 0
			b.sync_to_physics = false
			for bx: Array in [[Vector3(0, 0.05, 0), Vector3(2.5, 0.5, 13.4)], [Vector3(0, 3.05, 0), Vector3(2.5, 0.35, 13.4)],
					[Vector3(-1.2, 1.4, -3.9), Vector3(0.12, 2.8, 5.6)], [Vector3(-1.2, 1.4, 3.9), Vector3(0.12, 2.8, 5.6)],
					[Vector3(1.2, 1.4, -3.9), Vector3(0.12, 2.8, 5.6)], [Vector3(1.2, 1.4, 3.9), Vector3(0.12, 2.8, 5.6)]]:
				var s := CollisionShape3D.new()
				var q := BoxShape3D.new()
				q.size = bx[1]
				s.shape = q
				s.position = bx[0]
				b.add_child(s)
			if not _head:
				var v := MeshInstance3D.new()
				v.mesh = _carriage()
				b.add_child(v)
			add_child(b)
			cars.append(b)
		trains.append(cars)


static var _cm: Mesh


func _carriage() -> Mesh:
	if _cm:
		return _cm
	var k := MeshKit.new()
	var body := Color(0.8, 0.42, 0.1)
	var pm := Vector2(0.3, 0.3)
	k.box(Vector3(0, 0.05, 0), Vector3(2.5, 0.5, 13.4), Color(0.2, 0.2, 0.2), Vector2(0.7, 0.3), 0.04).box(Vector3(0, 3.05, 0), Vector3(2.5, 0.35, 13.4), Color(0.85, 0.82, 0.74), pm, 0.14)
	for sx: int in [-1, 1]:
		for z: float in [-3.9, 3.9]:
			k.box(Vector3(sx * 1.2, 0.75, z), Vector3(0.12, 1.1, 5.6), body, pm, 0.02).box(Vector3(sx * 1.2, 2.65, z), Vector3(0.12, 0.5, 5.6), Color(0.85, 0.82, 0.74), pm, 0.02)
			for i in 4: k.box(Vector3(sx * 1.2, 1.85, z - 2.7 + i * 1.8), Vector3(0.12, 1.2, 0.16), body, pm, 0.02)
			for i in 3: k.box(Vector3(sx * 0.95, 0.72, z - 1.8 + i * 1.8), Vector3(0.45, 0.12, 1.5), Color(0.16, 0.3, 0.32), Vector2(0.9, 0), 0.05)
	for z: int in [-1, 1]:
		k.box(Vector3(0, 0.75, z * 6.65), Vector3(2.4, 1.1, 0.12), body, pm, 0.03).box(Vector3(0, 2.75, z * 6.65), Vector3(2.4, 0.4, 0.12), Color(1, 0.6, 0.2), Vector2(0.3, 1.5), 0.03)
		for sx: int in [-1, 1]: k.ball(Vector3(sx * 0.85, 0.7, z * 6.72), Vector3(0.13, 0.13, 0.05), Color(1, 0.95, 0.85), Vector2(0.2, 2.5), 10)
	for i in 4: k.box(Vector3(0, 2.84, -5 + i * 3.33), Vector3(0.3, 0.05, 1.6), Color(1, 0.92, 0.78), Vector2(0.3, 2.2))
	_cm = k.mesh()
	return _cm


func _metro_physics(d: float, t: float) -> void:
	for n in trains.size():
		var s := train_s(n, t)
		var s2 := train_s(n, t + 0.05)
		var v := fposmod(s2 - s + 50.0, _metro_len()) - 50.0
		for c in 3:
			var xf := metro_xf(s - c * 14.0)
			var b: AnimatableBody3D = trains[n][c]
			b.transform = xf
			b.constant_linear_velocity = -xf.basis.z * v / 0.05
