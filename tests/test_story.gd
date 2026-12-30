extends Node
## Residents, quests, news, the opening, and saving.
var r: Node
var w: World


func run() -> void:
	Net.solo()
	r.check(await r.ready_world(), "world loads")
	w = Game.world
	var p := Game.me()
	# Opening.
	r.check(w.opening != null and p.frozen, "opening plays for a new player")
	await r.frames(3)
	r.check(not w.hud.draw_c.visible, "HUD is hidden during the opening")
	r.check(await r.until(func() -> bool: return w.opening == null, 40.0), "opening ends on its own")
	await r.frames(5)
	r.check(w.hud.draw_c.visible, "HUD returns with control")
	r.check(p.size_mm == Player.MIN_MM and p.global_position.y > 4.0, "control returns mid-air at 6 cm (y %.1f)" % p.global_position.y)
	r.check(w.props.audit() == 0, "opening balances the ledger (%d)" % w.props.audit())
	await r.secs(4.0)
	r.check(p.global_position.y < 2.0 and p.global_position.y > -0.1, "lands on the plaza (y %.2f)" % p.global_position.y)
	# Every quest, by every way out of every stage, is reachable.
	for q: String in QuestData.ALL:
		var d: Dictionary = QuestData.ALL[q]
		r.check(Cast.ALL.has(d.giver), q + " giver exists")
		for s: Dictionary in d.stages:
			for way: Dictionary in s.ways:
				if way.has("npc") and _room_person(way.npc): r.check(way.say.length() > 0, "room line")
				r.check(way.next is String or way.next < d.stages.size(), q + " next stage exists")
				r.check(way.has("when") or Cast.ALL.has(way.npc) or _room_person(way.npc), q + " way has a trigger")
	for id: String in Cast.ALL:
		for e: Array in Cast.ALL[id].day:
			r.check(Cast.SPOTS.has(e[1]), "%s spot %s" % [id, e[1]])
	Game.time = 2.0 * Game.DAY + 10.0 / 24.0 * Game.DAY
	await r.frames(5)
	# Make the player normal again using honest means: the vault gives it back.
	w.props.vault -= Player.NORMAL - p.size_mm
	p.size_mm = Player.NORMAL
	p._resize_body()
	# Bank, the paperwork way.
	await _say("odette", "bank:offer")
	await _say("pell", "bank:0:1")
	await _say("odette", "bank:2:0")
	await _say("pell", "bank:3:0")
	await _say("odette", "bank:1:0")
	r.check(str(Quests.stage("bank")) == "done" and p.coins == 40, "bank quest finished by paperwork")
	# Court, by shrinking the evidence.
	await _say("tacet", "court:offer")
	await r.go(w.residents.pos("gerald") + Vector3(2, 0.5, -1))
	w.residents.req_zap.rpc_id(1, w.residents.ids.find("gerald") + 1, false, 1.0)
	await r.secs(0.4)
	r.check(Quests.stage("court") == 1, "shrinking Gerald wins the case")
	r.check(w.props.audit() == 0, "ledger includes pigeons (%d)" % w.props.audit())
	# Mafia, with Gerald's size.
	await _say("don", "mafia:offer")
	w.residents.req_zap.rpc_id(1, w.residents.ids.find("don") + 1, true, 1.0)
	await r.secs(0.4)
	r.check(Quests.stage("mafia") == 1, "the Don is over two metres (%d mm)" % w.residents.size_of("don"))
	w.residents.req_zap.rpc_id(1, w.residents.ids.find("pell") + 1, false, 1.0)
	r.check(w.residents.size_of("pell") == 1800, "people cannot be resized without consent")
	# Pizza, dropped beside Ivo.
	await _say("nonna", "pizza:offer")
	var pz: int = r.find("pizza", Vector3(50, 0, 120))
	await r.go(w.props.pos_of(pz) + Vector3(1.5, 0, -1))
	w.players.req_pocket.rpc_id(1, pz)
	await r.frames(4)
	await r.go(w.residents.pos("ivo") + Vector3(1.5, 0.3, -1))
	w.players.req_release.rpc_id(1, pz, p.global_position + Vector3(0.5, 0.2, 0), 0.0, Vector3.ZERO)
	await r.frames(4)
	r.check(Quests.stage("pizza") == 1, "pizza delivered to Ivo")
	# Memory and news come from real events.
	var remembered: Dictionary = Game.flags.get("mem", {})
	r.check(not remembered.is_empty(), "somebody remembers something")
	var news := w.quests.compose()
	r.check(news.size() >= 1 and "PAPERWORK" in str(news).to_upper() or "FORM" in str(news) or "DEFENDANT" in str(news) or "PIGEON" in str(news) or "PIZZA" in str(news), "news reports what happened: " + str(news[0][0]))
	# Save and load.
	Game.save_name = "test_story"
	w.save()
	r.check(Game.has_save(), "save file written")
	var sizes := [p.size_mm, p.tank_mm, p.coins, w.props.over.size()]
	var don := w.residents.size_of("don")
	Net.end("test")
	await r.frames(10)
	Game.reset()
	Game.loaded = Game.read_save()
	r.check(not Game.loaded.is_empty(), "save file reads back")
	Game.seed_value = Game.loaded.seed
	Net.solo()
	r.check(await r.ready_world(), "saved world loads")
	w = Game.world
	p = Game.me()
	await r.frames(10)
	r.check([p.size_mm, p.tank_mm, p.coins, w.props.over.size()] == sizes, "size, tank, coins and props survive saving")
	r.check(w.opening == null, "opening does not repeat")
	r.check(w.residents.size_of("don") == don and Quests.stage("mafia") == 1, "quests and pigeons survive saving")
	r.check(w.props.audit() == 0, "ledger balanced after loading (%d)" % w.props.audit())
	DirAccess.remove_absolute(Game.save_path())


func _say(npc: String, key: String) -> void:
	await r.go(w.residents.pos(npc) + Vector3(1.2, 0.2, -1.0))
	w.quests.req_choice.rpc_id(1, npc, key)
	await r.frames(3)


func _room_person(k: String) -> bool:
	return FileAccess.get_file_as_string("res://scripts/zones/rooms.gd").contains('r.person("%s"' % k)
