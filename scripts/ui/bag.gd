class_name Bag
extends CanvasLayer
## One book with four pages: bag and workbench, wardrobe, journal and map.

const PAGES := [["bag", "Bag"], ["wear", "Wardrobe"], ["journal", "Journal"], ["map", "Map"]]

var book: PanelContainer
var tabs: HBoxContainer
var body: HBoxContainer
var purse: Label
var tab := "bag"
var waypoint := Vector3.INF
var _pick := ""               ## Gadget shown on the workbench.
var _scroll := {}


func _ready() -> void:
	layer = 4
	visible = false
	add_child(Ui.veil(0.45))
	book = Ui.card()
	book.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 70)
	add_child(book)
	var v := Ui.col(18)
	book.add_child(v)
	var top := Ui.row(8)
	v.add_child(top)
	tabs = Ui.row(8)
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(tabs)
	purse = Ui.text("", 24, Ui.TEAL)
	top.add_child(purse)
	top.add_child(Ui.gap(16))
	top.add_child(Ui.button("Close", close, "Quiet"))
	body = Ui.row(26)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)


func open(t: String) -> void:
	if Game.me() == null or Game.world.opening or Game.world.pause.visible:
		return
	var was := visible
	tab = t
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Game.me().frozen = true
	refresh()
	if not was:
		Sfx.click("pop", -10)
		Ui.pop_in(book, 0.96)


func close() -> void:
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if Game.me():
		Game.me().frozen = false


func _page(title: String, w := 1.0) -> VBoxContainer:
	var o := Ui.col(10)
	o.size_flags_stretch_ratio = w
	body.add_child(o)
	if title != "":
		o.add_child(Ui.title(title, 30, Ui.ORANGE))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	o.add_child(sc)
	var v := Ui.col(8)
	sc.add_child(v)
	# Refreshing a page keeps your place in it.
	var key := tab + title
	sc.get_v_scroll_bar().value_changed.connect(func(x: float) -> void: _scroll[key] = int(x))
	if _scroll.has(key):
		sc.set_deferred.call_deferred("scroll_vertical", _scroll[key])
	return v


func _text(v: Control, t: String, size := 20, c := Ui.INK) -> Label:
	var l := Ui.text(t, size, c, true)
	v.add_child(l)
	return l


func refresh() -> void:
	for c in body.get_children() + tabs.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	for p: Array in PAGES:
		tabs.add_child(Ui.button(p[1], open.bind(p[0]), "TabOn" if p[0] == tab else "Tab"))
	var me := Game.me()
	purse.text = "%d coins     %s in the jar" % [me.coins, Game.size_text(me.tank_mm)]
	match tab:
		"bag": _bag()
		"map": _map()
		"wear": Wardrobe.page(self)
		_: _journal()


# --- Bag and workbench -----------------------------------------------------------------------------

func _tile(kind: String, name_: String, sub: String, cb: Callable, on := false, dim := false) -> Button:
	var b := Ui.button("", cb, "TabOn" if on else "Tile")
	b.custom_minimum_size = Vector2(142, 138)
	b.focus_mode = Control.FOCUS_NONE
	var v := Ui.col(0)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_child(v)
	var ic := Ui.icon(kind, 62)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	for t: Array in [[name_, 17, Hud.INK if on else Ui.INK], [sub, 14, Color(Hud.INK, 0.8) if on else Ui.SOFT]]:
		if t[0] == "":
			continue
		var l := Ui.text(t[0], t[1], t[2], true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
	if dim:
		v.modulate.a = 0.5
	return b


func _flow(v: Control) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 10)
	f.add_theme_constant_override("v_separation", 10)
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(f)
	return f


## What a gadget looks like: its main part.
static func face(g: String) -> String:
	var parts: Dictionary = Gadgets.DATA[g][3]
	return parts.keys()[0] if not parts.is_empty() else "matchbox"


