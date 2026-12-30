class_name Props
extends Node3D
## Every object that is no longer dormant. The host owns the truth; clients hold copies.
## slot: 0 in the world, 1 pocketed, 2 carried, 3 ridden (holder is the driver), 4 built into a gadget.

const DYN := 1 << 33
const TRAFFIC := 1 << 32
const RADIUS := 380.0
const WHOMP := 0.15          ## Seconds of held breath before the resize lands.

enum { WORLD, POCKET, HAND, RIDE, GADGET }

var over := {}               ## id -> spec
var nodes := {}              ## id -> Prop
var next_id := DYN
var built := 0               ## mm sealed inside crafted gadgets; part of the ledger.
var vault := 0               ## mm hidden by the size thief; part of the ledger.
var _send := 0.0
var _cull := 0.0
var _busy := {}              ## id -> true while a resize is landing


func spec(id: int) -> Dictionary:
	if over.has(id):
		return over[id]
	if id & TRAFFIC and not id & DYN:
		return Game.world.traffic.spec(id) if Game.world.traffic else {}
	return Game.world.city.gen.spec(id)


func node(id: int) -> Prop:
	return nodes.get(id)


func pos_of(id: int) -> Vector3:
	var n := node(id)
	if n:
		return n.global_position
	var sp := spec(id)
	if sp.is_empty():
		return Vector3.ZERO
	if sp.holder != 0:
		var p := Game.world.players.get_player(sp.holder)
		if p:
			return p.global_position
	return sp.xf.origin


func held_by(peer: int, slot := -1) -> Array[int]:
	var a: Array[int] = []
	for id: int in over:
		var sp: Dictionary = over[id]
		if sp.holder == peer and (slot < 0 or sp.slot == slot):
			a.append(id)
	return a


# --- Host: changing the world -------------------------------------------------

## Turns a dormant thing into a real one.
func wake(id: int) -> Dictionary:
	if over.has(id):
		return over[id]
	var sp := spec(id)
	if sp.is_empty():
		return {}
	sp = sp.duplicate()
	put(sp)
	return sp


## Host: store and broadcast a spec.
func put(sp: Dictionary) -> void:
	var n := node(sp.id)
	if n and sp.slot == WORLD and n.spec.slot == WORLD and not sp.has("_move"):
		sp.xf = n.global_transform
	sp.erase("_move")
	_put.rpc(sp)


@rpc("authority", "call_local", "reliable")
func _put(sp: Dictionary) -> void:
	var fresh := not over.has(sp.id)
	over[sp.id] = sp
	if fresh:
		if CityGen.is_city_id(sp.id):
			Game.world.city.hide_dormant(sp.id)
		elif sp.id & TRAFFIC and Game.world.traffic:
			Game.world.traffic.remove(sp.id)
	_sync_node(sp)
	if sp.holder != 0 or not fresh:
		Game.world.players.props_changed(sp)


func _near(p: Vector3) -> bool:
	for q: Player in Game.world.players.all():
		if (Net.is_host() or q.is_local) and q.global_position.distance_to(p) < RADIUS:
			return true
	return false


func _sync_node(sp: Dictionary) -> void:
	var n := node(sp.id)
	var want: bool = sp.slot == WORLD and (_near(sp.xf.origin) or (sp.size > 20000 and Zones.at(sp.xf.origin) == ""))
	if not want:
		if n:
			nodes.erase(sp.id)
			n.queue_free()
		return
	if n == null:
		n = Prop.new()
		n.setup(sp)
		nodes[sp.id] = n
		add_child(n)
		return
	n.spec = sp
	if n.global_position.distance_to(sp.xf.origin) > 0.01:
		n.global_transform = sp.xf
		n.net_to = sp.xf
	n.refresh()
	if n._anim < 0.0:
		n.set_shown(sp.size)


func spawn(kind: String, xf: Transform3D, size := 0, extra := {}) -> Dictionary:
	next_id += 1
	var sp := CityGen.make_spec(next_id, kind, next_id & 0xffff, xf, Vector3.ZERO, size)
	sp.merge(extra, true)
	put(sp)
	return sp


## Host: remove for good. Any stolen size inside goes back to the taker (or the vault), so nothing is destroyed.
func consume(id: int, taker: Player = null) -> void:
	var sp := wake(id)
	if sp.is_empty():
		return
	var delta: int = sp.size - sp.gen
	if taker:
		taker.host_tank(delta)
	else:
		vault += delta
	_gone.rpc(id)


