class_name GameHide
extends Minigame
## Giant against tiny. One giant seeks; everybody else is 10 cm tall. Alone, you seek seven runaway toys.

const HEAD_START := 20.0
const KEEP := Vector3(57, 0, 57)
var toys := {}


func begin() -> void:
	length = 150.0


func host_begin() -> void:
	var t := team()
	var it: Player = t[randi() % t.size()]
	data["it"] = it.peer
	data["found"] = []
	set_size(it, 9000)
	it.teleport.rpc(Vector3(7, 0.3, 57))
	for p: Player in t:
		if p != it:
			set_size(p, 100)
			p.teleport.rpc(KEEP + Vector3(randf_range(-6, 6), 0.4, randf_range(-14, -8)))
	if t.size() == 1:
		var spots := Game.world.city.dormant_in(AABB(Vector3(16, -1, 16), Vector3(82, 6, 82)), 80)
		spots.shuffle()
		for i in 7:
			var at: Vector3 = Game.world.props.pos_of(spots[i]) if i < spots.size() else KEEP
			toys[make("robot", Transform3D(Basis(), Vector3(at.x + 0.9, 0.5, at.z + 0.7)), 240)] = true
	data["left"] = maxi(t.size() - 1, toys.size())


func tick(_d: float) -> void:
	var me: bool = data.get("it", 0) == Net.me()
	if age() < HEAD_START and data.get("in", []).size() > 1:
		status = ("You are the giant. Close your eyes. %d..." if me else "HIDE! You have %d seconds.") % ceili(HEAD_START - age())
	else:
		status = "%s  %d still hiding.  %s" % ["You are the giant. Step close to find them." if me else "Stay small, stay low, stay quiet.", data.get("left", 0), timer_text(maxf(length - age(), 0))]


func host_tick(_d: float) -> void:
	var it := Game.world.players.get_player(data.get("it", 0))
	if it == null:
		boss.finish(true, "The giant wandered off. The small ones win.")
		return
	if age() < HEAD_START and team().size() > 1:
		if it.global_position.distance_to(Vector3(7, 0, 57)) > 8.0:
			it.teleport.rpc(Vector3(7, 0.3, 57))
		return
	for id: int in toys.keys():
		if Vector2(Game.world.props.pos_of(id).x - it.global_position.x, Game.world.props.pos_of(id).z - it.global_position.z).length() < 2.6:
			toys.erase(id)
			_found(it, "a runaway toy")
			Game.world.props.consume(id)
			_made.erase(id)
	for p: Player in team():
		if p != it and not p.peer in data.found and p.global_position.distance_to(it.global_position) < 3.2:
			data.found.append(p.peer)
			_found(it, Net.name_of(p.peer))
			p.launch.rpc_id(p.peer, Vector3.ZERO, Vector3.UP * 5.0)
	if data.left <= 0:
		boss.record("Hide and seek", age(), timer_text(age()), true, it)
		boss.finish(true, "%s found everybody in %s." % [Net.name_of(it.peer), timer_text(age())])
	elif age() > length - 1.0:
		boss.finish(true, "Time! The small ones win.")


func _found(it: Player, who: String) -> void:
	data["left"] -= 1
	boss.push()
	boss.sound.rpc("ping", it.global_position, 0.8, 60.0)
	boss.say.rpc("Referee", "Found %s." % who)
