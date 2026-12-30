class_name Collect
extends Node3D
## Hats hidden round the city. Finding one gives it to everybody in the room, for good.
## Places come from the seed, so every peer computes the same ones and nothing needs sending.

const RANGE := 260.0

var spots := {}              ## id -> Vector3
var size := {}               ## id -> metres across
var nodes := {}
var _t := 0.0
var _scan := 0.0
var _hum := 0.0


static func found() -> Dictionary:
	return Game.flags.get("hats", {})


func _ready() -> void:
	Game.world.city.ready_all.connect(_place)


func _place() -> void:
	var tall := {}                 # district -> tallest building
	var land := {}
	var near := {}                 # prop kind -> closest one to the plaza
	for c: Vector2i in Game.world.city.gen.chunks:
		var ds := CityGen.district(c)
		for sp: Dictionary in Game.world.city.gen.chunks[c]:
			var at: Vector3 = sp.xf.origin
			if sp.kind == "building":
				if not tall.has(ds) or sp.dims.y > tall[ds].dims.y:
					tall[ds] = sp
			elif CityGen.LANDMARKS.get(c, "") == sp.kind:
				land[sp.kind] = sp
			elif sp.kind in ["bench", "planter", "hydrant", "postbox", "stall", "signal"]:
				var d := at.distance_to(Vector3(57, 0, 57))
				if not near.has(sp.kind) or d < near[sp.kind][0]:
					near[sp.kind] = [d, sp]
	for id: String in Hats.HATS:
		var how: PackedStringArray = String(Hats.HATS[id][1]).split(":")
		var w := 0.7
		var p := Vector3.INF
		match how[0]:
			"roof":
				var sp: Dictionary = tall.get(int(how[1]), {})
				if not sp.is_empty(): p = sp.xf.origin + Vector3(0, sp.dims.y * 0.5 + 1.0, 0)
			"land":
				var sp: Dictionary = land.get(how[1], {})
				if not sp.is_empty(): p = sp.xf.origin + Vector3(0, sp.dims.y * 0.5 + 1.0, 0)
			"tiny":
				if near.has(how[1]):
					var sp: Dictionary = near[how[1]][1]
					var under: bool = how[1] in ["bench", "stall"]
					p = sp.xf * Vector3(0.0 if under else sp.dims.x * 0.5 + 0.07, 0, 0)
					p.y = CityGen.KERB + 0.035
					w = 0.05
			"sky":
				p = [Vector3(107, 62, 107), Vector3(207, 78, 7), Vector3(-793, 46, -93)][int(how[1])]
				w = 2.4
		if p != Vector3.INF:
			spots[id] = p
			size[id] = w


func _build(id: String) -> void:
	var root := Node3D.new()
	root.position = spots[id]
	add_child(root)
	nodes[id] = root
	if DisplayServer.get_name() == "headless":
		return
	var k := MeshKit.new()
	Hats.hat(k, id)
	var mi := MeshInstance3D.new()
	mi.mesh = k.mesh()
	mi.position.y = -0.3
	root.add_child(mi)
	var halo := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 1.5
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_texture = Fx._puff()
	m.albedo_color = Color(1.0, 0.85, 0.45, 0.5)
	q.material = m
	halo.mesh = q
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(halo)
	root.scale = Vector3.ONE * size[id] * 1.8


func _process(d: float) -> void:
	var p := Game.me()
	if p == null or spots.is_empty():
		return
	_t += d
	_scan -= d
	_hum -= d
	var c := p.city_pos()
	if _scan <= 0.0:
		_scan = 0.5
		var got := found()
		for id: String in spots:
			var on: bool = not got.has(id) and p.zone == "" and c.distance_to(spots[id]) < (RANGE if size[id] > 0.1 else 40.0)
			if on and not nodes.has(id):
				_build(id)
			elif not on and nodes.has(id):
				nodes[id].queue_free()
				nodes.erase(id)
	for id: String in nodes:
		var n: Node3D = nodes[id]
		n.rotation.y = _t * 1.2
		n.position.y = spots[id].y + sin(_t * 2.0) * size[id] * 0.12
		var gap := (p.global_position + Vector3.UP * p.h() * 0.5).distance_to(spots[id])
		if gap < p.h() * 0.75 + size[id] * 1.4:
			req_take.rpc_id(1, id)
			_scan = 0.5
		elif gap < 14.0 and _hum <= 0.0:
			# Warmer, warmer: a chime that quickens as you get close.
			_hum = clampf(gap * 0.16, 0.35, 2.2)
			Sfx.play("trick", spots[id], -14, 1.0 + (1.0 - gap / 14.0) * 0.6, 12)


## Host: is the player really there?
@rpc("any_peer", "call_local", "reliable")
func req_take(id: String) -> void:
	var p := Game.world.players._me()
	if p == null or not spots.has(id) or found().has(id) or p.global_position.distance_to(spots[id]) > p.h() * 2.0 + size[id] * 2.0 + 3.0:
		return
	give(id, p)


## Host: hand a hat to the room.
func give(id: String, p: Player) -> void:
	var f := found()
	if f.has(id):
		return
	f[id] = true
	Game.world.set_flag("hats", f)
	for q: Player in Game.world.players.all():
		q.coins += 10
		q.host_sync()
	Events.emit_event("hat", {"peer": p.peer, "title": Hats.HATS[id][0], "pos": p.global_position})
	_taken.rpc(id, p.global_position + Vector3.UP * p.h())


@rpc("authority", "call_local", "reliable")
func _taken(id: String, at: Vector3) -> void:
	if nodes.has(id):
		nodes[id].queue_free()
		nodes.erase(id)
	Game.world.fx.burst("confetti", at, maxf(size.get(id, 1.0), 0.3))
	Sfx.click("levelup", -6)
	Game.world.hud.title_card(Hats.HATS[id][0], "New hat. It is in the wardrobe.")


static func journal(bag: Bag, v: Control) -> void:
	bag._bar(v, "Hats", found().size(), Hats.HATS.size())
	bag._bar(v, "Ducklings home", Ducklings.home().size(), Ducklings.COUNT)
