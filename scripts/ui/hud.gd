class_name Hud
extends CanvasLayer
## The interface over the world: rounded, friendly, and only what is useful right now.

const ACCENT := Ui.ORANGE
const INK := Color("fff8ea")            ## Text straight over the world.
const EDGE := Color(0.17, 0.12, 0.21)   ## Its outline.
const EMOTES := ["wave", "dance", "bow", "point", "sit", "panic", "flex", "spin"]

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
var card_p: PanelContainer
var cap_p: PanelContainer
var cap: Label
var cap_who: Label
var tracker: VBoxContainer
var dialogue: Dialogue
var news: Newspaper
var tutor: Tutor
var pings: Array = []
var floats: Array = []       ## Little "+42 cm" notes that rise from the jar.
var hidden := false
var wheel := false           ## Emote wheel open.
var wheel_pick := -1
var stats_on := false
var help_on := false
var _wheel_v := Vector2.ZERO
var _card_t := 0.0
var _cap_t := 0.0
var _track := ""
var _tank := -1


static func label(size: int, col := INK, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", Ui.fs(size))
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(EDGE, 0.85))
	l.add_theme_constant_override("outline_size", 8)
	l.horizontal_alignment = align
	return l


func _ready() -> void:
	draw_c = HudDraw.new()
	draw_c.hud = self
	draw_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	draw_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(Bubbles.new())
	add_child(draw_c)
	toasts = Ui.col(8)
	toasts.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 30)
	toasts.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toasts)
	chat_box = Ui.col(4)
	chat_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 34)
	chat_box.position.y -= 290
	chat_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(chat_box)
	chat_in = LineEdit.new()
	chat_in.visible = false
	chat_in.max_length = 200
	chat_in.placeholder_text = "Say something..."
	chat_in.custom_minimum_size = Vector2(480, 0)
	chat_in.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 34)
	chat_in.position.y -= 230
	chat_in.text_submitted.connect(_send_chat)
	add_child(chat_in)
	card = Ui.col(6)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.position.y -= 270
	card.modulate.a = 0.0
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_a = label(78, INK, HORIZONTAL_ALIGNMENT_CENTER)
	card_a.theme_type_variation = "Title"
	card_a.add_theme_constant_override("outline_size", 22)
	card_a.add_theme_color_override("font_outline_color", EDGE)
	card_p = Ui.card("Pill")
	card_p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card_b = Ui.text("", 24, Ui.YELLOW)
	card_b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_p.add_child(card_b)
	card.add_child(card_a)
	card.add_child(card_p)
	add_child(card)
	cap_p = Ui.card("Pill")
	cap_p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 210)
	cap_p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	cap_p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	cap_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap_p.modulate.a = 0.0
	var cv := Ui.col(0)
	cap_who = Ui.text("", 17, Ui.YELLOW)
	cap_who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap = Ui.text("", 25, INK)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(cap_who)
	cv.add_child(cap)
	cap_p.add_child(cv)
	add_child(cap_p)
	tracker = Ui.col(8)
	tracker.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 30)
	tracker.position.y += 54
	tracker.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tracker.custom_minimum_size.x = 360
	tracker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tracker)
	ask_box = Ui.card()
	ask_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 280)
	ask_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ask_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ask_l = Ui.text("", 24)
	ask_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ask_box.add_child(ask_l)
	ask_box.visible = false
	add_child(ask_box)
	tutor = Tutor.new()
	add_child(tutor)
	dialogue = Dialogue.new()
	dialogue.visible = false
	add_child(dialogue)
	news = Newspaper.new()
	add_child(news)
	Events.toast.connect(toast)
	Events.caption.connect(caption)
	Events.resized.connect(_resized)
	Net.chat.connect(func(w: String, t: String) -> void: chat_line("%s: %s" % [w, t]))


func attach(p: Player) -> void:
	player = p
	draw_c.queue_redraw()


func toast(text: String, color := INK) -> void:
	# The same message twice in a row just gives the first one a bump.
	for c in toasts.get_children():
		if c.get_meta("t", "") == text and not c.is_queued_for_deletion():
			Ui.nudge(c, 1.06)
			return
	var p := Ui.card("Pill")
	p.set_meta("t", text)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(Ui.text(text, 22, color))
	toasts.add_child(p)
	if toasts.get_child_count() > 4:
		toasts.get_child(0).queue_free()
	Ui.pop_in(p, 0.8)
	var tw := p.create_tween()
	tw.tween_interval(2.4 + text.length() * 0.035)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)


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
	card_p.visible = b != ""
	_card_t = 4.5
	if Settings.f("motion") > 0.05:
		await get_tree().process_frame
		card.pivot_offset = card.size * 0.5
		card.scale = Vector2(0.6, 0.6)
		card.create_tween().tween_property(card, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func caption(who: String, text: String) -> void:
	if not Settings.data.subtitles:
		return
	cap_who.text = who
	cap_who.visible = who != ""
	cap.text = text
	cap.autowrap_mode = TextServer.AUTOWRAP_OFF
	cap.custom_minimum_size.x = 0
	if cap.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.fs(25)).x > 900.0:
		cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cap.custom_minimum_size.x = 900
	cap_p.reset_size()
	_cap_t = 2.0 + text.length() * 0.055


func ask(text: String, cb: Callable) -> void:
	ask_cb = cb
	ask_l.text = "%s\n%s  Agree        %s  Decline" % [text, Settings.key_name("yes"), Settings.key_name("no")]
	ask_box.visible = true
	Ui.pop_in(ask_box)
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


