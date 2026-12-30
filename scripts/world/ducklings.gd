class_name Ducklings
extends Node3D
## Twelve lost ducklings. They follow whoever finds them, in a line, all the way to the paddling pool on the plaza.
## Hiding places come from the seed; only who follows whom is sent. When all are home, the family goes for walks.

const COUNT := 12
const POOL := Vector3(84, 0.15, 84)
const MOTHER := 502
const NAMES := ["Pip", "Button", "Crumb", "Noodle", "Biscuit", "Dot", "Marmalade", "Waffle", "Pickle", "Sprout", "Thimble", "Kevin"]
const RING := 26.0
const PACE := 1.5
const REST := 75.0              ## Seconds in the pool between walks.

var spots: Array[Vector3] = []
var follow := {}                ## duckling -> peer
var nodes := {}                 ## duckling -> Chick
var mum: Chick
var trail := {}                 ## peer -> recent positions, newest first
var _hum := 2.0
var _scan := 0.0


static func home() -> Dictionary:
	return Game.flags.get("ducklings", {})


func _ready() -> void:
	Game.world.city.ready_all.connect(_place)
	var it := Game.world.interiors
	it._solid_actor(self, MOTHER, "Mrs Duck", Vector3(1.3, 1.5, 1.6)).position = POOL + Vector3.UP * 0.75
	it.things[MOTHER] = {"key": "mrs_duck", "title": "Mrs Duck", "hint": "Listen", "room": null, "pos": POOL, "lines": ["Quack."]}
	if Net.is_host():
		Net.peer_ready.connect(func(i: int) -> void: _line_up.rpc_id(i, follow))
		Net.peer_gone.connect(func(i: int) -> void:
			for k: int in follow.keys():
				if follow[k] == i: follow.erase(k)
			_line_up.rpc(follow))
	if DisplayServer.get_name() == "headless":
		return
	var k := MeshKit.new()
	var m := Vector2(0.9, 0)
	k.lathe(POOL, [Vector2(0, 0.02), Vector2(2.7, 0.02), Vector2(2.95, 0.14), Vector2(2.7, 0.3), Vector2(2.5, 0.2)], Color("5bb7c9"), m, 36)
	k.lathe(POOL, [Vector2(2.68, 0.26), Vector2(2.86, 0.38), Vector2(2.68, 0.48), Vector2(2.48, 0.36)], Color("fff1d6"), m, 36)
	k.cyl(POOL + Vector3.UP * 0.26, 2.55, 0.04, Color("9fdde6"), Vector2(0.6, 1.05), 36)
	k.box(POOL + Vector3(0, 0.75, -3.6), Vector3(0.07, 1.5, 0.07), Color("8a5f3c"), m).box(POOL + Vector3(0, 1.35, -3.65), Vector3(1.7, 0.62, 0.06), Color("fff1d6"), m, 0.02)
	Critters.Pigeon._add(self, k)
	var l := Label3D.new()
	l.font = Ui.title_font()
	l.font_size = 64
	l.outline_size = 0
	l.pixel_size = 0.0028
	l.modulate = Ui.INK
	l.text = "LOST: TWELVE.\nVERY SMALL."
	l.position = POOL + Vector3(0, 1.35, -3.69)
	l.rotation.y = PI
	add_child(l)
	mum = Chick.new().build(-1)
	mum.scale = Vector3.ONE * 1.5
	add_child(mum)


