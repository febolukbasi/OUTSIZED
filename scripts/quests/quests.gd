class_name Quests
extends Node
## Host-run quest logic on top of QuestData, plus the morning news. State lives in Game.flags, so it saves and replicates.

var _news_day := 0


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
					_advance(q, w, e.get("peer", 1))
					break


func _advance(q: String, w: Dictionary, peer: int) -> void:
	var st := state()
	st[q] = w.next
	Game.world.set_flag("quests", st)
	if w.has("how"):
		Events.emit_event("feat", {"peer": peer, "how": w.how, "quest": q})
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
		if s == null and QuestData.ALL[q].giver == npc:
			out.append([q + ":offer", "What do you need?"])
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
		_begun.rpc(QuestData.ALL[k[0]].title)
	else:
		_advance(k[0], QuestData.ALL[k[0]].stages[int(k[1])].ways[int(k[2])], p.peer)


@rpc("authority", "call_local", "reliable")
func _begun(t: String) -> void:
	Game.world.hud.title_card(t, "New errand")


static func tracker() -> String:
	var a := []
	for q: String in state():
		var s: Variant = stage(q)
		if s is int:
			a.append("%s\n%s" % [QuestData.ALL[q].title.to_upper(), QuestData.ALL[q].stages[s].hint])
	return "\n\n".join(a.slice(0, 3))


# --- Morning news --------------------------------------------------------------------------------

func _process(_d: float) -> void:
	if Net.is_host() and Game.world.started and Game.day() > _news_day and Game.hour() >= 7.0:
		_news_day = Game.day()
		_paper.rpc(compose())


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
	if out.is_empty():
		out.append(["NOTHING HAPPENED YESTERDAY. RESIDENTS SUSPICIOUS", ""])
	return out


@rpc("authority", "call_local", "reliable")
func _paper(items: Array) -> void:
	Game.world.hud.paper(items)
