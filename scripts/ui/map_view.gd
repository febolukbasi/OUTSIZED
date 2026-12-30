class_name MapView
extends Control
## The city from above. Click to set a waypoint.

const SPAN := 2400.0
var zoom := 2.4
var centre := Vector2.ZERO
var _drag := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(620, 560)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_contents = true
	if Game.me():
		var c := Game.me().city_pos()
		centre = Vector2(c.x, c.z)


func _process(_d: float) -> void:
	queue_redraw()


func _k() -> float:
	return minf(size.x, size.y) / SPAN * zoom


func at(p: Vector3) -> Vector2:
	return size * 0.5 + (Vector2(p.x, p.z) - centre) * _k()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		# Zoom towards the pointer.
		var hold: Vector2 = (e.position - size * 0.5) / _k() + centre
		zoom = clampf(zoom * (1.2 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.2), 1.0, 9.0)
		centre = hold - (e.position - size * 0.5) / _k()
		centre = centre.clamp(Vector2.ONE * -1200.0, Vector2.ONE * 1200.0)
		accept_event()
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		centre = (centre - e.relative / _k()).clamp(Vector2.ONE * -1200.0, Vector2.ONE * 1200.0)
		_drag += e.relative.length()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_drag = 0.0
	elif e is InputEventMouseButton and not e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _drag < 6.0:
		var v: Vector2 = (e.position - size * 0.5) / _k() + centre
		Game.world.bag.waypoint = Vector3(v.x, 0, v.y)
		Sfx.click()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
		Game.world.bag.waypoint = Vector3.INF


func _t(p: Vector2, s: String, sz := 14, c := Hud.INK) -> void:
	var f := get_theme_default_font()
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	draw_string_outline(f, p - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 6, Color(Hud.EDGE, 0.85))
	draw_string(f, p - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)


static var _tiles := {}


static func _tile(c: Color) -> StyleBoxFlat:
	if not _tiles.has(c):
		_tiles[c] = Ui.box(c, 4)
	return _tiles[c]


func _draw() -> void:
	var k := _k()
	draw_style_box(Ui.box(Color("6fb3c4"), 22), Rect2(at(Vector3(-1200, 0, -1200)), Vector2.ONE * SPAN * k))
	var cols := [Color("a9c0d6"), Color("e8a98a"), Color("9dbcc4"), Color("c3a3da"), Color("b3d69b"), Color("d3c2a0"), Color("ead9a6")]
	for x in range(-CityGen.HALF, CityGen.HALF):
		for y in range(-CityGen.HALF, CityGen.HALF):
			var c := Vector2i(x, y)
			var col: Color = Color("6fb3c4") if CityGen.is_sea(c) else (Color("86c27a") if c in CityGen.PARKS else cols[CityGen.district(c)])
			if not CityGen.is_sea(c):
				draw_style_box(_tile(col), Rect2(at(Vector3(x * 100, 0, y * 100)) + Vector2.ONE, Vector2.ONE * (100 * k - 2.0)))
	var stops := []
	for i in CityGen.DISTRICTS.size():
		var d: Dictionary = CityGen.DISTRICTS[i]
		_t(at(Vector3(d.at.x * 100 + 50, 0, d.at.y * 100 + 50)) - Vector2(0, 16), d.name, 18, Ui.YELLOW)
	for c: Vector2i in CityGen.LANDMARKS:
		var p := at(Vector3(c.x * 100 + 57, 0, c.y * 100 + 50))
		var kind: String = CityGen.LANDMARKS[c]
		if kind == "station":
			stops.append(p)
			draw_circle(p, 4.0, Color(0.95, 0.9, 0.8))
		else:
			var ic := Icons.tex(kind)
			if ic:
				var s: Vector2 = ic.get_size() * ((24.0 + 5.0 * zoom) / maxf(ic.get_size().x, ic.get_size().y))
				draw_texture_rect(ic, Rect2(p - s * 0.5 - Vector2(0, 6), s), false)
			else:
				draw_circle(p, 6.0, Hud.ACCENT)
			if zoom > 1.5:
				_t(p + Vector2(0, 16 + 3 * zoom), PropDefs.K[kind][0], 14)
	draw_polyline(PackedVector2Array(stops + [stops[0]]), Color(0.95, 0.9, 0.8, 0.6), 2.0)
	# People with something to say to you right now.
	for id: String in Cast.ALL:
		if not Quests.options(id).is_empty() and not Game.world.residents.asleep(id):
			var p := at(Game.world.residents.pos(id))
			draw_circle(p, 10.0, Hud.EDGE)
			draw_circle(p, 8.0, Ui.YELLOW)
			draw_string(Ui.title_font(), p + Vector2(-3, 6), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Hud.EDGE)
			if p.distance_to(get_local_mouse_position()) < 12.0:
				_t(p - Vector2(0, 10), Cast.ALL[id].name, 14)
	for p: Player in Game.world.players.all():
		var q := at(p.city_pos())
		var f := Vector2(-sin(p.yaw), -cos(p.yaw))
		var o := f.orthogonal()
		var tint := Color.from_hsv(Net.roster.get(p.peer, {}).get("hue", 0.1), 0.6, 1.0)
		for e: float in [1.35, 1.0]:
			draw_colored_polygon(PackedVector2Array([q + f * 14 * e, q - f * 9 * e + o * 10 * e, q - f * 5 * e, q - f * 9 * e - o * 10 * e]), Hud.EDGE if e > 1.0 else tint)
		if not p.is_local: _t(q - Vector2(0, 10), Net.name_of(p.peer), 13)
	var sh := Game.world.shows.cur
	if sh and sh.target != Vector3.INF:
		draw_arc(at(sh.target), 9.0 + 2.0 * sin(Game.time * 4.0), 0, TAU, 20, Color(1, 0.4, 0.3), 2.5)
	var st := Game.world.story.target()
	if st != Vector3.INF:
		draw_circle(at(st), 9.0 + 1.5 * sin(Game.time * 3.0), Hud.EDGE)
		draw_circle(at(st), 6.5 + 1.5 * sin(Game.time * 3.0), Ui.TEAL.lightened(0.3))
		_t(at(st) - Vector2(0, 14), "Story", 16)
	var w: Vector3 = Game.world.bag.waypoint
	if w != Vector3.INF:
		draw_line(at(w) + Vector2(0, 0), at(w) + Vector2(0, -14), Hud.ACCENT, 2.0)
		draw_circle(at(w) + Vector2(0, -14), 4.0, Hud.ACCENT)
