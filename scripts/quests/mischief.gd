class_name Mischief
extends Node
## Things worth doing once. Nobody asks for them, nothing expires, and the list only shows a nudge until one is done.

## id: [title, nudge, event type, conditions]. Conditions: key = value, or key_min / key_max / key_in.
const ALL := {
	"car": ["Compact Parking", "Put a car in your pocket.", "pocket", {"kind_in": ["car", "taxi", "van"]}],
	"bus": ["Public Transport, Privatised", "Pocket an entire bus.", "pocket", {"kind": "bus"}],
	"house": ["Moving House", "Pocket a building. Any building.", "pocket", {"kind_in": ["building", "bank", "court", "pizzeria", "chapel", "museum", "clock", "station", "lighthouse"]}],
	"lunch": ["Serves Four Hundred", "Grow something edible past ten metres.", "give", {"kind_in": ["hotdog", "donut", "sandwich", "pizza", "cake", "apple", "cheese"], "to_min": 10000}],
	"bigduck": ["Quack, Loudly", "Grow a small rubber duck past eight metres.", "give", {"kind": "duck", "to_min": 8000}],
	"pigeon": ["A Terrible Idea", "Grow a pigeon past three metres.", "give", {"kind": "pigeon", "to_min": 3000}],
	"flat": ["Low Ceiling", "Shrink something that was over twenty metres tall.", "steal", {"from_min": 20000}],
	"giant": ["Clouds at Shoulder Height", "Be taller than forty metres.", "grow", {"to_min": 40000}],
	"ant": ["Mind Your Feet", "Be smaller than eight centimetres.", "shrink", {"to_max": 80}],
	"hi5": ["High Five", "Something will offer you one. From above.", "high_five", {}],
	"moon": ["One Small Step", "Stand on the moon.", "moonwalk", {}],
	"switch": ["Lights Out", "The moon has a cord.", "moon_off", {}],
	"gnome": ["Pickpocketed by Pottery", "Look away from the wrong gnome.", "gnomed", {}],
	"gnomes": ["Head Count", "Account for all the gnomes.", "show_end", {"show": "gnomes", "won": true}],
	"cat": ["Cat Person", "Bring a very large cat to the sun.", "show_end", {"show": "cat", "won": true}],
	"flood": ["Pull the Plug", "End a flood.", "show_end", {"show": "flood", "won": true}],
	"toys": ["Rules Are Rules", "Win a playground game against robots.", "show_end", {"show": "toys", "won": true}],
	"case": ["Checked Luggage", "Put a neighbourhood back.", "show_end", {"show": "suitcase", "won": true}],
	"hand": ["Ticklish", "Make a hand let go of everything.", "show_end", {"show": "hand", "won": true}],
	"out": ["You Moved", "Be caught by a robot, fairly.", "caught", {}],
	"slam": ["Seismic Event", "Slam the ground from very high up.", "slammed", {"drop_min": 8.0}],
	"hop": ["Everybody Up", "Make eight things hop with one slam.", "slammed", {"n_min": 8}],
	"flow": ["Look, No Plan", "Bank a chain worth 1,000.", "flow", {"score_min": 1000}],
	"flow2": ["Unreasonable Grace", "Bank a chain worth 5,000.", "flow", {"score_min": 5000}],
	"fly": ["Up, Up and a Way Out", "Tie balloons to something with a front door.", "float", {"kind_in": ["pizzeria", "building", "bank", "court", "chapel", "museum", "station", "clock", "lighthouse"]}],
	"sofa": ["Seating, Self-Propelled", "Drive a sofa.", "ride", {"kind": "sofa"}],
	"tub": ["Bath Rocket", "Bolt rockets to a bathtub.", "kit", {"kind": "bathtub", "mod": "rockets"}],
	"walkpiano": ["Moving Performance", "Give a piano legs.", "kit", {"kind": "piano", "mod": "legs"}],
	"bird": ["Unlicensed Pilot", "Ride a pigeon.", "ride", {"kind": "pigeon"}],
	"plane": ["Folded Class", "Ride a paper plane.", "ride", {"kind": "paperplane"}],
	"vac": ["Clean Getaway", "Ride a robot vacuum.", "ride", {"kind": "vacuum"}],
	"whale": ["Do Not Mention It", "Stand on the whale. Nobody will bring it up.", "perch", {"what": "whale"}],
	"ship": ["Above the Fold", "Stand on the airship.", "perch", {"what": "ship"}],
	"basket": ["Free Upgrade", "Sit in somebody's balloon.", "perch", {"what": "balloon"}],
	"kick": ["Rearranged Parking", "Kick a car out of the way while enormous.", "kick_car", {}],
	"party": ["Compulsory Fun", "Make a street dance.", "party", {}],
	"founder": ["Pressure Release", "Let the size out of somebody important.", "show_end", {"show": "founder", "won": true}],
	"lucky": ["Hat Resident", "Open the valve with the best view in the city.", "valve", {"n_min": 3}],
	"tiles": ["One Thing Leads to Another", "Fix eighteen dominoes. Then don't.", "show_end", {"show": "dominoes", "won": true}],
	"ball": ["Roll With It", "Make a sticky ball bigger than five metres.", "sticky", {"size_min": 5000}],
	"ball2": ["Everything, Please", "Make a sticky ball bigger than twenty metres.", "sticky", {"size_min": 20000}],
	"duckling": ["Something Is Following You", "Listen for worried squeaking near benches and trees.", "ducklings", {"n_min": 1}],
	"ducklings": ["All Twelve", "Bring every duckling home to the paddling pool.", "ducklings", {"n_min": 12}],
	"button": ["Asked Nicely", "There is a sign on the plaza. Ignore it.", "button", {}],
	"button2": ["Cannot Be Trusted", "Ignore it nine times.", "button", {"n_min": 9}],
	"ace": ["Hole in One", "One swing, one marble, one cup.", "golf", {"strokes_max": 1}],
	"throw": ["That's What Friends Are For", "Throw one.", "throw_friend", {}],
	"zoned": ["Taller on the Inside", "Explore any tiny world completely.", "explored", {}],
	"hatter": ["Hat Trick", "Find three hats.", "hats", {"n_min": 3}],
	"hatter2": ["Head of Everything", "Find twelve hats.", "hats", {"n_min": 12}],
}

