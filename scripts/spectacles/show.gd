class_name Show
extends Node3D
## One spectacle. Runs on every peer; `host_tick` runs only on the host, which owns the outcome.

var boss: Shows
var key := ""
var t0 := 0.0
var length := 200.0
var data := {}
var beasts: Array[Beast] = []
var status := ""              ## Shown in everyone's tracker.
var target := Vector3.INF     ## Where the HUD should point.


func age() -> float:
	return Game.time - t0


func begin() -> void: pass
func host_begin() -> void: pass
func tick(_d: float) -> void: pass
func host_tick(_d: float) -> void: pass
func on_use(_i: int, _p: Player) -> void: pass
func on_event(_e: Dictionary) -> void: pass
func on_zap(_b: Beast) -> void: pass
## Host: put the world back. won = the players solved it.
func host_end(_won: bool) -> void: pass
func end() -> void: pass


## Host: make a creature huge. The extra comes out of the thief's stash, so the ledger holds.
func beast(k: String, i: int, title: String, nat: int, mm: int, at: Vector3) -> Beast:
	var b := Beast.new().build(k, 600 + i, title, nat, mm)
	add_child(b)
	b.global_position = at
	b.net_pos = at
	beasts.append(b)
	if Net.is_host():
		Game.world.props.vault -= mm - nat
	return b


## The nearest point on the street grid, so giants walk along roads.
static func road(p: Vector3) -> Vector3:
	var x := roundf((p.x - 7.0) / 100.0) * 100.0 + 7.0
	var z := roundf((p.z - 7.0) / 100.0) * 100.0 + 7.0
	return Vector3(x, 0, p.z) if absf(p.x - x) < absf(p.z - z) else Vector3(p.x, 0, z)


## One step along the streets towards a goal. Returns the new position.
static func street_step(p: Vector3, to: Vector3, step: float) -> Vector3:
	var nx := roundf((p.x - 7.0) / 100.0) * 100.0 + 7.0
	var nz := roundf((p.z - 7.0) / 100.0) * 100.0 + 7.0
	var on_v := absf(p.x - nx) < 0.6        # on a north-south street
	var on_h := absf(p.z - nz) < 0.6
	if not on_v and not on_h:
		return p.move_toward(road(p), step)
	var dx := to.x - p.x
	var dz := to.z - p.z
	if on_v and on_h:
		if absf(dx) > absf(dz): return p + Vector3(signf(dx) * minf(step, absf(dx)), 0, 0)
		return p + Vector3(0, 0, signf(dz) * minf(step, absf(dz)))
	if on_h:
		# Aim for the crossing nearest the goal, unless the goal is on this street.
		var gx := to.x if absf(dz) < 9.0 else roundf((to.x - 7.0) / 100.0) * 100.0 + 7.0
		if absf(gx - p.x) < 0.7 and absf(dz) >= 9.0: gx = nx
		return Vector3(move_toward(p.x, gx, step), p.y, p.z)
	var gz := to.z if absf(dx) < 9.0 else roundf((to.z - 7.0) / 100.0) * 100.0 + 7.0
	if absf(gz - p.z) < 0.7 and absf(dx) >= 9.0: gz = nz
	return Vector3(p.x, p.y, move_toward(p.z, gz, step))


func nearest(at: Vector3) -> Player:
	var best: Player = null
	for p: Player in Game.world.players.all():
		if p.zone == "" and Zones.at(p.global_position) == "" and (best == null or p.global_position.distance_to(at) < best.global_position.distance_to(at)):
			best = p
	return best


## Host: throw people and things around a heavy landing.
func slam(at: Vector3, r: float, power: float) -> void:
	Game.world.props.disturb(AABB(at - Vector3(r, 2, r) * 0.7, Vector3(r * 1.4, 14, r * 1.4)), Vector3.UP * 4.0)
	Game.world.props.shock(at, r, power)
	boss.boom.rpc(at, r * 0.5)
	for p: Player in Game.world.players.all():
		var v := p.global_position - at
		if v.length() < r and p.zone == "":
			p.knock.rpc_id(p.peer, (v.normalized() + Vector3.UP) * power * (1.0 - 0.5 * v.length() / r))
