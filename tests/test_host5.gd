extends Node
## Host half: the story with a friend. The scale is balanced by two people standing on it together.
var r: Node


func run() -> void:
	r.check(Net.host(false), "host starts")
	r.check(await r.ready_world(), "host world loads")
	await r.until(func() -> bool: return Net.code != "", 10)
	var f := FileAccess.open(Game.args.codefile, FileAccess.WRITE)
	f.store_string(Net.code)
	f.close()
	var w := Game.world
	var me := Game.me()
	r.check(await r.until(func() -> bool: return w.players.list.size() == 2, 60), "client joined")
	var c: Player = null
	for q: Player in w.players.all():
		if q.peer != 1: c = q
	await r.secs(1.0)
	c.teleport.rpc(Vector3(60, 0.3, 34))
	r.check(await r.until(func() -> bool: return Quests.stage("lunch") == 0, 12), "client talks to Bernard")
	var dog := w.props.spawn("hotdog", Transform3D(Basis(), Vector3(58, 1, 33)), 2500, {"gen": 2500})
	r.check(await r.until(func() -> bool: return str(Quests.stage("lunch")) == "done", 10), "lunch is served")
	Game.flags.quests["post"] = 1
	w.push_env()
	w.props.vault -= 150 - c.size_mm
	c.size_mm = 150
	c.host_sync()
	c.teleport.rpc(Story.SHED_AT + Vector3(0, 0.1, 0))
	r.check(await r.until(func() -> bool: return Quests.stage("post") == 2, 12), "client takes the letter")
	r.check(w.props.spec(w.story.find_marked("letter")).holder == c.peer, "and holds it")
	Game.flags.quests["post"] = "done"
	Game.flags.quests["weigh"] = 0
	w.push_env()
	await r.secs(1.0)
	r.check(w.story.find_marked("letter") == 0, "the letter is filed away")
	for a: Array in [[me, 1800, -0.9], [c, 3200, 0.9]]:
		w.props.vault -= a[1] - a[0].size_mm
		a[0].size_mm = a[1]
		a[0]._resize_body()
		a[0].host_sync()
		a[0].teleport.rpc(Story.SCALE_AT + Vector3(Story.PAN + a[2], 2.6, 0))
	r.check(await r.until(func() -> bool: return str(Quests.stage("weigh")) == "done", 12), "two friends weigh 5 m (%d)" % w.story.weighed())
	Game.flags.quests["attic"] = "done"
	Game.flags.quests["locks"] = 0
	w.push_env()
	await r.until(func() -> bool: return w.story.find_marked("key") != 0, 5)
	for i in 3:
		var sp: Dictionary = w.props.spec(w.story.find_marked("key")).duplicate()
		w.props.vault -= int(Story.LOCKS[i][0]) - int(sp.size)
		sp.size = Story.LOCKS[i][0]
		w.props.put(sp)
		await r.until(func() -> bool: return Story.open_locks() == i + 1, 4)
	r.check(str(Quests.stage("locks")) == "done", "three locks")
	r.check(await r.until(func() -> bool: return w.players.list.size() == 1, 30), "client leaves")
	r.check(w.props.audit() == 0, "ledger (%d)" % w.props.audit())
