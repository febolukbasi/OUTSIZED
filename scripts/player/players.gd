class_name Players
extends Node3D
## Every player, plus the single door through which clients ask the host for anything.
## Requests never carry results: the host re-derives everything it can and checks the rest.

const POCKETS := 8

var list := {}               ## peer -> Player
var local: Player
var saved := {}              ## token -> stored player, so people can come and go.
var asks := {}               ## Host: consent requests waiting for an answer.
var _ask_n := 0


func all() -> Array:
	return list.values()


func get_player(id: int) -> Player:
	return list.get(id)


func other_count() -> int:
	return list.size() - 1


# --- Joining and leaving -----------------------------------------------------------

func host_add(id: int) -> void:
	var tok: String = Net.roster[id].token
	var st: Dictionary = saved.get(tok, {})
	var at: Vector3 = st.get("pos", Game.world.spawn_point(list.size()))
	for p: int in list:
		_add.rpc_id(id, p, (list[p] as Player).global_position)
	_add.rpc(id, at)
	var pl := get_player(id)
	if not st.is_empty():
		pl.size_mm = st.size
		pl.tank_mm = st.tank
		pl.cap_mm = st.cap
		pl.gadgets = st.gadgets
		pl.coins = st.coins
		pl.last_door = st.get("door", pl.last_door)
		saved[tok].online = true
		pl._resize_body()
	for p: Player in all():
		p.host_sync()
	if not st.is_empty():
		for pid: int in st.get("items", []):
			if Game.world.props.over.has(pid):
				Game.world.props.take(pid, id, Props.POCKET)


@rpc("authority", "call_local", "reliable")
func _add(id: int, at: Vector3) -> void:
	if list.has(id):
		return
	var p := Player.new()
	p.setup(id)
	list[id] = p
	add_child(p)
	p.global_position = at
	p.net_pos = at
	if p.is_local:
		local = p
		Game.world.local_ready(p)


func store(p: Player) -> void:
	if not Net.roster.has(p.peer):
		return
	var items: Array = []
	for id in Game.world.props.held_by(p.peer):
		items.append(id)
	saved[Net.roster[p.peer].token] = {"size": p.size_mm, "tank": p.tank_mm, "cap": p.cap_mm, "gadgets": p.gadgets,
		"coins": p.coins, "pos": p.global_position, "door": p.last_door, "items": items, "online": true, "name": Net.name_of(p.peer)}


func host_remove(id: int) -> void:
	var p := get_player(id)
	if p == null:
		return
	if p.ride_id:
		dismount(p)
	for q: Player in all():
		if absi(q.passenger_of) == id:
			set_passenger.rpc(q.peer, 0, q.global_position)
	store(p)
	saved[Net.roster[id].token].online = false
	# Pocketed things wait safely with their owner until they come back.
	for pid in Game.world.props.held_by(id):
		var sp: Dictionary = Game.world.props.over[pid].duplicate()
		sp.holder = -1
		Game.world.props.put(sp)
	_remove.rpc(id)


@rpc("authority", "call_local", "reliable")
func _remove(id: int) -> void:
	var p := get_player(id)
	if p:
		list.erase(id)
		p.queue_free()


func props_changed(sp: Dictionary) -> void:
	for p: Player in all():
		if sp.holder == p.peer and sp.slot == Props.HAND:
			p.carry_id = sp.id
		elif p.carry_id == sp.id:
			p.carry_id = 0
		if p.ride_id == sp.id and sp.slot != Props.RIDE:
			p.ride_id = 0
		if p.ride_id == sp.id:
			p.refresh_ride()
	Game.world.carry_visuals(sp)


func _me() -> Player:
	return get_player(Net.sender()) if Net.is_host() else null


func _within(p: Player, at: Vector3, slack := 1.6) -> bool:
	return p.global_position.distance_to(at) < p.reach() * slack + 3.0


# --- The Sizer ------------------------------------------------------------------------

@rpc("any_peer", "call_local", "reliable")
func req_resize(id: int, give: bool, charge: float) -> void:
	var p := _me()
	if p and p.mode != Player.M.RAG:
		Game.world.props.resize(p, id, give, clampf(charge, 0, 1))


