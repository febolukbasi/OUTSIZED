class_name Quests
extends Node
## Host-run quest logic on top of QuestData, plus the morning news. State lives in Game.flags, so it saves and replicates.

var _news_day := 0
var _pending := ""             ## Spectacle promised by a quest, waiting for its turn.
var _pend_t := 0.0


func _ready() -> void:
	_news_day = Game.day()
	if Net.is_host():
		Events.happened.connect(_on_event)


static func state() -> Dictionary:
	return Game.flags.get("quests", {})


static func stage(q: String) -> Variant:
	return state().get(q, null)


func _spot(k: String) -> Vector3:
	return Cast.SPOTS[k]


func _match(w: Dictionary, e: Dictionary) -> bool:
	for k: String in w:
		match k:
			"gt": if e.get("to", 0) <= w.gt: return false
			"lt": if e.get("to", 1 << 40) >= w.lt: return false
			"size_gt": if e.get("size", 0) <= w.size_gt: return false
			"near": if (e.get("pos", Vector3.INF) as Vector3).distance_to(_spot(w.near[0])) > w.near[1]: return false
			"near_npc": if (e.get("pos", Vector3.INF) as Vector3).distance_to(Game.world.residents.pos(w.near_npc)) > 7.0: return false
			_: if e.get(k) != w[k]: return false
	return true


func _on_event(e: Dictionary) -> void:
	for q: String in state().keys():
		var s: Variant = stage(q)
		if s is int:
			for w: Dictionary in QuestData.ALL[q].stages[s].ways:
				if w.has("when") and _match(w.when, e):
					var way: Dictionary = w.duplicate()
					if e.has("how"): way.how = e.how      # The story knows which of several tricks you used.
					_advance(q, way, e.get("peer", 1))
					break


func _advance(q: String, w: Dictionary, peer: int) -> void:
	var st := state()
	st[q] = w.next
	Game.world.set_flag("quests", st)
	if w.has("how"):
		Events.emit_event("feat", {"peer": peer, "how": w.how, "quest": q})
	if w.has("ending"):
		_ending(w.ending)
	if w.has("text"):
		_say.rpc(w.text)
	if w.next is String and w.next == "done":
		for p: Player in Game.world.players.all():
			p.coins += QuestData.ALL[q].reward
			p.host_sync()
		_done.rpc(QuestData.ALL[q].title, QuestData.ALL[q].reward)
		Events.emit_event("quest_done", {"peer": peer, "quest": q})


@rpc("authority", "call_local", "reliable")
func _say(t: String) -> void:
	Events.say(t)
	Sfx.click("ping", -8)


@rpc("authority", "call_local", "reliable")
func _done(t: String, coins: int) -> void:
	Game.world.hud.title_card(t, "Done. %d coins each." % coins)
	Sfx.click("cash", -4)


## Dialogue options for a resident: [[key, text], ...]. Runs on any peer, from replicated state.
static func options(npc: String) -> Array:
	var out := []
	for q: String in QuestData.ALL:
		var s: Variant = stage(q)
		if s == null and QuestData.ALL[q].giver == npc and QuestData.ALL[q].get("needs", []).all(func(n: String) -> bool: return str(stage(n)) == "done"):
			out.append([q + ":offer", QuestData.ALL[q].get("ask", "What do you need?")])
		elif s is int:
			var ways: Array = QuestData.ALL[q].stages[s].ways
			for i in ways.size():
				if ways[i].get("npc", "") == npc:
					out.append(["%s:%d:%d" % [q, s, i], ways[i].say])
	return out


func _beside(p: Player, npc: String) -> bool:
	if Cast.ALL.has(npc):
		return p.city_pos().distance_to(Game.world.residents.pos(npc)) < p.reach() + 20.0
	for th: Dictionary in Game.world.interiors.things.values():
		if th.key == npc:
			return p.global_position.distance_to(th.pos) < p.reach() + 20.0
	return false


