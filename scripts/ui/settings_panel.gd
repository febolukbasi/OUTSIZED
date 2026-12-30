class_name SettingsPanel
extends PanelContainer
## Every option takes effect immediately and is saved.

signal closed


func _ready() -> void:
	add_theme_stylebox_override("panel", Hud.panel(0.97))
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 40)
	g.add_theme_constant_override("v_separation", 8)
	add_child(g)
	_pick(g, "Quality", "quality", Settings.QUALITY)
	_slide(g, "Render scale", "render_scale", 0.5, 1.0)
	_check(g, "Fullscreen", "fullscreen")
	_check(g, "V-sync", "vsync")
	_slide(g, "Field of view", "fov", 55, 100)
	_slide(g, "Mouse sensitivity", "sens", 0.05, 1.0)
	_check(g, "Invert vertical look", "invert_y")
	_slide(g, "Camera shake", "shake", 0, 1)
	_slide(g, "Flashes", "flashes", 0, 1)
	_slide(g, "Camera motion and warping", "motion", 0, 1)
	_check(g, "Subtitles", "subtitles")
	_slide(g, "Text size", "text_scale", 0.8, 1.6)
	_slide(g, "Volume", "master", 0, 1)
	_slide(g, "Music", "music", 0, 1)
	_slide(g, "Effects", "sfx", 0, 1)
	g.add_child(_name("Relay address (optional)"))
	var e := LineEdit.new()
	e.text = Settings.data.relay
	e.placeholder_text = "wss://relay.example.com"
	e.custom_minimum_size.x = 340
	e.text_changed.connect(func(t: String) -> void: Settings.put("relay", t.strip_edges()))
	g.add_child(e)
	g.add_child(Control.new())
	var b := Button.new()
	b.text = "Done"
	b.pressed.connect(func() -> void:
		closed.emit()
		queue_free())
	g.add_child(b)


func _name(t: String) -> Label:
	var l := Hud.label(20)
	l.text = t
	return l


func _slide(g: Control, t: String, k: String, a: float, b: float) -> void:
	g.add_child(_name(t))
	var s := HSlider.new()
	s.min_value = a
	s.max_value = b
	s.step = (b - a) / 40.0
	s.value = Settings.data[k]
	s.custom_minimum_size = Vector2(340, 28)
	s.value_changed.connect(func(v: float) -> void: Settings.put(k, v))
	g.add_child(s)


func _check(g: Control, t: String, k: String) -> void:
	g.add_child(_name(t))
	var c := CheckButton.new()
	c.button_pressed = Settings.data[k]
	c.toggled.connect(func(v: bool) -> void: Settings.put(k, v))
	g.add_child(c)


func _pick(g: Control, t: String, k: String, opts: Array) -> void:
	g.add_child(_name(t))
	var o := OptionButton.new()
	for x: String in opts:
		o.add_item(x)
	o.selected = Settings.data[k]
	o.item_selected.connect(func(i: int) -> void: Settings.put(k, i))
	g.add_child(o)
