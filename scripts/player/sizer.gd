class_name Sizer
extends Node
## Local input for the Sizer and everything you can point at. Sends requests; never changes the world itself.

const CHARGE := 0.85

var player: Player
var aim := {}             ## {type, id, pos, title, dist, sp}
var tether := 0
var charge := -1.0        ## 0..1 while charging, -1 when idle
var charging := ""        ## steal, give, shrink_self, grow_self
var lock_aim := {}
var pocket_i := 0
var _lit := 0


func _process(d: float) -> void:
	if player == null or not is_instance_valid(player) or player.cam == null:
		return
	if player.frozen or player.cam.photo:
		charge = -1.0
		return
	_find()
	_light()
	_charge(d)
	_keys()
	player.aiming = move_toward(player.aiming, 1.0 if charge >= 0.0 else 0.0, d * 6.0)


func _find() -> void:
	aim = {}
	var c := player.cam.cam
	var from := c.global_position
	var dir := -c.global_basis.z
	var reach := player.reach()
	var length := player.cam.dist + reach
	var q := PhysicsRayQueryParameters3D.create(from + dir * player.cam.dist * 0.6, from + dir * length, 1 | 2 | 4 | 8, [player.get_rid()])
	var h := player.get_world_3d().direct_space_state.intersect_ray(q)
	var end: Vector3 = h.position if not h.is_empty() else from + dir * length
	aim = {"type": "", "id": 0, "pos": end, "normal": h.get("normal", Vector3.UP), "hit": not h.is_empty()}
	if not h.is_empty():
		_identify(h.collider, h.shape)
	if aim.type == "" or (aim.type == "prop" and PropDefs.is_building(aim.sp.kind)):
		_assist(end, from, dir)
	if aim.type == "" or (aim.type == "prop" and PropDefs.is_building(aim.sp.kind)):
		var who := Game.world.folk.pick(from, dir, end)
		if who:
			aim.merge({"type": "actor", "id": who, "title": "Passer-by", "pos": Game.world.folk.where(Folk.key_of(who)) + Vector3.UP}, true)


func _identify(o: Object, shape: int) -> void:
	if o is Player:
		aim.merge({"type": "player", "id": (o as Player).peer, "title": Net.name_of((o as Player).peer)}, true)
	elif o.has_meta("actor"):
		aim.merge({"type": "actor", "id": o.get_meta("actor"), "title": o.get_meta("title", "")}, true)
	else:
		var id := 0
		if o is Prop:
			id = (o as Prop).id
		elif o.has_meta("prop"):
			id = o.get_meta("prop")
		else:
			id = Game.world.city.id_from_shape(o, shape)
		if id != 0:
			_set_prop(id)


func _set_prop(id: int) -> void:
	var sp := Game.world.props.spec(id)
	if not sp.is_empty() and sp.slot == Props.WORLD:
		aim.merge({"type": "prop", "id": id, "sp": sp, "title": PropDefs.title(sp)}, true)


## Small things are hard to point at, so the nearest one to the crosshair wins.
func _assist(end: Vector3, from: Vector3, dir: Vector3) -> void:
	var r := clampf(0.55 * player.sc(), 0.02, 3.0)
	var best := 0
	var bd := r
	var cand: Array[int] = []
	for id: int in Game.world.props.nodes:
		if (Game.world.props.nodes[id] as Prop).global_position.distance_to(end) < r * 1.5:
			cand.append(id)
	if end.y > -20.0:
		cand.append_array(Game.world.city.dormant_in(AABB(end - Vector3.ONE * r, Vector3.ONE * r * 2.0), 12))
	for id in cand:
		var sp := Game.world.props.spec(id)
		if sp.size / 1000.0 > r * 3.0 or sp.slot != Props.WORLD:
			continue
		var p := Game.world.props.pos_of(id)
		var off := (p - from).cross(dir).length()
		if off < bd:
			bd = off
			best = id
	if best != 0:
		_set_prop(best)
		aim.pos = Game.world.props.pos_of(best)


func _light() -> void:
	var id: int = aim.id if aim.type == "prop" else 0
	if id == _lit:
		return
	_glow(_lit, 0.0)
	_glow(id, 1.0)
	_lit = id


