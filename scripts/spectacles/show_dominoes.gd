class_name ShowDominoes
extends Show
## Eighteen dominoes down one street, from ankle height to nine storeys. Somebody has been at a few of them with a Sizer.
## Put those back to the right size, then push the little one.

const COUNT := 18
const RATIO := 1.28
const WRONG := {4: 0.42, 7: 1.7, 9: 0.5, 12: 1.6, 14: 0.65}
const CUSHION := Vector3(7, 0, 107)

var x0 := 7.0
var where: Array[float] = []       ## z of each base.
var starts: Array[float] = []      ## Seconds after the push at which each one goes.
var angle: Array[float] = []
var tags: Array[Label3D] = []
var cars: Array[int] = []          ## Host.
var pillow: MeshInstance3D
var _hit := -1                     ## Host: last domino that has landed.
var _puff := 0.0
var _won := 0.0


static func tall(i: int) -> float:
	return 0.4 * pow(RATIO, i)


static func fall_time(i: int) -> float:
	return 0.2 + 0.62 * sqrt(tall(i))


func begin() -> void:
	length = 420.0
	var z := 19.0
	var t := 0.0
	for i in COUNT:
		var h := tall(i)
		where.append(z)
		starts.append(t)
		angle.append(0.0)
		t += fall_time(i) * 0.62
		z += h * 0.6
		var b := beast("domino", i, "Domino no. %d" % (i + 1), roundi(h * 1000.0), roundi(h * 1000.0 * WRONG.get(i, 1.0)), Vector3(x0, 0, where[i]))
		b.shown = b.size / 1000.0
		b._fit()
		if WRONG.has(i) and DisplayServer.get_name() != "headless":
			var l := Label3D.new()
			l.font = Ui.title_font()
			l.font_size = 64
			l.outline_size = 18
			l.outline_modulate = Ui.INK
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.pixel_size = 0.004 * maxf(sqrt(h), 0.8)
			b.add_child(l)
			tags.append(l)
		else:
			tags.append(null)
	target = Vector3(x0, 1.2, where[0])
	if DisplayServer.get_name() == "headless":
		return
	pillow = MeshInstance3D.new()
	var k := MeshKit.new()
	var m := Vector2(0.9, 0)
	k.lathe(Vector3.ZERO, [Vector2(0, 0), Vector2(5.0, 0.1), Vector2(6.0, 0.7), Vector2(5.2, 1.4), Vector2(0, 1.9)], Color("ef7f9b"), m, 36)
	k.box(Vector3(0, 0.8, 7.0), Vector3(2.2, 0.35, 3.0), Color("e0637f"), m, 0.12)
	pillow.mesh = k.mesh()
	add_child(pillow)
	pillow.global_position = CUSHION


func host_begin() -> void:
	data["push"] = -1.0
	data["stop"] = COUNT
	# The road is closed. The cars understand.
	for id: int in Game.world.city.dormant_in(AABB(Vector3(-1, -1, 15), Vector3(16, 5, 100)), 80):
		if Game.world.props.spec(id).kind in ["car", "taxi", "van", "bus"]:
			cars.append(id)
	var tr := Game.world.traffic
	for i in Traffic.LOOPS * Traffic.PER:
		var o := tr.car_xf(i, tr.clock()).origin
		if not tr.gone.has(i) and o.x > -1.0 and o.x < 15.0 and o.z > 15.0 and o.z < 116.0:
			cars.append(Props.TRAFFIC | i)
	for id in cars: Game.world.props.take(id, 0, Props.GADGET)


func right(i: int) -> bool:
	return absi(beasts[i].size - beasts[i].natural) <= maxi(8, beasts[i].natural / 12)


func _lean(i: int, t: float) -> float:
	var u := clampf((t - starts[i]) / fall_time(i), 0.0, 1.0)
	var stop: int = data.get("stop", COUNT)
	var end := 1.5 if i == COUNT - 1 else 1.36
	if i == stop - 1 and stop < COUNT:
		end = 0.62       # Propped up against one that will not go.
	return end * minf(pow(u, 2.2), 1.0)


func tick(d: float) -> void:
	Game.world.traffic.hush = 1.0
	var push: float = data.get("push", -1.0)
	var bad := -1
	for i in COUNT:
		var b := beasts[i]
		var ok := right(i)
		if not ok and bad < 0: bad = i
		var to := _lean(i, Game.time - push) if push >= 0.0 and i < int(data.get("stop", COUNT)) else 0.0
		angle[i] = to if push >= 0.0 else lerpf(angle[i], 0.0, 1.0 - exp(-3.0 * d))
		# Turn about the bottom front edge, like a real one.
		var edge := Vector3(0, 0, 0.08 * b.shown)
		var r := Basis(Vector3.RIGHT, angle[i])
		b.model.position = edge - r * edge
		b.model.rotation.x = angle[i]
		b.body.transform = Transform3D(r, edge - r * edge)
		if tags[i]:
			tags[i].visible = not ok
			tags[i].text = "TOO SMALL" if b.size < b.natural else "TOO BIG"
			tags[i].modulate = Ui.YELLOW if b.size < b.natural else Color("ff9d7a")
			tags[i].position.y = b.shown * 1.06 + 0.4
	_puff = maxf(_puff - d * 0.5, 0.0)
	if pillow:
		pillow.scale = Vector3(1.0 + _puff * 0.25, 1.0 - _puff * 0.75, 1.0 + _puff * 0.25)
	if push >= 0.0:
		var n := 0
		while n < COUNT - 1 and Game.time - push > starts[n + 1]: n += 1
		target = Vector3(x0, tall(n), where[n])
		status = "There they go."
	elif bad >= 0:
		target = beasts[bad].global_position + Vector3.UP * (beasts[bad].shown + 0.6)
		status = "Number %d is too %s. %s Take from the big ones, give to the small ones: they stop at the right size." % [bad + 1, "small" if beasts[bad].size < beasts[bad].natural else "big", "Hold %s on it." % Settings.key_name("give" if beasts[bad].size < beasts[bad].natural else "steal")]
	else:
		target = Vector3(x0, 1.0, where[0])
		status = "All eighteen are the right size. Push the little one (E). Then perhaps stand back."