@rpc("any_peer", "call_local", "reliable")
func req_self(give: bool, charge: float) -> void:
	var p := _me()
	if p == null or p.ride_id or p._grow >= 0.0:
		return
	p.host_resize(self_target(p, give, charge, p.tank_mm, p.cap_mm - p.tank_mm), p)


static func self_target(p: Player, give: bool, charge: float, tank: int, room: int) -> int:
	var c := clampf(charge, 0, 1)
	if give:
		var top := mini(Player.MAX_MM, p.size_mm + tank)
		return p.size_mm if top <= p.size_mm else roundi(p.size_mm * pow(float(top) / p.size_mm, c))
	return maxi(roundi(p.size_mm * pow(float(Player.MIN_MM) / p.size_mm, c)), p.size_mm - room)


## Resizing somebody else always asks them first.
@rpc("any_peer", "call_local", "reliable")
func req_other(who: int, give: bool, charge: float) -> void:
	var p := _me()
	var q := get_player(who)
	if p == null or q == null or p == q or not _within(p, q.global_position):
		return
	var target := self_target(q, give, charge, p.tank_mm, p.cap_mm - p.tank_mm)
	_ask(p, q, "%s would like to make you %s. (%s)" % [Net.name_of(p.peer), "bigger" if give else "smaller", Game.size_text(target)],
		func() -> void: q.host_resize(target, p))


## Host: ask a player something; run `yes` only if they agree.
func _ask(from: Player, to: Player, text: String, yes: Callable) -> void:
	for k: int in asks:
		if asks[k].from == from.peer and asks[k].to == to.peer:
			return
	_ask_n += 1
	asks[_ask_n] = {"from": from.peer, "to": to.peer, "yes": yes}
	_asked.rpc_id(to.peer, _ask_n, text)
	from.host_tell("Asking %s..." % Net.name_of(to.peer))
	var n := _ask_n
	await get_tree().create_timer(12.0).timeout
	asks.erase(n)


@rpc("authority", "call_local", "reliable")
func _asked(n: int, text: String) -> void:
	Game.world.hud.ask(text, func(ok: bool) -> void: answer.rpc_id(1, n, ok))


@rpc("any_peer", "call_local", "reliable")
func answer(n: int, ok: bool) -> void:
	if not Net.is_host() or not asks.has(n) or asks[n].to != Net.sender():
		return
	var a: Dictionary = asks[n]
	asks.erase(n)
	var f := get_player(a.from)
	if ok and f and get_player(a.to):
		(a.yes as Callable).call()
	elif f:
		f.host_tell("%s politely declined." % Net.name_of(a.to))


# --- Hands and pockets -------------------------------------------------------------------

static func pocketable(p: Player, sp: Dictionary) -> bool:
	return float(sp.size) / p.size_mm <= 0.26


static func carryable(p: Player, sp: Dictionary) -> bool:
	return float(sp.size) / p.size_mm <= 1.3 and not sp.get("fixed", false)


@rpc("any_peer", "call_local", "reliable")
func req_pocket(id: int) -> void:
	var p := _me()
	var sp := Game.world.props.spec(id)
	if p == null or sp.is_empty() or sp.slot != Props.WORLD or not _within(p, Game.world.props.pos_of(id)):
		return
	if sp.get("fixed", false):
		p.host_tell("It is attached to something. Everything, possibly.")
	elif not pocketable(p, sp):
		p.host_tell("Too big for a pocket. Steal some size first.")
	elif Game.world.props.held_by(p.peer, Props.POCKET).size() >= POCKETS:
		p.host_tell("Your pockets are full.")
	else:
		var at := Game.world.props.pos_of(id)
		Game.world.props.take(id, p.peer, Props.POCKET)
		_blip.rpc("pocket", at)
		Events.emit_event("pocket", {"peer": p.peer, "id": id, "kind": sp.kind, "title": PropDefs.title(sp), "size": sp.size, "base": sp.base, "pos": at})


