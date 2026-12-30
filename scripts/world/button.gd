class_name BigButton
extends Node3D
## A large red button on the plaza. The sign asks you not to press it.
## The host counts presses and picks what happens; every peer plays the result. Nothing is ever lost.

const ID := 501
const SPOTS := [Vector3(70, 0.15, 44), Vector3(76, 0.15, 71), Vector3(44, 0.15, 76), Vector3(36, 0.15, 52)]
const DUCKS := 26
const PRANKS := ["thanks", "record", "upside", "crash", "head", "credits", "run", "squeak", "ducks"]

var spot := 0
var busy := 0.0                ## Host: a prank is still going.
var chase := 0                 ## Host: how many more times it will run away.
var ducks: Array[int] = []     ## Host.
var duck_t := 0.0
var big := {}                  ## peer -> Game.time when the head goes back down.
var squeaky := {}              ## peer -> Game.time when the shoes calm down.
var dome: Node3D
var legs: Array[Node3D] = []
var sign_: Label3D
var _down := 0.0
var _run := 0.0
var _joke: Joke


func _ready() -> void:
	position = SPOTS[0]
	Game.world.interiors._solid_actor(self, ID, "A large red button", Vector3(1.5, 1.4, 1.5)).position.y = 0.7
	Game.world.interiors.things[ID] = {"key": "button", "title": "A large red button", "hint": "Do not press", "room": null, "pos": position, "lines": []}
	if DisplayServer.get_name() == "headless":
		return
	var k := MeshKit.new()
	var m := Vector2(0.9, 0)
	k.cyl(Vector3(0, 0.42, 0), 0.72, 0.84, Color("ffd15c"), m, 28)
	for i in 10:
		var a := i * TAU / 10.0
		k.at(Vector3(cos(a) * 0.715, 0.42, sin(a) * 0.715), Vector3(0, 90 - rad_to_deg(a), 0)).at(Vector3(cos(a) * 0.715, 0.42, sin(a) * 0.715), Vector3(0, 90 - rad_to_deg(a), 28)).box(Vector3.ZERO, Vector3(0.16, 0.7, 0.03), Color("3a2c44"), m).home()
	k.cyl(Vector3(0, 0.02, 0), 0.78, 0.08, Color("3a2c44"), m, 28).cyl(Vector3(0, 0.86, 0), 0.78, 0.08, Color("3a2c44"), m, 28)
	k.cyl(Vector3(0, 0.92, 0), 0.62, 0.06, Color("fff1d6"), m, 28)
	k.box(Vector3(0, 1.25, 0.86), Vector3(0.08, 2.5, 0.08), Color("8a5f3c"), m, 0.01).box(Vector3(0, 2.35, 0.82), Vector3(1.9, 0.72, 0.07), Color("fff1d6"), m, 0.02)
	Critters.Pigeon._add(self, k)
	dome = Node3D.new()
	dome.position.y = 0.93
	add_child(dome)
	k = MeshKit.new()
	k.lathe(Vector3.ZERO, [Vector2(0.52, 0.0), Vector2(0.52, 0.16), Vector2(0.46, 0.27), Vector2(0.3, 0.34), Vector2(0, 0.37)], Color("f0382e"), Vector2(0.6, 1.12), 32)
	k.ball(Vector3(-0.2, 0.31, -0.16), Vector3(0.1, 0.03, 0.06), Color("ffb3a6"), m, 10)
	Critters.Pigeon._add(dome, k)
	sign_ = Label3D.new()
	sign_.font = Ui.title_font()
	sign_.font_size = 96
	sign_.outline_size = 0
	sign_.pixel_size = 0.0026
	sign_.modulate = Color("d9382e")
	sign_.position = Vector3(0, 2.36, 0.775)
	sign_.rotation.y = PI
	add_child(sign_)
	for i in 2:
		var leg := Node3D.new()
		leg.position = Vector3((i * 2 - 1) * 0.32, 0.1, 0)
		add_child(leg)
		k = MeshKit.new()
		k.cyl(Vector3(0, -0.3, 0), 0.07, 0.6, Color("f7b38f"), m, 10).ball(Vector3(0, -0.6, -0.1), Vector3(0.13, 0.09, 0.22), Color("4f86c6"), m, 12)
		Critters.Pigeon._add(leg, k)
		legs.append(leg)
	_text()


