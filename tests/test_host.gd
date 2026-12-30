extends Node
## Host half of the two-process test. The client drives; the host checks its view of the client.
var r: Node


func run() -> void:
	r.check(Net.host(Game.args.has("relay")), "host starts")
	r.check(await r.ready_world(), "host world loads")
	await r.until(func() -> bool: return Net.code != "", 10)
	var f := FileAccess.open(Game.args.codefile, FileAccess.WRITE)
	f.store_string(Net.code)
	f.close()
	r.check(await r.until(func() -> bool: return Game.world.players.list.size() == 2, 60), "client joined")
	var w := Game.world
	# The host resizes something before and after the join.
	var bus: int = r.find("taxi")
	await r.go(w.props.pos_of(bus) + Vector3(3, 0, 3))
	w.players.req_resize.rpc_id(1, bus, false, 0.5)
	r.check(await r.until(func() -> bool: return Game.flags.get("client_shrunk", false) or _client() and _client().size_mm < 600, 40), "client shrank itself")
	# Consent: ask to shrink the client; it is scripted to agree.
	var c := _client()
	if not r.check(c != null, "client present"):
		return
	await r.go(c.global_position + Vector3(2, 0.2, 0))
	var sz := c.size_mm
	w.players.req_other.rpc_id(1, c.peer, true, 0.6)
	r.check(await r.until(func() -> bool: return c.size_mm > sz, 15), "client grew after consenting")
	r.check(w.props.audit() == 0, "ledger balanced across players (%d)" % w.props.audit())
	r.check(await r.until(func() -> bool: return w.players.list.size() == 1, 30), "client left")
	r.check(w.props.audit() == 0, "ledger balanced after leaving (%d)" % w.props.audit())
	r.check(await r.until(func() -> bool: return w.players.list.size() == 2, 60), "client reconnected")
	await r.secs(3.0)
	r.check(w.props.audit() == 0, "ledger balanced after reconnecting (%d)" % w.props.audit())


func _client() -> Player:
	for p: Player in Game.world.players.all():
		if p.peer != 1:
			return p
	return null
