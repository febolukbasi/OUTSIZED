class_name ShowHand
extends Show
## An enormous hand comes out of the clouds and stacks parked cars like bricks. It is playing. Nobody has told it that we are here.

const STACK := Vector3(30, 0.15, 84)
const TALL := 7
const HIGH := 62.0
var hand: Beast
var state := "go"
var timer := 0.0
var held := 0
var ids: Array = []
var top := STACK.y
var goal := STACK
var tickles := 0
var _tick_cd := 0.0


func begin() -> void:
	length = 300.0
	hand = beast("hand", 0, "The Hand", 6000, 30000, STACK + Vector3(0, 150, 0))
	hand.yaw = 0.4
	target = STACK
	status = "A hand is stacking cars at the plaza. Climb the tower for a high five, tickle it (E) three times, or shrink it."


func _pick() -> int:
	var c := STACK
	var best := 0
	var bd := INF
	for x in range(-2, 3):
		for z in range(-2, 3):
			for sp: Dictionary in Game.world.city.gen.chunks.get(CityGen.chunk_of(c) + Vector2i(x, z), []):
				if not sp.kind in ["car", "taxi", "van", "phonebox", "stall"] or sp.id in ids or Game.world.props.over.has(sp.id):
					continue
				var d: float = (sp.xf.origin as Vector3).distance_to(hand.global_position * Vector3(1, 0, 1)) + randf() * 40.0
				if d < bd:
					bd = d
					best = sp.id
	return best


func _palm() -> Vector3:
	return hand.global_position - Vector3.UP * hand.shown * 0.16


func host_tick(d: float) -> void:
	timer -= d
	_tick_cd -= d
	var pr := Game.world.props
	var at := hand.global_position
	var hv := HIGH + top * 0.6
	match state:
		"go":
			hand.mode = "open"
			if ids.size() >= TALL:
				state = "wait"
				return
			held = _pick()
			if held == 0:
				state = "wait"
				return
			goal = pr.pos_of(held)
			state = "over"
		"over":
			_fly(Vector3(goal.x, hv, goal.z), 26.0, d)
			if Vector2(at.x - goal.x, at.z - goal.z).length() < 0.6: state = "down"
		"down":
			goal = pr.pos_of(held)
			_fly(goal + Vector3.UP * hand.shown * 0.2, 34.0, d)
			if at.y < goal.y + hand.shown * 0.215:
				var sp := pr.wake(held)
				if sp.slot != Props.WORLD or pr.node(held) == null:   # Somebody drove off in it.
					held = 0
					state = "go"
					return
				hand.mode = "grab"
				boss.sound.rpc("land", at, 0.5, 90.0)
				timer = 0.5
				state = "up"
		"up":
			if timer < 0.0:
				_fly(Vector3(at.x, hv, at.z), 30.0, d)
			_hold()
			if at.y > hv - 1.0: state = "carry"
		"carry":
			_fly(Vector3(STACK.x, hv, STACK.z), 26.0, d)
			_hold()
			if Vector2(at.x - STACK.x, at.z - STACK.z).length() < 0.4: state = "lower"
		"lower":
			var n := pr.node(held)
			if n == null:
				state = "go"
				return
			var half := n.extents().y * 0.5
			_fly(Vector3(STACK.x, top + half + hand.shown * 0.16 + 0.1, STACK.z), 24.0, d)
			_hold()
			if at.y < top + half + hand.shown * 0.16 + 0.4:
				var sp: Dictionary = pr.over[held].duplicate()
				sp.xf = Transform3D(Basis(Vector3.UP, ids.size() * 1.3), Vector3(STACK.x, top + half + 0.03, STACK.z))
				sp["fixed"] = true
				sp["_move"] = true
				pr.put(sp)
				ids.append(held)
				held = 0
				top += half * 2.0 + 0.03
				hand.mode = "open"
				boss.boom.rpc(Vector3(STACK.x, top, STACK.z), 5.0)
				timer = 0.7
				state = "rise"
		"rise":
			if timer < 0.0:
				_fly(Vector3(at.x, hv, at.z), 30.0, d)
				if at.y > hv - 1.0: state = "go"
		"wait":
			hand.mode = "flat"
			_fly(Vector3(STACK.x + 16, top + 26.0 + sin(age()) * 2.0, STACK.z + 10), 14.0, d)
		"five":
			_fly(Vector3(STACK.x, top + 7.0, STACK.z), 60.0, d)
			if timer < 0.0: _five()
		"wiggle":
			hand.mode = "wiggle"
			_fly(Vector3(at.x, hv, at.z), 9.0, d)
			if timer < 0.0:
				if tickles >= 3:
					boss.finish(true, "It could not stop laughing. Everything has been put down.")
					return
				state = "go"
	if ids.size() >= 3 and not state in ["five", "wiggle"]:
		for p: Player in Game.world.players.all():
			var v := p.global_position - Vector3(STACK.x, top, STACK.z)
			if absf(v.x) < 4.0 and absf(v.z) < 4.0 and v.y > -0.6 and v.y < 4.0 and p.zone == "":
				_drop()
				hand.mode = "flat"
				state = "five"
				timer = 2.6
				boss.say.rpc("The Hand", "...!")


