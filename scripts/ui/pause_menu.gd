class_name PauseMenu
extends CanvasLayer
## Esc menu. The world keeps running, because friends may be in it.

var panel: PanelContainer
var code_l: Label


func _ready() -> void:
	layer = 5
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Hud.panel(0.93))
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.custom_minimum_size.x = 420
	panel.add_child(v)
	var t := Hud.label(40)
	t.text = "Paused, sort of"
	v.add_child(t)
	code_l = Hud.label(24, Hud.ACCENT)
	v.add_child(code_l)
	_b(v, "Resume", close)
	_b(v, "Copy room code", func() -> void:
		DisplayServer.clipboard_set(Net.code)
		Events.say("Room code copied." if Net.code != "" else "You are playing alone, so there is no room code."))
	_b(v, "Settings", func() -> void: add_child(SettingsPanel.new()))
	_b(v, "Save and leave", func() -> void:
		Game.world.save()
		Net.end())
	visible = false


func _b(v: Control, t: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size.y = 44
	b.pressed.connect(cb)
	v.add_child(b)


func open() -> void:
	visible = true
	code_l.text = "Room code:  %s" % Net.code if Net.code != "" else "Playing alone"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if Game.me():
		Game.me().frozen = true


func close() -> void:
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if Game.me():
		Game.me().frozen = false


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("menu") and Game.me() and not Game.world.opening:
		if visible: close()
		else: open()