func _text() -> void:
	if sign_ == null:
		return
	var n: int = Game.flags.get("button", {}).get("n", 0)
	sign_.text = "DO NOT PRESS" if n == 0 else ("DO NOT PRESS\nAGAIN" if n < 7 else ("I HAVE LEGS\nI WILL USE THEM" if n < 9 else "PRESSED %d TIMES.\nI AM NOT ANGRY." % n))
	sign_.font_size = 96 if n < 7 else 72


func _process(d: float) -> void:
	var f: Dictionary = Game.flags.get("button", {})
	if f.get("spot", 0) != spot:
		spot = f.spot
	var to: Vector3 = SPOTS[spot]
	var gap := position.distance_to(to)
	_run = move_toward(_run, 1.0 if gap > 0.05 else 0.0, d * 4.0)
	if gap > 0.05:
		var v := (to - position).normalized()
		position = position.move_toward(to, d * 10.0)
		rotation.y = lerp_angle(rotation.y, atan2(-v.x, -v.z), 1.0 - exp(-9.0 * d))
	else:
		rotation.y = lerp_angle(rotation.y, 0.0, 1.0 - exp(-4.0 * d))
	Game.world.interiors.things[ID].pos = position
	_down = move_toward(_down, 0.0, d * 2.2)
	if dome:
		dome.position.y = 0.93 - _down * 0.2
		for i in 2:
			legs[i].visible = _run > 0.02
			legs[i].rotation.x = sin(Game.time * 22.0 + i * PI) * 0.9
		for c in get_children():
			if c is MeshInstance3D: c.position.y = _run * (0.55 + absf(sin(Game.time * 22.0)) * 0.12)
		dome.position.y += _run * 0.55
		sign_.position.y = 2.36 + _run * 0.55
	for i: int in big.keys():
		var p := Game.world.players.get_player(i)
		if p == null:
			big.erase(i)
			continue
		var left: float = big[i] - Game.time
		p.fig.head.scale = Vector3.ONE * 1.3 * lerpf(1.0, 3.4 + sin(Game.time * 3.0) * 0.08, smoothstep(0.0, 1.0, left) * smoothstep(0.0, 0.6, 60.0 - left))
		if left <= 0.0:
			p.fig.head.scale = Vector3.ONE * 1.3
			big.erase(i)
	if Net.is_host() and Game.world.started:
		_host(d)


func _host(d: float) -> void:
	busy -= d
	if chase > 0 and position.distance_to(SPOTS[spot]) < 0.1:
		for p: Player in Game.world.players.all():
			if p.global_position.distance_to(position) < 4.5 + p.h() * 0.3:
				chase -= 1
				_flee(p)
				break
	if not ducks.is_empty():
		duck_t -= d
		if duck_t <= 0.0:
			for id in ducks:
				if Game.world.props.over.has(id):
					Game.world.props.consume(id)
			ducks.clear()


func _flee(p: Player) -> void:
	var far := spot
	for i in SPOTS.size():
		if SPOTS[i].distance_to(p.global_position) > SPOTS[far].distance_to(p.global_position):
			far = i
	var f: Dictionary = Game.flags.get("button", {}).duplicate()
	f["spot"] = far
	Game.world.set_flag("button", f)
	Game.world.shows.say.rpc("The Button", ["No.", "I said no.", "You are only encouraging it."][clampi(chase, 0, 2)])
	Game.world.shows.sound.rpc("squeak", position, 0.8, 50.0)


## Host. Somebody pressed it.
func press(p: Player) -> void:
	if p.global_position.distance_to(position) > 3.0 + p.h() * 1.5:
		p.host_tell("You would have to walk over there and mean it.")
		return
	if busy > 0.0:
		p.host_tell("It is still dealing with the last one.")
		return
	var f: Dictionary = Game.flags.get("button", {}).duplicate()
	var n: int = f.get("n", 0)
	f["n"] = n + 1
	Game.world.set_flag("button", f)
	play_prank(PRANKS[n] if n < PRANKS.size() else PRANKS[2 + randi() % (PRANKS.size() - 2)], p)
	Events.emit_event("button", {"peer": p.peer, "n": n + 1, "pos": position})