func _fly(to: Vector3, pace: float, d: float) -> void:
	var gap := hand.global_position.distance_to(to)
	hand.global_position = hand.global_position.move_toward(to, minf(pace, gap * 2.2 + 1.5) * d)


## The held car is pulled along by velocity, so it swings, and so friends see it move.
func _hold() -> void:
	var n := Game.world.props.node(held)
	if n and not n.freeze:
		n.sleeping = false
		n.linear_velocity = ((_palm() - n.global_position) * 9.0).limit_length(60.0)
		n.angular_velocity *= 0.9


func _drop() -> void:
	var n := Game.world.props.node(held)
	if n:   # Tossed clear, not onto whoever is standing underneath.
		n.linear_velocity = Vector3(-20, 9, 16)
	held = 0


func _five() -> void:
	for p: Player in Game.world.players.all():
		if Vector2(p.global_position.x - STACK.x, p.global_position.z - STACK.z).length() < 9.0 and p.global_position.y > top - 3.0:
			p.launch.rpc_id(p.peer, Vector3.ZERO, Vector3(6, 34, -10))
			Events.emit_event("high_five", {"peer": p.peer, "pos": p.global_position, "title": "the Hand"})
	boss.boom.rpc(Vector3(STACK.x, top + 2, STACK.z), 12.0)
	boss.sound.rpc("slam", hand.global_position, 0.7, 200.0)
	boss.finish(true, "HIGH FIVE. Hold jump to glide down.")


func on_use(_i: int, p: Player) -> void:
	if p.global_position.distance_to(hand.global_position) > hand.shown * 0.9 + p.reach() * 0.4:
		p.host_tell("Closer. It has to feel it.")
		return
	if _tick_cd > 0.0 or state == "five":
		p.host_tell("It is still giggling.")
		return
	_tick_cd = 4.0
	tickles += 1
	_drop()
	state = "wiggle"
	timer = 2.6
	boss.sound.rpc("boing", hand.global_position, 0.5, 160.0)
	boss.say.rpc("The Hand", ["(It twitches.)", "(It is trying very hard not to laugh.)", "(It has lost control entirely.)"][mini(tickles, 3) - 1])


func on_zap(b: Beast) -> void:
	if b.size < 9000:
		boss.finish(true, "The Hand is now merely large, and rather embarrassed.")


## The tower is only as steady as the attention of whoever built it.
func host_end(_won: bool) -> void:
	for id: int in ids:
		if Game.world.props.over.has(id):
			var sp: Dictionary = Game.world.props.over[id].duplicate()
			sp.erase("fixed")
			Game.world.props.put(sp)
