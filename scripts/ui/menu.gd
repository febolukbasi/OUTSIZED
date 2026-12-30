class_name Menu
extends CanvasLayer
## Title screen: play, join by code, settings.

var msg: Label
var code_in: LineEdit
var box: VBoxContainer


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.045, 0.055)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	box = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, 140)
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation", 12)
	add_child(box)
	var t := Hud.label(120)
	t.text = "OUTSIZED"
	box.add_child(t)
	var s := Hud.label(24, Hud.ACCENT)
	s.text = "Size is never created or destroyed. It is, however, frequently misplaced."
	box.add_child(s)
	box.add_child(_gap(30))
	var nm := LineEdit.new()
	nm.text = Settings.data.name
	nm.max_length = 18
	nm.placeholder_text = "Your name"
	nm.custom_minimum_size = Vector2(420, 48)
	nm.text_changed.connect(func(x: String) -> void: Settings.put("name", x.strip_edges()))
	box.add_child(nm)
	if Game.has_save():
		_button("Continue alone", func() -> void: _go(true, false))
		_button("Continue with friends", func() -> void: _go(true, true))
	_button("New city, alone", func() -> void: _go(false, false))
	_button("New city, with friends", func() -> void: _go(false, true))
	var row := HBoxContainer.new()
	code_in = LineEdit.new()
	code_in.placeholder_text = "Room code"
	code_in.custom_minimum_size = Vector2(270, 48)
	code_in.text = Net.last_code
	code_in.text_submitted.connect(func(_x: String) -> void: _join())
	row.add_child(code_in)
	var j := Button.new()
	j.text = "Join"
	j.custom_minimum_size = Vector2(140, 48)
	j.pressed.connect(_join)
	row.add_child(j)
	box.add_child(row)
	_button("Settings", func() -> void: add_child(SettingsPanel.new()))
	_button("Quit", func() -> void: get_tree().quit())
	msg = Hud.label(22, Hud.ACCENT)
	box.add_child(msg)


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	return c


func _button(t: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = t
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(420, 48)
	b.pressed.connect(func() -> void:
		Sfx.click()
		cb.call())
	box.add_child(b)


func status(t: String) -> void:
	if msg:
		msg.text = t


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
	status("Building the city...")
	await get_tree().process_frame
	await get_tree().process_frame
	if friends:
		Net.host(Settings.data.relay != "")
	else:
		Net.solo()


func _join() -> void:
	Game.reset()
	status("Connecting...")
	Net.join(code_in.text)