@rpc("any_peer", "call_local", "reliable")
func req_carry(id: int) -> void:
	var p := _me()
	var sp := Game.world.props.spec(id)
	if p == null or sp.is_empty() or sp.slot != Props.WORLD or p.carry_id or not _within(p, Game.world.props.pos_of(id), 0.8):
		return
	if carryable(p, sp):
		Game.world.props.take(id, p.peer, Props.HAND)


## Put down, unfold or throw something you hold.
@rpc("any_peer", "call_local", "reliable")
func req_release(id: int, at: Vector3, facing: float, vel: Vector3) -> void:
	var p := _me()
	var sp := Game.world.props.spec(id)
	if p == null or sp.is_empty() or sp.holder != p.peer or not sp.slot in [Props.POCKET, Props.HAND] or not at.is_finite():
		return
	if at.distance_to(p.global_position) > p.reach() + p.h():
		at = p.eye() + p.look() * p.h()
	var b := Basis(Vector3.UP, facing)
	var hh: float = sp.dims.y * 0.5 * PropDefs.scale_of(sp) * Zones.mag(at)
	Game.world.props.release(id, Transform3D(b, at + Vector3.UP * (hh + 0.005)), vel.limit_length((56.0 if Gadgets.has(p, "pitcher") else 28.0) * sqrt(p.sc())))
	_blip.rpc("unpocket", at)
	Events.emit_event("drop", {"peer": p.peer, "id": id, "kind": sp.kind, "title": PropDefs.title(sp), "pos": at, "size": sp.size, "vel": vel.length()})


@rpc("authority", "call_local", "unreliable")
func _blip(snd: String, at: Vector3) -> void:
	Sfx.play(snd, at, -4)


@rpc("any_peer", "call_local", "unreliable")
func req_push(id: int, v: Vector3) -> void:
	var p := _me()
	var n := Game.world.props.node(id)
	if p and n and not n.freeze and _within(p, n.global_position, 0.6 + p.sc() * 0.3):
		n.sleeping = false
		var ratio := clampf(p.sc() * p.sc() * 90.0 / n.mass, 0.0, 1.0)
		n.apply_central_impulse(v.limit_length(30.0) * n.mass * ratio * 0.35)


@rpc("any_peer", "call_local", "reliable")
func req_yank(id: int) -> void:
	var p := _me()
	if p == null or not _within(p, Game.world.props.pos_of(id), 2.4):
		return
	var sp := Game.world.props.wake(id)
	var n := Game.world.props.node(id)
	if n and not n.freeze and carryable(p, sp):
		n.linear_velocity = (p.eye() - n.global_position).limit_length(1.0) * 14.0 * sqrt(p.sc()) + Vector3.UP * 3.0


## Heavy feet: giants shake the street and anything standing on it.
@rpc("any_peer", "call_local", "unreliable")
func req_stomp(power: float) -> void:
	var p := _me()
	if p == null or p.sc() < 3.0:
		return
	var r := p.h() * 0.9
	Game.world.props.disturb(AABB(p.global_position - Vector3(r, 1, r) * 0.45, Vector3(r, p.h() * 0.4, r) * 0.9), Vector3.UP * 2.0)
	Game.world.props.shock(p.global_position, r * 1.5, clampf(power, 0, 4) * 3.0)
	_stomped.rpc(p.global_position, p.sc())
	Events.emit_event("stomp", {"peer": p.peer, "pos": p.global_position, "size": p.size_mm})


@rpc("authority", "call_local", "unreliable")
func _stomped(at: Vector3, s: float) -> void:
	Game.world.fx.resize_land(at, s * 1.2, Vector3(1, 0.1, 1), true, true)


# --- Vehicles and passengers ------------------------------------------------------------------

@rpc("any_peer", "call_local", "reliable")
func req_ride(id: int) -> void:
	var p := _me()
	var sp := Game.world.props.spec(id)
	if p == null or sp.is_empty() or p.ride_id or p.passenger_of or sp.slot != Props.WORLD:
		return
	var at := Game.world.props.pos_of(id)
	if not _within(p, at, 0.6 + sp.size / 1000.0 / p.reach()) or not VehicleKit.can_ride(p, sp):
		return
	mount(p, id)
	Events.emit_event("ride", {"peer": p.peer, "id": id, "kind": sp.kind, "title": PropDefs.title(sp), "pos": at, "mods": sp.get("mods", [])})


