class_name Residents
extends Node3D
## Runs the named residents. Where they are is a function of the clock, so nothing about movement is networked.

const HOUR := 50.0        ## Real seconds per game hour (Game.DAY / 24).
const PACE := 1.7
const SEATED := 5000      ## People this tall sit down, out of consideration.
const SEAT := [[Vector3(0, 0.2, 0), Vector3(0.52, 0.44, 0.44)], [Vector3(0, 0.62, 0), Vector3(0.6, 0.5, 0.42)], [Vector3(0, 0.98, 0), Vector3(0.44, 0.46, 0.44)],
	[Vector3(-0.13, 0.13, -0.6), Vector3(0.18, 0.2, 0.8)], [Vector3(0.13, 0.13, -0.6), Vector3(0.18, 0.2, 0.8)], [Vector3(-0.13, 0.2, -0.99), Vector3(0.17, 0.34, 0.16)], [Vector3(0.13, 0.2, -0.99), Vector3(0.17, 0.34, 0.16)]]

var ids: Array = []
var nodes := {}           ## id -> {root, model, body, label}


func _ready() -> void:
	for id: String in Cast.ALL:
		ids.append(id)
		_build(id)
	if Net.is_host():
		Events.happened.connect(_witness)


func _build(id: String) -> void:
	var c: Dictionary = Cast.ALL[id]
	var root := Node3D.new()
	add_child(root)
	var model: Node3D
	if c.get("model", "person") == "pigeon":
		model = Critters.Pigeon.new().build(c.look, c.fancy)
	else:
		model = Figure.new().build(Cast.look(id))
	root.add_child(model)
	var body := AnimatableBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 0
	body.sync_to_physics = false
	var cs := CollisionShape3D.new()
	cs.shape = CapsuleShape3D.new()
	body.add_child(cs)
	body.set_meta("actor", ids.size())
	body.set_meta("title", c.name)
	root.add_child(body)
	nodes[id] = {"root": root, "model": model, "body": body, "shape": cs, "yaw": 0.0, "shown": 0.0, "seat": []}
	if c.get("size", 0) >= SEATED and model is Figure:
		_seat(nodes[id])


## Somebody enormous, sitting on the ground with their legs out: solid, and fine to climb on.
func _seat(n: Dictionary) -> void:
	for q: Array in SEAT:
		var c := CollisionShape3D.new()
		c.shape = BoxShape3D.new()
		c.disabled = true
		(n.body as AnimatableBody3D).add_child(c)
		n.seat.append(c)


func _sit(n: Dictionary, on: bool) -> void:
	var k: float = n.shown / 1.8
	(n.body as AnimatableBody3D).collision_layer = 8 if on else 4
	for i in n.seat.size():
		var c: CollisionShape3D = n.seat[i]
		c.disabled = not on
		if on and (c.shape as BoxShape3D).size != SEAT[i][1] * k:
			(c.shape as BoxShape3D).size = SEAT[i][1] * k
			c.position = SEAT[i][0] * k


## Legs out, hands on knees, and a wave for anyone small enough to need one.
func _pose_seated(f: Figure, d: float, p: Player, at: Vector3, near: bool) -> void:
	f.position.y = -0.7 * f.scale.y
	f.animate(d, 0.0, "walk", Game.time * 0.5, 0.0)
	var t := Game.time
	for i in 2:
		(f.leg[i][0] as Node3D).rotation = Vector3(1.5, 0, (-0.12 if i == 0 else 0.12))
		(f.leg[i][1] as Node3D).rotation = Vector3(-0.05, 0, 0)
		(f.arm[i][0] as Node3D).rotation = Vector3(0.75 + sin(t * 0.7 + i) * 0.03, 0, (-0.12 if i == 0 else 0.12))
		(f.arm[i][1] as Node3D).rotation = Vector3(0.35, 0, 0)
	var to := p.city_pos() - at
	var turn := 0.0
	if near:
		turn = clampf(wrapf(atan2(-to.x, -to.z) - PI, -PI, PI), -0.9, 0.9)
		if Story.waiting() and fmod(t, 6.0) < 2.4:
			(f.arm[0][0] as Node3D).rotation = Vector3(0, 0, -2.6 + sin(t * 5.0) * 0.35)
	f.head.rotation = f.head.rotation.lerp(Vector3(-0.42 if near else 0.05, turn, sin(t * 0.6) * 0.05), 1.0)


func by_index(i: int) -> String:
	return ids[i - 1] if i >= 1 and i <= ids.size() else ""


## Height in mm. Pigeons can be resized and remember it.
func size_of(id: String) -> int:
	var c: Dictionary = Cast.ALL[id]
	return Game.flags.get("beasts", {}).get(id, c.get("size", int(1800 * c.get("scale", 1.0))))


