extends Node
## Renders named views with whatever Vulkan driver is present. Slow on a CPU driver, but it is the real renderer.
var r: Node
var cam: Camera3D
var dir_ := "res://screenshots/"


func _ready() -> void:
	r = get_parent()
	Settings.data.quality = int(Game.args.get("quality", "1"))
	Settings.data.vsync = false
	Settings.apply()
	if Game.args.shot == "menu":
		var m := Menu.new()
		get_parent().get_parent().add_child(m)
		await settle(4)
		for i in 40: m.scene._process(0.1)
		await snap("menu", 6)
		m._friend()
		await snap("menu2", 3)
		m.add_child(SettingsPanel.new())
		await settle(8)
		await snap("menu3", 3)
		get_tree().quit()
		return
	# Nothing is drawn while the city loads or streams; loading does not depend on the GPU.
	RenderingServer.render_loop_enabled = false
	Net.solo()
	await r.loading(func() -> bool: return Game.me() != null and Game.world.city.is_loaded_at(Vector3(57, 0, 57)), 90)
	print("loaded at ", Time.get_ticks_msec(), " ms")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_ + "tmp"))
	for s: String in String(Game.args.shot).split(","):
		await call("shot_" + s)
		await snap(s)
	get_tree().quit()


func snap(n: String, wait := 9) -> void:
	RenderingServer.render_loop_enabled = true
	if Game.args.has("clean") and Game.world and Game.world.hud: Game.world.hud._card_t = 0.0
	for i in wait:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(dir_ + ("tmp/" if not Game.args.has("keep") else "") + n + ".png")
	RenderingServer.render_loop_enabled = false
	print("shot ", n, " at ", Time.get_ticks_msec(), " fps ", Engine.get_frames_per_second(), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


func hour(h: float, day := 3) -> void:
	Game.world.quests._news_day = day + 1
	Game.world.hud.news.visible = false
	Game.time = (day + h / 24.0) * Game.DAY


func weather(w: String, wet := 0.0) -> void:
	var s := Game.world.sky
	s.force = w
	s.rainy = {"clear": 0.0, "haze": 0.0, "rain": 0.75, "storm": 1.0}[w]
	s.stormy = {"clear": 0.0, "haze": 0.0, "rain": 0.35, "storm": 1.0}[w]
	s.haze = 1.0 if w == "haze" else 0.0
	s.wet = wet


## Free camera.
func eye(from: Vector3, to: Vector3, fov := 65.0) -> void:
	if cam == null:
		cam = Camera3D.new()
		add_child(cam)
	cam.far = 4000
	cam.near = 0.03
	cam.fov = fov
	cam.look_at_from_position(from, to)
	cam.make_current()


func own_cam(yaw: float, pitch: float) -> void:
	Game.me().yaw = yaw
	Game.me().pitch = pitch
	Game.me().cam.cam.make_current()


func settle(n := 30) -> void:
	for i in n:
		await get_tree().process_frame


func loaded_near(p: Vector3) -> void:
	await r.loading(func() -> bool: return Game.world.city.pending.is_empty() and Game.world.city.is_loaded_at(p), 60)


func size_player(mm: int) -> void:
	var p := Game.me()
	Game.world.props.vault -= mm - p.size_mm
	p.size_mm = mm
	p._resize_body()
	p.shown_h = p.h()
	p.cam.snap()
	p.host_sync()


func shot_plaza() -> void:
	hour(18.5)
	weather("clear")
	Game.me().teleport(Vector3(50, 0.3, 38))
	await settle(20)
	await loaded_near(Vector3(57, 0, 57))
	own_cam(PI + 0.25, -0.05)


func shot_street() -> void:
	hour(18.8)
	weather("clear")
	await settle(10)
	await loaded_near(Vector3(57, 0, 57))
	eye(Vector3(9, 2.0, 140), Vector3(6, 9, 20))


func shot_rain() -> void:
	hour(21.0)
	weather("rain", 1.0)
	Game.me().teleport(Vector3(607, 0.3, -650))
	await settle(20)
	await loaded_near(Vector3(607, 0, -650))
	eye(Vector3(606, 1.7, -630), Vector3(608, 7, -720))


func shot_aerial() -> void:
	hour(18.4)
	weather("clear")
	await settle(10)
	eye(Vector3(-330, 190, 330), Vector3(60, 20, 20))


func shot_tiny() -> void:
	hour(10.0)
	weather("clear")
	size_player(60)
	Game.me().teleport(Vector3(26.3, 0.93, 84.25))
	await settle(20)
	own_cam(-0.6, -0.12)


func shot_giant() -> void:
	hour(18.3)
	weather("clear")
	Game.me().teleport(Vector3(7, 0.3, 150))
	size_player(34000)
	await settle(20)
	await loaded_near(Vector3(7, 0, 150))
	own_cam(0.15, -0.18)


func shot_faces() -> void:
	hour(12.0)
	weather("clear")
	Game.me().teleport(Vector3(60, 0.3, 30))
	for i in 5:
		var f := Figure.new()
		f.build(Figure.look_from(i + 3))
		add_child(f)
		f.position = Vector3(47 + i * 1.1, 0.15, 41)
		f.rotation.y = sin(i * 2.0) * 0.4
		for q in 12 + i * 3: f.animate(0.05, 1.8 if i % 2 else 0.0, "walk", i * 1.0)
	var pg := Critters.Pigeon.new().build(3, "mafia")
	add_child(pg)
	pg.position = Vector3(52.4, 0.15, 40.6)
	pg.animate(0.01, false, 0.0)
	await settle(10)
	await loaded_near(Vector3(57, 0, 57))
	eye(Vector3(49.6, 1.5, 36.6), Vector3(49.7, 1.1, 42), 60)


## Steps the opening by hand to a given second, because software rendering is far slower than real time.
func _opening_at(sec: float) -> void:
	hour(18.5)
	weather("clear")
	var o := Opening.new()
	Game.world.add_child(o)
	Game.world.opening = o
	o.begin(Game.me())
	o.set_process(false)
	while o.t < sec:
		o._process(0.05)
	await settle(8)


func shot_open_tram() -> void:
	await _opening_at(5.9)


func shot_open_fly() -> void:
	await _opening_at(12.0)


func shot_open_truth() -> void:
	await _opening_at(18.6)


func shot_talk() -> void:
	hour(10.0)
	weather("clear")
	var at := Game.world.residents.pos("bex")
	Game.me().teleport(at + Vector3(1.4, 0.2, 1.6))
	await settle(6)
	Game.world.hud.dialogue.open("bex")
	eye(at + Vector3(1.0, 1.7, 2.6), at + Vector3(0, 1.2, 0), 60)
	await settle(4)


## Args: --shot=zone --zones=fridge,carpet  renders tiny worlds into one contact sheet each.
func shot_zone() -> void:
	var at := {"fridge": [Vector3(-40, 30, 50), Vector3(6, 22, -10)], "carpet": [Vector3(8, 7, 70), Vector3(-14, 7, 20)], "arcade": [Vector3(30, 14, 52), Vector3(-4, 26, -4)],
		"piano": [Vector3(-66, 16, 27), Vector3(0, 8, -2)], "vending": [Vector3(24, 74, 24), Vector3(-6, 70, -14)], "pipe": [Vector3(-6, 12, 90), Vector3(3, 6, 20)],
		"cake": [Vector3(24, 12, 28), Vector3(-6, 4, -12)], "suitcase": [Vector3(14, 16, 52), Vector3(-6, 10, -10)], "lock": [Vector3(-64, 22, 10), Vector3(10, 24, -2)],
		"shoebox": [Vector3(30, 18, 26), Vector3(-8, 6, -8)], "shelf": [Vector3(60, 34, 110), Vector3(-10, 14, 0)], "shelf2": [Vector3(-40, 60, -90), Vector3(-30, 10, 200)]}
	var w := Game.world
	size_player(60)
	for zz: String in String(Game.args.zones).split(","):
		var z := zz.trim_suffix("2")
		if z == "shelf":
			size_player(36000)
		w.interiors.send(Game.me(), z)
		await settle(12)
		var o: Vector3 = Zones.ALL[z].at
		eye(o + at[zz][0], o + at[zz][1], 68)
		await settle(3)
		await snap("z_" + zz, 5)


func shot_bag() -> void:
	hour(17.0)
	weather("clear")
	var p := Game.me()
	p.coins = 60
	Gadgets.grant(p, "trombone")
	Gadgets.grant(p, "shoes")
	Game.world.bag.open("bag")
	await settle(4)
	RenderingServer.render_loop_enabled = true
	await settle(90)
	await snap("bag1")
	Game.flags["hats"] = {"wizard": true, "cone": true, "crown": true, "city": true, "duck": true, "teapot": true}
	Settings.data.wear = {"hat": "wizard", "face": "tache"}
	Net.dress()
	RenderingServer.render_loop_enabled = true
	Game.world.bag.open("wear")
	await settle(40)
	await snap("wear")
	Game.world.bag.open("journal")
	await settle(3)


func shot_sofa() -> void:
	Game.world.bag.close()
	hour(17.5)
	weather("clear")
	var w := Game.world
	var sofa: int = r.find("sofa", Vector3(30, 0, 34))
	Game.me().teleport(w.props.pos_of(sofa) + Vector3(2.2, 0.2, 0))
	await settle(4)
	var sp := w.props.wake(sofa).duplicate()
	sp["mods"] = ["wheels", "wings", "rockets"]
	w.props.put(sp)
	w.players.req_ride.rpc_id(1, sofa)
	await settle(4)
	var p := Game.me()
	p.yaw = -0.6
	p.position = Vector3(52, 14, 70)
	p.set_physics_process(false)
	await settle(4)
	eye(p.position + Vector3(4, 1.8, 4.5), p.position + Vector3(0, 0.6, 0), 60)


func _show(k: String, hr: float) -> Show:
	Game.world.bag.close()
	hour(hr)
	weather("clear")
	if Game.world.shows.cur:
		Game.world.shows.finish(false)
	Game.world.shows.start(k)
	Game.world.set_physics_process(true)
	return Game.world.shows.cur


func shot_cat() -> void:
	var s := _show("cat", 17.6) as ShowCat
	Game.me().teleport(Vector3(107, 0.3, 40))
	s.cat.global_position = Vector3(107, 0, -30)
	s.cat.net_pos = s.cat.global_position
	Game.world.gadgets._dot(Vector3(107, 0, 25), 1)
	await settle(5)
	eye(Vector3(110, 3, 55), Vector3(107, 24, -30), 75)


func shot_flood() -> void:
	var s := _show("flood", 16.0)
	Game.me().teleport(Vector3(20, 3, 30))
	s.t0 -= 60.0
	await settle(8)
	eye(Vector3(24, 9, 30), Vector3(58, 3, 70), 75)


func shot_toys() -> void:
	var s := _show("toys", 11.0) as ShowToys
	Game.me().teleport(Vector3(57, 0.3, 40))
	s.beasts[0].global_position = Vector3(7, 0, -10)
	s.beasts[1].global_position = Vector3(107, 0, 10)
	await settle(5)
	eye(Vector3(57, 5, 75), Vector3(57, 14, 0), 80)


func shot_storm() -> void:
	var s := _show("storm", 19.0) as ShowStorm
	Game.me().teleport(Vector3(40, 0.3, 40))
	await settle(3)
	s.hits = 20
	s._hotdog()
	await settle(8)
	s.bolt(Vector3(57, 25, 84))
	eye(Vector3(35, 6, 40), Vector3(57, 14, 84), 75)


func shot_map() -> void:
	Game.time += 10.0
	hour(12.0)
	Game.world.bag.open("map")
	await settle(4)


func shot_game() -> void:
	hour(15.0)
	weather("clear")
	Game.world.shows.start("race", [1])
	await settle(30)
	Game.me().set_physics_process(false)
	var g := Game.me().global_position
	eye(g + Vector3(5, 3.2, -7), g + Vector3(0, 1.0, 6), 65)


func shot_replay() -> void:
	hour(15.0)
	weather("clear")
	await settle(40)
	for c in Game.world.get_children():
		if c is CamTools:
			for i in 60: c.frames.append(c.frames[-1])
			c.play()
			Game.world.hud.hidden = true
			await settle(2)
			return


func shot_help() -> void:
	hour(15.0)
	weather("clear")
	Game.world.hud.stats_on = true
	Game.world.hud.help_on = true
	await settle(4)


## Where the draw calls and triangles go, per render pass. Counts do not depend on the GPU.
func shot_budget() -> void:
	await shot_plaza()
	RenderingServer.render_loop_enabled = true
	var w := Game.world
	_passes("all")
	await _count()
	_passes("all")
	for g: Array in [["residents", [w.residents]], ["traffic+crowd", [w.traffic]], ["props awake", [w.props]], ["city", [w.city]], ["me", [Game.me()]], ["hud", [w.hud]]]:
		for n: Node in g[1]: n.visible = false
		await _count()
		_passes("without " + g[0])
		for n: Node in g[1]: n.visible = true


func _passes(t: String) -> void:
	var v := get_viewport().get_viewport_rid()
	var out := t.rpad(24)
	for k: Array in [["view", RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE], ["shadow", RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW], ["2d", RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS]]:
		out += "%s: %4d draws %5.0fk tris   " % [k[0], RenderingServer.viewport_get_render_info(v, k[1], RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			RenderingServer.viewport_get_render_info(v, k[1], RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000.0]
	print(out)


func _count() -> void:
	for i in 3:
		await RenderingServer.frame_post_draw


func shot_paper() -> void:
	hour(8.0)
	Game.world.bag.close()
	await settle(4)
	Game.world.hud.paper([["PIP PAINTS THE CLOCK TOWER ORANGE", "Ivo Lathe, who was there: \"I did not look up. I never look up.\""], ["GIANT CAT RESOLVED BY RESIDENTS", ""], ["BANK 12 CM SHORTER THAN LAST WEEK. RULER ALSO SHORTER", "Ivo Lathe, clock keeper: \"I did say.\""]])
	Game.world.hud.title_card("Accountant's Pointy Hat", "New hat. It is in the wardrobe.")
	Events.say("The Sizer is full.")
	RenderingServer.render_loop_enabled = true
	await settle(14)


func shot_hand() -> void:
	hour(17.0)
	var s := _show("hand", 17.0) as ShowHand
	Game.me().teleport(Vector3(52, 0.3, 70))
	await settle(4)
	for i in 4:
		var id := s._pick()
		var sp := Game.world.props.wake(id).duplicate()
		sp.xf = Transform3D(Basis(Vector3.UP, i * 1.3), Vector3(ShowHand.STACK.x, 0.9 + i * 1.62, ShowHand.STACK.z))
		sp["fixed"] = true
		sp["_move"] = true
		Game.world.props.put(sp)
		s.ids.append(id)
	s.top = 7.0
	s.state = "x"
	s.hand.global_position = Vector3(30, 22, 84)
	s.hand.net_pos = s.hand.global_position
	s.hand.mode = "open"
	await settle(8)
	eye(Vector3(66, 3, 62), Vector3(30, 14, 86), 70)


func shot_moon() -> void:
	hour(21.0)
	var s := _show("moon", 21.0) as ShowMoon
	Game.me().teleport(Vector3(57, 0.3, 40))
	s.moon.global_position = ShowMoon.AT
	s.moon.net_pos = ShowMoon.AT
	await settle(6)
	eye(Vector3(24, 14, 6), Vector3(56, 66, 57), 85)


func shot_gnomes() -> void:
	hour(18.6)
	var s := _show("gnomes", 18.6) as ShowGnomes
	Game.me().teleport(Vector3(50, 0.3, 70))
	for i in 6:
		s.beasts[i].global_position = Vector3(46 + i * 1.7, 0.15, 63 - (i % 3) * 1.3)
		s.beasts[i].yaw = PI
		s.beasts[i].mode = "frozen"
	Game.me().yaw = 0.0
	await settle(6)
	eye(Vector3(50, 1.5, 68), Vector3(50.5, 0.7, 60), 60)


func shot_sky() -> void:
	hour(18.4)
	Game.me().teleport(Vector3(57, 0.3, 40))
	await settle(3)
	var a := Game.world.skylife
	eye(a.ship.global_transform * Vector3(34, -4, 6), a.ship.global_position, 60)
	await settle(3)
	await snap("sky1")
	RenderingServer.render_loop_enabled = true
	eye(a.whale.global_position + a.whale.global_basis * Vector3(26, 6, -26), a.whale.global_position, 60)
	await snap("sky2")
	RenderingServer.render_loop_enabled = true
	eye(a.balloons[0].global_position + Vector3(22, 4, 16), a.balloons[0].global_position + Vector3.UP * 6, 60)


func shot_party() -> void:
	hour(20.6)
	var p := Game.me()
	p.teleport(Vector3(44, 0.3, 32))
	await settle(4)
	Game.world.gadgets._party(Vector3(44, 0.2, 31), 1.8)
	var hut := Game.world.props.spawn("pizzeria", Transform3D(Basis(Vector3.UP, 0.4), Vector3(52, 9, 18)), 4500, {"mods": ["balloon"]})
	Game.world.props.node(hut.id).freeze = true
	await settle(20)
	eye(Vector3(37, 2.2, 41), Vector3(46, 3.0, 28), 68)


func shot_slam() -> void:
	hour(18.0)
	var p := Game.me()
	p.teleport(Vector3(57, 0.3, 66))
	p.yaw = 0.0
	await settle(5)
	p.flow.add("Slide")
	p.flow.add("Wall kick")
	p.flow.add("Flip")
	p.flow.add("Slam")
	p.sq = 0.35
	Game.world.players._slammed(1, p.global_position, 1.8, 5.0)
	own_cam(0.0, -0.1)
	RenderingServer.render_loop_enabled = true
	await settle(3)


func shot_dress() -> void:
	hour(16.5)
	weather("clear")
	await loaded_near(Vector3(57, 0, 57))
	eye(Vector3(57, 60, 118), Vector3(57, 0, 52), 70)
	await settle(3)
	await snap("dress1")
	Game.me().teleport(Vector3(-793, 0.5, -60))
	await loaded_near(Vector3(-793, 0, -60))
	eye(Vector3(-793, 2.2, -8), Vector3(-793, 6, -80), 75)
	await settle(3)
	await snap("dress2")


func shot_dress3() -> void:
	hour(21.0)
	weather("clear")
	Game.me().teleport(Vector3(607, 0.5, -640))
	await loaded_near(Vector3(607, 0, -640))
	eye(Vector3(607, 2.2, -604), Vector3(607, 7, -680), 75)


func shot_dress4() -> void:
	hour(11.0)
	weather("clear")
	var c := CityGen.PARKS[0]
	var at := Vector3(c.x * 100 + 57, 0.5, c.y * 100 + 57)
	Game.me().teleport(at + Vector3(0, 0, 14))
	await loaded_near(at)
	eye(at + Vector3(0, 1.6, 34), at + Vector3(0, 3, 0), 70)


func shot_golf() -> void:
	hour(16.0)
	weather("clear")
	await loaded_near(Vector3(57, 0, 57))
	Game.world.shows.start("golf", [1])
	await settle(8)
	eye(Vector3(24, 3.0, 92), Vector3(60, 3, 52), 65)


func shot_first() -> void:
	hour(18.9)
	weather("clear")
	await loaded_near(Vector3(57, 0, 57))
	Game.world.set_flag("opened", {"x": true})
	Settings.data.tips.erase("regrown")
	size_player(60)
	Game.me().teleport(Vector3(50, 0.4, 33.1))
	await settle(20)
	own_cam(0.0, -0.12)


func shot_founder() -> void:
	var s := _show("founder", 17.8) as ShowFounder
	s.t0 = Game.time - 14.0
	Game.me().teleport(Vector3(57, 0.3, 90))
	await settle(12)
	eye(Vector3(57, 3, 104), s.him.global_position + Vector3.UP * 85, 85)
	await settle(2)
	await snap("founder1")
	eye(Vector3(190, 120, 170), s.him.global_position + Vector3.UP * 80, 70)
	await settle(2)
	await snap("founder2")
	eye(s.him.global_transform * Vector3(-26, 138, -62), s.him.global_position + Vector3.UP * 128, 68)


func shot_button() -> void:
	var b := Game.world.button
	Game.me().teleport(Vector3(68.4, 0.3, 40.8))
	Game.me().yaw = PI + 0.5
	await settle(14)
	eye(Vector3(66.4, 2.2, 38.6), Vector3(70, 1.35, 44), 50)
	await settle(2)
	await snap("button1")
	b._pressed(1, "crash")
	b._joke.t = 5.6
	b._joke.pct = 41
	b._joke.set_process(false)
	await settle(2)
	b._joke.t = 7.9
	await settle(3)
	await snap("button2")
	b._joke.free()
	b._pressed(1, "credits")
	b._joke.set_process(false)
	b._joke.t = 5.0
	await settle(3)
	await snap("button3")
	b._joke.free()
	b.big[1] = Game.time + 40.0
	Game.me().yaw = 0.4
	await settle(4)
	eye(Vector3(66.4, 1.8, 38.0), Vector3(68.4, 1.5, 40.8), 60)


func shot_dominoes() -> void:
	var s := _show("dominoes", 17.2) as ShowDominoes
	Game.me().teleport(Vector3(11, 0.3, 17))
	await settle(12)
	eye(Vector3(13.5, 3.0, 12), Vector3(6, 5.5, 50), 72)
	await settle(2)
	await snap("dominoes1")
	for i in 18: s.beasts[i].size = s.beasts[i].natural
	await settle(4)
	s.data["push"] = Game.time - s.starts[14] - 0.9
	s.set_physics_process(false)
	eye(Vector3(48, 22, 52), Vector3(6, 8, 74), 72)
	await settle(3)


func shot_ball() -> void:
	Game.me().teleport(Vector3(50, 0.5, 72))
	await settle(8)
	hour(16.5)
	weather("clear")
	Game.world.shows.start("ball", [1])
	Game.world.set_physics_process(true)
	var g := Game.world.shows.cur as GameBall
	await settle(3)
	var p := Game.me()
	for i in 46:
		var mm: int = Game.world.props.spec(g.balls[1]).size
		var best := Vector3.INF
		for sp: Dictionary in Game.world.city.gen.chunks[Vector2i(0, 0)]:
			if g._fits(sp, mm) and sp.size > mm * 0.15 and not Game.world.props.over.has(sp.id) and (best == Vector3.INF or sp.xf.origin.distance_to(p.global_position) < best.distance_to(p.global_position)):
				best = sp.xf.origin
		if best == Vector3.INF: break
		p.teleport(Vector3(best.x, 0.3, best.z))
		p.rotation = Vector3.ZERO
		(p.ride_vis.get_child(0) as Node3D).basis = Basis(Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized(), randf() * TAU)
		g._wait = 0.0
		g._gather(p)
		await get_tree().physics_frame
	p.teleport(Vector3(72, 0.2, 50))
	await settle(6)
	print("BALL ", Game.world.props.spec(g.balls[1]).size, " ", g.eaten.size(), " ", p.mode, " ", p.global_position)
	var r: float = Game.world.props.spec(g.balls[1]).size / 1000.0
	eye(p.global_position + Vector3(r * 1.3, r * 0.9, r * 2.0), p.global_position + Vector3.UP * r * 0.65, 65)
	await settle(3)


func shot_ducklings() -> void:
	hour(17.6)
	weather("clear")
	var k := Game.world.ducklings
	Game.me().teleport(Vector3(70, 0.3, 74))
	await settle(14)
	for i in 6: k.follow[i] = 1
	var t := []
	for i in 40: t.append(Vector3(70, 0.15, 74) + Vector3(-0.3 * i, 0, 0.5 * sin(i * 0.3)))
	k.trail[1] = t
	Game.me().yaw = -PI / 2
	await settle(14)
	eye(Vector3(69.4, 0.9, 77.4), Vector3(68.6, 0.75, 74), 60)
	await settle(2)
	await snap("ducklings1")
	k.follow.clear()
	var h := {}
	for i in 12: h[i] = true
	Game.flags["ducklings"] = h
	Game.time = 7000.0 - fmod(7000.0, Ducklings.REST + (Ducklings.walk_length() + 9.6) / Ducklings.PACE) + 30.0
	Game.me().teleport(Vector3(40, 0.3, 76))
	await settle(20)
	var at := Ducklings.walk(fmod(Game.time, Ducklings.REST + (Ducklings.walk_length() + 9.6) / Ducklings.PACE) * Ducklings.PACE - 3.0)
	eye(at + (at - Vector3(57, 0, 57)).normalized() * 6.5 + Vector3.UP * 1.5, at + Vector3.UP * 0.5, 60)


func _tale(done: int, st := 0) -> void:
	hour(17.6)
	weather("clear")
	Game.flags["opened"] = {"x": true}
	Settings.data.tips["regrown"] = true
	var q := {}
	for i in done: q[Story.CHAIN[i]] = "done"
	if st >= 0: q[Story.CHAIN[done]] = st
	Game.flags["quests"] = q


func shot_bernard() -> void:
	_tale(0, -1)
	Game.me().teleport(Vector3(52, 0.3, 45))
	await settle(20)
	await loaded_near(Vector3(57, 0, 57))
	own_cam(-0.3, 0.16)
	await settle(50)


func shot_talk_b() -> void:
	_tale(0, -1)
	Game.me().teleport(Vector3(60, 0.3, 36))
	await settle(20)
	await loaded_near(Vector3(57, 0, 57))
	own_cam(0.0, 0.25)
	await settle(30)
	Game.world.hud.dialogue.open("bernard")
	Game.world.hud.dialogue.choose(0)
	await settle(200)


func shot_mouse() -> void:
	_tale(1)
	Game.flags["story"] = {"mouse": {"a": 0.2, "t": Game.time + 1.0, "mm": 300}}
	Game.me().teleport(Vector3(74, 0.3, 48))
	await settle(20)
	await loaded_near(Vector3(57, 0, 57))
	# As good as standing still: the photographer cannot run either.
	Game.flags.story.mouse = {"a": 0.2, "t": Game.time, "mm": 300}
	var m := Story.mouse_pos(Game.time)
	eye(m + Vector3(0.7, 0.45, 0.9), m + Vector3(0, 0.1, 0))
	Game.time -= 0.0001
	Game.world.process_mode = Node.PROCESS_MODE_DISABLED
	Game.world.story._process(0.5)
	Game.set_process(false)


func shot_shed() -> void:
	_tale(1, 1)
	Game.me().teleport(Vector3(75, 0.3, 54))
	size_player(200)
	await settle(20)
	await loaded_near(Vector3(57, 0, 57))
	eye(Vector3(75.0, 0.9, 55.6), Vector3(76, 0.6, 59), 60)


func shot_scale() -> void:
	_tale(2)
	size_player(3000)
	Game.me().teleport(Vector3(84, 2.2, 35))
	await settle(20)
	await loaded_near(Vector3(57, 0, 57))
	eye(Vector3(77, 3.5, 47), Vector3(80, 2.3, 35), 60)
	await settle(60)


func shot_hut() -> void:
	_tale(3)
	Game.me().teleport(Vector3(43, 0.3, 45))
	await settle(20)
	await loaded_near(Vector3(57, 0, 57))
	eye(Vector3(52, 21, 40), Vector3(40, 27, 62), 65)


func shot_door() -> void:
	_tale(4)
	Game.flags["story"] = {"locks": [1]}
	Game.me().teleport(Vector3(53, 0.3, 86))
	await settle(20)
	await loaded_near(Vector3(57, 0, 57))
	Game.world.story._make("key", Vector3(58.5, 1.0, 88), 900)
	eye(Vector3(52, 3.0, 82), Vector3(56, 4, 95), 65)
	await settle(30)


## A street with people in it, all of whom have noticed.
func _busy(at: Vector3, h := 13.0) -> void:
	Game.flags["opened"] = {"x": true}
	hour(h)
	Game.me().teleport(at)
	await settle(20)
	await loaded_near(at)
	await settle(40)


func _all(pose: int, at: Vector3, kind: String) -> void:
	var f := Game.world.folk
	var n := 0
	for k: Vector3i in f.live:
		if f.live[k].pos.distance_to(Game.me().global_position) < 25.0:
			f.react(k, pose if pose >= 0 else 1 + f.live[k].hh % 5, 60.0, at)
			n += 1
			if n % 3 == 0: f.speak(k, kind)


func shot_folk() -> void:
	await _busy(Vector3(130, 0.3, 17.5))
	eye(Vector3(127, 2.2, 14.6), Vector3(140, 1.0, 17.5), 60)
	await settle(4)
	_all(-1, Vector3(131, 1.5, 15), "grew")
	await _hold()


## Keeps speech up while the slow renderer catches up.
func _hold() -> void:
	await settle(10)
	for b: Dictionary in Bubbles.one.all: b.life = 90.0


func shot_folk_rain() -> void:
	weather("rain", 1.0)
	await _busy(Vector3(130, 0.3, 17.5), 17.0)
	eye(Vector3(127, 2.2, 14.6), Vector3(140, 1.0, 17.5), 60)
	await settle(10)


func shot_folk_big() -> void:
	await _busy(Vector3(130, 0.3, 17.5))
	eye(Vector3(127, 2.2, 13.6), Vector3(140, 2.2, 17.0), 65)
	var f := Game.world.folk
	var n := 0
	for k: Vector3i in f.live:
		var at := f.where(k)
		if at.x > 131 and at.x < 146 and absf(at.z - 17.5) < 4 and n < 4:
			n += 1
			f.set_size(k, [6000, 400, 3600, 900][n - 1])
			f.react(k, [1, 4, 5, 1][n - 1], 60.0, Vector3(129, 1.5, 15))
	await settle(60)
	for k: Vector3i in f.live:
		if Game.flags.folk.has(Folk.id_of(k)): f.speak(k, "am_big" if f.live[k].h > 2.0 else "am_small")
	await _hold()