## Host: put a player in the driving seat.
func mount(p: Player, id: int) -> void:
	var sp := Game.world.props.wake(id)
	var at := Game.world.props.pos_of(id)
	if p.ride_id:
		dismount(p)
	var n := Game.world.props.node(id)
	var xf: Transform3D = n.global_transform if n else sp.xf
	Game.world.props.take(id, p.peer, Props.RIDE)
	var facing := -xf.basis.z
	_mount.rpc(p.peer, id, xf.origin - Vector3.UP * sp.dims.y * 0.5 * PropDefs.scale_of(sp) * Zones.mag(at) + Vector3.UP * 0.03, atan2(-facing.x, -facing.z))


@rpc("authority", "call_local", "reliable")
func _mount(who: int, id: int, at: Vector3, y: float) -> void:
	var p := get_player(who)
	if p == null:
		return
	p.ride_id = id
	p.global_position = at
	p.net_pos = at
	p._last_ok = Vector3.ZERO
	p.yaw = y
	p.net_yaw = y
	p.velocity = Vector3.ZERO
	p.mode = Player.M.DRIVE
	p._resize_body()
	p.refresh_ride()


@rpc("any_peer", "call_local", "reliable")
func req_dismount() -> void:
	var p := _me()
	if p == null:
		return
	if p.passenger_of != 0:
		var c := get_player(absi(p.passenger_of))
		var at := p.global_position + (Vector3.UP * c.h() * 0.2 + c.forward() * c.h() * 0.4 if c else Vector3.ZERO)
		set_passenger.rpc(p.peer, 0, at)
	elif p.ride_id:
		dismount(p)


func dismount(p: Player) -> void:
	var id := p.ride_id
	var sp := Game.world.props.spec(id)
	var k := PropDefs.scale_of(sp) * Zones.mag(p.global_position)
	var e: Vector3 = sp.dims * k
	var side := Vector3.RIGHT.rotated(Vector3.UP, p.yaw)
	var from := p.global_position
	for q: Player in all():
		if q.passenger_of == p.peer:
			set_passenger.rpc(q.peer, 0, from - side * (e.x * 0.5 + q.h() * 0.4) + Vector3.UP * 0.1)
	var out := from - side * (e.x * 0.5 + p.h() * 0.35)
	var ray := PhysicsRayQueryParameters3D.create(from + Vector3.UP * e.y * 0.6, out + Vector3.UP * e.y * 0.6, 1)
	if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
		out = from + Vector3.UP * (e.y + 0.05)
	_unmount.rpc(p.peer, out, p.velocity * 0.4)
	Game.world.props.release(id, Transform3D(Basis(Vector3.UP, p.yaw), from + Vector3.UP * (e.y * 0.5 + 0.02)), p.velocity)


@rpc("authority", "call_local", "reliable")
func _unmount(who: int, at: Vector3, v: Vector3) -> void:
	var p := get_player(who)
	if p == null:
		return
	p.ride_id = 0
	p.refresh_ride()
	p.col.rotation.y = 0.0
	if p.mode == Player.M.DRIVE:
		p.mode = Player.M.WALK
	p._resize_body()
	p.launch(at, v)


## Hop into someone's vehicle, or (if tiny) into their pocket.
@rpc("any_peer", "call_local", "reliable")
func req_board(who: int) -> void:
	var p := _me()
	var q := get_player(who)
	if p == null or q == null or p == q or p.passenger_of or not _within(p, q.global_position):
		return
	if q.ride_id:
		set_passenger.rpc(p.peer, who, Vector3.ZERO)
	elif p.size_mm < q.size_mm * 0.35:
		_ask(p, q, "%s would like to travel in your pocket." % Net.name_of(p.peer), func() -> void: set_passenger.rpc(p.peer, -who, Vector3.ZERO))


