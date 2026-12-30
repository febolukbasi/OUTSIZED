extends Node
## Every tiny world: enter, stand, use everything, collect every glimmer, leave.
var r: Node


func run() -> void:
	Net.solo()
	r.check(await r.ready_world(), "world loads")
	var w := Game.world
	var p := Game.me()
	await r.frames(20)
	var fr: int = r.find("fridge", Vector3(88, 0, 66))
	await r.go(w.props.pos_of(fr) + Vector3(-1.2, 0.2, 0))
	w.interiors.req_enter.rpc_id(1, fr)
	r.check(p.zone == "" and p.global_position.y > -10, "a full-sized person cannot enter a fridge")
	w.players.req_self.rpc_id(1, false, 1.0)
	await r.secs(0.5)
	r.check(p.size_mm == 60, "shrunk to 6 cm")
	var out := p.global_position
	w.interiors.req_enter.rpc_id(1, fr)
	await r.frames(20)
	r.check(p.zone == "fridge", "tiny person is in the fridge")
	r.check(absf(p.h() - 1.8) < 0.01, "interiors are magnified (h %.2f)" % p.h())
	await r.secs(0.5)
	r.check(p.is_on_floor(), "stands on the fridge floor")
	w.interiors.req_leave.rpc_id(1)
	await r.frames(10)
	r.check(p.zone == "" and p.global_position.distance_to(out) < 1.0, "came out where they went in")
	for z: String in Zones.ALL:
		if z == "shelf":
			continue
		w.interiors.send(p, z)
		await r.secs(0.6)
		r.check(p.zone == z and p.is_on_floor(), z + ": stands at the entrance (y %.2f)" % (p.global_position.y + 1000))
		var rm: Room = w.interiors.rooms[z]
		var ent := rm.position + rm.entry
		await _use_all(z)
		rm = w.interiors.rooms[z]
		r.check(rm.glims.size() >= 3, z + ": has glimmers")
		for i in rm.glims.size():
			if rm.glims[i] == null:
				continue
			var g: Vector3 = rm.position + (rm.glims[i] as Node3D).position
			# A glimmer inside a wall could never be reached.
			var q := PhysicsPointQueryParameters3D.new()
			q.position = g
			q.collision_mask = 1
			r.check(p.get_world_3d().direct_space_state.intersect_point(q).is_empty(), "%s: glimmer %d is not inside a wall" % [z, i])
			p.teleport(g - Vector3.UP * 0.6)
			await r.frames(4)
		r.check(Game.flags.found[z].size() == rm.glims.size(), z + ": all glimmers collected (%d)" % Game.flags.found[z].size())
		p.teleport(ent)
		await r.frames(3)
		w.interiors.req_leave.rpc_id(1)
		await r.frames(3)
	for z: String in Interiors.REWARD:
		r.check(Interiors.REWARD[z] in p.gadgets, z + " rewarded " + Interiors.REWARD[z])
	# The hatch needs a giant.
	w.interiors.req_use.rpc_id(1, 500)
	await r.frames(4)
	r.check(p.zone == "", "tiny people cannot open the sky")
	p.tank_mm += 36000 - p.size_mm
	w.props.vault -= 36000 - p.size_mm
	await r.go(Vector3(-57, 0.5, 7))
	w.players.req_self.rpc_id(1, true, 1.0)
	await r.secs(0.6)
	r.check(p.size_mm > 30000, "giant (%d)" % p.size_mm)
	w.interiors.req_use.rpc_id(1, 500)
	await r.secs(1.0)
	r.check(p.zone == "shelf" and p.is_on_floor(), "climbed out onto the shelf")
	r.check(p.h() > 1.2 and p.h() < 3.0, "a giant is person-sized outside (%.2f)" % p.h())
	await _use_all("shelf")
	r.check(w.props.audit() == 0, "ledger balanced (%d)" % w.props.audit())


func _use_all(z: String) -> void:
	var w := Game.world
	var ids := []
	for id: int in w.interiors.things:
		if w.interiors.things[id].room and w.interiors.things[id].room.zone == z:
			ids.append(id)
	r.check(ids.size() >= 1, z + ": has something to use or someone to meet")
	for id: int in ids:
		if not w.interiors.things.has(id):
			continue
		var th: Dictionary = w.interiors.things[id]
		Game.me().teleport(th.pos + Vector3(0, 0.5, 3))
		await r.frames(2)
		w.interiors.req_use.rpc_id(1, id)
		await r.frames(4)
		if th.lines.is_empty():
			r.check(Game.flags.used.has(th.key), "used " + th.key)
