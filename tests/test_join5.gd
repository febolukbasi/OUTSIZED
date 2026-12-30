extends Node
## Client half of the story test.
var r: Node


func run() -> void:
	r.check(await r.until(func() -> bool: return FileAccess.file_exists(Game.args.codefile), 60), "got a room code")
	await r.secs(0.3)
	r.check(Net.join(TransportEnet.encode("127.0.0.1", TransportEnet.decode(FileAccess.get_file_as_string(Game.args.codefile))[1])), "join starts")
	r.check(await r.ready_world(), "client world loads")
	var w := Game.world
	var p := Game.me()
	r.check(await r.until(func() -> bool: return p.global_position.distance_to(Vector3(60, 0, 34)) < 3.0, 15), "brought to Bernard")
	w.quests.req_choice.rpc_id(1, "bernard", "lunch:offer")
	r.check(await r.until(func() -> bool: return Quests.stage("lunch") == 0, 10), "client sees the chapter begin")
	r.check(await r.until(func() -> bool: return w.residents.size_of("bernard") >= 20000 and str(Quests.stage("lunch")) == "done", 15), "and lunch eaten")
	r.check(await r.until(func() -> bool: return w.story.shed != null and w.story.in_shed(p.global_position), 15), "inside the Sorting Office")
	await r.secs(0.5)
	w.actor_used(Story.LETTER)
	r.check(await r.until(func() -> bool: return w.props.held_by(p.peer, Props.POCKET).size() == 1, 10), "letter in the client's pocket")
	r.check(await r.until(func() -> bool: return w.story.pans.size() == 2 and absi(w.story.weighed() - Story.JAR_MM) <= Story.SLACK, 20), "client's scale agrees")
	r.check(await r.until(func() -> bool: return Story.open_locks() == 3, 25), "client sees three locks open")
	r.check(w.story.lamps.size() == 3 and str(Quests.stage("locks")) == "done", "and the door")
	await r.secs(1.0)
	Net.end("done")
	await r.secs(0.5)