func place(id: String, h: float) -> Array:
	var day: Array = Cast.ALL[id].day
	var i := day.size() - 1
	for k in day.size():
		if h >= day[k][0]:
			i = k
	if h < day[0][0]:
		i = day.size() - 1
	var here: Vector3 = Cast.SPOTS[day[i][1]]
	if day.size() == 1:
		return [here, 0.0, Vector3.ZERO]
	var from: Vector3 = Cast.SPOTS[day[(i - 1 + day.size()) % day.size()][1]]
	var gone: float = fposmod(h - day[i][0], 24.0) * HOUR * PACE
	var pts := route(from, here)
	for k in pts.size() - 1:
		var l: float = pts[k].distance_to(pts[k + 1])
		if gone < l:
			return [pts[k].lerp(pts[k + 1], gone / l), 1.0, (pts[k + 1] - pts[k]).normalized()]
		gone -= l
	return [here, 0.0, Vector3.ZERO]


## Along the pavement: straight lines on the strips between the kerb and the shopfronts.
static func route(a: Vector3, b: Vector3) -> Array[Vector3]:
	if CityGen.chunk_of(a) == CityGen.chunk_of(b):
		return [a, b]
	var za := floorf(a.z / 100.0) * 100.0 + 16.4
	var xb := floorf(b.x / 100.0) * 100.0 + 16.4
	var zb := floorf(b.z / 100.0) * 100.0 + 16.4
	return [a, Vector3(a.x, 0, za), Vector3(xb, 0, za), Vector3(xb, 0, zb), Vector3(b.x, 0, zb), b]


func asleep(id: String) -> bool:
	var h := Game.hour()
	return Cast.ALL[id].get("model", "person") == "person" and not Cast.ALL[id].has("awake") and (h >= 23.0 or h < 6.5)


@rpc("any_peer", "call_local", "reliable")
func req_met(id: String) -> void:
	var p := Game.world.players._me()
	if p == null or not Cast.ALL.has(id):
		return
	var m: Dictionary = Game.flags.get("met", {})
	if not m.has(id):
		m[id] = true
		Game.world.set_flag("met", m)
	Events.emit_event("talk", {"peer": p.peer, "npc": id, "title": Cast.ALL[id].name, "pos": p.global_position})


## Where a resident is, in words a neighbour would use.
func whereabouts(id: String) -> String:
	if asleep(id):
		return "asleep"
	var at := pos(id)
	var c := CityGen.chunk_of(at)
	if CityGen.LANDMARKS.has(c):
		return "by the " + PropDefs.K[CityGen.LANDMARKS[c]][0]
	return "in the plaza" if c == CityGen.PLAZA else "in " + str(CityGen.DISTRICTS[CityGen.district(c)].name)


func pos(id: String) -> Vector3:
	return nodes[id].root.position


func _process(d: float) -> void:
	var p := Game.me()
	if p == null:
		return
	var h := Game.hour()
	var k := Engine.get_process_frames()
	for id: String in ids:
		k += 1
		var n: Dictionary = nodes[id]
		if not n.root.visible and k % 12:
			continue     # Out of sight: look in on them five times a second.
		var st := place(id, h)
		var at: Vector3 = st[0] + Vector3.UP * CityGen.KERB
		var root: Node3D = n.root
		root.position = at
		var hide := asleep(id) or p.city_pos().distance_to(at) > (700.0 if size_of(id) >= SEATED else 90.0 + 5.0 * p.h())
		root.visible = not hide
		var sz := size_of(id) / 1000.0
		var seated: bool = not n.seat.is_empty() and n.shown >= SEATED / 1000.0
		(n.shape as CollisionShape3D).disabled = hide or seated
		if not n.seat.is_empty(): _sit(n, seated and not hide)
		if hide:
			continue
		n.shown = sz if n.shown == 0.0 else lerpf(n.shown, sz, 1.0 - exp(-7.0 * d))
		var cap := (n.shape as CollisionShape3D).shape as CapsuleShape3D
		if absf(cap.height - sz) > 0.001:
			cap.radius = sz * (0.17 if n.model is Figure else 0.3)
			cap.height = sz
			(n.shape as CollisionShape3D).position.y = sz * 0.5
		var near := p.zone == "" and p.global_position.distance_to(at) < 3.0 * p.h() + 4.0
		var want: float = n.yaw
		if st[1] > 0.0:
			want = atan2(-st[2].x, -st[2].z)
		elif seated:
			want = PI
		elif near:
			var to := p.global_position - at
			want = atan2(-to.x, -to.z)
		n.yaw = lerp_angle(n.yaw, want, 1.0 - exp(-6.0 * d))
		root.rotation.y = n.yaw
		if n.model is Figure:
			n.model.scale = Vector3.ONE * n.shown / 1.8
			if seated:
				_pose_seated(n.model, d, p, at, p.zone == "" and p.global_position.distance_to(at) < 60.0 + p.h())
				continue
			n.model.position.y = 0.0
			var look := clampf((p.eye().y - at.y - sz) * 0.12, -0.6, 1.0) if near else 0.0
			(n.model as Figure).shadows(p.city_pos().distance_to(at) < 22.0 + p.h() * 2.0)
			(n.model as Figure).animate(d, st[1] * PACE / 1.2, "walk", Game.time + n.yaw, look)
			if Party.at(at):
				Party.pose(n.model, Game.time + n.yaw * 0.1)
		else:
			n.model.scale = Vector3.ONE * n.shown / 0.93
			(n.model as Critters.Pigeon).animate(d, false, st[1], 1.0 / maxf(sqrt(n.shown * 3.0), 0.5))