var _look := 0.0


static func done() -> Dictionary:
	return Game.flags.get("mischief", {})


func _ready() -> void:
	if Net.is_host():
		Events.happened.connect(_on)


static func fits(want: Dictionary, e: Dictionary) -> bool:
	for k: String in want:
		var w: Variant = want[k]
		if k.ends_with("_min"):
			if float(e.get(k.trim_suffix("_min"), -INF)) < float(w): return false
		elif k.ends_with("_max"):
			if float(e.get(k.trim_suffix("_max"), INF)) > float(w): return false
		elif k.ends_with("_in"):
			if not e.get(k.trim_suffix("_in"), "") in w: return false
		elif e.get(k) != w:
			return false
	return true


func _on(e: Dictionary) -> void:
	if e.type == "hat":
		_on({"type": "hats", "n": Collect.found().size(), "peer": e.peer})
	for id: String in ALL:
		if ALL[id][2] == e.type and not done().has(id) and fits(ALL[id][3], e):
			_tick(id, e)


func _tick(id: String, e: Dictionary) -> void:
	var dn := done()
	dn[id] = Net.name_of(e.peer) if e.get("peer", 0) else "Everybody"
	Game.world.set_flag("mischief", dn)
	for p: Player in Game.world.players.all():
		if p.peer == e.get("peer", 0) or e.get("peer", 0) == 0:
			p.coins += 15
			p.host_sync()
	_show.rpc(id, dn[id], dn.size())


@rpc("authority", "call_local", "reliable")
func _show(id: String, who: String, n: int) -> void:
	Events.say("Mischief %d of %d: %s  (%s)" % [n, ALL.size(), ALL[id][0], who], Ui.YELLOW)
	Sfx.click("fanfare", -13)


## Host: notice who is standing on something that flies.
func _process(d: float) -> void:
	_look -= d
	if _look > 0.0 or not Net.is_host() or not Game.world.started:
		return
	_look = 0.7
	var s := Game.world.skylife
	for p: Player in Game.world.players.all():
		var at := p.global_position
		if at.y < 40.0:
			continue
		var on := ""
		var l := s.whale.global_transform.affine_inverse() * at
		if absf(l.x) < 5.0 and absf(l.z) < 13.0 and l.y > 2.0 and l.y < 5.5: on = "whale"
		l = s.ship.global_transform.affine_inverse() * at
		if absf(l.x) < 5.0 and absf(l.z) < 17.0 and (l.y > 3.0 and l.y < 6.0 or l.y < -7.0 and l.y > -8.6): on = "ship"
		for b in s.balloons:
			l = b.global_transform.affine_inverse() * at
			if absf(l.x) < 1.6 and absf(l.z) < 1.6 and l.y > -0.3 and l.y < 1.5: on = "balloon"
		if on != "" and p.get_meta("perch", "") != on:
			Events.emit_event("perch", {"peer": p.peer, "what": on, "title": on, "pos": at})
		p.set_meta("perch", on)


static func page(bag: Bag) -> void:
	var v := bag._page("Mischief")
	var dn := done()
	bag._bar(v, "Done", dn.size(), ALL.size())
	for pass_: int in [0, 1]:
		for id: String in ALL:
			if dn.has(id) != (pass_ == 0):
				continue
			var c := Ui.card("Note")
			var cv := Ui.col(0)
			c.add_child(cv)
			if pass_ == 0:
				bag._text(cv, ALL[id][0] + "   ✓", 20, Ui.TEAL)
				bag._text(cv, "%s  (%s)" % [ALL[id][1], dn[id]], 16, Ui.SOFT)
			else:
				bag._text(cv, ALL[id][1], 18)
			v.add_child(c)