@rpc("any_peer", "call_local", "reliable")
func req_pocket_friend(who: int) -> void:
	var p := _me()
	var q := get_player(who)
	if p == null or q == null or p == q or q.passenger_of or not _within(p, q.global_position):
		return
	if q.size_mm < p.size_mm * 0.35:
		_ask(p, q, "%s would like to put you in their pocket." % Net.name_of(p.peer), func() -> void: set_passenger.rpc(who, -p.peer, Vector3.ZERO))
	else:
		p.host_tell("%s is too big for your pocket." % Net.name_of(who))


@rpc("any_peer", "call_local", "reliable")
func req_throw_friend(dir: Vector3) -> void:
	var p := _me()
	if p == null or not dir.is_finite():
		return
	for q: Player in all():
		if q.passenger_of == -p.peer:
			set_passenger.rpc(q.peer, 0, p.eye() + dir.normalized() * p.h() * 0.5)
			q.launch.rpc(p.eye() + dir.normalized() * p.h() * 0.5, dir.normalized() * 24.0 * sqrt(p.sc()) + Vector3.UP * 4.0)
			Events.emit_event("throw_friend", {"peer": p.peer, "who": q.peer, "pos": p.global_position})
			return


@rpc("authority", "call_local", "reliable")
func set_passenger(who: int, of: int, at: Vector3) -> void:
	var p := get_player(who)
	if p == null:
		return
	p.passenger_of = of
	p.body.visible = of >= 0 or not p.is_local
	p.col.disabled = of != 0
	p.mode = Player.M.RIDER if of != 0 else Player.M.WALK
	p._resize_body()
	if of == 0:
		p.body.visible = true
		p.launch(at, p.velocity)


@rpc("any_peer", "call_local", "reliable")
func req_crash(at: Vector3, v: Vector3) -> void:
	var p := _me()
	if p == null or not _within(p, at, 2.0):
		return
	var r := 1.2 + p.h()
	Game.world.props.disturb(AABB(at - Vector3.ONE * r, Vector3.ONE * r * 2), v.limit_length(40) * 0.5 + Vector3.UP * 3.0)
	Game.world.props.shock(at, r * 1.6, v.length() * 0.3)
	Game.world.props._thud.rpc(at, 2.0, v.length())
	Events.emit_event("crash", {"peer": p.peer, "pos": at, "speed": v.length()})


@rpc("authority", "call_local", "reliable")
func ball_stuck(who: int, kind: String, v: int, dims: Vector3, mm: int, at: Vector3, big: bool) -> void:
	var g := Game.world.shows.cur as GameBall
	if g: g.glue(who, kind, v, dims, mm, at, big)


@rpc("any_peer", "call_local", "reliable")
func req_horn() -> void:
	var p := _me()
	if p:
		_horn.rpc(p.global_position, float(p.ride().get("size", 4200)) / 4200.0)
		Events.emit_event("horn", {"peer": p.peer, "pos": p.global_position})


@rpc("authority", "call_local", "unreliable")
func _horn(at: Vector3, k: float) -> void:
	Sfx.play("honk", at, 0, 1.0 / pow(maxf(k, 0.05), 0.35), 40 * maxf(k, 0.3))


# --- Social -----------------------------------------------------------------------------------

@rpc("any_peer", "call_local", "reliable")
func req_ping(at: Vector3, what: String) -> void:
	var p := _me()
	if p and at.is_finite():
		_ping.rpc(p.peer, at, what.left(40))


@rpc("authority", "call_local", "reliable")
func _ping(who: int, at: Vector3, what: String) -> void:
	Game.world.hud.add_ping(Net.name_of(who), at, what)
	Sfx.play("ping", at, 0, 1.0, 60)


## 0 slam landed, 1 slam, 2 flip. The mover already sees it; everyone else needs telling.
@rpc("any_peer", "call_local", "reliable")
func req_move(m: int) -> void:
	var p := _me()
	if p and m in [1, 2]:
		_move.rpc(p.peer, m)


