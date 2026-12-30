class_name ShowFounder
extends Show
## The Founder leaves his plinth and grows taller than the city he founded. He is looking for his keys.
## Three valves let the size out: one on his boot while he walks, one on his belt, one on top of his hat.

const PLINTH := Vector3(57, 0.15, 57)
const SIZES := [170000, 115000, 80000]   ## His height, in mm, while each valve is still shut.
const WAKE := 9.0                          ## Seconds of stretching and growing before the first step.
const HICCUP := 6.0

var him: Beast
var model: FounderModel
var opened := 0
var statue := 0
var _step := -1
var _said := -1
var _hic := 0
var _off := PLINTH
var _cool := 0.0


func begin() -> void:
	length = 420.0
	him = beast("founder", 0, "The Founder", 7000, 7000, PLINTH)
	model = him.model as FounderModel
	him.mode = "stretch"
	target = PLINTH + Vector3.UP * 8.0


func host_begin() -> void:
	data["v"] = 0
	data["at"] = 0.0
	for sp: Dictionary in Game.world.city.gen.chunks[CityGen.PLAZA]:
		if sp.kind == "statue" and Game.world.props.spec(sp.id).slot == Props.WORLD:
			statue = sp.id
			Game.world.props.take(statue, 0, Props.GADGET)


## Host: the thief's jar pays for his height and gets it back.
func _tall(mm: int) -> void:
	Game.world.props.vault += him.size - mm
	him.size = mm


## A lap of the streets round the plaza.
static func path(s: float) -> Array:
	var c := [Vector3(7, 0, 7), Vector3(107, 0, 7), Vector3(107, 0, 107), Vector3(7, 0, 107)]
	s = fposmod(s + 350.0, 400.0)      # Sets off from the middle of the west side.
	var i := int(s / 100.0)
	var a: Vector3 = c[i]
	var b: Vector3 = c[(i + 1) % 4]
	return [a.lerp(b, fmod(s, 100.0) / 100.0), (b - a).normalized()]


func walk_phase() -> float:
	return maxf(age() - WAKE, 0.0) / FounderModel.STEP


func valve_pos(i: int) -> Vector3:
	var b := him.global_transform
	var h := him.shown
	match i:
		0:
			var f := FounderModel.foot(1, walk_phase()) if model.walking else Vector2.ZERO
			return b * (Vector3(0.034, f.y + 0.05, -f.x - 0.075) * h)
		1: return b * (Vector3(0, 0.455, -0.092) * h)
	return b * (Vector3(0, 1.0, -0.03) * h)


func tick(_d: float) -> void:
	opened = data.get("v", 0)
	model.walking = opened == 0 and age() > WAKE
	model.phase = walk_phase()
	for i in 3: model.valves[i].visible = i == opened
	target = valve_pos(mini(opened, 2))
	status = "The Founder has left his plinth. " + ["He is walking round the plaza. Open the red valve on his right boot (E). Mind the steps: one will throw you.",
		"Two valves to go. He is standing still. Climb a leg or his coat to the valve on his belt (E).",
		"One left, on top of his hat. Get to his shoulders; his hiccups will do the rest. Hold jump to glide."][mini(opened, 2)]


func host_tick(d: float) -> void:
	_cool -= d
	var a := age()
	if a < WAKE:
		_tall(roundi(lerpf(7000.0, SIZES[0], smoothstep(2.0, WAKE - 1.0, a))))
		var to: Vector3 = path(0.0)[0]
		him.global_position = PLINTH.lerp(to, smoothstep(WAKE - 3.0, WAKE, a))
		him.yaw = lerp_angle(0.0, _yaw(path(0.0)[1]), smoothstep(3.0, WAKE, a))
		him.mode = "stretch" if a < WAKE - 2.0 else "walk"
		_line(0, "...Has anybody seen my keys?")
		return
	if opened == 0:
		if him.size != SIZES[0]: _tall(SIZES[0])
		var ph := walk_phase()
		var q := path(FounderModel.gone(ph) * FounderModel.STRIDE * SIZES[0] / 1000.0)
		him.global_position = q[0]
		him.yaw = _yaw(q[1])
		him.mode = "walk"
		var n := floori(ph)
		if ph - n > 0.58 and n != _step:
			_step = n
			_stomp(n % 2)
		if n == 2: _line(1, "Sorry. Sorry. Terribly sorry. Excuse me.")
		if n == 9: _line(2, "This was all fields. I put the fields in a drawer.")
	elif opened == 1:
		him.mode = "look"
	else:
		him.mode = "hiccup"
		var n := floori((a - float(data.at)) / HICCUP)
		if n != _hic and n > 0:
			_hic = n
			_hiccup()