func play_prank(k: String, p: Player) -> void:
	busy = {"upside": 9.0, "crash": 10.0, "credits": 12.0, "run": 4.0}.get(k, 2.0)
	_pressed.rpc(p.peer, k)
	match k:
		"run":
			chase = 3
			_flee(p)
		"ducks":
			duck_t = 60.0
			var r := RandomNumberGenerator.new()
			r.randomize()
			for i in DUCKS:
				var a := r.randf() * TAU
				var at := p.global_position + Vector3(cos(a), 0, sin(a)) * r.randf_range(1.0, 13.0) + Vector3.UP * (9.0 + i * 0.9)
				ducks.append(Game.world.props.spawn("duck", Transform3D(Basis(Vector3.UP, r.randf() * TAU), at), r.randi_range(180, 1100), {"locked": true, "title": "a duck, falling"}).id)


@rpc("authority", "call_local", "reliable")
func _pressed(who: int, k: String) -> void:
	_down = 1.0
	Sfx.play("trick", position, -2, 0.6, 40)
	Game.world.fx.burst("ring", position + Vector3.UP, 1.4)
	_text.call_deferred()
	var mine := who == Net.me()
	match k:
		"thanks": Events.caption.emit("The Button", "Thank you for not pressing the button.")
		"record":
			Sfx.play("coo", position, 2, 1.0, 60)
			Events.caption.emit("A pigeon", "That is now on your record.")
		"upside":
			if not mine: return
			if Settings.f("motion") < 0.3:
				Events.caption.emit("The Button", "The city would have turned upside down. You asked for less motion, so please imagine it.")
			else:
				Events.caption.emit("The Button", "There. That is better.")
				Game.me().cam.over = 8.0
		"crash", "credits":
			if mine and DisplayServer.get_name() != "headless":
				if is_instance_valid(_joke): _joke.queue_free()
				_joke = Joke.new()
				_joke.kind = k
				add_child(_joke)
		"head":
			big[who] = Game.time + 60.0
			Events.caption.emit("The Button", "%s has a lot on their mind." % Net.name_of(who))
			Sfx.play("boing", Game.world.players.get_player(who).global_position, 0, 0.6, 40)
		"run": Events.caption.emit("The Button", "Right. That is it.")
		"squeak":
			squeaky[who] = Game.time + 90.0
			Events.caption.emit("The Button", "Your shoes have been informed.")
		"ducks":
			Sfx.play("thunder", position, 0, 1.5, 200)
			Events.caption.emit("Weather", "Light ducks, clearing in about a minute.")