func _glow(id: int, v: float) -> void:
	if id == 0 or DisplayServer.get_name() == "headless":
		return
	var n := Game.world.props.node(id)
	if n:
		n.highlight(v)
	else:
		Game.world.city.highlight(id, v)


func _charge(d: float) -> void:
	if charge < 0.0:
		for a: String in ["steal", "give", "shrink_self", "grow_self"]:
			if Input.is_action_just_pressed(a):
				if a in ["steal", "give"] and aim.type == "":
					continue
				if player.mode in [Player.M.DRIVE, Player.M.RAG] and a.ends_with("self"):
					continue
				charging = a
				lock_aim = aim.duplicate()
				charge = 0.0
				Sfx.click("charge", -13, 0.9)
		return
	charge = minf(charge + d / CHARGE, 1.0)
	if Input.is_action_just_pressed("crouch"):
		charge = -1.0
		Sfx.ui.stop()
		return
	if Input.is_action_pressed(charging):
		return
	Sfx.ui.stop()
	var c := maxf(charge, 0.1)
	charge = -1.0
	fire(charging, lock_aim, c)


func fire(what: String, at: Dictionary, c: float) -> void:
	var pl := Game.world.players
	match what:
		"shrink_self", "grow_self": pl.req_self.rpc_id(1, what == "grow_self", c)
		"steal", "give":
			var give := what == "give"
			if at.type == "player":
				pl.req_other.rpc_id(1, at.id, give, c)
			elif at.type == "prop":
				if give and tether != 0 and tether != at.id:
					Game.world.props_link(tether, at.id, c)
				else:
					pl.req_resize.rpc_id(1, at.id, give, c)
			elif at.type == "actor":
				Game.world.actor_zapped(at.id, give, c)


## What a release right now would do, for the HUD.
func outlook() -> Dictionary:
	if charge < 0.0:
		return {}
	var c := maxf(charge, 0.1)
	var give := charging in ["give", "grow_self"]
	var room := player.cap_mm - player.tank_mm
	if charging.ends_with("self"):
		return {"now": player.size_mm, "to": Players.self_target(player, give, c, player.tank_mm, room)}
	if lock_aim.type == "prop":
		var sp := Game.world.props.spec(lock_aim.id)
		if sp.is_empty():
			return {}
		var bank := player.tank_mm
		if give and tether != 0 and tether != lock_aim.id:
			var ts := Game.world.props.spec(tether)
			bank = maxi(0, int(ts.size) - PropDefs.min_mm(ts))
		return {"now": sp.size, "to": Props.preview(sp, give, c, bank, room)}
	if lock_aim.type == "actor" and Folk.is_folk(lock_aim.id):
		var now := Folk.size_of(Folk.key_of(lock_aim.id))
		var to := mini(Folk.MAX, now + player.tank_mm) if give else Folk.MIN
		var t := roundi(now * pow(float(to) / now, c))
		return {"now": now, "to": t if give else maxi(t, now - room)}
	if lock_aim.type == "player":
		var q := Game.world.players.get_player(lock_aim.id)
		if q:
			return {"now": q.size_mm, "to": Players.self_target(q, give, c, player.tank_mm, room)}
	return {}


func pocket() -> Array[int]:
	return Game.world.props.held_by(player.peer, Props.POCKET)


func place_point() -> Vector3:
	if aim.hit and (aim.pos as Vector3).distance_to(player.global_position) < player.reach() * 0.5:
		return aim.pos + aim.normal * 0.02 * player.h()
	return player.global_position + player.forward() * player.h() * 1.2 + Vector3.UP * player.h() * 0.5


