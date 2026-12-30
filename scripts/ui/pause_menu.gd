class_name PauseMenu
extends CanvasLayer
## Esc menu. The world keeps running, because friends may be in it.

var panel: PanelContainer
var veil: ColorRect
var code_l: Label
var tip: Label

const THOUGHTS := ["The city carries on without you. It is very good at that.", "Somewhere, a pigeon has noticed you stopped.", "Size is still being conserved.", "Take your time. The bus is late anyway.",
	"Nothing here can be permanently lost. Several people have tried.", "Stretch. You are as tall as you feel, legally speaking."]


func _ready() -> void:
	layer = 5
	veil = Ui.veil(0.4)
	add_child(veil)
	panel = Ui.card()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(panel)
	var v := Ui.col(12)
	v.custom_minimum_size.x = 460
	panel.add_child(v)
	var t := Ui.title("Paused, sort of", 42)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	tip = Ui.text("", 18, Ui.SOFT, true)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tip)
	var n := Ui.card("Note")
	code_l = Ui.text("", 24, Ui.TEAL)
	code_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.add_child(code_l)
	v.add_child(n)
	v.add_child(Ui.button("Keep playing", close, "Primary"))
	v.add_child(Ui.button("Copy room code", func() -> void:
		DisplayServer.clipboard_set(Net.code)
		Events.say("Room code copied." if Net.code != "" else "You are playing alone, so there is no room code.")))
	v.add_child(Ui.button("Controls", func() -> void:
		close()
		Game.world.hud.help_on = true))
	v.add_child(Ui.button("Settings", func() -> void: add_child(SettingsPanel.new())))
	v.add_child(Ui.button("I am stuck", func() -> void:
		close()
		Game.world.interiors.req_unstick.rpc_id(1)))
	v.add_child(Ui.button("Save and leave", func() -> void:
		Game.world.save()
		Net.end(), "Quiet"))
	visible = false


func open() -> void:
	visible = true
	tip.text = THOUGHTS.pick_random()
	code_l.text = "Room code   %s" % Net.code if Net.code != "" else "Playing alone"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if Game.me():
		Game.me().frozen = true
	Sfx.click("pop", -10)
	Ui.pop_in(panel)


func close() -> void:
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if Game.me():
		Game.me().frozen = false


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("menu") and Game.me() and not Game.world.opening:
		if visible: close()
		else: open()
