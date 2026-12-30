extends Node
## Client half of the two-process test.
var r: Node


func run() -> void:
	r.check(await r.until(func() -> bool: return FileAccess.file_exists(Game.args.codefile), 60), "got a room code")
	await r.secs(0.3)
	var code := FileAccess.get_file_as_string(Game.args.codefile)
	if code.length() == 11:
		code = TransportEnet.encode("127.0.0.1", TransportEnet.decode(code)[1])
	r.check(Net.join(code), "join starts")
	r.check(await r.ready_world(), "client world loads")
	var w := Game.world
	var p := Game.me()
	r.check(w.players.list.size() == 2, "client sees the host")
	r.check(await r.until(func() -> bool: return _any_small(w), 20), "client sees the host's shrunken taxi")
	# Client steals, pockets, shrinks.
	var bench: int = r.find("bench")
	await r.go(w.props.pos_of(bench) + Vector3(1.5, 0.2, 0))
	await r.secs(0.3)
	var b0: int = w.props.spec(bench).size
	w.players.req_resize.rpc_id(1, bench, false, 1.0)
	r.check(await r.until(func() -> bool: return w.props.spec(bench).size < b0, 5), "client stole size")
	await r.secs(0.5)
	r.check(p.tank_mm == b0 - w.props.spec(bench).size, "client tank matches")
	w.players.req_pocket.rpc_id(1, bench)
	r.check(await r.until(func() -> bool: return bench in w.props.held_by(Net.me(), Props.POCKET), 5), "client pocketed the bench")
	w.players.req_self.rpc_id(1, false, 0.8)
	r.check(await r.until(func() -> bool: return p.size_mm < 600, 5), "client shrank")
	var size := p.size_mm
	r.check(await r.until(func() -> bool: return w.hud.ask_box.visible, 40), "client was asked for consent")
	w.hud._reply(true)
	r.check(await r.until(func() -> bool: return p.size_mm > size, 8), "client grew with consent")
	await r.secs(1.0)
	size = p.size_mm
	Net.say("hello")
	await r.secs(0.5)
	# Reconnect.
	Net.end("test")
	await r.secs(1.5)
	Game.reset()
	r.check(Net.join(code), "rejoin starts")
	r.check(await r.ready_world(), "world loads again")
	await r.until(func() -> bool: return Game.me().size_mm == size, 5)
	r.check(Game.me().size_mm == size, "size survived reconnecting (%d)" % Game.me().size_mm)
	r.check(await r.until(func() -> bool: return bench in Game.world.props.held_by(Net.me(), Props.POCKET), 5), "pocket survived reconnecting")
	r.check(Net.ping_ms < 200.0, "ping %.0f ms" % Net.ping_ms)


func _any_small(w: World) -> bool:
	for id: int in w.props.over:
		if w.props.over[id].kind == "taxi" and w.props.over[id].size < w.props.over[id].gen:
			return true
	return false