## Host: undo everything that happened to a city thing. It is back where the city put it, as if never touched.
func send_home(id: int) -> void:
	var sp: Dictionary = over.get(id, {})
	if sp.is_empty():
		return
	vault += sp.size - sp.gen
	_home.rpc(id)


@rpc("authority", "call_local", "reliable")
func _home(id: int) -> void:
	over.erase(id)
	var n := node(id)
	if n:
		nodes.erase(id)
		n.queue_free()
	if CityGen.is_city_id(id):
		Game.world.city.show_dormant(id)
	elif Game.world.traffic:
		Game.world.traffic.gone.erase(id & 0xffff)


@rpc("authority", "call_local", "reliable")
func _gone(id: int) -> void:
	# Keep a tombstone for city props so they never regenerate.
	if CityGen.is_city_id(id) or id & TRAFFIC:
		var sp: Dictionary = spec(id).duplicate()
		sp.size = sp.gen
		sp.slot = GADGET
		sp.holder = 0
		over[id] = sp
		Game.world.city.hide_dormant(id)
		if id & TRAFFIC and Game.world.traffic:
			Game.world.traffic.remove(id)
	else:
		over.erase(id)
	var n := node(id)
	if n:
		nodes.erase(id)
		n.queue_free()


## The conservation law. Must always be zero.
func audit() -> int:
	var sum := vault + built
	for id: int in over:
		sum += int(over[id].size) - int(over[id].gen)
	for p: Player in Game.world.players.all():
		sum += p.size_mm - Player.NORMAL + p.tank_mm
	for t: String in Game.world.players.saved:
		var d: Dictionary = Game.world.players.saved[t]
		if not d.get("online", false):
			sum += int(d.size) - Player.NORMAL + int(d.tank)
	return sum + (Game.world.residents.audit() if Game.world.residents else 0) + (Game.world.shows.audit() if Game.world.shows else 0) + (Game.world.folk.audit() if Game.world.folk else 0)


# --- Resizing -------------------------------------------------------------------

## Target size for a charge of 0..1, in log space so every charge step feels the same.
static func preview(sp: Dictionary, give: bool, charge: float, tank: int, room: int) -> int:
	var now: int = sp.size
	var c := clampf(charge, 0.0, 1.0)
	if give:
		var top := mini(PropDefs.max_mm(sp), now + tank)
		return now if top <= now else roundi(now * pow(float(top) / now, c))
	var low := PropDefs.min_mm(sp)
	return now if low >= now else maxi(roundi(now * pow(float(low) / now, c)), now - room)


## Host: a player fired the Sizer at a prop.
func resize(p: Player, id: int, give: bool, charge: float) -> void:
	if _busy.has(id):
		return
	var sp := spec(id)
	if sp.is_empty() or sp.slot != WORLD:
		return
	var at := pos_of(id)
	var reach: float = p.reach() + sp.dims.length() * sp.size / sp.base * Zones.mag(at) * 0.6
	if at.distance_to(p.global_position) > reach * 1.4 + 2.0:
		return
	if sp.get("locked", false):
		p.host_tell("%s cannot be resized yet." % PropDefs.title(sp).capitalize())
		return
	var target := preview(sp, give, charge, p.tank_mm, p.cap_mm - p.tank_mm)
	if give:
		target = fit(sp, target)
	if target == sp.size:
		if give:
			p.host_tell("The Sizer is empty." if p.tank_mm <= 0 else "No room to grow there.")
		else:
			p.host_tell("The Sizer is full." if p.tank_mm >= p.cap_mm else "It is as small as it goes.")
		return
	p.host_tank(int(sp.size) - target)
	commit(id, target, p.global_position + Vector3.UP * p.h() * 0.6, p.peer)


