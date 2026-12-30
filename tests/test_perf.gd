extends Node
## Prints CPU cost per system. Not a pass/fail suite: run it by name.
var r: Node


func run() -> void:
	Net.solo()
	await r.ready_world()
	var w := Game.world
	for spot: Array in [["plaza", Vector3(57, 0.4, 66)], ["downtown", Vector3(207, 0.4, 107)]]:
		await r.go(spot[1])
		await r.frames(120)
		await _measure(spot[0] + " idle")
		r.press("fwd")
		await _measure(spot[0] + " moving")
		r.press("fwd", false)
	await r.go(Vector3(57, 0.4, 66))
	var kids: Array = []
	for n in w.get_children(): kids.append(n)
	var base := await _avg()
	for n: Node in kids:
		if n is Players or n is Hud: continue
		var m := n.process_mode
		n.process_mode = Node.PROCESS_MODE_DISABLED
		var a := await _avg()
		n.process_mode = m
		var sc: Script = n.get_script()
		print("%-22s proc %+.3f ms  phys %+.3f ms" % [sc.get_global_name() if sc else n.name, base[0] - a[0], base[1] - a[1]])


func _avg() -> Array:
	var a := 0.0
	var b := 0.0
	for i in 60:
		await get_tree().process_frame
		a += Performance.get_monitor(Performance.TIME_PROCESS)
		b += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	return [a / 60 * 1000, b / 60 * 1000]


func _measure(t: String) -> void:
	var a := await _avg()
	print("%-20s process %.2f ms   physics %.2f ms   nodes %d   objects %d" % [t, a[0], a[1], Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT)])
