class_name Tutor
extends PanelContainer
## Teaches by doing: one short tip at a time, ticked off the moment you do it, and never shown twice.

## key, text, how it is recognised. In order; the first ones cover the first few minutes.
const TIPS := [
	["move", "[W] [A] [S] [D] walk, [Shift] run, [Space] jump"],
	["steal", "Point at something and hold {steal} to steal its size"],
	["give", "Now hold {give} on something else to give it that size"],
	["grow", "[X] grow yourself, [Z] shrink. Hold longer for more"],
	["pocket", "Shrink something small enough, then [F] to pocket it"],
	["drop", "Mouse wheel picks a pocket, [C] throws what is in it"],
	["climb", "Run at any wall and keep holding [W] to climb it"],
	["glide", "Jump off something tall and hold [Space] to glide"],
	["grapple", "Hold [Q] to grapple towards whatever you look at"],
	["slam", "In mid-air, tap [Ctrl] to slam the ground"],
	["flip", "In mid-air, tap [Shift] to somersault. Finish it and any fall is a soft one"],
	["trick", "In mid-air, tap [R] to go limp. Land on something soft"],
	["map", "[M] opens the map: people, games and trouble"],
	["emote", "Hold [B] and flick the mouse to emote"],
]
## Shown only when they apply.
const LATER := {
	"drive": "[E] get out, [Ctrl] drift, [Space] hop, [H] horn",
	"zone": "Glimmers are hidden in every tiny world. Find them all",
	"gadget": "[G] uses your gadget. Pick another in the bag, [Tab]",
	"giant": "Giants stomp when they land. The city would like you to know this",
	"tiny": "Tiny? Pigeons, paper planes and robot vacuums all take passengers",
	"swim": "[Space] swim up, [Ctrl] dive",
}

var cur := ""
var row: HBoxContainer
var _done := -1.0
var _pos := Vector3.INF
var _tank := 0
var _size := 0
var _held := 0
var _wait := 2.0
var _shown := 0.0


func _ready() -> void:
	theme_type_variation = "Pill"
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 0)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	position.y -= 268
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	row = Ui.row(8)
	add_child(row)
	modulate.a = 0.0


func seen(k: String) -> bool:
	return Settings.data.tips.has(k)


func mark(k: String) -> void:
	if seen(k):
		return
	Settings.data.tips[k] = true
	Settings.save_file()
	if cur == k:
		_done = 0.9
		Sfx.click("trick", -12)
		row.add_child(Ui.text(" ✓", 24, Ui.YELLOW))


func _show(k: String, t: String) -> void:
	cur = k
	_shown = 0.0
	for c in row.get_children():
		row.remove_child(c)
		c.queue_free()
	t = t.replace("{steal}", "[%s]" % Settings.key_name("steal")).replace("{give}", "[%s]" % Settings.key_name("give"))
	for q: Array in HudDraw.caps(t):
		if q[0]:
			var cap := PanelContainer.new()
			var st := Ui.box(Ui.CREAM, 7)
			st.border_color = Color("cdb48a")
			st.border_width_bottom = 3
			st.content_margin_left = 9
			st.content_margin_right = 9
			st.content_margin_top = 1
			st.content_margin_bottom = 4
			cap.add_theme_stylebox_override("panel", st)
			cap.add_child(Ui.text(q[1], 20, Ui.INK))
			row.add_child(cap)
		else:
			row.add_child(Ui.text(q[1].strip_edges(), 21, Hud.INK))
	reset_size()


func _process(d: float) -> void:
	var p := Game.me()
	if p == null or not visible or not Settings.data.show_tips or p.frozen:
		modulate.a = move_toward(modulate.a, 0.0, d * 5.0)
		return
	_watch(p)
	if _done > 0.0:
		_done -= d
		if _done <= 0.0:
			cur = ""
			_wait = 1.6
	elif cur != "":
		_shown += d
		if LATER.has(cur) and _shown > 9.0:
			mark(cur)
	elif _wait > 0.0:
		_wait -= d
	else:
		for k: String in LATER:
			if not seen(k) and _applies(k, p):
				_show(k, LATER[k])
				return
		for t: Array in TIPS:
			if not seen(t[0]):
				_show(t[0], t[1])
				break
	var on: bool = cur != "" and not Game.world.hud.dialogue.visible and _done != 0.0
	modulate.a = move_toward(modulate.a, 1.0 if on else 0.0, d * 5.0)


func _applies(k: String, p: Player) -> bool:
	match k:
		"drive": return p.mode == Player.M.DRIVE
		"zone": return p.zone != "" and p.zone != "shelf"
		"gadget": return p.gadget != ""
		"giant": return p.sc() > 5.0
		"tiny": return p.sc() < 0.12 and p.zone == ""
		"swim": return p.mode == Player.M.SWIM
	return false


## Notices what the player just did, whether or not they were asked to.
func _watch(p: Player) -> void:
	if _pos == Vector3.INF:
		_pos = p.global_position
		_tank = p.tank_mm
		_size = p.size_mm
	if p.global_position.distance_to(_pos) > 4.0 * maxf(p.sc(), 0.2):
		mark("move")
	var held := Game.world.sizer.pocket().size()
	if p.size_mm != _size:
		mark("grow")
	elif p.tank_mm > _tank:
		mark("steal")
	elif p.tank_mm < _tank:
		mark("give")
	if held > _held: mark("pocket")
	if held < _held: mark("drop")
	if p.mode == Player.M.CLIMB: mark("climb")
	if p.mode == Player.M.GLIDE: mark("glide")
	if p.grapple != Vector3.INF: mark("grapple")
	if p.mode == Player.M.RAG: mark("trick")
	if p.flip >= 0.0: mark("flip")
	if p.emote_t > 0.0: mark("emote")
	if Game.world.bag.visible and Game.world.bag.tab == "map": mark("map")
	_tank = p.tank_mm
	_size = p.size_mm
	_held = held