@rpc("authority", "call_local", "reliable")
func _move(who: int, m: int) -> void:
	var p := get_player(who)
	if p and not p.is_local:
		p.show_move(m)


## Ground slam: shoves loose things, pops nearby people into the air, cracks fragile things underfoot.
@rpc("any_peer", "call_local", "reliable")
func req_slam(drop: float) -> void:
	var p := _me()
	if p == null or Time.get_ticks_msec() < int(p.get_meta("slam", 0)):
		return
	p.set_meta("slam", Time.get_ticks_msec() + 250)
	drop = clampf(drop, 0.3, 12.0)
	var r := p.h() * (1.6 + drop * 0.28)
	var rt := sqrt(p.sc())
	var pr := Game.world.props
	pr.disturb(AABB(p.global_position - Vector3(r, p.h() * 0.3, r), Vector3(r * 2, p.h() * 1.3, r * 2)))
	var n := 0
	for id: int in pr.nodes.keys():
		var q: Prop = pr.nodes[id]
		var v := q.global_position - p.global_position
		if q.freeze or v.length() > r + q.extents().length() * 0.5 or q.spec.size > p.size_mm * 2.2:
			continue
		var away := Vector3(v.x, 0, v.z).normalized()
		q.sleeping = false
		q.linear_velocity = (away * 3.5 + Vector3.UP * (3.2 + drop * 0.45)) * rt * clampf(sqrt(p.sc() * 90.0 / q.mass), 0.25, 1.3)
		q.angular_velocity = Vector3(away.z, 0.3, -away.x) * 4.0
		n += 1
		if PropDefs.has(q.spec.kind, "break") and v.length() < p.h() * 0.9 and drop > 1.5:
			pr.shatter(id)
	for q: Player in all():
		var v := q.global_position - p.global_position
		if q != p and v.length() < r and q.passenger_of == 0 and q.mode != Player.M.DRIVE:
			q.launch.rpc_id(q.peer, Vector3.ZERO, Vector3.UP * (4.0 + drop * 0.5) * rt)
	_slammed.rpc(p.peer, p.global_position, p.h(), drop)
	Events.emit_event("slammed", {"peer": p.peer, "n": n, "drop": drop, "pos": p.global_position})
	if n > 3 or drop > 4.0:
		Events.emit_event("slam", {"peer": p.peer, "pos": p.global_position, "title": "%d things" % n})


@rpc("authority", "call_local", "reliable")
func _slammed(who: int, at: Vector3, tall: float, drop: float) -> void:
	var p := get_player(who)
	if p and not p.is_local:
		p.show_move(0)
	Sfx.play("slam", at, clampf(-6.0 + drop, -6, 4), 1.0 / pow(tall / 1.8, 0.2), tall * 14.0)
	var fx := Game.world.fx
	fx.burst("ring", at + Vector3.UP * tall * 0.03, tall * (0.5 + drop * 0.07))
	fx.burst("dust", at, tall * (0.35 + drop * 0.05))


## A banked chain of moves. The host decides what it is worth.
@rpc("any_peer", "call_local", "reliable")
func req_flow(score: int, n: int) -> void:
	var p := _me()
	if p == null or n < 2 or Time.get_ticks_msec() < int(p.get_meta("flow", 0)):
		return
	p.set_meta("flow", Time.get_ticks_msec() + 2000)
	p.coins += clampi(score / 400, 0, 15)
	p.host_sync()
	Events.emit_event("flow", {"peer": p.peer, "score": score, "pos": p.global_position})
	Game.world.shows.record("Best flow", float(score), "%d points, %d moves" % [score, n], false, p)


@rpc("any_peer", "call_local", "reliable")
func req_emote(e: String) -> void:
	var p := _me()
	if p and e in Hud.EMOTES:
		_emote.rpc(p.peer, e)
		Events.emit_event("emote", {"peer": p.peer, "emote": e, "pos": p.global_position})


@rpc("authority", "call_local", "reliable")
func _emote(who: int, e: String) -> void:
	var p := get_player(who)
	if p:
		p.do_emote(e)
		Game.world.folk.on_emote(p, e)
