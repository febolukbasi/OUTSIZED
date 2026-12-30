class_name ShowFlood
extends Show
## A giant bath overflows. Streets become rivers. Ducks become warships.

const TUB := Vector3(57, 0, 78)
var bumps := {}               ## peer -> score
var hit_cd := {}
var sheet: MeshInstance3D
var pour: MeshInstance3D


func begin() -> void:
	length = 200.0
	target = TUB
	status = "Streets flooded. Board a big duck (E) and ram the others. Pull the plug on the bath to end it."
	var sp := {"dims": PropDefs.dims_of("bathtub")}
	var k := 17.0
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.position = TUB + Vector3.UP * sp.dims.y * k * 0.5
	b.rotation.y = PI / 2
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	(c.shape as BoxShape3D).size = sp.dims * k * Vector3(1, 0.82, 1)
	c.position.y = -sp.dims.y * k * 0.09
	b.add_child(c)
	add_child(b)
	var a := StaticBody3D.new()
	a.collision_layer = 4
	a.set_meta("actor", 600)
	a.set_meta("title", "The plug")
	a.position = TUB + Vector3(0, sp.dims.y * k * 0.78 + 1.2, 0)
	var ac := CollisionShape3D.new()
	ac.shape = BoxShape3D.new()
	(ac.shape as BoxShape3D).size = Vector3(2.4, 2.4, 2.4)
	a.add_child(ac)
	add_child(a)
	if DisplayServer.get_name() == "headless":
		return
	var mi := MeshInstance3D.new()
	mi.mesh = PropDefs.mesh("bathtub", 1, sp.dims)
	mi.scale = Vector3.ONE * k
	b.add_child(mi)
	var kit := MeshKit.new()
	kit.cyl(Vector3.ZERO, 0.9, 1.4, Color(0.3, 0.3, 0.34)).lathe(Vector3(0, 1.1, 0), [Vector2(0.5, -0.1), Vector2(0.7, 0), Vector2(0.5, 0.1)], Color(0.95, 0.75, 0.3), Vector2(1, 1.3), 16)
	var pl := MeshInstance3D.new()
	pl.mesh = kit.mesh()
	a.add_child(pl)
	sheet = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(900, 900)
	pm.subdivide_width = 90
	pm.subdivide_depth = 90
	sheet.mesh = pm
	sheet.material_override = Mats.sh("water", {"noise_tex": Mats.noise(), "flow": 2.0})
	add_child(sheet)
	kit = MeshKit.new()
	for s: int in [-1, 1]:
		kit.box(Vector3(0, 4.6, s * 7.2), Vector3(24, 9.0, 0.5), Color(0.55, 0.8, 0.88), Vector2(1, 1.1), 0.2)
	pour = MeshInstance3D.new()
	pour.mesh = kit.mesh()
	pour.position = TUB
	add_child(pour)


func level() -> float:
	var up := smoothstep(2.0, 22.0, age())
	var down := 1.0 - smoothstep(length - 14.0, length - 1.0, age())
	return lerpf(-0.6, 1.9, minf(up, down))


func host_begin() -> void:
	var ids := []
	for i in 7:
		var a := i * TAU / 7
		var sp := Game.world.props.spawn("duck", Transform3D(Basis(Vector3.UP, a), Vector3(57 + cos(a) * 33, 2.0, 48 + sin(a) * 24)), 2600, {"gen": 110})
		Game.world.props.vault -= 2490
		ids.append(sp.id)
	data["ducks"] = ids
	data["score"] = {}


func tick(d: float) -> void:
	Game.world.flood = level()
	Sfx.ambient("water", 0.5)
	if sheet:
		var p := Game.me()
		sheet.position = Vector3(snappedf(p.global_position.x, 10), level(), minf(snappedf(p.global_position.z, 10), 550))
		pour.scale.y = lerpf(pour.scale.y, 1.0 + 0.04 * sin(Game.time * 9.0), d * 4)
	var s: Dictionary = data.get("score", {})
	if not s.is_empty():
		var a := []
		for k: int in s: a.append("%s %d" % [Net.name_of(k), s[k]])
		status = "Duck battle.  Bumps:  %s.   First to 8, or pull the plug." % ",  ".join(a)


func host_tick(d: float) -> void:
	for k: Variant in hit_cd.keys():
		hit_cd[k] -= d
		if hit_cd[k] <= 0.0: hit_cd.erase(k)
	for p: Player in Game.world.players.all():
		if p.ride_id == 0:
			continue
		var me: float = p.ride().get("size", 0) / 1000.0
		var v := p.velocity
		if v.length() < 3.5 or PropDefs.has(p.ride().kind, "boat") == false:
			continue
		for id: int in Game.world.props.nodes:
			var n: Prop = Game.world.props.nodes[id]
			if not PropDefs.has(n.spec.kind, "boat") or hit_cd.has(id):
				continue
			if n.global_position.distance_to(p.global_position) < me * 0.6 + n.spec.size / 2000.0 + 0.5:
				hit_cd[id] = 2.0
				n.sleeping = false
				n.linear_velocity = v * 1.3 + Vector3.UP * 5.0
				_score(p)
		for q: Player in Game.world.players.all():
			if q != p and q.ride_id and not hit_cd.has(-q.peer) and q.global_position.distance_to(p.global_position) < me * 0.6 + q.ride().get("size", 0) / 2000.0 and v.length() > q.velocity.length():
				hit_cd[-q.peer] = 2.5
				q.launch.rpc_id(q.peer, Vector3.ZERO, v * 1.2 + Vector3.UP * 5.0)
				_score(p)


func _score(p: Player) -> void:
	var s: Dictionary = data.score
	s[p.peer] = s.get(p.peer, 0) + 1
	boss.push()
	boss.sound.rpc("squeak", p.global_position, 0.5, 50.0)
	if s[p.peer] >= 8:
		boss.finish(true, "%s rules the waves." % Net.name_of(p.peer))


func on_use(i: int, p: Player) -> void:
	if i == 0 and p.global_position.distance_to(TUB + Vector3.UP * 9.0) < p.reach() + 6.0:
		boss.finish(true, "%s pulled the plug. Everyone waved goodbye to the ducks." % Net.name_of(p.peer))


func host_end(_won: bool) -> void:
	for id: int in data.get("ducks", []):
		if Game.world.props.over.has(id) and Game.world.props.over[id].slot == Props.WORLD:
			Game.world.props.consume(id)


func end() -> void:
	Game.world.flood = -100.0
	Sfx.ambient("water", 0.0)
