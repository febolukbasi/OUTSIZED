extends Node
## Entry point: shows the menu, starts sessions, and runs automated tests when asked on the command line.

var menu: Menu
var world: Node


func _ready() -> void:
	get_tree().auto_accept_quit = false
	Net.session_started.connect(_start)
	Net.session_ended.connect(_end)
	Net.session_failed.connect(func(w: String) -> void: if menu: menu.status(w))
	Settings.apply()
	if Game.args.has("test") or Game.args.has("shot"):
		var t: Node = load("res://tests/runner.gd").new()
		add_child(t)
		return
	_menu()
	if Game.args.has("new"):   # OUTSIZED.exe -- --new   skips the menu.
		menu._go(false, false)


func _menu(msg := "") -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu = Menu.new()
	add_child(menu)
	menu.status(msg)


func _start() -> void:
	if not (Game.args.has("test") or Game.args.has("shot")):
		add_child(Loading.new())
		# One frame of loading screen before the heavy work, so the menu never seems to freeze.
		await get_tree().process_frame
		await get_tree().process_frame
	if menu:
		menu.queue_free()
		menu = null
	if world:
		world.queue_free()
		await world.tree_exited
	world = load("res://scenes/world.tscn").instantiate()
	add_child(world)


func _end(why: String) -> void:
	if world:
		world.queue_free()
		world = null
	Game.reset()
	if not Game.args.has("test"):
		_menu(why)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if Game.world:
			Game.world.save()
		get_tree().quit()