## Host: applies a size after the held breath. Whoever calls has already balanced the ledger.
func commit(id: int, target: int, src: Vector3, by := 0) -> void:
	var sp := wake(id).duplicate()
	var before: int = sp.size
	# The ledger changes now; the body changes when the effect lands.
	sp.size = target
	over[id] = sp
	_busy[id] = true
	_fx.rpc(id, before, target, src, by)
	await get_tree().create_timer(WHOMP, false).timeout
	_busy.erase(id)
	if not over.has(id):
		return
	sp = over[id].duplicate()
	var n := node(id)
	if n:
		sp.xf = n.global_transform
	var m := Zones.mag(sp.xf.origin)
	# Keep the lowest point where it was, so things grow up out of the floor and not through it.
	var half := _half_height(sp, sp.xf.basis)
	sp.xf.origin.y += half * (target - before) / float(sp.base) * m + 0.002
	sp["_move"] = true
	put(sp)
	_after_resize(sp, before, target, by)


static func _half_height(sp: Dictionary, b: Basis) -> float:
	var d: Vector3 = sp.dims * 0.5
	return absf(b.x.y) * d.x + absf(b.y.y) * d.y + absf(b.z.y) * d.z


func _after_resize(sp: Dictionary, before: int, target: int, by: int) -> void:
	var at: Vector3 = sp.xf.origin
	var big := maxi(before, target) / 1000.0 * Zones.mag(at)
	var e: Vector3 = sp.dims * (float(target) / sp.base) * Zones.mag(at)
	if target > before:
		# Anyone standing on a growing thing gets launched. This is a feature.
		for q: Player in Game.world.players.all():
			var l: Vector3 = sp.xf.affine_inverse() * q.global_position
			if absf(l.x) < e.x * 0.5 + 0.2 and absf(l.z) < e.z * 0.5 + 0.2 and l.y < e.y * 0.5 and l.y > -e.y * 0.6 and q.passenger_of == 0:
				q.launch.rpc(at + Vector3.UP * (e.y * 0.5 + 0.05) + Vector3(q.global_position.x - at.x, 0, q.global_position.z - at.z),
					Vector3.UP * clampf(sqrt(20.0 * (target - before) / 1000.0), 2.0, 45.0))
	if PropDefs.is_building(sp.kind) or before > 3000:
		disturb(AABB(at - e * 0.5 - Vector3.ONE * 0.5, e + Vector3(1, 1, 1)).expand(at + Vector3.UP * before / 1000.0))
	var r := clampf(big * 1.6, 1.0, 40.0)
	shock(at, r, clampf(big * 1.2, 1.0, 12.0), sp.id)
	Events.emit_event("steal" if target < before else "give", {"peer": by, "id": sp.id, "kind": sp.kind, "title": PropDefs.title(sp),
		"from": before, "to": target, "pos": at})


@rpc("authority", "call_local", "reliable")
func _fx(id: int, before: int, after: int, src: Vector3, by: int) -> void:
	var at := pos_of(id)
	var sp := spec(id)
	var big := maxi(before, after) / 1000.0 * Zones.mag(at)
	Game.world.fx.resize_begin(at, src, big, after > before, by)
	await get_tree().create_timer(WHOMP, false).timeout
	if Net.active:
		# One frame later the new spec has arrived, so the pop animates from the old size.
		await get_tree().process_frame
		var n := node(id)
		if n:
			n.pop(before)
			at = n.global_position
		Game.world.fx.resize_land(at, big, sp.dims, after > before)
		Events.resized.emit({"id": id, "from": before, "to": after, "pos": at, "peer": by})


## Largest size up to `target` that fits without pushing through walls.
func fit(sp: Dictionary, target: int) -> int:
	var sh := BoxShape3D.new()
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sh
	q.collision_mask = 1
	q.margin = 0.0
	var n := node(sp.id)
	var xf: Transform3D = n.global_transform if n else sp.xf
	var m := Zones.mag(xf.origin)
	if n:
		q.exclude = [n.get_rid()]
	var lo: int = sp.size
	var hi := target
	var half := _half_height(sp, xf.basis)
	var ok := func(mm: int) -> bool:
		var k: float = float(mm) / sp.base * m
		sh.size = sp.dims * k * 0.94
		q.transform = Transform3D(xf.basis, xf.origin + Vector3.UP * (half * (mm - sp.size) / float(sp.base) * m + half * k * 0.07))
		for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 12):
			var hid := Game.world.city.id_from_shape(hit.collider, hit.shape)
			if hid == sp.id:
				continue
			# Street furniture gets shoved aside; buildings and ground do not.
			if hid != 0 and not PropDefs.is_building(spec(hid).kind) and spec(hid).size < mm:
				continue
			return false
		return true
	if ok.call(hi):
		return hi
	for i in 8:
		var mid := (lo + hi) / 2
		if ok.call(mid):
			lo = mid
		else:
			hi = mid
	return lo