func _place() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([Game.world.city.gen.sd, "ducklings"])
	var cells: Array[Vector2i] = []
	for x in range(-2, 4):
		for z in range(-2, 4):
			var c := Vector2i(x, z)
			if c != CityGen.PLAZA and not Game.world.city.gen.is_sea(c) and Game.world.city.gen.chunks.has(c):
				cells.append(c)
	while spots.size() < COUNT and not cells.is_empty():
		var c: Vector2i = cells.pop_at(r.randi() % cells.size())
		var roof := spots.size() % 4 == 3
		var pick: Array[Dictionary] = []
		for sp: Dictionary in Game.world.city.gen.chunks[c]:
			if roof and sp.kind == "building" and sp.dims.y < 40.0: pick.append(sp)
			elif not roof and sp.kind in ["bench", "planter", "phonebox", "postbox", "tree", "vending", "stall", "hydrant"] and sp.xf.origin.y < 4.0: pick.append(sp)
		if pick.is_empty():
			continue
		var sp: Dictionary = pick[r.randi() % pick.size()]
		var e: Vector3 = sp.dims * PropDefs.scale_of(sp) * 0.5
		if roof: spots.append(sp.xf.origin + Vector3(e.x * 0.5, e.y + 0.05, e.z * 0.4))
		else:
			var at: Vector3 = sp.xf.origin + (Vector3(0, 0, minf(e.z, 0.6) + 0.35) if sp.kind != "bench" else Vector3.ZERO)
			spots.append(Vector3(at.x, CityGen.KERB, at.z))


func _node(i: int) -> Chick:
	if not nodes.has(i):
		var n := Chick.new().build(i)
		n.scale = Vector3.ONE * 0.3
		add_child(n)
		n.position = spots[i]
		nodes[i] = n
	return nodes[i]


## The family walk: out of the pool, once round the plaza, and back. Pure, so every peer sees the same.
static func walk(s: float) -> Vector3:
	var c := Vector3(57, 0.15, 57)
	var gate := c + Vector3(0.7071, 0, 0.7071) * RING
	var out := POOL.distance_to(gate)
	if s <= out: return POOL.lerp(gate, clampf(s / out, 0.0, 1.0))
	s -= out
	var round := TAU * RING
	if s <= round:
		var a := PI / 4 + s / RING
		return c + Vector3(cos(a), 0, sin(a)) * RING
	return gate.lerp(POOL, clampf((s - round) / out, 0.0, 1.0))


static func walk_length() -> float:
	return POOL.distance_to(Vector3(57, 0.15, 57) + Vector3(0.7071, 0, 0.7071) * RING) * 2.0 + TAU * RING


func _process(d: float) -> void:
	var me := Game.me()
	if me == null or spots.size() < COUNT:
		return
	var got := home()
	var c := me.city_pos()
	for p: Player in Game.world.players.all():
		_trail(p)
	var rank := {}
	var span := walk_length() + COUNT * 0.8
	var s := fmod(Game.time, REST + span / PACE) * PACE
	var out := got.size() >= COUNT and s < span and c.distance_to(Vector3(57, 0, 57)) < 220.0
	for i in COUNT:
		if got.has(i):
			var n := _node(i)
			if out:
				_go(n, walk(maxf(s - (i + 1) * 0.8, 0.0)), d, 6.0)
			else:
				var a := Game.time * (0.35 + i % 3 * 0.09) + i * 2.4
				_go(n, POOL + Vector3(cos(a), 0, sin(a)) * (1.25 + i % 4 * 0.33) + Vector3.UP * 0.2, d, 5.0)
			n.visible = c.distance_to(n.position) < 150.0
		elif follow.has(i):
			var who: int = follow[i]
			var t: Array = trail.get(who, [])
			var p := Game.world.players.get_player(who)
			var n := _node(i)
			rank[who] = rank.get(who, 0) + 1
			if p == null or t.is_empty():
				continue
			n.visible = p.zone == ""
			if n.visible: _go(n, t[mini(rank[who] * 2 + 1, t.size() - 1)], d, 7.0)
		elif c.distance_to(spots[i]) < 160.0 and me.zone == "":
			var n := _node(i)
			n.visible = true
			n.position = spots[i]
			n.rotation.y = sin(Game.time * 0.8 + i) * 1.4
			n.fret(d, Game.time + i)
		elif nodes.has(i):
			nodes[i].visible = false
	if mum:
		mum.visible = c.distance_to(POOL) < 260.0
		if out: _go(mum, walk(s), d, 6.0)
		else: _go(mum, POOL + Vector3(0, 0.2, 0), d, 3.0)
	_scan -= d
	_hum -= d
	if _scan > 0.0 or me.zone != "":
		return
	_scan = 0.2
	var near := -1
	for i in COUNT:
		if got.has(i) or follow.has(i): continue
		var gap := me.global_position.distance_to(spots[i])
		if gap < 1.3 + me.h() * 0.5: req_find.rpc_id(1, i)
		if gap < 45.0 and (near < 0 or gap < me.global_position.distance_to(spots[near])): near = i
	if near >= 0 and _hum <= 0.0:
		# Small, worried, and closer than it was.
		var gap := me.global_position.distance_to(spots[near])
		_hum = clampf(gap * 0.09, 0.6, 3.0)
		Sfx.play("squeak", spots[near], -9, randf_range(1.5, 1.8), 45)
	if follow.values().has(me.peer) and me.global_position.distance_to(POOL) < 5.5 + me.h():
		req_home.rpc_id(1)