func _emote(i: int) -> void:
	wheel = false
	if i >= 0 and i < EMOTES.size():
		Game.world.players.req_emote.rpc_id(1, EMOTES[i])


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("stats"):
		stats_on = not stats_on
	if e.is_action_pressed("hint"):
		help_on = not help_on
	if ask_box.visible and e.is_action_pressed("yes"):
		_reply(true)
	elif ask_box.visible and e.is_action_pressed("no"):
		_reply(false)
	elif e.is_action_pressed("chat") and player and not player.frozen:
		chat_in.visible = true
		chat_in.grab_focus()
		player.frozen = true
		get_viewport().set_input_as_handled()


## Hold the emote key, flick the mouse, let go. A quick tap leaves the wheel open for the number keys.
func _wheel_input(e: InputEvent) -> bool:
	if e.is_action_pressed("emote") and player and not player.frozen and not e.is_echo():
		wheel = not wheel
		wheel_pick = -1
		_wheel_v = Vector2.ZERO
		Sfx.click("pop", -12)
		return true
	if not wheel:
		return false
	if e is InputEventMouseMotion:
		_wheel_v = (_wheel_v + e.relative).limit_length(90.0)
		var was := wheel_pick
		wheel_pick = -1 if _wheel_v.length() < 28.0 else posmod(roundi((_wheel_v.angle() + PI / 2) / TAU * EMOTES.size()), EMOTES.size())
		if was != wheel_pick:
			Sfx.click("hover", -14)
		return true
	if e.is_action_released("emote") and wheel_pick >= 0 or e is InputEventMouseButton and e.pressed:
		_emote(wheel_pick)
		return true
	if e is InputEventKey and e.pressed:
		var n: int = e.physical_keycode - KEY_1
		if n >= 0 and n < EMOTES.size():
			_emote(n)
			return true
	if e.is_action_pressed("menu"):
		wheel = false
		return true
	return false


func _input(e: InputEvent) -> void:
	if _wheel_input(e):
		get_viewport().set_input_as_handled()
		return
	if chat_in.visible and e.is_action_pressed("menu"):
		_send_chat("")
		get_viewport().set_input_as_handled()


func _resized(e: Dictionary) -> void:
	if int(e.get("peer", 0)) == Net.me():
		news.snap()


func _float(t: String, c: Color) -> void:
	floats.push_front({"s": t, "c": c, "t": 1.8})
	if floats.size() > 1:
		floats.resize(1)


func _tracker() -> void:
	var sh := Game.world.shows.cur
	var first := _first_steps()
	var now := (sh.status if sh else "") + "|" + first + "|" + (Quests.tracker() if first == "" else "")
	if now == _track:
		return
	_track = now
	for c in tracker.get_children():
		tracker.remove_child(c)
		c.queue_free()
	if sh and sh.status != "":
		_goal(Shows.ALL[sh.key][0].capitalize(), sh.status, Ui.YELLOW)
	if first != "":
		_goal("The rest of you", first, Ui.TEAL.lightened(0.35))
	for q: String in (Quests.tracker() if first == "" else "").split("\n\n", false):
		var l := q.split("\n", true, 1)
		_goal(l[0].capitalize(), l[1] if l.size() > 1 else "", Ui.YELLOW if not Story.goal().is_empty() and l[0] == String(Story.goal()[0]).to_upper() else Ui.ORANGE)


## The first errand is getting your own height back. Told by the state of the player, never shown again once done.
func _first_steps() -> String:
	var p := Game.me()
	if p == null or Settings.data.tips.has("regrown") or Game.world.opening or not Game.flags.has("opened") or p.zone != "" or Game.world.shows.cur:
		return ""
	if p.size_mm >= Player.NORMAL * 0.95:
		Settings.data.tips["regrown"] = true
		Settings.save_file()
		title_card("MORE LIKE IT", "Do anything you like. The very large man by the plaza would like a word.")
		return ""
	var now := "%s of 1.80 m." % Game.size_text(p.size_mm)
	if p.tank_mm < 40:
		return now + " Lunch is right here. Hold %s on it to take its size. Bigger things have more: try a bench." % Settings.key_name("steal")
	return now + " You have %s in the jar. Hold %s to put it into yourself." % [Game.size_text(p.tank_mm), Settings.key_name("grow_self")]


func _goal(t: String, s: String, c: Color) -> void:
	var p := Ui.card("Pill")
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := Ui.col(2)
	v.add_child(Ui.text(t, 20, c))
	v.add_child(Ui.text(s, 18, INK, true))
	p.add_child(v)
	tracker.add_child(p)


func _process(d: float) -> void:
	_card_t -= d
	card.modulate.a = move_toward(card.modulate.a, 1.0 if _card_t > 0.0 else 0.0, d * (5.0 if _card_t > 0.0 else 1.6))
	_cap_t -= d
	cap_p.modulate.a = move_toward(cap_p.modulate.a, 1.0 if _cap_t > 0.0 else 0.0, d * 5.0)
	for p: Dictionary in pings.duplicate():
		p.t -= d
		if p.t <= 0.0:
			pings.erase(p)
	for f: Dictionary in floats.duplicate():
		f.t -= d
		if f.t <= 0.0:
			floats.erase(f)
	if player:
		if _tank >= 0 and player.tank_mm != _tank:
			var dl := player.tank_mm - _tank
			_float("%s%s" % ["+" if dl > 0 else "−", Game.size_text(absi(dl))], Ui.YELLOW if dl > 0 else Ui.PINK)
		_tank = player.tank_mm
	visible = not hidden
	_tracker()
	# Only captions during the opening.
	var film := Game.world.opening != null
	for c: Control in [draw_c, tracker, toasts, tutor]:
		c.visible = not film
	tracker.visible = not film and not Game.world.bag.visible and not help_on
	if film:
		news.visible = false
	draw_c.queue_redraw()


func paper(items: Array) -> void:
	news.show_items(items)