func _keys() -> void:
	var pl := Game.world.players
	var pk := pocket()
	if Input.is_action_just_pressed("next"):
		pocket_i += 1
	if Input.is_action_just_pressed("prev"):
		pocket_i -= 1
	pocket_i = posmod(pocket_i, maxi(pk.size(), 1))
	if Input.is_action_just_pressed("tether"):
		if aim.type == "prop" and aim.id != tether:
			tether = aim.id
			Sfx.click("ui", -6, 1.4)
			Events.say("Tethered: %s. Give to something else to pull size straight across." % PropDefs.title(aim.sp))
		else:
			tether = 0
	if Input.is_action_just_pressed("grapple") and player.mode != Player.M.DRIVE:
		_grapple()
	if Input.is_action_just_pressed("pocket"):
		if aim.type == "player":
			pl.req_pocket_friend.rpc_id(1, aim.id)
		elif player.carry_id:
			pl.req_release.rpc_id(1, player.carry_id, place_point(), player.yaw, Vector3.ZERO)
		elif aim.type == "prop":
			pl.req_pocket.rpc_id(1, aim.id)
	if Input.is_action_just_pressed("throw"):
		var dir := player.look()
		if player.carry_id:
			pl.req_release.rpc_id(1, player.carry_id, player.eye() + dir * player.h() * 0.8, player.yaw, dir * 15.0 * sqrt(player.sc()) * player.gadget_mul("throw") + player.velocity)
		elif pk.size() > 0:
			var gentle := Input.is_action_pressed("crouch")
			pl.req_release.rpc_id(1, pk[pocket_i], place_point() if gentle else player.eye() + dir * player.h() * 0.7, player.yaw,
				Vector3.ZERO if gentle else dir * 15.0 * sqrt(player.sc()) * player.gadget_mul("throw") + player.velocity)
		else:
			pl.req_throw_friend.rpc_id(1, dir)
	if Input.is_action_just_pressed("ping") and aim.hit:
		pl.req_ping.rpc_id(1, aim.pos, aim.get("title", ""))
	if Input.is_action_just_pressed("interact") and player.mode != Player.M.DRIVE and player.passenger_of == 0:
		interact()
	if Input.is_action_just_pressed("gadget"):
		Game.world.use_gadget(aim)


func interact() -> void:
	var pl := Game.world.players
	if Game.world.try_door(player):
		return
	if aim.type == "actor":
		Game.world.actor_used(aim.id)
	elif aim.type == "player":
		pl.req_board.rpc_id(1, aim.id)
	elif player.carry_id:
		pl.req_release.rpc_id(1, player.carry_id, place_point(), player.yaw, Vector3.ZERO)
	elif aim.type == "prop":
		if VehicleKit.can_ride(player, aim.sp):
			pl.req_ride.rpc_id(1, aim.id)
		elif Players.carryable(player, aim.sp):
			pl.req_carry.rpc_id(1, aim.id)


func hint() -> String:
	if player.mode == Player.M.DRIVE and player.ride().get("kind", "") == "stickyball":
		return "[Space] Hop   [Ctrl] Drift"
	if player.mode == Player.M.DRIVE:
		return "[E] Get out   [Ctrl] Drift   [H] Horn"
	if player.passenger_of != 0:
		return "[E] Hop out"
	var door := Game.world.door_hint(player)
	if door != "":
		return door
	match aim.get("type", ""):
		"actor": return "[E] " + str(Game.world.interiors.things.get(aim.id, {}).get("hint", "Talk"))
		"player": return "[E] Board   [F] Pocket"
		"prop":
			var a := []
			if VehicleKit.can_ride(player, aim.sp): a.append("[E] Ride")
			elif Players.carryable(player, aim.sp): a.append("[E] Carry")
			if Players.pocketable(player, aim.sp): a.append("[F] Pocket")
			return "   ".join(a)
	return ""


## The hook reaches much further than the Sizer, so it looks for its own target.
func _grapple() -> void:
	var far := 55.0 * pow(player.sc(), 0.6) * player.gadget_mul("grapple")
	if aim.type == "prop" and aim.sp.size < player.size_mm * 0.7:
		Game.world.players.req_yank.rpc_id(1, aim.id)
	else:
		var from := player.cam.cam.global_position
		var to := from - player.cam.cam.global_basis.z * (far + player.cam.dist)
		var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 2 | 8, [player.get_rid()])
		var h := player.get_world_3d().direct_space_state.intersect_ray(q)
		if h.is_empty():
			Sfx.click("deny", -14)
			return
		player.grapple = h.position
	Sfx.play("grapple", player.global_position, -4, 1.0 / sqrt(sqrt(player.sc())), player.h() * 8)
