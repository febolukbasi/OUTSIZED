class_name GameBowl
extends Minigame
## Ten pins the height of a person. Three small cars. Throw them, kick them or drive one in.

const PINS := Vector3(37.5, 0, 34)
const LINE := Vector3(37.5, 0, 58)
var pins := {}                ## id -> where it stood
var done_t := 0.0


func begin() -> void:
	length = 75.0
	target = PINS + Vector3.UP


func host_begin() -> void:
	for id: int in Game.world.city.dormant_in(AABB(Vector3(33, -1, 26), Vector3(9, 6, 34)), 60):
		Game.world.props.disturb(AABB(Game.world.props.pos_of(id) - Vector3.ONE * 0.2, Vector3.ONE * 0.4), Vector3(9, 5, 0))
	for row in 4:
		for i in row + 1:
			var at := PINS + Vector3((i - row * 0.5) * 1.5, 0.95, -row * 1.35)
			pins[make("cone", Transform3D(Basis(), at), 1600, {"title": "a pin"})] = at
	for i in 3:
		make("car", Transform3D(Basis(), LINE + Vector3((i - 1) * 2.6, 0.5, -3.5)), 1500, {"title": "a bowling car", "v": i * 3})
	for p: Player in team():
		set_size(p, Player.NORMAL)
		p.teleport.rpc(LINE + Vector3(randf_range(-3, 3), 0.3, 0))
	data["down"] = 0


func tick(_d: float) -> void:
	status = "Car bowling. Pick up a small car and throw it at the pins.  %d of 10 down.  %s" % [data.get("down", 0), timer_text(maxf(length - age(), 0))]


func host_tick(d: float) -> void:
	if age() < 2.5:
		if age() > 1.5:   # Let them settle before remembering where they stand.
			for id: int in pins: pins[id] = Game.world.props.pos_of(id)
		return
	var n := 0
	for id: int in pins:
		var q := Game.world.props.node(id)
		if q == null or q.global_basis.y.normalized().y < 0.7 or q.global_position.distance_to(pins[id]) > 0.7:
			n += 1
	if n != data.down:
		data["down"] = n
		done_t = 0.0
		boss.push()
		boss.sound.rpc("strike", PINS, 1.0, 60.0)
	done_t += d
	if n == 10 and done_t > 1.0:
		var p: Player = team()[0]
		boss.record("Car bowling", 10000.0 - age(), "10 pins in " + timer_text(age()), false, p)
		boss.finish(true, "STRIKE, eventually. All ten in %s." % timer_text(age()))
	elif age() > length - 1.0:
		if n > 0: boss.record("Car bowling", n, "%d pins" % n, false, team()[0])
		boss.finish(n >= 5, "%d pins down." % n)
