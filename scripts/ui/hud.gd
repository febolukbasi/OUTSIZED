class_name Hud
extends CanvasLayer
## Minimal interface: thin type, one accent colour, nothing on screen that is not useful right now.

const ACCENT := Color(1.0, 0.62, 0.28)
const INK := Color(1, 0.97, 0.92)

var player: Player
var draw_c: HudDraw
var toasts: VBoxContainer
var chat_box: VBoxContainer
var chat_in: LineEdit
var ask_box: PanelContainer
var ask_l: Label
var ask_cb: Callable
var card: VBoxContainer
var card_a: Label
var card_b: Label
var cap: Label
var tracker: Label
var dialogue: Dialogue
var news: PanelContainer
var pings: Array = []
var hidden := false
var emoting := 0.0
var stats_on := false
var help_on := false
var _card_t := 0.0
var _cap_t := 0.0


static func label(size: int, col := INK, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", int(size * Settings.f("text_scale")))
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_outline_size", 5)
	l.horizontal_alignment = align
	return l


static func panel(alpha := 0.72) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.055, 0.05, 0.06, alpha)
	s.set_corner_radius_all(10)
	s.set_content_margin_all(18)
	return s


func _ready() -> void:
	draw_c = HudDraw.new()
	draw_c.hud = self
	draw_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	draw_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(draw_c)
	toasts = VBoxContainer.new()
	toasts.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 40)
	toasts.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(toasts)
	chat_box = VBoxContainer.new()
	chat_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 40)
	chat_box.position.y -= 190
	chat_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(chat_box)
	chat_in = LineEdit.new()
	chat_in.visible = false
	chat_in.max_length = 200
	chat_in.placeholder_text = "Say something"
	chat_in.custom_minimum_size = Vector2(460, 0)
	chat_in.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 40)
	chat_in.position.y -= 140
	chat_in.text_submitted.connect(_send_chat)
	add_child(chat_in)
	card = VBoxContainer.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.position.y -= 220
	card.modulate.a = 0.0
	card_a = label(64, INK, HORIZONTAL_ALIGNMENT_CENTER)
	card_b = label(24, ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	card.add_child(card_a)
	card.add_child(card_b)
	add_child(card)
	cap = label(26, INK, HORIZONTAL_ALIGNMENT_CENTER)
	cap.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 150)
	cap.grow_horizontal = Control.GROW_DIRECTION_BOTH
	cap.grow_vertical = Control.GROW_DIRECTION_BEGIN
	cap.custom_minimum_size = Vector2(900, 0)
	cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(cap)
	tracker = label(20)
	tracker.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 40)
	tracker.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tracker.custom_minimum_size = Vector2(400, 0)
	tracker.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tracker.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(tracker)
	ask_box = PanelContainer.new()
	ask_box.add_theme_stylebox_override("panel", panel())
	ask_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 260)
	ask_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ask_l = label(24, INK, HORIZONTAL_ALIGNMENT_CENTER)
	ask_box.add_child(ask_l)
	ask_box.visible = false
	add_child(ask_box)
	dialogue = Dialogue.new()
	dialogue.visible = false
	add_child(dialogue)
	news = PanelContainer.new()
	var st := panel(1.0)
	st.bg_color = Color(0.93, 0.9, 0.82)
	news.add_theme_stylebox_override("panel", st)
	news.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, 40)
	news.grow_vertical = Control.GROW_DIRECTION_BOTH
	news.visible = false
	add_child(news)
	Events.toast.connect(toast)
	Events.caption.connect(caption)
	Net.chat.connect(func(w: String, t: String) -> void: chat_line("%s: %s" % [w, t]))
	Net.roster_changed.connect(func() -> void: draw_c.queue_redraw())


func attach(p: Player) -> void:
	player = p
	draw_c.queue_redraw()


func toast(text: String, color := INK) -> void:
	var l := label(24, color, HORIZONTAL_ALIGNMENT_CENTER)
	l.text = text
	toasts.add_child(l)
	if toasts.get_child_count() > 4:
		toasts.get_child(0).queue_free()
	var tw := create_tween()
	tw.tween_interval(2.4 + text.length() * 0.035)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)


