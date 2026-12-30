class_name Menu
extends CanvasLayer
## Title screen: a busy little diorama, the name in big letters, and as few buttons as possible.

var msg: Label
var msg_p: PanelContainer
var code_in: LineEdit
var box: VBoxContainer
var logo: Logo
var scene: TitleScene


func _ready() -> void:
	scene = TitleScene.new()
	add_child(scene)
	var side := TextureRect.new()       # Quiet gradient so the buttons read against anything.
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(0.2, 0.12, 0.24, 0.62))
	g.gradient.set_color(1, Color(0.2, 0.12, 0.24, 0.0))
	g.fill_to = Vector2(1, 0)
	side.texture = g
	side.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	side.custom_minimum_size.x = 900
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(side)
	logo = Logo.new()
	logo.position = Vector2(96, 70)
	add_child(logo)
	box = Ui.col(12)
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 0)
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.position = Vector2(110, box.position.y - 60)
	box.custom_minimum_size.x = 430
	add_child(box)
	_home()
	msg_p = Ui.card("Pill")
	msg_p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 40)
	msg_p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	msg = Ui.text("", 22, Ui.YELLOW)
	msg_p.add_child(msg)
	msg_p.visible = false
	add_child(msg_p)


func _clear() -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _b(t: String, cb: Callable, kind := "Button", sub := "") -> Button:
	var b := Ui.button(t, cb, kind, 430)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", Ui.fs(26))
	b.tooltip_text = sub
	box.add_child(b)
	return b


func _home() -> void:
	_clear()
	var first: Button
	if Game.has_save():
		first = _b("Continue", func() -> void: _go(true, false), "Primary")
		_b("Continue with friends", func() -> void: _go(true, true))
		_b("New city", _fresh)
	else:
		first = _b("Play", func() -> void: _go(false, false), "Primary")
		_b("Play with friends", func() -> void: _go(false, true))
	_b("Join a friend", _friend)
	_b("Settings", func() -> void: add_child(SettingsPanel.new()))
	_b("Quit", func() -> void: get_tree().quit(), "Quiet").add_theme_color_override("font_color", Hud.INK)
	if Settings.pad:
		first.grab_focus()


func _fresh() -> void:
	_clear()
	_say("A new city replaces your saved one the first time it saves.")
	_b("Start, alone", func() -> void: _go(false, false), "Primary")
	_b("Start, with friends", func() -> void: _go(false, true))
	_b("Back", _home, "Quiet").add_theme_color_override("font_color", Hud.INK)


func _say(t: String) -> void:
	var l := Hud.label(20)
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(l)


func _friend() -> void:
	_clear()
	_say("Your name")
	var nm := LineEdit.new()
	nm.text = Settings.data.name
	nm.max_length = 18
	nm.placeholder_text = "Your name"
	nm.text_changed.connect(func(x: String) -> void: Settings.put("name", x.strip_edges()))
	box.add_child(nm)
	_say("Their room code")
	code_in = LineEdit.new()
	code_in.placeholder_text = "Room code"
	code_in.text = Net.last_code
	code_in.text_submitted.connect(func(_x: String) -> void: _join())
	box.add_child(code_in)
	_b("Join", _join, "Primary")
	_b("Back", _home, "Quiet").add_theme_color_override("font_color", Hud.INK)
	code_in.grab_focus()


func status(t: String) -> void:
	if msg:
		msg.text = t
		msg_p.visible = t != ""
		msg_p.reset_size()


func _go(cont: bool, friends: bool) -> void:
	Game.reset()
	if cont:
		Game.loaded = Game.read_save()
		if Game.loaded.is_empty():
			status("The save could not be read. Start a new city instead.")
			return
		Game.seed_value = Game.loaded.seed
	else:
		Game.seed_value = randi() % 1000000
	if friends:
		Net.host(Settings.data.relay != "")
	else:
		Net.solo()


func _join() -> void:
	Game.reset()
	status("Knocking...")
	Net.join(code_in.text)


## The title. Its letters trade size with each other, one pair at a time; the total never changes.
class Logo extends Control:
	const WORD := "OUTSIZED"
	var s := PackedFloat32Array()
	var to := PackedFloat32Array()
	var t := 0.0
	var next := 1.5

	func _ready() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		for i in WORD.length():
			s.append(1.0)
			to.append(1.0)

	func _process(d: float) -> void:
		t += d
		next -= d
		if next <= 0.0 and Settings.f("motion") > 0.05:
			next = 2.2
			for i in to.size(): to[i] = 1.0
			var a := randi() % 8
			var b := (a + 1 + randi() % 7) % 8
			to[a] = 1.45
			to[b] = 0.55
		for i in s.size():
			s[i] = lerpf(s[i], to[i], 1.0 - exp(-7.0 * d))
		queue_redraw()

	func _draw() -> void:
		var f := Ui.title_font()
		var x := 0.0
		var cols := [Ui.YELLOW, Color("ffb24d"), Ui.ORANGE, Color("f0655a"), Ui.PINK, Color("c48ad6"), Color("7aa8e0"), Color("5cc0b2")]
		for i in WORD.length():
			var fs := int(142 * s[i])
			var w := f.get_string_size(WORD[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var y := 170.0 + sin(t * 1.6 + i * 0.7) * 3.0
			draw_string_outline(f, Vector2(x, y + 9), WORD[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 26, Hud.EDGE)
			draw_string_outline(f, Vector2(x, y), WORD[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 22, Hud.EDGE)
			draw_string(f, Vector2(x, y), WORD[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, cols[i])
			x += w + 3.0
		var bf := get_theme_default_font()
		var line := "Size is never created or destroyed. It is, however, frequently misplaced."
		draw_string_outline(bf, Vector2(8, 226), line, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.fs(24), 8, Color(Hud.EDGE, 0.8))
		draw_string(bf, Vector2(8, 226), line, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.fs(24), Hud.INK)