func _trail(p: Player) -> void:
	var t: Array = trail.get(p.peer, [])
	var at := p.city_pos()
	if t.is_empty() or (t[0] as Vector3).distance_to(at) > 60.0:
		t = [at]
	elif (t[0] as Vector3).distance_to(at) > 0.32:
		t.push_front(at)
		if t.size() > 40: t.pop_back()
	trail[p.peer] = t


func _go(n: Chick, to: Vector3, d: float, rate: float) -> void:
	var was := n.position
	n.position = to if was.distance_to(to) > 60.0 else was.lerp(to, 1.0 - exp(-rate * d))
	var v := (n.position - was) / maxf(d, 0.001)
	n.waddle(d, Vector2(v.x, v.z).length())
	if Vector2(v.x, v.z).length() > 0.15:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-v.x, -v.z), 1.0 - exp(-10.0 * d))


@rpc("any_peer", "call_local", "reliable")
func req_find(i: int) -> void:
	var p := Game.world.players._me()
	if p == null or i < 0 or i >= spots.size() or follow.has(i) or home().has(i) or p.global_position.distance_to(spots[i]) > 4.0 + p.h() * 1.5:
		return
	follow[i] = p.peer
	_line_up.rpc(follow)
	_joined.rpc(i, p.peer)
	if home().is_empty() and follow.size() == 1:
		p.host_tell("It is following you. Its mother is at the paddling pool on the plaza.")


@rpc("authority", "call_local", "reliable")
func _line_up(f: Dictionary) -> void:
	follow = f.duplicate()


@rpc("authority", "call_local", "reliable")
func _joined(i: int, who: int) -> void:
	Sfx.play("squeak", spots[i], 0, 1.9, 40)
	Game.world.fx.burst("confetti", spots[i] + Vector3.UP * 0.4, 0.3)
	Events.caption.emit(NAMES[i], "is following %s." % ("you" if who == Net.me() else Net.name_of(who)))


@rpc("any_peer", "call_local", "reliable")
func req_home() -> void:
	var p := Game.world.players._me()
	if p == null or p.global_position.distance_to(POOL) > 8.0 + p.h() * 1.5:
		return
	var got := home().duplicate()
	var new := 0
	for i: int in follow.keys():
		if follow[i] == p.peer:
			follow.erase(i)
			got[i] = true
			new += 1
	if new == 0:
		return
	Game.world.set_flag("ducklings", got)
	_line_up.rpc(follow)
	var all := got.size() >= COUNT
	for q: Player in Game.world.players.all() if all else [p]:
		q.coins += 150 if all else new * 10
		q.host_sync()
	_arrived.rpc(new, got.size())
	Events.emit_event("ducklings", {"peer": p.peer, "n": got.size(), "pos": POOL})


@rpc("authority", "call_local", "reliable")
func _arrived(n: int, total: int) -> void:
	Sfx.play("splash", POOL, -4, 1.7, 40)
	Game.world.fx.burst("confetti", POOL + Vector3.UP, 1.0)
	Game.world.interiors.things[MOTHER].lines = ["Quack. (She counts. %d. She counts again. %d.)" % [total, total]] if total < COUNT else ["Quack. (Twelve. She has counted every night since. It is always twelve.)"]
	if total >= COUNT:
		Sfx.click("sparkle", -6)
		Game.world.hud.title_card("ALL TWELVE", "Nobody says anything for a moment. It is nice.")
	else:
		Events.caption.emit("Mrs Duck", "Quack. (%s. %d to go.)" % ["That is one" if n == 1 else "That is %d at once" % n, COUNT - total])