# --- Memory ------------------------------------------------------------------------------

func _witness(e: Dictionary) -> void:
	if not Cast.MEMORY.has(e.type) or not e.has("pos"):
		return
	var best := ""
	var bd := 70.0
	for id: String in ids:
		if Cast.ALL[id].get("model", "person") == "person" and not asleep(id):
			var dd: float = pos(id).distance_to(e.pos)
			if dd < bd:
				bd = dd
				best = id
	if best == "":
		return
	var mem: Dictionary = Game.flags.get("mem", {})
	mem[best] = {"type": e.type, "who": Net.name_of(e.get("peer", 0)), "what": e.get("title", "thing")}
	e["witness"] = best
	Game.world.set_flag("mem", mem)


func memory_line(id: String) -> String:
	var m: Dictionary = Game.flags.get("mem", {}).get(id, {})
	if m.is_empty():
		return ""
	var a: Array = Cast.MEMORY[m.type]
	return String(a[absi(hash(id + str(m.what))) % a.size()]).format(m)


# --- Resizing residents ----------------------------------------------------------------------

@rpc("any_peer", "call_local", "reliable")
func req_zap(i: int, give: bool, c: float) -> void:
	if not Net.is_host():
		return
	var p := Game.world.players.get_player(Net.sender())
	var id := by_index(i)
	if p == null or id == "" or p.global_position.distance_to(pos(id)) > p.reach() * 1.6 + 3.0:
		return
	if Cast.ALL[id].get("model", "person") == "person":
		if size_of(id) >= SEATED:
			p.host_tell("It will not come out. Whatever is in him, somebody has signed for it.")
			return
		p.host_tell("%s declines. You do not have their consent form." % Cast.ALL[id].name)
		return
	var now := size_of(id)
	var target := now
	if give:
		target = roundi(now * pow(float(mini(12000, now + p.tank_mm)) / now, clampf(c, 0, 1)))
	else:
		target = maxi(roundi(now * pow(60.0 / now, clampf(c, 0, 1))), now - (p.cap_mm - p.tank_mm))
	if target == now or (give and target < now):
		p.host_tell("Nothing happens. %s looks at you with one eye." % Cast.ALL[id].name)
		return
	var b: Dictionary = Game.flags.get("beasts", {})
	b[id] = target
	Game.world.set_flag("beasts", b)
	p.host_tank(now - target)
	_zap_fx.rpc(id, now, target, p.eye(), p.peer)
	Events.emit_event("zap", {"peer": p.peer, "npc": id, "from": now, "to": target, "pos": pos(id), "title": Cast.ALL[id].name})


@rpc("authority", "call_local", "reliable")
func _zap_fx(id: String, before: int, after: int, src: Vector3, by: int) -> void:
	var big := maxi(before, after) / 1000.0
	Game.world.fx.resize_begin(pos(id) + Vector3.UP * big * 0.4, src, big, after > before, by)
	await get_tree().create_timer(Props.WHOMP, false).timeout
	Game.world.fx.resize_land(pos(id) + Vector3.UP * big * 0.4, big, Vector3.ONE, after > before)
	Sfx.play("coo", pos(id), 2, clampf(1.0 / pow(after / 330.0, 0.4), 0.3, 2.0), 20)


## Part of the ledger: how much bigger or smaller residents are than they started.
func audit() -> int:
	var sum := 0
	var b: Dictionary = Game.flags.get("beasts", {})
	for id: String in b:
		sum += int(b[id]) - int(Cast.ALL[id].size)
	return sum
