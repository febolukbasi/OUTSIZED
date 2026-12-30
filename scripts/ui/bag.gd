class_name Bag
extends CanvasLayer
## Pockets, gadgets and crafting on one page. Also the journal: residents met, worlds explored and records.

var panel: PanelContainer
var body: HBoxContainer
var tab := "bag"
var waypoint := Vector3.INF


func _ready() -> void:
	layer = 4
	visible = false
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Hud.panel(0.93))
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 60)
	add_child(panel)
	body = HBoxContainer.new()
	body.add_theme_constant_override("separation", 40)
	panel.add_child(body)


func open(t: String) -> void:
	if Game.me() == null or Game.world.opening or Game.world.pause.visible:
		return
	tab = t
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Game.me().frozen = true
	refresh()


func close() -> void:
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if Game.me():
		Game.me().frozen = false


func _col(title: String, w := 1.0) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_stretch_ratio = w
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	sc.add_child(v)
	_text(v, title, 30, Hud.ACCENT)
	return v


func _text(v: Control, t: String, size := 18, c := Hud.INK) -> Label:
	var l := Hud.label(size, c)
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(l)
	return l


func _button(v: Control, t: String, cb: Callable, on := true) -> void:
	var b := Button.new()
	b.text = t
	b.disabled = not on
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	v.add_child(b)


func refresh() -> void:
	for c in body.get_children():
		c.queue_free()
	if tab == "bag": _bag()
	elif tab == "map": _map()
	else: _journal()


func _bag() -> void:
	var p := Game.me()
	var v := _col("Your gadgets")
	_text(v, "%d coins     %s stored" % [p.coins, Game.size_text(p.tank_mm)], 20)
	if p.gadgets.is_empty():
		_text(v, "None yet. Pocket the parts on the right, then make one.", 18, Color(Hud.INK, 0.7))
	for g: String in p.gadgets:
		var on: bool = not Game.world.gadgets.off.has(g) if Gadgets.passive(g) else p.gadget == g
		_button(v, "%s  %s" % ["●" if on else "○", Gadgets.title(g)], func() -> void:
			if Gadgets.passive(g):
				if Game.world.gadgets.off.has(g): Game.world.gadgets.off.erase(g)
				else: Game.world.gadgets.off[g] = true
			else:
				p.gadget = g
			Sfx.click()
			refresh())
		_text(v, "      " + Gadgets.DATA[g][1], 14, Color(Hud.INK, 0.6))
	_text(v, "\nPockets", 24, Hud.ACCENT)
	for id in Game.world.props.held_by(p.peer, Props.POCKET):
		var sp := Game.world.props.spec(id)
		_text(v, "%s   %s" % [PropDefs.title(sp).capitalize(), Game.size_text(sp.size)])
	var m := _col("Workbench", 1.4)
	_text(m, "Parts come from your pockets. Missing parts cost %d coins each. Leftover size goes back in your tank." % Gadgets.PART_COINS, 16, Color(Hud.INK, 0.7))
	for g: String in Gadgets.DATA:
		if g in p.gadgets:
			continue
		var pl := Gadgets.plan(p, g)
		var parts := []
		for k: String in Gadgets.DATA[g][3]:
			parts.append("%d %s" % [Gadgets.DATA[g][3][k], PropDefs.K[k][0]])
		if Gadgets.DATA[g][4] > 0:
			parts.append(Game.size_text(Gadgets.DATA[g][4]) + " of size")
		var ok: bool = pl.coins <= p.coins and Gadgets.DATA[g][4] <= p.tank_mm
		_button(m, "%s%s" % [Gadgets.title(g), "" if pl.missing == 0 else "   (%d coins)" % pl.coins], func() -> void:
			Game.world.gadgets.req_craft.rpc_id(1, g)
			await get_tree().create_timer(0.2).timeout
			if visible: refresh(), ok)
		_text(m, "      %s.  %s" % [Gadgets.DATA[g][1], " + ".join(parts)], 14, Color(Hud.INK, 0.6))


func _map() -> void:
	body.add_child(MapView.new())
	var v := _col("Things to do", 0.55)
	_text(v, "Click the map for a waypoint, right click to clear it. ! marks people with something to say.", 14, Color(Hud.INK, 0.6))
	var idle := Game.world.shows.cur == null
	_text(v, "\nGames", 22, Hud.ACCENT)
	for k: String in Shows.GAMES:
		_button(v, Shows.ALL[k][0].capitalize(), _go.bind(k), idle)
	_text(v, "\nTrouble", 22, Hud.ACCENT)
	for k: String in Shows.SPECTACLES:
		_button(v, Shows.ALL[k][0].capitalize(), _go.bind(k), idle)
	if not idle:
		_text(v, "Something is already going on.", 14, Color(Hud.INK, 0.6))


func _go(k: String) -> void:
	close()
	Game.world.shows.req_start.rpc_id(1, k)


func _journal() -> void:
	var v := _col("Errands")
	for q: String in QuestData.ALL:
		var s: Variant = Quests.stage(q)
		if s == null:
			continue
		var over: bool = s is String
		_text(v, QuestData.ALL[q].title, 20, Color(Hud.INK, 0.5) if over else Hud.INK)
		_text(v, "Done." if over else QuestData.ALL[q].stages[s].hint, 15, Color(Hud.INK, 0.6))
	if Quests.state().is_empty():
		_text(v, "Nobody has asked you for anything yet. Talk to people.", 18, Color(Hud.INK, 0.7))
	var m := _col("Residents")
	var met: Dictionary = Game.flags.get("met", {})
	_text(m, "%d of %d met" % [met.size(), Cast.ALL.size()], 16, Color(Hud.INK, 0.6))
	for id: String in Cast.ALL:
		if met.has(id):
			var c: Dictionary = Cast.ALL[id]
			_text(m, c.name, 19)
			var line: String = c.job + ". Lives: " + Cast.home_of(id) + ". Now: " + Game.world.residents.whereabouts(id) + "."
			_text(m, line, 14, Color(Hud.INK, 0.6))
			var mem := Game.world.residents.memory_line(id)
			if mem != "":
				_text(m, "Remembers: \"%s\"" % mem, 14, Hud.ACCENT)
	var w := _col("Places and records")
	var f: Dictionary = Game.flags.get("found", {})
	for z: String in Zones.ALL:
		if f.has(z):
			_text(w, "%s   %d glimmers" % [Zones.ALL[z].title.capitalize(), f[z].size()], 17)
	var rec: Dictionary = Game.flags.get("records", {})
	for k: String in rec:
		_text(w, "%s: %s  (%s)" % [k, rec[k].text, rec[k].who], 17, Hud.ACCENT)
	if f.is_empty() and rec.is_empty():
		_text(w, "Tiny worlds you explore and records you set appear here. Fridges are a good start.", 18, Color(Hud.INK, 0.7))


func _unhandled_input(e: InputEvent) -> void:
	for t: String in ["bag", "journal", "map"]:
		if e.is_action_pressed(t):
			if visible: close()
			else: open(t)
			get_viewport().set_input_as_handled()
	if visible and e.is_action_pressed("menu"):
		close()
		get_viewport().set_input_as_handled()
