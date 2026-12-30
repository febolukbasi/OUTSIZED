class_name GameBall
extends Minigame
## Roll a sticky ball. Anything smaller than it sticks, and the ball grows. Two minutes. Everything is put back afterwards.

const TIME := 120.0
const START := 700
const BIGGEST := 60000
const EATS := 0.72             ## Things up to this share of the ball's size stick.
const FACTS := [[900, "a beach ball"], [1500, "a washing machine"], [2500, "a small car"], [4000, "a garden shed"], [7000, "a bus on its end"], [12000, "a house"], [20000, "an office"], [35000, "a town hall"], [60000, "a bad decision"]]

var balls := {}                ## Host: peer -> prop id.
var eaten := {}                ## Host: id -> [where it was, was it untouched before]
var _wait := 0.0
var _mm := {}                  ## Every peer: peer -> ball size last applied.
var stuck := {}                ## Every peer: peer -> [[node, metres per unit]]


func begin() -> void:
	length = TIME + 5.0


func host_begin() -> void:
	data["balls"] = {}
	data["n"] = {}
	var i := 0
	for p: Player in team():
		set_size(p, Player.NORMAL)
		var at := Vector3(50.0 + i * 3.0, 0.6, 72.0)
		p.teleport.rpc(at)
		var id := make("stickyball", Transform3D(Basis(), at), START, {"owner": p.peer, "v": i})
		balls[p.peer] = id
		Game.world.players.mount(p, id)
		i += 1
	data["balls"] = balls.duplicate()


static func like(mm: int) -> String:
	for f: Array in FACTS:
		if mm <= f[0]: return f[1]
	return FACTS[-1][1]


func tick(_d: float) -> void:
	var left := maxf(TIME - age(), 0.0)
	var bits := []
	for i: int in data.get("balls", {}):
		var sp := Game.world.props.spec(data.balls[i])
		var p := Game.world.players.get_player(i)
		if sp.is_empty() or p == null:
			continue
		if _mm.get(i, 0) != sp.size:
			_mm[i] = sp.size
			p._resize_body()
			_refit(i, sp.size / 1000.0)
		if i == Net.me(): bits.push_front("Your ball: %s, about the size of %s." % [Game.size_text(sp.size), like(sp.size)])
		else: bits.append("%s: %s." % [Net.name_of(i), Game.size_text(sp.size)])
	status = "Roll over things smaller than your ball. They stick, and it grows.  %s\n%s" % [timer_text(left), " ".join(bits)]
	target = Vector3.INF


func host_tick(d: float) -> void:
	_wait -= d
	if _wait <= 0.0:
		_wait = 0.1
		for p: Player in team():
			if p.ride_id == 0 and balls.has(p.peer) and Game.world.props.spec(balls[p.peer]).slot == Props.WORLD:
				Game.world.players.mount(p, balls[p.peer])     # There is no getting off.
			if p.ride_id == balls.get(p.peer, -1):
				_gather(p)
	if age() > TIME:
		var best: Player = null
		for p: Player in team():
			if best == null or Game.world.props.spec(balls[p.peer]).size > Game.world.props.spec(balls[best.peer]).size:
				best = p
		if best == null:
			boss.finish(false)
			return
		var mm: int = Game.world.props.spec(balls[best.peer]).size
		var n: int = data.n.get(best.peer, 0)
		boss.record("Sticky ball", mm, "%s, %d things" % [Game.size_text(mm), n], false, best)
		Events.emit_event("sticky", {"peer": best.peer, "size": mm, "n": n, "pos": best.global_position})
		boss.finish(mm >= 3000, "%s: %s and %d things, all put back." % [Net.name_of(best.peer), Game.size_text(mm), n])


## Host: everything the ball is touching that is small enough.
func _gather(p: Player) -> void:
	var w := Game.world
	var id: int = balls[p.peer]
	var mm: int = w.props.spec(id).size
	var r := mm / 2000.0
	var c := p.global_position + Vector3.UP * r
	var got := []
	for k: int in w.props.nodes:
		var n: Prop = w.props.nodes[k]
		if n.global_position.distance_to(c) < r * 2.4 + n.spec.size / 1000.0 and _fits(n.spec, mm) and _gap(n.spec, n.global_transform, c) < r * 1.12:
			got.append(k)
	var a := CityGen.chunk_of(c - Vector3.ONE * r * 2.0)
	var b := CityGen.chunk_of(c + Vector3.ONE * r * 2.0)
	for x in range(a.x, b.x + 1):
		for z in range(a.y, b.y + 1):
			for sp: Dictionary in w.city.gen.chunks.get(Vector2i(x, z), []):
				var o: Vector3 = sp.xf.origin
				var far: float = r * 1.2 + sp.size * 0.00075
				if absf(o.x - c.x) < far and absf(o.z - c.z) < far and _fits(sp, mm) and not w.props.over.has(sp.id) and _gap(sp, sp.xf, c) < r * 1.12:
					got.append(sp.id)
	if mm > 5500:
		for i in Traffic.LOOPS * Traffic.PER:
			if not w.traffic.gone.has(i) and w.traffic.car_xf(i, w.traffic.clock()).origin.distance_to(c) < r * 1.15 + 1.5:
				got.append(Props.TRAFFIC | i)
	var room := 5
	for k: int in got:
		if room <= 0 or mm >= BIGGEST:
			break
		room -= 1
		mm = _eat(p, id, k, mm)