func _bag() -> void:
	var p := Game.me()
	var v := _page("In your pockets", 1.0)
	var f := _flow(v)
	var held := Game.world.props.held_by(p.peer, Props.POCKET)
	for i in held.size():
		var sp := Game.world.props.spec(held[i])
		f.add_child(_tile(sp.kind, PropDefs.title(sp).capitalize(), Game.size_text(sp.size), func() -> void:
			Game.world.sizer.pocket_i = i
			refresh(), Game.world.sizer.pocket_i == i))
	if held.is_empty():
		_text(v, "Lint. Shrink something and press %s to pocket it." % Settings.key_name("pocket"), 19, Ui.SOFT)
	v.add_child(Ui.gap(6))
	v.add_child(Ui.title("Your gadgets", 26, Ui.TEAL))
	f = _flow(v)
	for g: String in p.gadgets:
		var on: bool = not Game.world.gadgets.off.has(g) if Gadgets.passive(g) else p.gadget == g
		var b := _tile(face(g), Gadgets.title(g), ("worn" if on else "off") if Gadgets.passive(g) else ("in hand" if on else ""), func() -> void:
			if Gadgets.passive(g):
				if Game.world.gadgets.off.has(g): Game.world.gadgets.off.erase(g)
				else: Game.world.gadgets.off[g] = true
			else:
				p.gadget = g
			refresh(), on)
		b.tooltip_text = Gadgets.DATA[g][1]
		f.add_child(b)
	if p.gadgets.is_empty():
		_text(v, "None yet. Pick one from the workbench.", 19, Ui.SOFT)
	var m := _page("Workbench", 1.35)
	f = _flow(m)
	var first := ""
	for g: String in Gadgets.DATA:
		if g in p.gadgets:
			continue
		if first == "": first = g
		if _pick == g: first = g
		var pl := Gadgets.plan(p, g)
		var ok: bool = pl.coins <= p.coins and Gadgets.DATA[g][4] <= p.tank_mm
		f.add_child(_tile(face(g), Gadgets.title(g), "ready" if ok and pl.missing == 0 else ("%d coins" % pl.coins if pl.coins > 0 else "needs size"), func() -> void:
			_pick = g
			refresh(), _pick == g, not ok))
	if _pick == "" or _pick in p.gadgets:
		_pick = first
	if _pick != "":
		_recipe(p, _pick)
	else:
		_text(m, "You have made everything. The workbench is proud, and a little lost.", 20, Ui.SOFT)


func _recipe(p: Player, g: String) -> void:
	var o := Ui.card("Note")
	o.custom_minimum_size.x = 330
	o.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	body.add_child(o)
	var v := Ui.col(10)
	o.add_child(v)
	var ic := Ui.icon(face(g), 130)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	v.add_child(Ui.title(Gadgets.title(g), 26))
	_text(v, Gadgets.DATA[g][1] + ".", 20)
	_text(v, "Always on once made." if Gadgets.passive(g) else "Hold it and press %s." % Settings.key_name("gadget"), 16, Ui.SOFT)
	var pl := Gadgets.plan(p, g)
	for k: String in Gadgets.DATA[g][3]:
		var r := Ui.row(10)
		r.add_child(Ui.icon(k, 40))
		r.add_child(Ui.text("%d × %s" % [Gadgets.DATA[g][3][k], PropDefs.K[k][0]], 18))
		v.add_child(r)
	var mm: int = Gadgets.DATA[g][4]
	if mm > 0:
		_text(v, "%s of size from your jar" % Game.size_text(mm), 18, Ui.TEAL if mm <= p.tank_mm else Ui.PINK)
	if pl.missing > 0:
		_text(v, "The shop will sell you the missing parts for %d coins." % pl.coins, 16, Ui.SOFT)
	var ok: bool = pl.coins <= p.coins and mm <= p.tank_mm
	var b := Ui.button("Make it", func() -> void:
		Game.world.gadgets.req_craft.rpc_id(1, g)
		await get_tree().create_timer(0.25).timeout
		if g in Game.me().gadgets:
			Sfx.click("levelup", -8)
		if visible: refresh(), "Primary")
	b.disabled = not ok
	v.add_child(b)
	if not ok:
		_text(v, "Not yet: pocket the parts, or earn coins from errands and games.", 16, Ui.SOFT)


# --- Map -------------------------------------------------------------------------------------------

func _map() -> void:
	body.add_child(MapView.new())
	var v := _page("Things to do", 0.55)
	_text(v, "Click for a waypoint, right click to clear it. Wheel to zoom, drag to move. A yellow ! is someone with something to say.", 17, Ui.SOFT)
	var idle := Game.world.shows.cur == null
	for sec: Array in [["Games", Shows.GAMES, "Teal"], ["Trouble", Shows.SPECTACLES, "Primary"]]:
		v.add_child(Ui.title(sec[0], 24, Ui.TEAL if sec[2] == "Teal" else Ui.ORANGE))
		for k: String in sec[1]:
			var b := Ui.button(Shows.ALL[k][0].capitalize(), _go.bind(k), sec[2])
			b.disabled = not idle
			b.tooltip_text = Shows.ALL[k][1]
			v.add_child(b)
	if not idle:
		_text(v, "Something is already going on.", 17, Ui.SOFT)


