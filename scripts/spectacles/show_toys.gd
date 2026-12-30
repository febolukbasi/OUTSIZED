class_name ShowToys
extends Show
## Three toy robots the size of office blocks play Red Light, Green Light. They play to win, but they never cheat.

var red := false


func begin() -> void:
	length = 280.0
	target = Vector3(57, 0, 57)
	status = "Green light: move. Red light: stand still. Touch each robot (E) to put it out."
	for i in 3:
		var b := beast("robot", i, ["Sergeant Tin", "Captain Cog", "Little Rivet"][i], 240, [36000, 30000, 24000][i], [Vector3(7, 0, -140), Vector3(207, 0, 60), Vector3(-93, 0, 107)][i])
		b.goal = target


## Shared rhythm: green for a random-looking stretch, then red.
func is_red() -> bool:
	var c := fmod(age(), 26.0)
	return (c > 6.0 and c < 9.5) or (c > 14.0 and c < 17.0) or (c > 19.0 and c < 23.0)


func tick(_d: float) -> void:
	var now := is_red()
	if now != red:
		red = now
		Events.caption.emit("Robots", "RED LIGHT!" if red else "Green light.")
		Sfx.click("honk" if red else "ping", -4, 0.6 if red else 1.4)
	var left := beasts.filter(func(b: Beast) -> bool: return b.mode != "sit").size()
	status = "%s   Touch each robot (E) while the light is green. %d to go." % ["RED LIGHT. Stand still." if red else "GREEN LIGHT. Move.", left]


func host_tick(d: float) -> void:
	for b in beasts:
		if b.mode == "sit":
			continue
		if red:
			b.mode = "frozen"
			b.speed = 0.0
			continue
		b.mode = "walk"
		var p := nearest(b.global_position)
		if p == null:
			continue
		b.goal = p.global_position
		var was := b.global_position
		if was.distance_to(p.global_position) > b.shown * 0.55:
			b.global_position = street_step(was, p.global_position, 1.9 * sqrt(b.shown) * d)
		var v := b.global_position - was
		b.speed = clampf(v.length() / maxf(d, 0.001) / (1.9 * sqrt(b.shown)), 0, 1)
		if v.length() > 0.001: b.yaw = atan2(-v.x, -v.z)
	if red and fmod(age(), 0.25) < d:
		var c := fmod(age(), 26.0)
		var grace := c < 6.9 or (c > 14.0 and c < 14.9) or (c > 19.0 and c < 19.9)
		if not grace:
			for p: Player in Game.world.players.all():
				if Vector2(p.velocity.x, p.velocity.z).length() > 1.6 * p.spd() and p.mode != Player.M.RAG and p.zone == "" and _seen(p):
					p.knock.rpc_id(p.peer, (p.global_position - p.global_position.lerp(target, 0.1)).normalized() * 6.0 + Vector3.UP * 13.0 * sqrt(p.sc()))
					p.host_tell("OUT! You moved. Rules are rules.")
					Events.emit_event("caught", {"peer": p.peer, "pos": p.global_position, "title": "robot"})


func _seen(p: Player) -> bool:
	for b in beasts:
		if b.mode != "sit" and b.global_position.distance_to(p.global_position) < 90.0:
			return true
	return false


func on_use(i: int, p: Player) -> void:
	if i < 0 or i >= beasts.size() or beasts[i].mode == "sit":
		return
	var b := beasts[i]
	if p.global_position.distance_to(b.global_position) > b.shown * 1.1 + p.reach() * 0.3:
		p.host_tell("Closer. You have to actually touch it.")
		return
	_out(b, "%s tagged %s." % [Net.name_of(p.peer), b.title])


func _out(b: Beast, how: String) -> void:
	b.mode = "sit"
	b.speed = 0.0
	boss.say.rpc(b.title, "I am OUT. Fair play. Well played. Fair play.")
	slam(b.global_position, b.shown * 0.4, 5.0)
	if beasts.all(func(q: Beast) -> bool: return q.mode == "sit"):
		boss.finish(true, how + " Home time for the robots.")


func on_zap(b: Beast) -> void:
	if b.size < 2000 and b.mode != "sit":
		_out(b, "The last robot is toy-sized again.")
