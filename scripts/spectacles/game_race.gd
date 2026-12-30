class_name GameRace
extends Minigame
## Sofas, wheels, rockets, two laps through live traffic.

const GATES := [Vector3(7, 0, 92), Vector3(54, 0, 107), Vector3(107, 0, 90), Vector3(107, 0, 22), Vector3(58, 0, 7), Vector3(7, 0, 26)]
const LAPS := 2
var gate: MeshInstance3D


func begin() -> void:
	length = 240.0
	if DisplayServer.get_name() != "headless":
		gate = MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 6.4
		t.outer_radius = 7.4
		gate.mesh = t
		gate.material_override = Mats.std(Hud.ACCENT, 0.6, 0.0, 1.2)
		gate.rotation.x = PI / 2
		add_child(gate)


func host_begin() -> void:
	var n := 0
	for p: Player in team():
		set_size(p, Player.NORMAL)
		var at := Vector3(4.4 + (n % 3) * 2.6, 0.6, 34.0 - (n / 3) * 4.0)
		var id := make("sofa", Transform3D(Basis(Vector3.UP, PI), at), 2100, {"mods": ["wheels", "rockets"], "title": "a racing sofa"})
		Game.world.players.mount(p, id)
		n += 1
	data["at"] = {}


func tick(d: float) -> void:
	var g: int = data.get("at", {}).get(Net.me(), 0)
	target = GATES[g % GATES.size()]
	var place := 1
	for k: int in data.get("at", {}):
		if k != Net.me() and data.at[k] > g: place += 1
	status = "Sofa race.  Lap %d of %d.  Gate %d of %d.  %s%s" % [mini(g / GATES.size() + 1, LAPS), LAPS, g % GATES.size() + 1, GATES.size(), timer_text(age()),
		"  Position %d" % place if data.get("in", []).size() > 1 else ""]
	if gate:
		gate.position = target + Vector3.UP * 4.0
		gate.rotation.y = PI / 2 if absf(target.z - 7) < 1 or absf(target.z - 107) < 1 else 0.0
		gate.scale = Vector3.ONE * (1.0 + 0.04 * sin(Game.time * 5.0))
		gate.visible = Net.me() in data.get("in", [])


func host_tick(_d: float) -> void:
	for p: Player in team():
		var g: int = data.at.get(p.peer, 0)
		if p.global_position.distance_to(GATES[g % GATES.size()]) < 12.0:
			g += 1
			data.at[p.peer] = g
			boss.push()
			boss.sound.rpc("ping", p.global_position, 1.0 + 0.05 * g, 30.0)
			if g >= GATES.size() * LAPS:
				boss.record("Sofa race", age(), timer_text(age()), true, p)
				boss.finish(true, "%s wins on a sofa in %s." % [Net.name_of(p.peer), timer_text(age())])
				return