## Host: wakes dormant props in a box so they fall, tip or scatter.
func disturb(box: AABB, impulse := Vector3.ZERO) -> void:
	for id in Game.world.city.dormant_in(box, 24):
		if PropDefs.is_building(spec(id).kind):
			continue
		wake(id)
		var n := node(id)
		if n and impulse != Vector3.ZERO:
			n.apply_central_impulse(impulse * n.mass)


## Host: radial shove.
func shock(at: Vector3, r: float, power: float, except := 0) -> void:
	for id: int in nodes:
		var n: Prop = nodes[id]
		if id == except or n.freeze:
			continue
		var d := n.global_position - at
		if d.length() < r:
			n.sleeping = false
			n.apply_central_impulse((d.normalized() + Vector3.UP * 0.8) * power * (1.0 - d.length() / r) * n.mass)


func impact(n: Prop, speed: float, _other: Node) -> void:
	var big: float = n.extents().length()
	_thud.rpc(n.global_position, big, speed)
	if PropDefs.has(n.spec.kind, "break") and speed > 9.0 + 2.0 * sqrt(big):
		shatter(n.id)


@rpc("authority", "call_local", "unreliable")
func _thud(at: Vector3, big: float, speed: float) -> void:
	Game.world.fx.thud(at, big, speed)


## Host: breaking never destroys size, it just rearranges it into wreckage.
func shatter(id: int) -> void:
	var sp := wake(id).duplicate()
	if sp.is_empty() or sp.kind == "scrap":
		return
	var old_kind: String = sp.kind
	var d := PropDefs.dims_of("scrap")
	var b := PropDefs.base_mm(d)
	sp.merge({"kind": "scrap", "dims": d, "base": b, "title": "wrecked " + PropDefs.K[old_kind][0]}, true)
	var n := node(id)
	if n:
		sp.xf = n.global_transform
		nodes.erase(id)
		n.queue_free()
	sp["_move"] = true
	put(sp)
	_burst.rpc(sp.xf.origin, sp.size / 1000.0)
	Events.emit_event("smash", {"kind": old_kind, "pos": sp.xf.origin, "peer": 0, "title": PropDefs.K[old_kind][0]})


@rpc("authority", "call_local", "reliable")
func _burst(at: Vector3, big: float) -> void:
	Game.world.fx.debris(at, big)


# --- Holding ----------------------------------------------------------------------

func take(id: int, peer: int, slot: int) -> void:
	var sp := wake(id).duplicate()
	sp.holder = peer
	sp.slot = slot
	put(sp)


func release(id: int, xf: Transform3D, vel := Vector3.ZERO) -> void:
	var sp: Dictionary = over[id].duplicate()
	sp.holder = 0
	sp.slot = WORLD
	sp.xf = xf
	sp["_move"] = true
	put(sp)
	var n := node(id)
	if n and not n.freeze:
		n.linear_velocity = vel


# --- Simulation upkeep --------------------------------------------------------------

func _physics_process(d: float) -> void:
	_cull -= d
	if _cull <= 0.0:
		_cull = 0.7
		for id: int in over:
			if over[id].slot == WORLD and not _busy.has(id):
				var n := node(id)
				if n and Net.is_host():
					over[id].xf = n.global_transform
				_sync_node(over[id])
	if not Net.is_host():
		return
	for id: int in nodes:
		var n: Prop = nodes[id]
		if n.freeze or n.sleeping:
			continue
		_buoy(n)
		if "balloon" in n.spec.get("mods", []):
			_float(n)
		if n.global_position.y < Zones.DEPTH - 260.0 or (n.global_position.y < -40.0 and n.global_position.y > Zones.DEPTH + 300.0):
			lost_and_found(id)
			break
	_send -= d
	if _send <= 0.0:
		_send = 1.0 / 15.0
		_broadcast()


