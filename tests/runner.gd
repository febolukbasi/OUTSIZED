extends Node
## Automated tests and screenshots, driven by command-line arguments after "--":
##   --test=solo            logic and physics in one process
##   --test=host / join     two real processes talking over ENet (see tests/run.sh)
##   --shot=a,b,c           renders named views to screenshots/ (needs a Vulkan driver)

var fails := 0
var passes := 0


func _ready() -> void:
	seed(1)
	if Game.args.has("token"):
		Settings.data.token = Game.args.token
	if Game.args.has("relay"):
		Settings.data.relay = Game.args.relay
	Game.seed_value = int(Game.args.get("seed", "20251"))
	get_tree().create_timer(float(Game.args.get("limit", "170")), true, false, true).timeout.connect(func() -> void:
		printerr("FAIL: timed out")
		get_tree().quit(2))
	if Game.args.has("shot"):
		var s: Node = load("res://tests/shots.gd").new()
		add_child(s)
		return
	var name_: String = Game.args.test
	var script := "res://tests/test_%s.gd" % name_
	var t: Node = load(script).new()
	t.set("r", self)
	add_child(t)
	await t.call("run")
	print("%s: %d passed, %d failed" % [name_, passes, fails])
	get_tree().quit(1 if fails > 0 else 0)


func check(ok: bool, what: String) -> bool:
	if ok:
		passes += 1
	else:
		fails += 1
		printerr("  FAIL: " + what)
	return ok


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func secs(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func until(f: Callable, limit := 20.0) -> bool:
	var t := 0.0
	while t < limit:
		if f.call():
			return true
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	return false


## Waits on worker threads, which run in wall-clock time even when the simulation is faster than real time.
func loading(f: Callable, limit := 30.0) -> bool:
	var end := Time.get_ticks_msec() + int(limit * 1000)
	while Time.get_ticks_msec() < end:
		if f.call():
			return true
		OS.delay_msec(4)
		await get_tree().process_frame
	return false


func ready_world() -> bool:
	return await loading(func() -> bool: return Game.me() != null and Game.world.city.is_loaded_at(Game.me().global_position), 60.0)


func press(a: String, on := true) -> void:
	if on:
		Input.action_press(a)
	else:
		Input.action_release(a)


func tap(a: String) -> void:
	Input.action_press(a)
	await frames(3)
	Input.action_release(a)
	await frames(2)


## Nearest untouched or active prop of a kind.
func find(kind: String, near := Vector3.INF) -> int:
	var at: Vector3 = Game.me().global_position if near == Vector3.INF else near
	var best := 0
	var bd := 1e9
	for c: Vector2i in Game.world.city.gen.chunks:
		for sp: Dictionary in Game.world.city.gen.chunks[c]:
			if sp.kind == kind and Game.world.props.spec(sp.id).slot == Props.WORLD:
				var d := Game.world.props.pos_of(sp.id).distance_to(at)
				if d < bd:
					bd = d
					best = sp.id
	return best


func go(p: Vector3) -> void:
	Game.me().teleport(p)
	await loading(func() -> bool: return Game.world.city.is_loaded_at(p), 20.0)
	await frames(20)
