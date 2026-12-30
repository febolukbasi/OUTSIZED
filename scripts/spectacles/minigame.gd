class_name Minigame
extends Show
## A spectacle people opt into. Keeps score, sizes and vehicles for its players, and gives everything back at the end.

var _size := {}               ## Host: peer -> size before the game.
var _made: Array[int] = []    ## Host: props that exist only for the game.


func team() -> Array:
	return data.get("in", []).map(func(i: int) -> Player: return Game.world.players.get_player(i)).filter(func(p: Player) -> bool: return p != null)


func score(p: Player, n := 1) -> int:
	var s: Dictionary = data.get("score", {})
	s[p.peer] = s.get(p.peer, 0) + n
	data["score"] = s
	boss.push()
	return s[p.peer]


func scores() -> String:
	var a := []
	var s: Dictionary = data.get("score", {})
	for i: int in data.get("in", []):
		a.append("%s %d" % [Net.name_of(i), s.get(i, 0)])
	return ",  ".join(a)


## Host: change a player's size for the game. The thief's jar covers the difference.
func set_size(p: Player, mm: int) -> void:
	if not _size.has(p.peer):
		_size[p.peer] = p.size_mm
	if p.size_mm == mm:
		return
	var before := p.size_mm
	Game.world.props.vault -= mm - before
	p.size_mm = mm
	p._grow_fx.rpc(before, mm, p.global_position + Vector3.UP * p.h(), p.peer)
	p.host_sync()


func make(kind: String, xf: Transform3D, mm: int, extra := {}) -> int:
	var sp := Game.world.props.spawn(kind, xf, mm, {"locked": true}.merged(extra, true))
	_made.append(sp.id)
	return sp.id


func host_end(_won: bool) -> void:
	for p in team():
		if p.ride_id in _made:
			Game.world.players.dismount(p)
	for id in _made:
		if Game.world.props.over.has(id):
			Game.world.props.consume(id)
	for i: int in _size:
		var p := Game.world.players.get_player(i)
		if p:
			set_size(p, _size[i])


func timer_text(s: float) -> String:
	return "%d:%04.1f" % [int(s / 60.0), fmod(s, 60.0)]