func _buoy(n: Prop) -> void:
	var wy := Game.world.water_y(n.global_position)
	var e := n.extents()
	var under := wy - (n.global_position.y - e.y * 0.5)
	if under > 0.0:
		var f := clampf(under / maxf(e.y, 0.05), 0.0, 1.0)
		var lift := 2.6 if PropDefs.has(n.spec.kind, "boat") else (1.5 if n.spec.kind in ["crate", "barrel", "apple", "sofa", "suitcase"] else 0.85)
		n.apply_central_force(Vector3.UP * n.mass * 9.8 * lift * f)
		n.linear_velocity *= 1.0 - 0.03 * f
		n.angular_velocity *= 1.0 - 0.06 * f
		n.apply_torque(n.global_basis.y.cross(Vector3.UP) * n.mass * e.length() * 4.0 * f)
		n.apply_central_force(Game.world.current_at(n.global_position) * n.mass * f)


## Balloons rise until they are bored, about four storeys up, then hang there drifting.
func _float(n: Prop) -> void:
	n.sleeping = false
	var p := n.global_position
	var top := (26.0 if p.y > -40.0 else Zones.DEPTH + 40.0) + absi(n.id % 9)
	var want := clampf((top - p.y) * 0.35, -1.5, 2.6)
	var g := 9.8 * Game.world.grav
	n.apply_central_force(Vector3(sin(Game.time * 0.2 + n.id) * 0.35, g + (want - n.linear_velocity.y) * 2.2, cos(Game.time * 0.17 + n.id) * 0.35) * n.mass)
	n.apply_torque(n.global_basis.y.cross(Vector3.UP) * n.mass * n.extents().length() * 2.0)
	n.linear_velocity *= 0.995
	n.angular_velocity *= 0.97


## Important objects can never be lost: they turn up at the Lost and Found by the phone box.
func lost_and_found(id: int) -> void:
	var sp: Dictionary = over[id].duplicate()
	var n := node(id)
	sp.xf = Transform3D(Basis(), Vector3(72 + randf_range(-3, 3), 1.0 + sp.size / 1000.0, 29))
	sp["_move"] = true
	put(sp)
	if n:
		n.linear_velocity = Vector3.ZERO
		n.angular_velocity = Vector3.ZERO


func _broadcast() -> void:
	if Net.roster.size() < 2:
		return
	var b := StreamPeerBuffer.new()
	var c := 0
	for id: int in nodes:
		var n: Prop = nodes[id]
		if n.freeze or n.sleeping and Engine.get_physics_frames() % 60 > 4:
			continue
		b.put_64(id)
		for i in 3:
			b.put_float(n.global_position[i])
		var q := n.global_basis.get_rotation_quaternion()
		for v: float in [q.x, q.y, q.z, q.w]:
			b.put_16(int(clampf(v, -1, 1) * 32000))
		c += 1
		if c >= 40:
			_xforms.rpc(b.data_array)
			b = StreamPeerBuffer.new()
			c = 0
	if c > 0:
		_xforms.rpc(b.data_array)


@rpc("authority", "call_remote", "unreliable_ordered")
func _xforms(data: PackedByteArray) -> void:
	var b := StreamPeerBuffer.new()
	b.data_array = data
	while b.get_available_bytes() >= 28:
		var id := b.get_64()
		var p := Vector3(b.get_float(), b.get_float(), b.get_float())
		var q := Quaternion(b.get_16() / 32000.0, b.get_16() / 32000.0, b.get_16() / 32000.0, b.get_16() / 32000.0).normalized()
		if over.has(id):
			over[id].xf = Transform3D(Basis(q), p)
			var n := node(id)
			if n:
				n.net_to = over[id].xf


func snapshot() -> Dictionary:
	for id: int in nodes:
		if over.has(id):
			over[id].xf = nodes[id].global_transform
	return {"over": over, "next": next_id, "vault": vault, "built": built}


func restore(d: Dictionary) -> void:
	next_id = d.next
	vault = d.vault
	built = d.get("built", 0)
	for id: int in d.over:
		over[id] = d.over[id]
		if CityGen.is_city_id(id):
			Game.world.city.hide_dormant(id)
		_sync_node(over[id])


## Sent to one joining peer in slices, so a long-played city does not become one giant packet.
func send_all(peer: int) -> void:
	var part := {}
	snapshot()
	for id: int in over:
		part[id] = over[id]
		if part.size() >= 60:
			_slice.rpc_id(peer, part)
			part = {}
	_slice.rpc_id(peer, part)


@rpc("authority", "call_remote", "reliable")
func _slice(part: Dictionary) -> void:
	restore({"over": part, "next": 0, "vault": 0})
