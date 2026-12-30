class_name GameJoust
extends Minigame
## Everyone gets a pigeon you can sit on. Fly through doughnuts or into each other. First to ten.

var rings: Array[int] = []
var cd := {}


func begin() -> void:
	length = 200.0


func host_begin() -> void:
	data["score"] = {}
	var n := 0
	for p: Player in team():
		set_size(p, Player.NORMAL)
		var a := n * TAU / 8.0
		var id := make("pigeon", Transform3D(Basis(Vector3.UP, a), Vector3(57 + sin(a) * 18, 1.6, 57 + cos(a) * 18)), 2600, {"title": "a noble steed"})
		Game.world.players.mount(p, id)
		n += 1
	for i in 5:
		rings.append(_ring())


func _ring() -> int:
	return make("donut", Transform3D(Basis.from_euler(Vector3(PI / 2, randf() * TAU, 0)), Vector3(randf_range(26, 88), randf_range(5, 15), randf_range(26, 88))), 5200, {"fixed": true, "title": "a floating doughnut"})


func tick(_d: float) -> void:
	status = "Pigeon joust. Hold jump to climb. Fly through doughnuts, or into other riders. First to 10.\n%s   %s" % [scores(), timer_text(age())]
	var me := Game.me()
	target = Vector3.INF
	for n: Prop in Game.world.props.nodes.values():
		if n.spec.kind == "donut" and n.spec.size == 5200 and (target == Vector3.INF or n.global_position.distance_to(me.global_position) < target.distance_to(me.global_position)):
			target = n.global_position


func host_tick(d: float) -> void:
	for k: int in cd.keys():
		cd[k] -= d
		if cd[k] <= 0.0: cd.erase(k)
	for p: Player in team():
		if p.ride_id == 0:
			continue
		var c := p.global_position + Vector3.UP * 0.8
		for i in rings.size():
			if Game.world.props.pos_of(rings[i]).distance_to(c) < 3.0:
				boss.boom.rpc(c, 2.0)
				Game.world.props.consume(rings[i])
				_made.erase(rings[i])
				rings[i] = _ring()
				if _point(p): return
		for q: Player in team():
			if q != p and not cd.has(q.peer) and not cd.has(p.peer) and q.global_position.distance_to(p.global_position) < 2.6 and p.velocity.length() > q.velocity.length() + 1.0:
				cd[q.peer] = 3.0
				q.launch.rpc_id(q.peer, Vector3.ZERO, p.velocity * 1.2 + Vector3.UP * 6.0)
				boss.sound.rpc("coo", q.global_position, 0.6, 50.0)
				if _point(p): return


func _point(p: Player) -> bool:
	if score(p) < 10:
		return false
	boss.record("Pigeon joust", age(), timer_text(age()), true, p)
	boss.finish(true, "%s is champion of the lists." % Net.name_of(p.peer))
	return true
