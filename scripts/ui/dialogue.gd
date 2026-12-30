class_name Dialogue
extends PanelContainer
## Conversation box. Number keys or clicks choose; walking away ends it.

var npc := ""
var simple := {}
var text_l: Label
var box: VBoxContainer
var face: Portrait
var opts: Array = []
var _asked := {}
var _chars := 0.0
var _said := 0
var _rest := ""              ## The next pages of a longer speech.


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 60)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	var r := Ui.row(22)
	add_child(r)
	face = Portrait.new()
	r.add_child(face)
	box = Ui.col(8)
	box.custom_minimum_size.x = 780
	r.add_child(box)


func open(id: String) -> void:
	npc = id
	var c: Dictionary = Cast.ALL[id]
	var r := Game.world.residents
	var line := r.memory_line(id) if randf() < 0.6 else ""
	if line == "":
		line = Cast.AFTER.get(Game.flags.get("ending", ""), {}).get(id, c.lines).pick_random()
	face.visible = true
	face.show_person(id)
	_show(line)
	Ui.pop_in(self)
	if c.get("model", "") == "pigeon":
		Sfx.play("coo", r.pos(id), 0, 1.0, 12)


## Someone who only has things to say.
func open_simple(title: String, line: String, key: String) -> void:
	npc = ""
	simple = {"name": title, "at": Game.me().global_position, "key": key}
	face.visible = false
	_show(line)
	Ui.pop_in(self)


func _show(line: String) -> void:
	var cut := line.find("|")
	_rest = line.substr(cut + 1) if cut >= 0 else ""
	if cut >= 0:
		line = line.left(cut)
	for ch in box.get_children():
		box.remove_child(ch)
		ch.queue_free()
	var c: Dictionary = Cast.ALL[npc] if npc != "" else {"name": simple.name, "job": "", "rel": {}}
	var head := Ui.row(14)
	head.add_child(Ui.title(c.name, 30, Ui.ORANGE))
	var job := Ui.text(c.job, 18, Ui.SOFT)
	job.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(job)
	box.add_child(head)
	text_l = Ui.text(line, 25, Ui.INK, true)
	text_l.custom_minimum_size.x = 780
	text_l.visible_characters = 0
	_chars = 0.0
	_said = 0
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
	if _rest != "":
		opts = [["more", "Go on."]]
	for i in opts.size():
		var errand: bool = ":" in opts[i][0] and not opts[i][0].begins_with("rel:")
		var b := Ui.button("%d   %s" % [i + 1, opts[i][1]], choose.bind(i), "Primary" if errand else "Quiet")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(b)
	reset_size()
	visible = true


func choose(i: int) -> void:
	if not visible or i < 0 or i >= opts.size():
		return
	var k: String = opts[i][0]
	if k == "bye":
		close()
	elif k == "more":
		_show(_rest)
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
			Sfx.click("pop", -10)
			choose(n)
			get_viewport().set_input_as_handled()


func _process(d: float) -> void:
	if not visible:
		return
	# Words arrive at speaking pace, with a little voice whose pitch belongs to the speaker.
	if text_l and text_l.visible_characters >= 0:
		_chars += d * 55.0
		text_l.visible_characters = int(_chars)
		face.talk = 0.4
		if int(_chars) / 4 != _said:
			_said = int(_chars) / 4
			Sfx.click("blip", -20, 0.7 + (hash(npc) % 60) * 0.01 + randf() * 0.12)
		if _chars >= text_l.text.length():
			text_l.visible_characters = -1
	var p := Game.me()
	if p == null or p.global_position.distance_to(Game.world.residents.pos(npc) if npc != "" else simple.at) > p.reach() * 0.6 + 6.0 + (Game.world.residents.size_of(npc) / 1000.0 if npc != "" else 0.0):
		close()
