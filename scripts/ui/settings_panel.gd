class_name SettingsPanel
extends Control
## Every option takes effect immediately and is saved. Four tabs, including rebinding every key.

signal closed

const TABS := ["Comfort", "Picture", "Sound", "Controls", "Online"]
const NAMES := {"fwd": "Walk forward", "back": "Walk back", "left": "Walk left", "right": "Walk right", "jump": "Jump / glide", "sprint": "Sprint", "crouch": "Slide / slam", "interact": "Ride, enter, talk",
	"pocket": "Pocket", "grapple": "Grapple", "gadget": "Use gadget", "shrink_self": "Shrink yourself", "grow_self": "Grow yourself", "throw": "Throw", "ragdoll": "Go limp", "chat": "Chat", "ping": "Ping",
	"emote": "Emotes", "bag": "Bag", "journal": "Journal", "map": "Map", "photo": "Photo mode", "replay": "Replay", "yes": "Agree", "no": "Decline", "horn": "Horn", "menu": "Menu", "hint": "Show controls", "stats": "Performance"}

var tabs: HBoxContainer
var page: VBoxContainer
var tab := "Comfort"
var _waiting := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(Ui.veil(0.55))
	var p := Ui.card()
	p.set_anchors_and_offsets_preset(PRESET_CENTER, PRESET_MODE_MINSIZE)
	p.grow_horizontal = GROW_DIRECTION_BOTH
	p.grow_vertical = GROW_DIRECTION_BOTH
	add_child(p)
	var v := Ui.col(16)
	v.custom_minimum_size.x = 860
	p.add_child(v)
	var head := Ui.row()
	var t := Ui.title("Settings", 42)
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(Ui.button("Done", _close, "Primary", 130))
	v.add_child(head)
	tabs = Ui.row(8)
	v.add_child(tabs)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size.y = 520
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	page = Ui.col(12)
	sc.add_child(page)
	_open(tab)
	Ui.pop_in(p)


func _close() -> void:
	closed.emit()
	queue_free()


func _open(t: String) -> void:
	tab = t
	_waiting = ""
	for c in tabs.get_children() + page.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	for n: String in TABS:
		tabs.add_child(Ui.button(n, _open.bind(n), "TabOn" if n == t else "Tab"))
	match t:
		"Comfort":
			_note("Turn these down if anything feels like too much. Zero switches the effect off.")
			_slide("Camera shake", "shake", 0, 1)
			_slide("Flashes", "flashes", 0, 1)
			_slide("Motion and warping", "motion", 0, 1)
			_slide("Text size", "text_scale", 0.8, 1.5)
			_check("Subtitles", "subtitles")
			_check("Tips while playing", "show_tips")
			page.add_child(Ui.button("Show all tips again", func() -> void: Settings.put("tips", {}), "Quiet"))
		"Picture":
			_pick("Quality", "quality", Settings.QUALITY)
			_note("Low is for laptops. High is the intended look. Ultra is for showing off.")
			_check("Automatic resolution (keeps 60 FPS)", "auto_res")
			_slide("Sharpness (render scale)", "render_scale", 0.5, 1.0)
			_slide("Field of view", "fov", 55, 100, false)
			_check("Fullscreen", "fullscreen")
			_check("V-sync", "vsync")
		"Sound":
			_slide("Everything", "master", 0, 1)
			_slide("Music", "music", 0, 1)
			_slide("Effects", "sfx", 0, 1)
		"Controls":
			_slide("Mouse sensitivity", "sens", 0.05, 1.0)
			_check("Invert vertical look", "invert_y")
			_note("Click a key, then press the new one. If it is taken, the two swap. Controllers work too.")
			var g := GridContainer.new()
			g.columns = 4
			g.add_theme_constant_override("h_separation", 14)
			g.add_theme_constant_override("v_separation", 8)
			page.add_child(g)
			for a: String in NAMES:
				var l := Ui.text(NAMES[a], 19)
				l.custom_minimum_size.x = 200
				g.add_child(l)
				var b := Ui.button("Press a key..." if _waiting == a else OS.get_keycode_string(Settings.key_of(a)), func() -> void: pass, "Tile", 180)
				b.pressed.connect(func() -> void:
					_waiting = a
					b.text = "Press a key...")
				g.add_child(b)
			page.add_child(Ui.button("Put the keys back", func() -> void:
				Settings.reset_binds()
				_open("Controls"), "Quiet"))
		"Online":
			_note("Playing with friends over the internet without port forwarding needs a relay. The README explains how to run the one included. Leave this empty for home networks.")
			var e := LineEdit.new()
			e.text = Settings.data.relay
			e.placeholder_text = "wss://relay.example.com"
			e.text_changed.connect(func(x: String) -> void: Settings.put("relay", x.strip_edges()))
			page.add_child(e)


func _input(e: InputEvent) -> void:
	if _waiting != "" and e is InputEventKey and e.pressed:
		Settings.rebind(_waiting, e.physical_keycode)
		_waiting = ""
		Sfx.click("trick", -10)
		get_viewport().set_input_as_handled()
		_open("Controls")
	elif e.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		_close()


func _note(t: String) -> void:
	var c := Ui.card("Note")
	c.add_child(Ui.text(t, 18, Ui.SOFT, true))
	page.add_child(c)


func _line(t: String) -> HBoxContainer:
	var r := Ui.row(20)
	var l := Ui.text(t, 21)
	l.custom_minimum_size.x = 380
	r.add_child(l)
	page.add_child(r)
	return r


func _slide(t: String, k: String, a: float, b: float, percent := true) -> void:
	var r := _line(t)
	var s := HSlider.new()
	s.min_value = a
	s.max_value = b
	s.step = 0.01 if percent else 1.0
	s.value = Settings.data[k]
	s.custom_minimum_size = Vector2(320, 34)
	s.size_flags_horizontal = SIZE_EXPAND_FILL
	r.add_child(s)
	var n := Ui.text("", 19, Ui.SOFT)
	n.custom_minimum_size.x = 70
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.add_child(n)
	var put := func(v: float) -> void: n.text = "%d%%" % roundi(v * 100) if percent else str(roundi(v))
	put.call(s.value)
	s.value_changed.connect(func(v: float) -> void:
		put.call(v)
		Settings.put(k, v))
	s.drag_ended.connect(func(_x: bool) -> void: Sfx.click("hover", -8))


func _check(t: String, k: String) -> void:
	var r := _line(t)
	for v: bool in [true, false]:
		r.add_child(Ui.button("On" if v else "Off", func() -> void:
			Settings.put(k, v)
			_open(tab), "TabOn" if bool(Settings.data[k]) == v else "Tab"))


func _pick(t: String, k: String, opts: Array) -> void:
	var r := _line(t)
	for i in opts.size():
		r.add_child(Ui.button(opts[i], func() -> void:
			Settings.put(k, i)
			_open(tab), "TabOn" if Settings.data[k] == i else "Tab"))
