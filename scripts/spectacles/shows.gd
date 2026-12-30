class_name Shows
extends Node
## The director. Starts one spectacle at a time, keeps every peer in step, and pays out at the end.

const ALL := {
	"cat": ["THE CAT", "It has seen a red dot"],
	"flood": ["BATH TIME", "Somebody left the taps on"],
	"toys": ["RED LIGHT, GREEN LIGHT", "They are very big and very strict"],
	"suitcase": ["THE BIG STEAL", "A neighbourhood has been packed"],
	"storm": ["SIZE STORM", "Scattered enlargements, some shrinking"],
	"hand": ["THE HAND", "It is only playing"],
	"moon": ["LOW MOON", "Please hold on to your belongings"],
	"founder": ["THE FOUNDER", "He has only popped out"],
	"dominoes": ["DOMINOES", "Please do not touch. Please do"],
	"gnomes": ["DO NOT LOOK AWAY", "The gnomes have left the garden"],
	"hide": ["HIDE AND SEEK", "One very large, the rest very small"],
	"race": ["SOFA RACE", "Two laps. Mind the buses"],
	"joust": ["PIGEON JOUST", "Hold on to your doughnuts"],
	"bowl": ["CAR BOWLING", "Three small cars, ten nervous pins"],
	"ball": ["STICKY BALL", "It would like to meet everything"],
	"golf": ["SIZE GOLF", "Grow it to go far, shrink it to fit"],
}
const SPECTACLES := ["cat", "flood", "toys", "suitcase", "storm", "hand", "moon", "gnomes", "founder", "dominoes"]
const GAMES := ["hide", "race", "joust", "bowl", "golf", "ball"]
const EVERY := 420.0          ## Seconds between spectacles when nobody starts one.

var cur: Show
var wait := EVERY
var _last := ""
var _send := 0.0
var _inviting := false


static func make(k: String) -> Show:
	match k:
		"cat": return ShowCat.new()
		"flood": return ShowFlood.new()
		"toys": return ShowToys.new()
		"suitcase": return ShowSuitcase.new()
		"hand": return ShowHand.new()
		"moon": return ShowMoon.new()
		"founder": return ShowFounder.new()
		"dominoes": return ShowDominoes.new()
		"gnomes": return ShowGnomes.new()
		"hide": return GameHide.new()
		"race": return GameRace.new()
		"joust": return GameJoust.new()
		"bowl": return GameBowl.new()
		"ball": return GameBall.new()
		"golf": return GameGolf.new()
	return ShowStorm.new()


func _ready() -> void:
	if Net.is_host():
		Events.happened.connect(func(e: Dictionary) -> void: if cur: cur.on_event(e))


## Host.
func start(k: String, who: Array = []) -> bool:
	if cur or not Net.is_host() or Game.world.opening:
		return false
	_last = k
	_start.rpc(k, Game.time, {"in": who} if k in GAMES else {})
	cur.host_begin()
	_data.rpc(cur.data)
	Events.emit_event("show_start", {"peer": 0, "show": k, "pos": cur.target if cur.target != Vector3.INF else Vector3.ZERO})
	return true


@rpc("authority", "call_local", "reliable")
func _start(k: String, at: float, d: Dictionary) -> void:
	cur = make(k)
	cur.boss = self
	cur.key = k
	cur.t0 = at
	cur.data = d
	add_child(cur)
	cur.begin()
	Game.world.hud.title_card(ALL[k][0], ALL[k][1])
	Sfx.click("bell", -2, 0.6)


@rpc("authority", "call_local", "reliable")
func _data(d: Dictionary) -> void:
	if cur:
		cur.data = d


func push() -> void:
	_data.rpc(cur.data)


## Anyone may start a spectacle, or a minigame. Friends are asked before they are put in one.
@rpc("any_peer", "call_local", "reliable")
func req_start(k: String) -> void:
	var p := Game.world.players._me()
	if p == null or not ALL.has(k):
		return
	if cur or _inviting:
		p.host_tell("One thing at a time. Something is already going on.")
		return
	if k in SPECTACLES:
		start(k)
		return
	if Zones.at(p.global_position) != "":
		p.host_tell("Come outside first.")
		return
	var who := [p.peer]
	var others := Game.world.players.all().filter(func(q: Player) -> bool: return q != p and Zones.at(q.global_position) == "" and q.passenger_of == 0)
	if not others.is_empty():
		_inviting = true
		for q: Player in others:
			Game.world.players._ask(p, q, "%s wants to play %s. You will be moved and resized for the game, then put back." % [Net.name_of(p.peer), ALL[k][0].capitalize()], func() -> void: who.append(q.peer))
		var t := 0.0
		while t < 12.0 and who.size() <= others.size():
			await get_tree().create_timer(0.25).timeout
			t += 0.25
		_inviting = false
	start(k, who)


## Host: keep the best result for a game.
func record(title: String, value: float, text: String, low: bool, p: Player) -> void:
	var r: Dictionary = Game.flags.get("records", {})
	if r.has(title) and (value >= r[title].v if low else value <= r[title].v):
		return
	r[title] = {"v": value, "text": text, "who": Net.name_of(p.peer)}
	Game.world.set_flag("records", r)
	Events.emit_event("record", {"peer": p.peer, "title": title, "text": text, "pos": p.global_position})


