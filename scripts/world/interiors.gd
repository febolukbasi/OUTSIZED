class_name Interiors
extends Node3D
## Doors into tiny worlds, and everything you can use inside them. Rooms are built when somebody is near and freed after.

const DOORS := {"fridge": "fridge", "rug": "carpet", "arcade": "arcade", "piano": "piano", "vending": "vending", "hydrant": "pipe",
	"cake": "cake", "suitcase": "suitcase", "bank": "lock", "shoebox": "shoebox", "tent": "shoebox"}
const TINY := 200             ## Largest height in mm that fits through a small door.
const GIANT := 20000          ## Smallest height that can reach the hatch in the sky.
const HATCH := Vector3(-43, 104, 28)
## Finding every glimmer in a world earns this gadget.
const REWARD := {"fridge": "freezer", "carpet": "gloves", "arcade": "boots", "piano": "trombone", "vending": "tank", "pipe": "bubble",
	"cake": "confetti", "suitcase": "chute", "lock": "siphon", "shoebox": "bell"}

var rooms := {}               ## zone -> Room
var things := {}              ## id -> {key, title, hint, room, pos, lines}
var _door := {}               ## Host: peer -> prop id they went in by.
var _idle := {}
var _hatch: Node3D


func _ready() -> void:
	_hatch = Node3D.new()
	_hatch.position = HATCH
	add_child(_hatch)
	if DisplayServer.get_name() != "headless":
		var k := MeshKit.new()
		var ring := []
		for i in 9:
			ring.append(Vector2(9.0 + 0.5 * cos(i * TAU / 8), 0.5 * sin(i * TAU / 8)))
		k.lathe(Vector3.ZERO, ring, Color(0.85, 0.65, 0.3), Vector2(1, 1.5), 40).cyl(Vector3.ZERO, 8.6, 0.15, Color(0.95, 0.93, 0.85), Vector2(1, 1.3), 40)
		k.box(Vector3(6.4, -0.5, 0), Vector3(1.6, 0.5, 0.5), Color(0.5, 0.36, 0.2), Vector2(1, 0), 0.1)
		var mi := MeshInstance3D.new()
		mi.mesh = k.mesh()
		_hatch.add_child(mi)
	_solid_actor(_hatch, 500, "A hatch in the sky", Vector3(18, 3, 18))
	things[500] = {"key": "hatch", "title": "A hatch in the sky", "hint": "Open", "room": null, "pos": HATCH, "lines": []}