@rpc("any_peer", "call_local", "reliable")
func req_choice(npc: String, key: String) -> void:
	if not Net.is_host():
		return
	var p := Game.world.players.get_player(Net.sender())
	if p == null or not _beside(p, npc):
		return
	var k := key.split(":")
	var valid := false
	for o: Array in options(npc):
		valid = valid or o[0] == key
	if not valid:
		return
	if k[1] == "offer":
		var st := state()
		st[k[0]] = 0
		Game.world.set_flag("quests", st)
		_begun.rpc(QuestData.ALL[k[0]].title, QuestData.ALL[k[0]].has("story"))
		_pending = QuestData.ALL[k[0]].get("do", "")
		_pend_t = 6.0
	else:
		_advance(k[0], QuestData.ALL[k[0]].stages[int(k[1])].ways[int(k[2])], p.peer)


@rpc("authority", "call_local", "reliable")
func _begun(t: String, story: bool) -> void:
	Game.world.hud.title_card(t, "The story" if story else "New errand")


static func tracker() -> String:
	var a := []
	# The story always comes first; everything else is yours to pick up or ignore.
	var g := Story.goal()
	if not g.is_empty():
		a.append("%s\n%s" % [String(g[0]).to_upper(), g[1]])
	for q: String in state():
		var s: Variant = stage(q)
		if s is int and not QuestData.ALL[q].has("story"):
			a.append("%s\n%s" % [QuestData.ALL[q].title.to_upper(), QuestData.ALL[q].stages[s].hint])
	return "\n\n".join(a.slice(0, 3))


# --- The main mystery ------------------------------------------------------------------------------

## Host, every morning: a sliver off the top of every landmark, into the thief's jar. Stops when the mystery is settled.
func _trim() -> void:
	if Game.flags.get("ending", "") in ["restore", "floor"]:
		return
	for c: Vector2i in CityGen.LANDMARKS:
		if CityGen.LANDMARKS[c] == "station":
			continue
		for g: Dictionary in Game.world.city.gen.chunks[c]:
			if g.kind == CityGen.LANDMARKS[c]:
				_retouch(g.id, maxi(int(g.gen * 0.85), int(Game.world.props.spec(g.id).size) - int(g.gen * 0.003)), g.kind == "bank")


## Host: quietly set the size of a building standing in the world, paid from or into the jar.
func _retouch(id: int, to: int, note := false) -> void:
	var pr := Game.world.props
	var now := pr.spec(id)
	if now.slot != Props.WORLD or pr._busy.has(id) or to == now.size or (now.size < now.gen * 0.85 and to < now.size):
		return
	var sp := pr.wake(id).duplicate()
	if note:
		Game.world.set_flag("trimmed", maxi(0, int(sp.gen) - to))
	pr.vault += int(sp.size) - to
	sp.xf.origin.y += sp.dims.y * 0.5 * (to - int(sp.size)) / float(sp.base)
	sp.size = to
	sp["_move"] = true
	pr.put(sp)


func _ending(e: String) -> void:
	Game.world.set_flag("ending", e)
	if e in ["restore", "floor"]:
		for c: Vector2i in CityGen.LANDMARKS:
			for g: Dictionary in Game.world.city.gen.chunks[c]:
				if g.kind == CityGen.LANDMARKS[c] and Game.world.props.spec(g.id).size < g.gen and Game.world.props.spec(g.id).size >= g.gen * 0.85:
					_retouch(g.id, g.gen)
	Game.world.story.let_him_down()
	_credits.rpc(e)


@rpc("authority", "call_local", "reliable")
func _credits(e: String) -> void:
	await get_tree().create_timer(5.0).timeout
	Game.world.hud.title_card({"restore": "FULL HEIGHT", "floor": "SOLID GROUND", "agree": "BY CONSENT"}[e], {
		"restore": "The shelf creaks. Everybody hears it. Everybody goes to work.",
		"floor": "Nothing creaks any more. Somewhere above, a very large lamp clicks off.",
		"agree": "Two millimetres a week, with a notice on the door. The city goes on."}[e])
	Sfx.click("bell", 0, 0.5)