func _go(k: String) -> void:
	close()
	Game.world.shows.req_start.rpc_id(1, k)


# --- Journal ---------------------------------------------------------------------------------------

func _bar(v: Control, t: String, n: int, of: int) -> void:
	_text(v, "%s   %d of %d" % [t, n, of], 17, Ui.SOFT)
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = of
	b.value = n
	b.custom_minimum_size.y = 14
	b.add_theme_stylebox_override("background", Ui.box(Color("e6d0a4"), 7))
	b.add_theme_stylebox_override("fill", Ui.box(Ui.TEAL, 7))
	v.add_child(b)


func _journal() -> void:
	var v := _page("The story")
	for i in Story.CHAIN.size():
		var q: String = Story.CHAIN[i]
		var s: Variant = Quests.stage(q)
		if s == null and q != Story.current():
			_text(v, "%d.  ..." % (i + 1), 19, Ui.SOFT)
			continue
		var over := s is String
		_text(v, "%d.  %s%s" % [i + 1, QuestData.ALL[q].title, "   ✓" if over else ""], 21, Ui.SOFT if over else Ui.ORANGE)
		if q == Story.current():
			_text(v, Story.goal()[1], 18, Ui.INK)
	v.add_child(Ui.title("Errands", 26, Ui.TEAL))
	_text(v, "Optional. The whole city is.", 17, Ui.SOFT)
	for pass_: int in [0, 1]:
		for q: String in QuestData.ALL:
			var s: Variant = Quests.stage(q)
			if QuestData.ALL[q].has("story") or s == null or (s is String) != (pass_ == 1):
				continue
			var c := Ui.card("Note")
			var cv := Ui.col(2)
			c.add_child(cv)
			_text(cv, QuestData.ALL[q].title + ("   ✓" if pass_ else ""), 21, Ui.SOFT if pass_ else Ui.INK)
			if not pass_:
				_text(cv, QuestData.ALL[q].stages[s].hint, 18, Ui.SOFT)
			v.add_child(c)
	if Quests.state().is_empty():
		_text(v, "Nobody has asked you for anything yet. Talk to people.", 19, Ui.SOFT)
	Mischief.page(self)
	var m := _page("Residents")
	var met: Dictionary = Game.flags.get("met", {})
	_bar(m, "Met", met.size(), Cast.ALL.size())
	for id: String in Cast.ALL:
		if not met.has(id):
			continue
		var c: Dictionary = Cast.ALL[id]
		var n := Ui.card("Note")
		var nv := Ui.col(2)
		n.add_child(nv)
		_text(nv, c.name, 21)
		_text(nv, c.job + ". Lives: " + Cast.home_of(id) + ". Now: " + Game.world.residents.whereabouts(id) + ".", 16, Ui.SOFT)
		var mem := Game.world.residents.memory_line(id)
		if mem != "":
			_text(nv, "“%s”" % mem, 17, Ui.TEAL)
		var go := Ui.button("Find them", func() -> void:
			waypoint = Game.world.residents.pos(id)
			close(), "Quiet")
		nv.add_child(go)
		m.add_child(n)
	var w := _page("Places and records")
	var f: Dictionary = Game.flags.get("found", {})
	_bar(w, "Tiny worlds", f.size(), Zones.ALL.size())
	for z: String in Zones.ALL:
		if f.has(z):
			_text(w, "%s   %d glimmers" % [Zones.ALL[z].title.capitalize(), f[z].size()], 19)
	Collect.journal(self, w)
	var rec: Dictionary = Game.flags.get("records", {})
	if not rec.is_empty():
		w.add_child(Ui.title("Records", 24, Ui.TEAL))
	for k: String in rec:
		_text(w, "%s: %s  (%s)" % [k, rec[k].text, rec[k].who], 18)
	if f.is_empty() and rec.is_empty():
		_text(w, "Tiny worlds you explore and records you set appear here. Fridges are a good start.", 19, Ui.SOFT)


func _unhandled_input(e: InputEvent) -> void:
	for t: String in ["bag", "journal", "map"]:
		if e.is_action_pressed(t):
			if visible and tab == t: close()
			else: open(t)
			get_viewport().set_input_as_handled()
	if visible and e.is_action_pressed("menu"):
		close()
		get_viewport().set_input_as_handled()