func chat_line(text: String) -> void:
	var l := label(20)
	l.text = text
	chat_box.add_child(l)
	if chat_box.get_child_count() > 7:
		chat_box.get_child(0).queue_free()
	var tw := create_tween()
	tw.tween_interval(12.0)
	tw.tween_property(l, "modulate:a", 0.0, 1.0)
	tw.tween_callback(l.queue_free)


func title_card(a: String, b: String) -> void:
	card_a.text = a
	card_b.text = b
	_card_t = 4.5


func caption(who: String, text: String) -> void:
	if not Settings.data.subtitles:
		return
	cap.text = text if who == "" else "%s:  %s" % [who, text]
	_cap_t = 2.0 + text.length() * 0.055


func ask(text: String, cb: Callable) -> void:
	ask_cb = cb
	ask_l.text = text + "\n[Y] Agree     [N] Decline"
	ask_box.visible = true
	Sfx.click("ping", -8)
	await get_tree().create_timer(12.0).timeout
	if ask_cb == cb:
		ask_box.visible = false


func _reply(ok: bool) -> void:
	ask_box.visible = false
	var cb := ask_cb
	ask_cb = Callable()
	if cb.is_valid():
		cb.call(ok)


func add_ping(who: String, at: Vector3, what: String) -> void:
	pings.append({"who": who, "at": at, "what": what, "t": 8.0})


func _send_chat(t: String) -> void:
	Net.say(t)
	chat_in.text = ""
	chat_in.visible = false
	chat_in.release_focus()
	if player:
		player.frozen = false


func typing() -> bool:
	return chat_in.visible


const EMOTES := ["wave", "dance", "bow", "point", "sit", "panic"]


func _unhandled_input(e: InputEvent) -> void:
	if emoting > 0.0 and e is InputEventKey and e.pressed:
		var n: int = e.physical_keycode - KEY_1
		if n >= 0 and n < EMOTES.size():
			Game.world.players.req_emote.rpc_id(1, EMOTES[n])
			emoting = 0.0
			get_viewport().set_input_as_handled()
			return
	if e.is_action_pressed("stats"):
		stats_on = not stats_on
	if e.is_action_pressed("hint"):
		help_on = not help_on
	if e.is_action_pressed("emote") and player and not player.frozen:
		emoting = 4.0
	if ask_box.visible and e.is_action_pressed("yes"):
		_reply(true)
	elif ask_box.visible and e.is_action_pressed("no"):
		_reply(false)
	elif e.is_action_pressed("chat") and player and not player.frozen:
		chat_in.visible = true
		chat_in.grab_focus()
		player.frozen = true
		get_viewport().set_input_as_handled()


func _input(e: InputEvent) -> void:
	if chat_in.visible and e.is_action_pressed("menu"):
		_send_chat("")
		get_viewport().set_input_as_handled()


func _process(d: float) -> void:
	_card_t -= d
	emoting -= d
	card.modulate.a = move_toward(card.modulate.a, 1.0 if _card_t > 0.0 else 0.0, d * 1.6)
	_cap_t -= d
	cap.modulate.a = move_toward(cap.modulate.a, 1.0 if _cap_t > 0.0 else 0.0, d * 4.0)
	for p: Dictionary in pings.duplicate():
		p.t -= d
		if p.t <= 0.0:
			pings.erase(p)
	visible = not hidden
	tracker.text = (Game.world.shows.cur.status + "\n\n" if Game.world.shows.cur else "") + Quests.tracker()
	# Only captions during the opening.
	var film := Game.world.opening != null
	for c: Control in [draw_c, tracker, toasts]:
		c.visible = not film
	if film:
		news.visible = false
	draw_c.queue_redraw()


func paper(items: Array) -> void:
	for c in news.get_children():
		c.queue_free()
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 460
	news.add_child(v)
	var ink := Color(0.13, 0.11, 0.1)
	var add := func(t: String, size: int) -> void:
		var l := label(size, ink)
		l.remove_theme_color_override("font_shadow_color")
		l.add_theme_constant_override("shadow_outline_size", 0)
		l.text = t
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	add.call("The Daily Measure", 34)
	for it: Array in items:
		add.call(it[0], 20)
		if it[1] != "":
			add.call(it[1], 15)
	news.visible = true
	Sfx.click("ping", -10, 0.8)
	await get_tree().create_timer(16.0).timeout
	news.visible = false