## Host.
func finish(won: bool, how := "") -> void:
	if cur == null or not Net.is_host():
		return
	for b in cur.beasts:
		Game.world.props.vault += b.size - b.natural
	cur.host_end(won)
	var k := cur.key
	if won:
		for p: Player in (cur as Minigame).team() if cur is Minigame else Game.world.players.all():
			p.coins += 40
			p.host_sync()
	_finish.rpc(won, how)
	Events.emit_event("show_end", {"peer": 0, "show": k, "won": won, "how": how, "pos": Vector3.ZERO})
	wait = EVERY


@rpc("authority", "call_local", "reliable")
func _finish(won: bool, how: String) -> void:
	if cur == null:
		return
	cur.end()
	Game.world.hud.title_card("WELL DONE" if won else "IT PASSED", how + ("  40 coins each." if won else ""))
	cur.queue_free()
	cur = null


func send_to(peer: int) -> void:
	if cur:
		_start.rpc_id(peer, cur.key, cur.t0, cur.data)


## Size held by creatures, for the ledger.
func audit() -> int:
	var n := 0
	if cur:
		for b in cur.beasts:
			n += b.size - b.natural
	return n


func _physics_process(d: float) -> void:
	if not Game.world.started:
		return
	if cur == null:
		if Net.is_host() and not Settings.transient and not Game.flags.get("opened", {}).is_empty():
			wait -= d
			if wait <= 0.0:
				var pick := SPECTACLES.filter(func(k: String) -> bool: return k != _last)
				start(pick.pick_random())
		return
	cur.tick(d)
	Sfx.intensity = maxf(Sfx.intensity, 0.8)
	if not Net.is_host():
		return
	cur.host_tick(d)
	if cur == null:
		return
	_send -= d
	if _send <= 0.0 and not cur.beasts.is_empty() and Net.roster.size() > 1:
		_send = 1.0 / 12.0
		for i in cur.beasts.size():
			var b := cur.beasts[i]
			_beast.rpc(i, b.global_position, b.yaw, b.mode, b.speed, b.size, b.goal)
	if cur.age() > cur.length:
		finish(false, "It got bored and went home.")


@rpc("authority", "call_remote", "unreliable_ordered")
func _beast(i: int, p: Vector3, y: float, m: String, s: float, mm: int, g: Vector3) -> void:
	if cur and i < cur.beasts.size():
		var b := cur.beasts[i]
		b.net_pos = p
		b.yaw = y
		b.mode = m
		b.speed = s
		b.size = mm
		b.goal = g


@rpc("authority", "call_local", "unreliable")
func boom(at: Vector3, big: float) -> void:
	Game.world.fx.resize_land(at, big, Vector3(1, 0.1, 1), true)


@rpc("authority", "call_local", "unreliable")
func sound(n: String, at: Vector3, pitch: float, reach: float) -> void:
	Sfx.play(n, at, 6, pitch, reach)


@rpc("authority", "call_local", "reliable")
func say(who: String, text: String) -> void:
	Events.caption.emit(who, text)


@rpc("any_peer", "call_local", "reliable")
func req_use(id: int) -> void:
	var p := Game.world.players._me()
	if p and cur:
		cur.on_use(id - 600, p)


@rpc("any_peer", "call_local", "reliable")
func req_zap(id: int, give: bool, c: float) -> void:
	var p := Game.world.players._me()
	if p == null or cur == null:
		return
	for b in cur.beasts:
		if b.id != id or p.global_position.distance_to(b.global_position) > p.reach() * 1.6 + b.shown * 1.5:
			continue
		var to := b.size
		if give: to = roundi(b.size * pow(float(mini(60000, b.size + p.tank_mm)) / b.size, clampf(c, 0, 1)))
		else: to = maxi(roundi(b.size * pow(float(b.natural) / b.size, clampf(c, 0, 1))), b.size - (p.cap_mm - p.tank_mm))
		if b.kind == "domino" and give: to = mini(to, maxi(b.natural, b.size))   # They click into place.
		if not give and b.size <= b.natural:
			p.host_tell("It has nothing to spare.")
			return
		if to == b.size or (give and to < b.size):
			p.host_tell("The Sizer is %s." % ("empty" if give else "full"))
			return
		var before := b.size
		p.host_tank(b.size - to)
		b.size = to
		_zap.rpc(b.global_position + Vector3.UP * before * 0.0005, p.eye(), maxi(before, to) / 1000.0, to > before, p.peer)
		cur.on_zap(b)
		return


@rpc("authority", "call_local", "reliable")
func _zap(at: Vector3, src: Vector3, big: float, grew: bool, by: int) -> void:
	Game.world.fx.resize_begin(at, src, big, grew, by)
	await get_tree().create_timer(Props.WHOMP, false).timeout
	Game.world.fx.resize_land(at, big, Vector3.ONE, grew)
