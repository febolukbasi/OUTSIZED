class_name ShowSuitcase
extends Show
## A whole block is stolen in a suitcase, and the suitcase has legs. Shrink, get in, undo three latches.

const BLOCK := Vector2i(1, 1)
var hop := 0.0


func begin() -> void:
	length = 420.0
	status = "The block south-east of the plaza is in that suitcase. Shrink to 20 cm or less, get in (E), undo 3 latches."


func host_begin() -> void:
	var u: Dictionary = Game.flags.get("used", {})
	for i in 3: u.erase("latch:%d" % i)
	Game.world.set_flag("used", u)
	var ids := []
	var pr := Game.world.props
	for g: Dictionary in Game.world.city.gen.chunks[BLOCK]:
		if PropDefs.is_building(g.kind) and pr.spec(g.id).slot == Props.WORLD:
			var sp := pr.wake(g.id).duplicate()
			sp.slot = Props.GADGET
			sp["stolen"] = true
			pr.put(sp)
			ids.append(g.id)
	var c := pr.spawn("suitcase", Transform3D(Basis(), Vector3(66, 0.6, 72)), 1600, {"title": "Pocket Street, packed", "locked": true, "mods": ["legs"], "gen": 1600})
	data = {"case": c.id, "ids": ids, "left": 3}
	boss.boom.rpc(Vector3(BLOCK.x * 100 + 57, 2, BLOCK.y * 100 + 57), 30.0)
	boss.say.rpc("Constable Hem", "Attention. A neighbourhood has been removed. Please do not fall into the space.")


func tick(_d: float) -> void:
	var id: int = data.get("case", 0)
	target = Game.world.props.pos_of(id) if id else Vector3.INF
	status = "Get inside the running suitcase and undo its latches: %d left. (Be 20 cm or smaller, then E.)" % data.get("left", 3)


func host_tick(d: float) -> void:
	var n := Game.world.props.node(data.get("case", 0))
	hop -= d
	if n == null or n.freeze or hop > 0.0:
		return
	hop = 0.9
	var p := nearest(n.global_position)
	var a := age() * 0.12
	var to := Vector3(57 + cos(a) * 22, 0, 57 + sin(a) * 22) - n.global_position
	# It fears tall people. It has not learned about small ones.
	if p and p.size_mm > 400 and p.global_position.distance_to(n.global_position) < 9.0:
		to = n.global_position - p.global_position
	if p and p.size_mm <= 400 and p.global_position.distance_to(n.global_position) < 5.0:
		return
	to.y = 0
	n.sleeping = false
	n.linear_velocity = to.normalized() * 4.5 + Vector3.UP * 3.6
	n.angular_velocity = Vector3.ZERO
	n.global_basis = Basis(Vector3.UP, atan2(-to.x, -to.z))


func on_event(e: Dictionary) -> void:
	if e.type == "use" and e.get("group", "") == "latch":
		data["left"] = 3 - int(e.count)
		boss.push()
		if e.count >= 3:
			boss.finish(true, "Pocket Street is back, slightly creased.")


func host_end(_won: bool) -> void:
	var w := Game.world
	for p: Player in w.players.all():
		if Zones.at(p.global_position) == "suitcase":
			p.teleport.rpc(p.last_door + Vector3.UP * 0.1)
		elif CityGen.chunk_of(p.global_position) == BLOCK and p.global_position.y > -20.0:
			p.launch.rpc(Vector3(BLOCK.x * 100 + 7, 3, BLOCK.y * 100 + 50), Vector3.UP * 14.0)
	for id: int in data.get("ids", []):
		var sp: Dictionary = w.props.over[id].duplicate()
		sp.slot = Props.WORLD
		sp.erase("stolen")
		w.props.put(sp)
	if w.props.over.has(data.get("case", 0)):
		w.props.consume(data.case)
	boss.boom.rpc(Vector3(BLOCK.x * 100 + 57, 2, BLOCK.y * 100 + 57), 40.0)