## A duckling, about one unit tall. -1 builds the mother.
class Chick extends Node3D:
	var body: Node3D
	var feet: Array[Node3D] = []
	var _p := 0.0

	func build(i: int) -> Chick:
		body = Node3D.new()
		add_child(body)
		if DisplayServer.get_name() == "headless":
			return self
		var m := Vector2(0.9, 0)
		var mum_ := i < 0
		var col: Color = Color("fff6e4") if mum_ else [Color("ffd84f"), Color("ffcf3f"), Color("ffe27a")][i % 3]
		var org := Color("f58a3c")
		var k := MeshKit.new()
		k.ball(Vector3(0, 0.36, 0.05), Vector3(0.27, 0.25, 0.34), col, m, 18).ball(Vector3(0, 0.44, 0.37), Vector3(0.09, 0.08, 0.12), col, m, 10)
		k.ball(Vector3(0, 0.74, -0.16), Vector3.ONE * (0.17 if mum_ else 0.21), col, m, 18)
		if mum_: k.loft([[Vector3(0, 0.42, -0.14), 0.15, 0.15], [Vector3(0, 0.72, -0.16), 0.1, 0.1]], col, m, 14)
		k.ball(Vector3(0, 0.7, -0.38), Vector3(0.09, 0.035, 0.1), org, m, 12)
		for sx: int in [-1, 1]:
			k.ball(Vector3(sx * 0.09, 0.81, -0.31), Vector3.ONE * 0.06, Color("fffaf0"), m, 12).ball(Vector3(sx * 0.09, 0.81, -0.36), Vector3(0.028, 0.03, 0.02), Color("2b2030"), m, 8)
			k.ball(Vector3(sx * 0.26, 0.38, 0.08), Vector3(0.05, 0.14, 0.22), col.darkened(0.07), m, 12)
		if mum_:
			k.lathe(Vector3(0, 0.82, -0.12), [Vector2(0.21, 0.02), Vector2(0.2, 0.05), Vector2(0.13, 0.13), Vector2(0, 0.17)], Color("8d63b8"), m, 20).ball(Vector3(0.12, 0.92, -0.2), Vector3.ONE * 0.045, Color("ef7f9b"), m, 10)
		else:
			k.loft([[Vector3(0, 0.93, -0.16), 0.02, 0.02], [Vector3(0.03, 1.02, -0.13), 0.008, 0.008]], col, m, 6)
			if i == 11: k.box(Vector3(0, 0.55, -0.24), Vector3(0.12, 0.06, 0.05), Color("d9534a"), m, 0.02)      # Kevin wears a tie.
		Critters.Pigeon._add(body, k)
		for sx: int in [-1, 1]:
			var f := Node3D.new()
			f.position = Vector3(sx * 0.11, 0.16, 0.02)
			add_child(f)
			k = MeshKit.new()
			k.cyl(Vector3(0, -0.06, 0), 0.02, 0.14, org, m, 6).ball(Vector3(0, -0.135, -0.05), Vector3(0.075, 0.02, 0.1), org, m, 8)
			Critters.Pigeon._add(f, k)
			feet.append(f)
		return self

	func waddle(d: float, v: float) -> void:
		var pace := clampf(v / maxf(scale.x, 0.1), 0.0, 6.0)
		_p += d * (2.0 + pace * 5.0)
		var on := clampf(pace, 0.0, 1.0)
		body.rotation.z = sin(_p) * 0.16 * on
		body.position.y = absf(sin(_p)) * 0.05 * on
		for i in feet.size(): feet[i].rotation.x = sin(_p + i * PI) * 0.7 * on

	func fret(d: float, t: float) -> void:
		waddle(d, 0.0)
		body.position.y = maxf(sin(t * 7.0), 0.0) * 0.09 * float(fmod(t, 4.0) < 1.8)
