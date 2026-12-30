class_name Flow
extends Node
## Turns moving about into a game of its own: linked moves build a chain, landing calmly banks it for a few coins.
## Different moves multiply; the same move over and over is worth less each time. Falling over loses the chain.

const POINTS := {"Slide": 40, "Long jump": 70, "Wall kick": 90, "Vault": 60, "Swing": 110, "Swoop": 120, "Bounce": 80, "Slam": 90, "Slam jump": 130, "Flip": 160, "Double flip": 420, "Giant leap": 110, "Ride-along": 100, "Close shave": 150}

var player: Player
var names: Array[String] = []
var score := 0
var mult := 1
var pulse := 0.0
var calm := 0.0
var done := {}              ## Shown for a moment after a chain ends: {text, good, t}
var best := 0
var _surf := 0.0


func add(n: String) -> void:
	var again := names.count(n)
	score += int(POINTS[n] * pow(0.6, again))
	names.append(n)
	var kinds := {}
	for x in names: kinds[x] = true
	mult = kinds.size()
	pulse = 1.0
	calm = 0.0
	if names.size() > 1:
		Sfx.click("trick", -13, 0.9 + 0.07 * minf(names.size(), 12))


func _process(d: float) -> void:
	pulse = maxf(pulse - d * 4.0, 0.0)
	if not done.is_empty():
		done.t -= d
		if done.t <= 0.0: done = {}
	var p := player
	# Standing on a moving bus counts as style.
	if is_instance_valid(p._plat) and p._plat is AnimatableBody3D and p._plat_v.length() > 3.0:
		_surf += d
		if _surf > 2.0:
			_surf = -4.0
			add("Ride-along")
	else:
		_surf = 0.0
	if names.is_empty():
		return
	if p.mode == Player.M.RAG and p.rag_t < 0.2 or p.mode == Player.M.DRIVE or p.zone != "" and p.frozen:
		lose()
	elif p.is_on_floor() and p.mode == Player.M.WALK:
		calm += d
		if calm > 1.1: bank()
	elif p.mode == Player.M.CLIMB:
		calm += d * 0.3
		if calm > 1.1: bank()
	else:
		calm = 0.0


func total() -> int:
	return score * mult


func bank() -> void:
	var t := total()
	if names.size() >= 2:
		done = {"text": "%d" % t, "sub": ["Nice", "Smooth", "Very smooth", "Unreasonable", "The city is taking notes"][clampi(int(log(maxf(t, 100) / 100.0) / log(2.6)), 0, 4)], "good": true, "t": 2.2}
		Sfx.click("sparkle", -12, 1.0 + minf(mult * 0.05, 0.4))
		if t >= 300:
			Game.world.players.req_flow.rpc_id(1, t, names.size())
	best = maxi(best, t)
	_clear()


func lose() -> void:
	if names.size() >= 2 and total() > 200:
		done = {"text": "%d" % total(), "sub": "Dignity lost", "good": false, "t": 1.8}
	_clear()


func _clear() -> void:
	names.clear()
	score = 0
	mult = 1
	calm = 0.0