func _solid_actor(parent: Node3D, id: int, title: String, s: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 4
	b.collision_mask = 0
	b.set_meta("actor", id)
	b.set_meta("title", title)
	var c := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = s
	c.shape = sh
	b.add_child(c)
	parent.add_child(b)
	return b


func register(room: Room, key: String, title: String, hint: String, p: Vector3, s: Vector3, lines: Array) -> int:
	var id := 1000 + (hash(key) & 0xffffff)
	_solid_actor(room, id, title, s).position = p
	things[id] = {"key": key, "title": title, "hint": hint, "room": room, "pos": room.position + p, "lines": lines}
	return id


## Rooms change to match the story, so rebuild one after its state changes.
func rebuild(z: String) -> void:
	if rooms.has(z):
		# Free it now: the new room registers the same things under the same ids.
		(rooms[z] as Room).free()
		rooms.erase(z)
		room(z)


func room(z: String) -> Room:
	if not rooms.has(z):
		var r := Room.new()
		r.begin(z)
		add_child(r)
		Rooms.build(r)
		r.finish()
		rooms[z] = r
	return rooms[z]


func _process(d: float) -> void:
	for p: Player in Game.world.players.all():
		if Net.is_host() or p.is_local:
			var z := Zones.at(p.global_position)
			if z != "":
				room(z)
				_idle[z] = 0.0
	for z: String in rooms.keys():
		_idle[z] = _idle.get(z, 0.0) + d
		if _idle[z] > 20.0:
			(rooms[z] as Room).queue_free()
			rooms.erase(z)
	_hatch.rotation.y += d * 0.1
	var me := Game.me()
	if me and not me.frozen and (me.global_position.y < Zones.DEPTH - 170.0 or (me.global_position.y < -45.0 and me.zone == "")):
		if Engine.get_process_frames() % 30 == 0:
			req_rescue.rpc_id(1)


func light(env: Environment, sun: DirectionalLight3D, moon: DirectionalLight3D) -> void:
	var p := Game.me()
	if p == null or not rooms.has(p.zone):
		return
	var r: Room = rooms[p.zone]
	sun.visible = p.zone == "shelf"
	if sun.visible:
		sun.light_energy = 0.75
		sun.light_color = Color(1, 0.86, 0.68)
		sun.look_at_from_position(Vector3.ZERO, Vector3(-0.5, -0.7, 0.45))
	moon.visible = false
	env.background_mode = Environment.BG_COLOR
	env.background_color = r.bg
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = r.amb
	env.ambient_light_energy = r.amb_e
	env.fog_light_color = r.bg
	env.fog_density = r.fog


func water_at(p: Vector3) -> float:
	var z := Zones.at(p)
	return (rooms[z] as Room).water + Zones.ALL[z].at.y if rooms.has(z) else -INF


func flow_at(p: Vector3) -> Vector3:
	var z := Zones.at(p)
	return (rooms[z] as Room).flow if rooms.has(z) else Vector3.ZERO


# --- Doors ---------------------------------------------------------------------------------

func door_of(p: Player, aim: Dictionary) -> String:
	if p.zone != "" or aim.get("type", "") != "prop" or not DOORS.has(aim.sp.kind):
		return ""
	if (aim.pos as Vector3).distance_to(p.global_position) > p.h() * 5.0 + 0.4:
		return ""
	return DOORS[aim.sp.kind]


func at_exit(p: Player) -> bool:
	return rooms.has(p.zone) and p.global_position.distance_to(rooms[p.zone].position + rooms[p.zone].entry) < p.h() * 1.5 + 2.0


func hint(p: Player, aim: Dictionary) -> String:
	if p.zone != "" and at_exit(p) and aim.get("type", "") != "actor":
		return "[E] Leave"
	var z := door_of(p, aim)
	if z == "":
		return ""
	return "[E] Go inside" if p.size_mm <= TINY else ""


func try_door(p: Player, aim: Dictionary) -> bool:
	if p.zone != "" and at_exit(p) and aim.get("type", "") != "actor":
		req_leave.rpc_id(1)
		return true
	if door_of(p, aim) != "" and p.size_mm <= TINY:
		req_enter.rpc_id(1, aim.id)
		return true
	return false


@rpc("any_peer", "call_local", "reliable")
func req_enter(id: int) -> void:
	var p := Game.world.players._me()
	var sp := Game.world.props.spec(id)
	if p == null or sp.is_empty() or not DOORS.has(sp.kind) or p.size_mm > TINY or Zones.at(p.global_position) != "":
		return
	var big: float = sp.dims.length() * PropDefs.scale_of(sp)
	if Game.world.props.pos_of(id).distance_to(p.global_position) > big + 2.0:
		return
	if p.ride_id:
		Game.world.players.dismount(p)
	_door[p.peer] = id
	send(p, DOORS[sp.kind])


## Host: put a player inside a tiny world.
func send(p: Player, z: String) -> void:
	var r := room(z)
	_idle[z] = 0.0
	_build.rpc(z)
	p.teleport.rpc(r.position + r.entry)
	Events.emit_event("enter", {"peer": p.peer, "zone": z, "title": Zones.ALL[z].title, "pos": r.position})


@rpc("authority", "call_local", "reliable")
func _build(z: String) -> void:
	room(z)
	_idle[z] = 0.0


@rpc("any_peer", "call_local", "reliable")
func req_leave() -> void:
	var p := Game.world.players._me()
	if p == null or Zones.at(p.global_position) == "":
		return
	var out := p.last_door
	var id: int = _door.get(p.peer, 0)
	var sp := Game.world.props.spec(id) if id else {}
	# If somebody walked off with the door, that is where you come out.
	if not sp.is_empty() and not PropDefs.is_building(sp.kind):
		var now := Game.world.props.pos_of(id)
		if now.distance_to(out) > sp.size / 1000.0 + 3.0 and Zones.at(now) == "":
			out = now + Vector3(sp.size / 1000.0 + 0.3, 0.3, 0)
	Events.emit_event("leave", {"peer": p.peer, "zone": Zones.at(p.global_position), "pos": out})
	p.teleport.rpc(out + Vector3.UP * 0.05)


@rpc("any_peer", "call_local", "reliable")
func req_unstick() -> void:
	var p := Game.world.players._me()
	if p == null:
		return
	if p.ride_id: Game.world.players.dismount(p)
	var z := Zones.at(p.global_position)
	if z != "":
		p.teleport.rpc(room(z).position + room(z).entry)
	else:
		# The nearest crossroads: always open sky, always solid ground.
		var at := p.global_position
		p.teleport.rpc(Vector3(roundf((at.x - 7.0) / 100.0) * 100.0 + 7.0, 0.5, roundf((at.z - 7.0) / 100.0) * 100.0 + 7.0).clamp(Vector3(-1093, 0.5, -1093), Vector3(1007, 0.5, 907)))
	p.host_tell("There you go. Nobody saw.")


@rpc("any_peer", "call_local", "reliable")
func req_rescue() -> void:
	var p := Game.world.players._me()
	if p == null:
		return
	var z := Zones.at(p.global_position)
	if z != "" and p.global_position.y < Zones.DEPTH - 160.0:
		p.teleport.rpc(room(z).position + room(z).entry)
	elif z == "" and p.global_position.y < -40.0:
		p.teleport.rpc(Game.world.spawn_point(0))


# --- Using things --------------------------------------------------------------------------------

func use(id: int) -> void:
	var th: Dictionary = things.get(id, {})
	if th.is_empty():
		return
	if not th.lines.is_empty():
		Game.world.hud.dialogue.open_simple(th.title, th.lines.pick_random(), th.key)
	req_use.rpc_id(1, id)


@rpc("any_peer", "call_local", "reliable")
func req_use(id: int) -> void:
	var p := Game.world.players._me()
	var th: Dictionary = things.get(id, {})
	if p == null or th.is_empty():
		return
	var key: String = th.key
	if key == "hatch":
		_use_hatch(p)
		return
	if key == "button":
		Game.world.button.press(p)
		return
	if p.global_position.distance_to(th.pos) > p.reach() + 6.0:
		return
	if th.lines.is_empty():
		var u: Dictionary = Game.flags.get("used", {})
		var repeat: bool = u.has(key)
		u[key] = true
		Game.world.set_flag("used", u)
		_ding.rpc(th.pos, th.room.zone if not repeat else "")
	var g := key.split(":")[0]
	Events.emit_event("use", {"peer": p.peer, "key": key, "group": g, "count": count(g), "pos": th.pos, "title": th.title})
	if key == "shoebox_bell":
		_deliver(p, th.pos)


func count(group: String) -> int:
	var n := 0
	for k: String in Game.flags.get("used", {}):
		if k.split(":")[0] == group:
			n += 1
	return n


@rpc("authority", "call_local", "reliable")
func _ding(at: Vector3, z: String) -> void:
	Sfx.play("bell", at, -4, 1.3)
	Game.world.fx.burst("spark", at, 1.0)
	if z != "":
		# Wait for the flag to arrive, then let the room show its new state.
		await get_tree().process_frame
		rebuild(z)


func _use_hatch(p: Player) -> void:
	if p.size_mm < GIANT:
		p.host_tell("It is a very long way up. You would need to be a building.")
	elif p.global_position.distance_to(HATCH) > p.h() * 1.6 + 60.0:
		p.host_tell("Out of reach. Something tall to stand on might help.")
	else:
		Events.emit_event("use", {"peer": p.peer, "key": "hatch", "group": "hatch", "count": 1, "pos": HATCH, "title": "the sky"})
		send(p, "shelf")


@rpc("any_peer", "call_local", "reliable")
func req_glim(z: String, i: int) -> void:
	var p := Game.world.players._me()
	if p == null or not rooms.has(z) or Zones.at(p.global_position) != z or i < 0 or i >= (rooms[z] as Room).glims.size():
		return
	var f: Dictionary = Game.flags.get("found", {})
	var a: Array = f.get(z, [])
	if i in a:
		return
	a.append(i)
	f[z] = a
	Game.world.set_flag("found", f)
	var total: int = (rooms[z] as Room).glims.size()
	for q: Player in Game.world.players.all():
		q.coins += 5
		q.host_sync()
	_glimmed.rpc(z, i, a.size(), total)
	if a.size() == total:
		Events.emit_event("explored", {"peer": p.peer, "zone": z, "title": Zones.ALL[z].title, "pos": p.global_position})
		if REWARD.has(z):
			for q: Player in Game.world.players.all():
				Gadgets.grant(q, REWARD[z])


@rpc("authority", "call_local", "reliable")
func _glimmed(z: String, i: int, n: int, total: int) -> void:
	Sfx.click("cash", -10, 1.0 + 0.1 * n)
	Events.say("Glimmer %d of %d" % [n, total] if n < total else "Every glimmer in %s found." % Zones.ALL[z].title.capitalize())
	if rooms.has(z):
		var g: Variant = (rooms[z] as Room).glims[i]
		if g:
			(g as Node3D).queue_free()
			(rooms[z] as Room).glims[i] = null


## The piano tune is checked by the player who played it; the host only checks that they are in the piano.
@rpc("any_peer", "call_local", "reliable")
func req_tune() -> void:
	var p := Game.world.players._me()
	if p == null or Zones.at(p.global_position) != "piano":
		return
	var u: Dictionary = Game.flags.get("used", {})
	u["piano_tune"] = true
	Game.world.set_flag("used", u)
	_ding.rpc(p.global_position, "piano")
	Events.emit_event("use", {"peer": p.peer, "key": "piano_tune", "group": "piano_tune", "count": 1, "pos": p.global_position, "title": "the piano"})


var _pizza_at := -1000.0


## Host: a pizzeria kept in the shoebox still delivers. One pizza a minute; they have standards.
func _deliver(p: Player, at: Vector3) -> void:
	var open := false
	for sp: Dictionary in Game.world.props.over.values():
		open = open or (sp.kind == "pizzeria" and sp.slot == Props.WORLD and Zones.at(sp.xf.origin) == "shoebox")
	if not open:
		p.host_tell("Nobody comes. Put a pizzeria in here first.")
	elif Game.time - _pizza_at < 60.0:
		p.host_tell("Quattro Misure: 'It is in the oven. Patience is an ingredient.'")
	else:
		_pizza_at = Game.time
		Game.world.props.spawn("pizza", Transform3D(Basis(), at + Vector3(3, 1.5, 2)), 0)
		p.host_tell("Delivered. It is the size it is.")
		Events.emit_event("delivery", {"peer": p.peer, "pos": at, "title": "pizza"})
