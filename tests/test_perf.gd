extends Node
## Prints CPU cost, measured frame by frame with a real clock. Not a pass/fail suite: run it by name, alone,
## with --headless --fixed-fps 60 (no drawing, no waiting: what is left is game code and physics).
var r: Node


func run() -> void:
	Net.solo()
	await r.ready_world()
	var w := Game.world
	for spot: Array in [["plaza", Vector3(57, 0.4, 66)], ["downtown", Vector3(207, 0.4, 107)]]:
		await r.go(spot[1])
		await r.frames(120)
		await _measure(spot[0] + " idle", 300)
	# Fast travel across fresh chunks: the worst case for streaming.
	var p := Game.me()
	await _measure("flying 45 m/s", 900, func(i: int) -> void: p.teleport(Vector3(7 + i * 0.75, 30, 7)))
	await r.go(Vector3(57, 0.4, 66))
	await r.frames(120)
	var base: float = (await _avg(200))[0]
	for n: Node in w.get_children():
		if n is Players or n is Hud: continue
		var m := n.process_mode
		n.process_mode = Node.PROCESS_MODE_DISABLED
		var a: float = (await _avg(100))[0]
		n.process_mode = m
		var sc: Script = n.get_script()
		if base - a > 0.03: print("%-22s %+.2f ms" % [sc.get_global_name() if sc else n.name, base - a])


func _avg(n: int, each := Callable()) -> Array:
	var a: Array[float] = []
	var t := Time.get_ticks_usec()
	for i in n:
		if each.is_valid(): each.call(i)
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		a.append((now - t) / 1000.0)
		t = now
	var sum := 0.0
	for x in a: sum += x
	a.sort()
	return [sum / n, a[n / 2], a[int(n * 0.99)], a[-1], a.filter(func(x: float) -> bool: return x > 10.0).size()]


func _measure(t: String, n: int, each := Callable()) -> void:
	var a := await _avg(n, each)
	print("%-18s mean %.2f  median %.2f  99%% %.2f  worst %.1f ms   over 10 ms: %d of %d" % ([t] + a + [n]))