## Two full-screen jokes. Both live inside the game window, both end by themselves, neither touches anything.
class Joke extends CanvasLayer:
	var kind := "crash"
	var t := 0.0
	var pct := 3.0
	var pokes := 0
	var c: Control

	func _ready() -> void:
		layer = 30
		c = Control.new()
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.draw.connect(_paint)
		add_child(c)
		if kind == "crash":
			Sfx.click("deny", -4, 0.5)
			Game.me().frozen = true
		else:
			Sfx.click("fanfare", -8)

	func _exit_tree() -> void:
		if kind == "crash" and Game.me():
			Game.me().frozen = false

	func _unhandled_input(e: InputEvent) -> void:
		if kind == "crash" and e is InputEventKey and e.pressed and not e.echo and t < 7.5:
			pokes += 1
			pct = maxf(pct - 17.0, -40.0)
			Sfx.click("blip", -10, 0.7)

	func _process(d: float) -> void:
		t += d
		pct = minf(pct + d * 14.0, 99.0)
		if t > (9.6 if kind == "crash" else 12.0):
			queue_free()
		c.queue_redraw()

	func _mid(f: Font, s: String, y: float, px: int, col: Color, x := 0.0) -> void:
		c.draw_string(f, Vector2(c.size.x * 0.5 + x - f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.5, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)

	func _paint() -> void:
		var f := Ui.title_font()
		var b := c.get_theme_default_font()
		var s := c.size
		if kind == "credits":
			var a := clampf(t, 0.0, 1.0) * clampf(12.0 - t, 0.0, 1.0)
			c.draw_rect(Rect2(Vector2.ZERO, s), Color(0.11, 0.08, 0.14, 0.82 * a))
			var y := s.y + 60.0 - t * 150.0
			var rows := [[f, "THE END", 84, Ui.YELLOW], [b, "You have completed OUTSIZED.", 30, Ui.CREAM], [b, "", 30, Ui.CREAM], [b, "Hero", 20, Ui.YELLOW], [f, Net.name_of(Net.me()), 40, Ui.CREAM], [b, "Villain", 20, Ui.YELLOW], [f, "A button", 40, Ui.CREAM], [b, "Pigeons", 20, Ui.YELLOW], [f, "Themselves", 40, Ui.CREAM],
				[b, "Lampposts harmed", 20, Ui.YELLOW], [f, "Some", 40, Ui.CREAM], [b, "Hats found", 20, Ui.YELLOW], [f, "%d of %d" % [Collect.found().size(), Hats.HATS.size()], 40, Ui.CREAM], [b, "Game actually completed", 20, Ui.YELLOW], [f, "Barely", 40, Ui.CREAM], [b, "", 40, Ui.CREAM], [b, "It is not the end. The button is just like this.", 26, Ui.CREAM]]
			for r: Array in rows:
				y += r[2] * 1.45
				_mid(r[0], r[1], y, r[2], Color(r[3], a))
			return
		# A pigeon walks on with a rope and pulls the whole error off the screen.
		var pull := smoothstep(7.4, 9.4, t)
		var x := -pull * s.x * 1.15
		c.draw_rect(Rect2(Vector2(x, 0), s), Color("fff1d6"))
		c.draw_rect(Rect2(Vector2(x + s.x, 0), Vector2(10, s.y)), Color(0.11, 0.08, 0.14, 0.25))
		var ink := Color("3a2c44")
		_mid(f, ": /", s.y * 0.25, 110, Ui.ORANGE, x)
		_mid(f, "OUTSIZED has stopped to think", s.y * 0.38, 52, ink, x)
		_mid(b, "Error: TOO_MUCH_CITY.  Somebody pressed the button.", s.y * 0.45, 26, ink, x)
		var w := 620.0
		var o := Vector2(s.x * 0.5 - w * 0.5 + x, s.y * 0.53)
		c.draw_style_box(Ui.box(Color(ink, 0.15), 10), Rect2(o, Vector2(w, 34)))
		c.draw_style_box(Ui.box(Ui.TEAL, 10), Rect2(o, Vector2(clampf(pct / 100.0, 0.02, 1.0) * w, 34)))
		_mid(b, "Putting the city back: %d%%" % int(pct), o.y + 74, 24, ink, x)
		var note: String = "Pressing keys makes it worse." if pokes == 0 else ["That made it worse.", "Please stop helping.", "It is counting backwards now. Well done.", "The pigeon has been called."][mini(pokes - 1, 3)]
		_mid(b, note, o.y + 112, 22, Color(ink, 0.7), x)
		var px := lerpf(s.x + 90.0, s.x * 0.8, smoothstep(4.6, 6.6, t)) - pull * s.x * 1.1
		_pigeon(Vector2(px, s.y * 0.86), t * 11.0)
		if t > 7.0:
			c.draw_line(Vector2(px + 44, s.y * 0.86 - 52), Vector2(x + s.x, s.y * 0.8), Color("8a5f3c"), 5.0)

	func _pigeon(p: Vector2, w: float) -> void:
		c.draw_set_transform(p + Vector2(10, 12), 0.0, Vector2(1.6, 0.35))
		c.draw_circle(Vector2.ZERO, 34, Color(0.2, 0.15, 0.25, 0.2))
		c.draw_set_transform(Vector2.ZERO)
		var g := Color("7f8796")
		for i in 2:
			var a := sin(w + i * PI) * 12.0
			c.draw_line(p + Vector2(6 - i * 12, -20), p + Vector2(6 - i * 12 + a, 8), Color("f27a4b"), 5.0)
		var by := absf(sin(w)) * -4.0
		c.draw_set_transform(p + Vector2(0, -42 + by), 0.12, Vector2(1.5, 1.0))
		c.draw_circle(Vector2.ZERO, 32, g)
		c.draw_set_transform(p + Vector2(-38 + sin(w) * 5.0, -84 + by))
		c.draw_circle(Vector2(4, 14), 17, Color("3f8f7a"))
		c.draw_circle(Vector2.ZERO, 19, g.darkened(0.12))
		c.draw_circle(Vector2(-5, -3), 7, Color.WHITE)
		c.draw_circle(Vector2(-7, -3), 3, Color("3a2c44"))
		c.draw_colored_polygon(PackedVector2Array([Vector2(-17, 0), Vector2(-33, 5), Vector2(-17, 9)]), Color("f27a4b"))
		c.draw_rect(Rect2(-22, -26, 40, 7), Color("3a2c44"))
		c.draw_rect(Rect2(-15, -44, 26, 20), Color("3a2c44"))
		c.draw_set_transform(Vector2.ZERO)