func _yaw(v: Vector3) -> float:
	return atan2(-v.x, -v.z)


func _line(i: int, t: String) -> void:
	if i > _said:
		_said = i
		boss.say.rpc("The Founder", t)


## His foot comes down: everything nearby hops, and anyone close goes a long way up.
func _stomp(i: int) -> void:
	var f := FounderModel.foot(i, float(_step) + 0.99)
	var at := him.global_transform * (Vector3((i * 2 - 1) * 0.034, 0, -f.x) * him.shown)
	boss.boom.rpc(at, 13.0)
	boss.sound.rpc("boom_step", at, 0.45, 260.0)
	Game.world.props.disturb(AABB(at - Vector3(20, 2, 20), Vector3(40, 9, 40)), Vector3.UP * 3.0)
	Game.world.props.shock(at, 24.0, 7.0)
	for p: Player in Game.world.players.all():
		var v := (p.global_position - at) * Vector3(1, 0, 1)
		if v.length() < 24.0 and p.global_position.y < 3.0 and p.zone == "" and p.mode != Player.M.DRIVE:
			# Anyone underneath squirts out sideways, unharmed and offended.
			var side := v.normalized() if v.length() > 0.5 else Vector3.RIGHT
			var from := at + side * 13.0 + Vector3.UP * 0.4 if v.length() < 11.0 else Vector3.ZERO
			p.launch.rpc_id(p.peer, from, Vector3.UP * (19.0 - v.length() * 0.35) * sqrt(maxf(p.sc(), 0.4)) + v.normalized() * 4.0)


func _hiccup() -> void:
	boss.say.rpc("The Founder", ["Hic.", "Hic. Pardon me.", "I am so sorry. Hic."][_hic % 3])
	boss.sound.rpc("boing", valve_pos(2), 0.4, 220.0)
	for p: Player in Game.world.players.all():
		var l := him.global_transform.affine_inverse() * p.global_position
		if absf(l.x) < him.shown * 0.24 and absf(l.z) < him.shown * 0.2 and l.y > him.shown * 0.62 and l.y < him.shown * 0.99:
			p.launch.rpc_id(p.peer, Vector3.ZERO, Vector3.UP * 40.0 * sqrt(clampf(p.sc(), 0.4, 3.0)))


func on_use(_i: int, p: Player) -> void:
	if age() < WAKE or _cool > 0.0:
		return
	if p.global_position.distance_to(valve_pos(opened)) > p.reach() + him.shown * 0.075:
		p.host_tell(["The valve is on the front of his right boot.", "The valve is on his belt buckle.", "The valve is on top of his hat."][opened])
		return
	_cool = 2.0
	var at := valve_pos(opened)
	boss.boom.rpc(at, 16.0)
	boss.sound.rpc("whomp", at, 0.6, 300.0)
	Events.emit_event("valve", {"peer": p.peer, "pos": at, "n": opened + 1, "title": "the Founder"})
	opened += 1
	data["v"] = opened
	data["at"] = age()
	if opened >= 3:
		_tall(him.natural)
		boss.say.rpc("The Founder", "Oh! They were in my hat.")
		boss.finish(true, "He found his keys and went back to work. Work is standing still.")
		return
	_tall(SIZES[opened])
	him.global_position = him.global_position * Vector3(1, 0, 1)
	boss.say.rpc("The Founder", ["", "Ooh. That's better. Was I tall?", "Oh dear. Now I have the - hic."][opened])
	boss.push()


func on_zap(b: Beast) -> void:
	if b.size < 20000:
		boss.finish(true, "The Founder is statue-sized again. He asks that nobody mention it.")


func host_end(_won: bool) -> void:
	for p: Player in Game.world.players.all():
		if p.global_position.y > 12.0 and p.zone == "":
			Game.world.gadgets._bubble.rpc(p.peer)
	if statue and Game.world.props.over.has(statue):
		var home: Transform3D = Game.world.city.gen.spec(statue).xf
		Game.world.props.release(statue, home)