# --- Morning news --------------------------------------------------------------------------------

func _process(d: float) -> void:
	if _pending != "" and Net.is_host():
		_pend_t -= d
		if _pend_t <= 0.0 and Game.world.shows.cur == null:
			Game.world.shows.start(_pending)
			_pending = ""
	if Net.is_host() and Game.world.started and Game.day() > _news_day and Game.hour() >= 7.0:
		_news_day = Game.day()
		_trim()
		var items := compose()
		Game.world.set_flag("headline", items[0][0])
		_paper.rpc(items)


## Headlines come only from things that really happened since yesterday morning.
func compose() -> Array:
	var out := []
	var seen := {}
	for i in range(Events.log.size() - 1, -1, -1):
		var e: Dictionary = Events.log[i]
		if Game.time - e.t > Game.DAY:
			break
		var who := Net.name_of(e.get("peer", 0)).to_upper()
		var line := ""
		match e.type:
			"feat": line = "%s %s" % [who, String(e.how).to_upper()]
			"pocket": if e.base > 4000: line = "%s MISSING; %s SEEN WITH BULGING POCKET" % [String(e.title).to_upper(), who]
			"give": if e.to > 8000: line = "%s NOW %s. COUNCIL 'AWARE'" % [String(e.title).to_upper(), Game.size_text(e.to).to_upper()]
			"kick_car": line = "%s REARRANGES PARKING" % who
			"show_end": if e.show in Shows.SPECTACLES: line = {"cat": "GIANT CAT", "flood": "FLOOD", "toys": "ROBOT PLAYTIME", "suitcase": "STOLEN NEIGHBOURHOOD", "storm": "SIZE STORM", "hand": "HAND FROM SKY", "moon": "LOW MOON", "gnomes": "GNOME UNREST", "dominoes": "DOMINO", "founder": "WALKING FOUNDER"}[e.show] + (" RESOLVED BY RESIDENTS" if e.won else " SIMPLY STOPS")
			"explored": line = "%s RETURNS FROM %s 'TALLER ON THE INSIDE'" % [who, String(e.title).to_upper()]
			"record": line = "%s SETS %s RECORD" % [who, String(e.title).to_upper()]
			"moon_off": line = "%s SWITCHES OFF MOON. TIDE 'CONFUSED'" % who
			"high_five": line = "%s HIGH-FIVES THE SKY" % who
			"hat": line = "%s FOUND WEARING %s" % [who, String(e.title).to_upper()]
			"float": line = "%s NOW AIRBORNE. OWNER INFORMED" % String(e.title).to_upper()
			"party": line = "UNLICENSED DANCING NEAR %s" % who
			"throw_friend": line = "%s THROWS FRIEND. FRIEND 'FINE WITH IT'" % who
			"kit": line = "%s SEEN DRIVING A %s" % [who, String(e.title).to_upper()]
			"grow": if e.to > 10000: line = "%s BRIEFLY TALLEST RESIDENT" % who
		if line == "" or seen.has(e.type):
			continue
		seen[e.type] = true
		var wit := ""
		if e.has("witness"):
			wit = "%s, who was there: \"%s\"" % [Cast.ALL[e.witness].name, ["I did not look up. I never look up.", "It was over quickly, or it was very large. One of those.", "I have been asked to say it was fine."][i % 3]]
		out.append([line, wit])
		if out.size() >= 3:
			break
	var ending: String = Game.flags.get("ending", "")
	if ending == "" and Game.flags.has("trimmed") and out.size() < 3:
		out.append(["BANK %s SHORTER THAN LAST WEEK. RULER ALSO SHORTER" % Game.size_text(Game.flags.trimmed).to_upper(), "Ivo Lathe, clock keeper: \"I did say.\""])
	if out.is_empty():
		out.append(["NOTHING HAPPENED YESTERDAY. RESIDENTS SUSPICIOUS", ""])
	return out


@rpc("authority", "call_local", "reliable")
func _paper(items: Array) -> void:
	Game.world.hud.paper(items)
