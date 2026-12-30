class_name MapView
extends Control
## The city from above. Click to set a waypoint.

const SPAN := 2400.0
var marks: Array = []


func _ready() -> void:
	custom_minimum_size = Vector2(620, 560)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func _process(_d: float) -> void:
	queue_redraw()


func _k() -> float:
	return minf(size.x, size.y) / SPAN


func at(p: Vector3) -> Vector2:
	return size * 0.5 + Vector2(p.x, p.z) * _k()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var v: Vector2 = (e.position - size * 0.5) / _k()
		Game.world.bag.waypoint = Vector3(v.x, 0, v.y)
		Sfx.click()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
		Game.world.bag.waypoint = Vector3.INF


func _t(p: Vector2, s: String, sz := 13, c := Hud.INK) -> void:
	var f := get_theme_default_font()
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	draw_string_outline(f, p - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 4, Color(0, 0, 0, 0.7))
	draw_string(f, p - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)


func _draw() -> void:
	var k := _k()
	var cols := [Color("8aa0b4"), Color("c08a6e"), Color("7f98a0"), Color("9a7fb0"), Color("8db07a"), Color("a89a80"), Color("c2b58c")]
	for x in range(-CityGen.HALF, CityGen.HALF):
		for y in range(-CityGen.HALF, CityGen.HALF):
			var c := Vector2i(x, y)
			var col: Color = Color("4f8fa6") if CityGen.is_sea(c) else (Color("6f9f62") if c in CityGen.PARKS else cols[CityGen.district(c)])
			draw_rect(Rect2(at(Vector3(x * 100, 0, y * 100)), Vector2.ONE * (100 * k - 1.0)), Color(col, 0.75))
	var stops := []
	for i in CityGen.DISTRICTS.size():
		var d: Dictionary = CityGen.DISTRICTS[i]
		_t(at(Vector3(d.at.x * 100 + 50, 0, d.at.y * 100 + 50)) - Vector2(0, 16), d.name, 15)
	for c: Vector2i in CityGen.LANDMARKS:
		var p := at(Vector3(c.x * 100 + 57, 0, c.y * 100 + 50))
		var kind: String = CityGen.LANDMARKS[c]
		if kind == "station":
			stops.append(p)
			draw_circle(p, 4.0, Color(0.95, 0.9, 0.8))
		else:
			draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), Hud.ACCENT)
			_t(p + Vector2(0, 16), PropDefs.K[kind][0], 11)
	draw_polyline(PackedVector2Array(stops + [stops[0]]), Color(0.95, 0.9, 0.8, 0.6), 2.0)
	# People with something to say to you right now.
	for id: String in Cast.ALL:
		if not Quests.options(id).is_empty() and not Game.world.residents.asleep(id):
			var p := at(Game.world.residents.pos(id))
			draw_circle(p, 5.0, Color(0.1, 0.1, 0.1))
			_t(p + Vector2(0, 5), "!", 15, Hud.ACCENT)
			if p.distance_to(get_local_mouse_position()) < 12.0:
				_t(p - Vector2(0, 10), Cast.ALL[id].name, 14)
	for p: Player in Game.world.players.all():
		var q := at(p.city_pos())
		draw_circle(q, 6.0, Color.WHITE if p.is_local else Color(0.6, 0.85, 1))
		var f := Vector2(-sin(p.yaw), -cos(p.yaw))
		draw_line(q, q + f * 13, Color.WHITE, 2.0)
		if not p.is_local: _t(q - Vector2(0, 10), Net.name_of(p.peer), 13)
	var sh := Game.world.shows.cur
	if sh and sh.target != Vector3.INF:
		draw_arc(at(sh.target), 9.0 + 2.0 * sin(Game.time * 4.0), 0, TAU, 20, Color(1, 0.4, 0.3), 2.5)
	var w: Vector3 = Game.world.bag.waypoint
	if w != Vector3.INF:
		draw_line(at(w) + Vector2(0, 0), at(w) + Vector2(0, -14), Hud.ACCENT, 2.0)
		draw_circle(at(w) + Vector2(0, -14), 4.0, Hud.ACCENT)
