extends Node
## Passers-by: noticed, talked to, bowled over and resized, with the ledger intact.
var r: Node


func run() -> void:
	Net.solo()
	r.check(await r.ready_world(), "world loads")
	var w := Game.world
	var f := w.folk
	var p := Game.me()
	Game.flags["opened"] = {"x": true}
	Game.time = 2.0 * Game.DAY + 13.0 / 24.0 * Game.DAY
	await r.go(Vector3(130, 0.3, 17.5))
	r.check(f.live.size() > 10, "people about (%d)" % f.live.size())
	var k: Vector3i = f.live.keys()[0]
	r.check(Folk.key_of(Folk.id_of(k)) == k and Folk.key_of(Folk.id_of(Vector3i(-12, 11, 63))) == Vector3i(-12, 11, 63), "ids round trip")
	p.teleport(f.where(k) + Vector3(1.5, 0.1, 0))
	await r.frames(3)
	var at := f.where(k)
	r.check(f.pick(at + Vector3(0, 1, 3), Vector3(0, 0, -1), at + Vector3(0, 1, -1)) != 0, "can be pointed at")
	f.use(Folk.id_of(k))
	r.check(Bubbles.one.all.size() > 0 and Bubbles.one.size.x > 100.0, "speech bubble shows")
	var was := Folk.size_of(k)
	f.req_zap(Folk.id_of(k), false, 0.6)
	r.check(Folk.size_of(k) < was and p.tank_mm == was - Folk.size_of(k), "shrunk into the jar")
	r.check(w.props.audit() == 0, "ledger after shrinking (%d)" % w.props.audit())
	f.req_zap(Folk.id_of(k), true, 1.0)
	r.check(Folk.size_of(k) == was and p.tank_mm == 0, "given back")
	r.check(w.props.audit() == 0, "ledger after giving back (%d)" % w.props.audit())
	f.req_bump(Folk.id_of(k), Vector3(8, 0, 0))
	await r.frames(20)
	r.check(f.st[k].fall > 0.0, "knocked over")
	await r.secs(4.0)
	r.check(f.st[k].fall < 0.0, "gets up again")
	f.on_emote(p, "wave")
	r.check(f.st.values().any(func(m: Dictionary) -> bool: return m.pose == Folk.WAVE), "waves back")