func host_tick(d: float) -> void:
	if _won > 0.0:
		_won -= d
		if _won <= 0.0:
			boss.finish(true, "Eighteen dominoes, one cushion. The city has asked who that was.")
		return
	var push: float = data.get("push", -1.0)
	if push < 0.0:
		return
	var t := Game.time - push
	var stop: int = data.stop
	var n := _hit + 1
	if n < stop and t > starts[n] + fall_time(n) * (0.72 if n < COUNT - 1 else 1.0):
		_hit = n
		_land(n)
	if stop < COUNT and t > starts[stop - 1] + fall_time(stop - 1) + 3.0:
		data["push"] = -1.0
		data["stop"] = COUNT
		_hit = -1
		boss.push()
		boss.sound.rpc("trick", Vector3(x0, 1, where[0]), 0.6, 80.0)


func _land(i: int) -> void:
	var h := tall(i)
	var tip := Vector3(x0, 0.2, where[i] + h)
	var last := i == COUNT - 1
	boss.sound.rpc("strike" if h < 3.0 else "boom_step", tip, clampf(1.5 / pow(h, 0.35), 0.4, 1.8), 40.0 + h * 12.0)
	if h > 1.5: boss.boom.rpc(Vector3(x0, 0.1, where[i] + h * 0.6), h * 0.35)
	for p: Player in Game.world.players.all():
		var g := p.global_position
		if p.zone != "":
			continue
		if last and g.distance_to(CUSHION) < 75.0:
			p.launch.rpc_id(p.peer, Vector3.ZERO, ((g - CUSHION) * Vector3(1, 0, 1)).normalized() * 9.0 + Vector3.UP * 30.0 * sqrt(clampf(p.sc(), 0.4, 3.0)))
		elif absf(g.x - x0) < h * 0.25 + 0.3 and g.z > where[i] - 0.5 and g.z < where[i] + h * 0.7 and g.y < 1.5 and p.sc() < h * 0.5:
			# Popped out sideways from underneath.
			p.launch.rpc_id(p.peer, Vector3(x0 + (h * 0.3 + 1.0) * (1.0 if g.x > x0 else -1.0), 0.5, g.z), Vector3((1.0 if g.x > x0 else -1.0) * 6.0, 7.0, 0))
	if last:
		_cushion.call_deferred()
	elif i + 1 == int(data.stop):
		boss.say.rpc("Domino no. %d" % (i + 2), "No." if beasts[i + 1].size > beasts[i + 1].natural else "Missed me.")


func _cushion() -> void:
	boss.sound.rpc("trombone", CUSHION, 0.32, 600.0)
	boss.boom.rpc(CUSHION, 26.0)
	boss.say.rpc("The whole street", "Pardon.")
	Game.world.props.disturb(AABB(CUSHION - Vector3(22, 2, 22), Vector3(44, 8, 44)), Vector3.UP * 9.0)
	data["puff"] = true
	boss.push()
	_won = 5.0


func on_use(i: int, p: Player) -> void:
	if i < 0 or i >= COUNT or data.get("push", -1.0) >= 0.0:
		return
	if i != 0:
		p.host_tell("It leans, thinks about it, and leans back. Start with the little one.")
		return
	if p.global_position.distance_to(beasts[0].global_position) > p.reach() + 2.0:
		return
	var stop := COUNT
	for k in range(COUNT - 1, 0, -1):
		if not right(k): stop = k
	_hit = -1
	data["push"] = Game.time
	data["stop"] = stop
	boss.push()
	Events.emit_event("domino", {"peer": p.peer, "pos": p.global_position, "n": stop})


func on_zap(_b: Beast) -> void:
	for i in COUNT:
		if not right(i): return
	boss.say.rpc("The dominoes", "Ready when you are.")


func host_end(_won_it: bool) -> void:
	for id in cars:
		Game.world.props.send_home(id)


## One tile, one unit tall, pips on both faces.
class Piece extends Node3D:
	func build(i: int) -> Piece:
		var k := MeshKit.new()
		var m := Vector2(0.9, 0)
		var col := Color("fff1d6")
		var ink := Color("3a2c44")
		k.box(Vector3(0, 0.5, 0), Vector3(0.5, 1.0, 0.16), col, m, 0.03)
		for sz: int in [-1, 1]:
			k.box(Vector3(0, 0.5, sz * 0.081), Vector3(0.38, 0.014, 0.004), ink, m)
			for half in 2:
				var n: int = i % 6 + 1 if half == 0 else i / 6 + 1
				var tint: Color = [Color("d9534a"), Color("2f9e97"), Color("4f86c6"), Color("f27a4b"), Color("8d63b8"), ink][n - 1]
				for q: Vector2 in [[Vector2.ZERO], [Vector2(-1, -1), Vector2(1, 1)], [Vector2(-1, -1), Vector2.ZERO, Vector2(1, 1)], [Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1)], [Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2.ZERO], [Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0)]][n - 1]:
					k.ball(Vector3(q.x * 0.125, 0.25 + half * 0.5 + q.y * 0.135, sz * 0.079), Vector3(0.043, 0.043, 0.012), tint, m, 14)
		Critters.Pigeon._add(self, k)
		return self

	func pose(_d: float, _b: Beast) -> void:
		pass
