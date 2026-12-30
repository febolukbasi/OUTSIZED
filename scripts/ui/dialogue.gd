class_name Dialogue
extends PanelContainer
## Conversation box. Number keys or clicks choose; walking away ends it.

var npc := ""
var simple := {}
var text_l: Label
var box: VBoxContainer
var opts: Array = []
var _asked := {}


func _ready() -> void:
	add_theme_stylebox_override("panel", Hud.panel(0.86))
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 110)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	custom_minimum_size = Vector2(860, 0)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)


func open(id: String) -> void:
	npc = id
	var c: Dictionary = Cast.ALL[id]
	var r := Game.world.residents
	var line := r.memory_line(id) if randf() < 0.6 else ""
	if line == "":
		line = Cast.AFTER.get(Game.flags.get("ending", ""), {}).get(id, c.lines).pick_random()
	_show(line)
	if c.get("model", "") == "pigeon":
		Sfx.play("coo", r.pos(id), 0, 1.0, 12)


## Someone who only has things to say.
func open_simple(title: String, line: String, key: String) -> void:
	npc = ""
	simple = {"name": title, "at": Game.me().global_position, "key": key}
	_show(line)


func _show(line: String) -> void:
	for ch in box.get_children():
		ch.queue_free()
	var c: Dictionary = Cast.ALL[npc] if npc != "" else {"name": simple.name, "job": "", "rel": {}}
	var n := Hud.label(26, Hud.ACCENT)
	n.text = "%s   " % c.name
	box.add_child(n)
	var j := Hud.label(16, Color(Hud.INK, 0.6))
	j.text = c.job
	box.add_child(j)
	text_l = Hud.label(24)
	text_l.text = line
	text_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_l.custom_minimum_size.x = 820
	box.add_child(text_l)
	opts = Quests.options(npc if npc != "" else simple.key)
	# People open up once you have helped them, or once word gets round that you help people.
	var helped := 0
	var mine := false
	for q: String in Quests.state():
		if str(Quests.stage(q)) == "done":
			helped += 1
			mine = mine or QuestData.ALL[q].giver == npc
	if npc != "" and (mine or helped >= 4) and not _asked.has(npc + "s"):
		opts.append(["secret", "Tell me something true."])
	for o: String in c.rel:
		if not _asked.has(npc + o):
			opts.append(["rel:" + o, "What do you think of %s?" % Cast.ALL[o].name])
	opts.append(["bye", "Goodbye."])
	for i in opts.size():
		var b := Button.new()
		b.text = "%d.  %s" % [i + 1, opts[i][1]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(choose.bind(i))
		box.add_child(b)
	visible = true


func choose(i: int) -> void:
	if not visible or i < 0 or i >= opts.size():
		return
	Sfx.click()
	var k: String = opts[i][0]
	if k == "bye":
		close()
	elif k == "secret":
		_asked[npc + "s"] = true
		_show(Cast.ALL[npc].secret)
	elif k.begins_with("rel:"):
		_asked[npc + k.substr(4)] = true
		_show(Cast.ALL[npc].rel[k.substr(4)])
	else:
		var a := k.split(":")
		var reply: String = QuestData.ALL[a[0]].offer if a[1] == "offer" else QuestData.ALL[a[0]].stages[int(a[1])].ways[int(a[2])].reply
		Game.world.quests.req_choice.rpc_id(1, npc if npc != "" else simple.key, k)
		await get_tree().create_timer(0.12).timeout
		if visible:
			_show(reply)


func close() -> void:
	visible = false


func _unhandled_key_input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and not e.echo:
		var n: int = e.physical_keycode - KEY_1
		if n >= 0 and n < 9:
			choose(n)
			get_viewport().set_input_as_handled()


func _process(_d: float) -> void:
	var p := Game.me()
	if visible and (p == null or p.global_position.distance_to(Game.world.residents.pos(npc) if npc != "" else simple.at) > p.reach() * 0.6 + 6.0):
		close()