func _fits(sp: Dictionary, mm: int) -> bool:
	return sp.slot == Props.WORLD and sp.size < mm * EATS and not sp.get("locked", false) and int(sp.get("owner", 0)) == 0 and sp.kind != "stickyball"


## Distance from a point to a thing's box.
static func _gap(sp: Dictionary, xf: Transform3D, c: Vector3) -> float:
	var e: Vector3 = sp.dims * PropDefs.scale_of(sp) * 0.5
	var l := xf.orthonormalized().affine_inverse() * c
	return (l - l.clamp(-e, e)).length()


func _eat(p: Player, ball: int, id: int, mm: int) -> int:
	var w := Game.world
	var fresh := not w.props.over.has(id)
	var sp := w.props.wake(id)
	if sp.is_empty() or not _fits(sp, mm):
		return mm
	var n := w.props.node(id)
	var at: Transform3D = n.global_transform if n else sp.xf
	eaten[id] = [at, fresh]
	w.props.take(id, 0, Props.GADGET)
	var to := mini(roundi(pow(pow(mm, 3) + 1.6 * pow(sp.size, 3), 1.0 / 3.0)) + 1, BIGGEST)
	w.props.vault -= to - mm
	var s: Dictionary = w.props.over[ball].duplicate()
	s.size = to
	w.props.put(s)
	data.n[p.peer] = data.n.get(p.peer, 0) + 1
	w.players.ball_stuck.rpc(p.peer, sp.kind, sp.v, sp.dims, sp.size, at.origin, sp.size > mm * 0.3)
	return to


## Every peer: glue a copy to the ball where it touched.
func glue(who: int, kind: String, v: int, dims: Vector3, mm: int, at: Vector3, big: bool) -> void:
	var p := Game.world.players.get_player(who)
	if p == null or p.ride_vis == null:
		return
	var ball: float = Game.world.props.spec(p.ride_id).get("size", START) / 1000.0
	Sfx.play("pop", at, -4 if big else -10, clampf(1.6 / pow(maxf(mm / 1000.0, 0.05), 0.25), 0.4, 2.2), 20 + ball * 4)
	if big: Game.world.fx.burst("dust", at, mm / 1500.0)
	if DisplayServer.get_name() == "headless":
		return
	var core := p.ride_vis.get_child(0) as MeshInstance3D
	var dir := core.global_basis.orthonormalized().inverse() * (at - core.global_position).normalized()
	var mi := MeshInstance3D.new()
	mi.mesh = PropDefs.mesh(kind, v, dims)
	mi.set_instance_shader_parameter("tint", PropDefs.tint_of(kind, v))
	core.add_child(mi)
	var up := dir if dir.length() > 0.1 else Vector3.UP
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.BACK).normalized()
	mi.basis = Basis(side, up, side.cross(up).normalized()) * Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.RIGHT, randf_range(-0.5, 0.5))
	var list: Array = stuck.get(who, []).filter(func(q: Array) -> bool: return is_instance_valid(q[0]))
	list.append([mi, mm / 1000.0 / (PropDefs.base_mm(dims) / 1000.0), up, minf(dims.y * mm / PropDefs.base_mm(dims), mm) / 1000.0])
	while list.size() > 70:
		(list.pop_front()[0] as Node).queue_free()
	stuck[who] = list
	_place(list[-1], ball)


func _place(q: Array, ball: float) -> void:
	var mi: MeshInstance3D = q[0]
	mi.basis = mi.basis.orthonormalized().scaled(Vector3.ONE * q[1] * 1.25 / ball)
	mi.position = q[2] * (0.46 + q[3] / ball * 0.4)


func _refit(who: int, ball: float) -> void:
	stuck[who] = stuck.get(who, []).filter(func(q: Array) -> bool: return is_instance_valid(q[0]))
	for q: Array in stuck.get(who, []):
		_place(q, ball)


func host_end(won: bool) -> void:
	super(won)
	for p: Player in team():
		p.teleport.rpc(Vector3(50.0 + randf() * 8.0, 0.5, 74.0))
	for id: int in eaten:
		var q: Array = eaten[id]
		if q[1]: Game.world.props.send_home(id)
		elif Game.world.props.over.has(id): Game.world.props.release(id, q[0])
		var sp := Game.world.props.spec(id)
		if PropDefs.is_building(sp.get("kind", "")):
			# Anyone standing where a building used to be is now on its roof.
			for p: Player in Game.world.players.all():
				if p.zone == "" and _gap(sp, sp.xf, p.global_position + Vector3.UP * 0.5) < 0.6:
					p.teleport.rpc(sp.xf.origin + Vector3.UP * (sp.dims.y * PropDefs.scale_of(sp) * 0.5 + 0.5))
