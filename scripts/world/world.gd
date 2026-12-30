class_name World
extends Node3D
## Root of a running session. Owns the subsystems and answers questions about the environment.

@onready var props: Props = $Props
@onready var city: CityStream = $City
@onready var players: Players = $Players
@onready var fx: Fx = $Fx
@onready var sky: SkyDome = $Sky
var traffic: Traffic
var interiors: Interiors
var hud: Hud
var residents: Residents
var quests: Quests
var gadgets: Gadgets
var shows: Shows
var bag: Bag
var pause: PauseMenu
var opening: Opening
var collect: Collect
var skylife: SkyLife
var button: BigButton
var ducklings: Ducklings
var story: Story
var folk: Folk
var sizer: Sizer
var started := false
var flood := -100.0            ## Water level in the streets; spectacles raise it.
var autosave := 60.0
var grav := 1.0:               ## Low when the moon is close.
	set(v):
		if not is_equal_approx(v, grav):
			grav = v
			PhysicsServer3D.area_set_param(get_world_3d().space, PhysicsServer3D.AREA_PARAM_GRAVITY, 9.8 * v)
var _carry := {}               ## prop id -> visual


func _enter_tree() -> void:
	Game.world = self


func _ready() -> void:
	interiors = Interiors.new()
	interiors.name = "Interiors"
	add_child(interiors)
	traffic = Traffic.new()
	traffic.name = "Traffic"
	add_child(traffic)
	hud = Hud.new()
	hud.name = "Hud"
	add_child(hud)
	residents = Residents.new()
	residents.name = "Residents"
	add_child(residents)
	quests = Quests.new()
	quests.name = "Quests"
	add_child(quests)
	var mis := Mischief.new()
	mis.name = "Mischief"
	add_child(mis)
	pause = PauseMenu.new()
	add_child(pause)
	shows = Shows.new()
	shows.name = "Shows"
	add_child(shows)
	add_child(CamTools.new())
	add_child(StreetLife.new())
	skylife = SkyLife.new()
	skylife.name = "SkyLife"
	add_child(skylife)
	collect = Collect.new()
	collect.name = "Collect"
	add_child(collect)
	button = BigButton.new()
	button.name = "Button"
	add_child(button)
	ducklings = Ducklings.new()
	ducklings.name = "Ducklings"
	add_child(ducklings)
	story = Story.new()
	story.name = "Story"
	add_child(story)
	folk = Folk.new()
	folk.name = "Folk"
	add_child(folk)
	bag = Bag.new()
	add_child(bag)
	gadgets = Gadgets.new()
	gadgets.name = "Gadgets"
	add_child(gadgets)
	if Net.is_host():
		Net.peer_ready.connect(_peer_ready)
		Net.peer_gone.connect(players.host_remove)
	city.ready_all.connect(_city_ready)


func _exit_tree() -> void:
	if Game.world == self:
		Game.world = null


## Builds every small model behind the loading screen, so meeting your first piano never costs a frame.
func _warm() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var t := Time.get_ticks_msec()
	for k: String in PropDefs.K:
		if not PropDefs.is_building(k):
			PropDefs.mesh(k, 0, PropDefs.K[k][1])
		if Time.get_ticks_msec() - t > 25:
			await get_tree().process_frame
			t = Time.get_ticks_msec()


func _city_ready() -> void:
	started = true
	_warm()
	if Net.is_host() and not Game.loaded.is_empty():
		_restore(Game.loaded)
	Net.announce_ready()


func _peer_ready(id: int) -> void:
	if id != 1:
		props.send_all(id)
		sync_to(id)
	var fresh := not players.saved.has(Net.roster[id].token)
	players.host_add(id)
	if fresh and (not Settings.transient or Game.args.has("opening")):
		_opening.rpc_id(id)


func sync_to(id: int) -> void:
	_env.rpc_id(id, flood, Game.flags, sky.force)
	shows.send_to(id)


@rpc("authority", "call_local", "reliable")
func _env(fl: float, flags: Dictionary, weather: String) -> void:
	flood = fl
	Game.flags = flags
	sky.force = weather


func push_env() -> void:
	_env.rpc(flood, Game.flags, sky.force)


func set_flag(k: String, v: Variant = true) -> void:
	Game.flags[k] = v
	push_env()


func spawn_point(i: int) -> Vector3:
	return Vector3(53 + (i % 4) * 1.6, 0.4, 41 + (i / 4) * 1.6)


func local_ready(p: Player) -> void:
	sizer = Sizer.new()
	sizer.player = p
	add_child(sizer)
	hud.attach(p)
	if DisplayServer.get_name() != "headless" and not Settings.transient:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# --- Environment queries -------------------------------------------------------------

func water_y(p: Vector3) -> float:
	if p.y < Zones.DEPTH + 300.0:
		return interiors_water(p)
	if p.z > 1000.0:
		return maxf(CityGen.SEA_Y, flood)
	return flood


func interiors_water(p: Vector3) -> float:
	return interiors.water_at(p)


func current_at(p: Vector3) -> Vector3:
	if p.y < Zones.DEPTH + 300.0:
		return interiors.flow_at(p)
	if flood > 0.2 and p.y > -10.0:
		# The flood runs downhill to the harbour, along the streets.
		var lane := fposmod(p.x, 100.0) < 14.0
		return Vector3(0, 0, 5.0) if lane else Vector3(signf(50.0 - fposmod(p.x - 7.0, 100.0)) * -1.2, 0, 1.0)
	return Vector3.ZERO


## Warm air rises off sunny streets and steam vents; gliders can feel it.
func updraft(p: Vector3) -> float:
	if p.y < -5.0:
		return 0.0
	var cx := fposmod(p.x, 100.0)
	var cz := fposmod(p.z, 100.0)
	return 4.5 * clampf(1.0 - p.y / 90.0, 0.0, 1.0) if cx < 14.0 and cz < 14.0 else 0.0


func zone_entered(z: String) -> void:
	if z != "":
		hud.title_card(Zones.ALL[z].title, Zones.ALL[z].sub)


func carry_visuals(sp: Dictionary) -> void:
	if _carry.has(sp.id):
		_carry[sp.id].queue_free()
		_carry.erase(sp.id)
	if sp.slot != Props.HAND:
		return
	var p := players.get_player(sp.holder)
	if p == null:
		return
	var mi := MeshInstance3D.new()
	if DisplayServer.get_name() != "headless":
		mi.mesh = PropDefs.mesh(sp.kind, sp.v, sp.dims)
		mi.set_instance_shader_parameter("tint", PropDefs.tint_of(sp.kind, sp.v))
	var k := PropDefs.scale_of(sp) / (p.size_mm / 1800.0)
	mi.scale = Vector3.ONE * k
	mi.position = Vector3(0, 0.95 + sp.dims.y * k * 0.3, -0.36 - minf(sp.dims.z, sp.dims.x) * k * 0.5)
	mi.set_meta("carried", true)
	p.fig.add_child(mi)
	_carry[sp.id] = mi


# --- Saving ----------------------------------------------------------------------------

func _process(d: float) -> void:
	if not started or not Net.is_host():
		return
	autosave -= d
	if autosave <= 0.0:
		autosave = 60.0
		save()


func save() -> void:
	if not Net.is_host() or not started:
		return
	for p: Player in players.all():
		players.store(p)
	var d := {"seed": Game.seed_value, "time": Game.time, "flags": Game.flags, "props": props.snapshot(), "players": players.saved}
	Game.write_save(d)


func _restore(d: Dictionary) -> void:
	Game.time = d.time
	Game.flags = d.flags
	players.saved = d.players
	for t: String in players.saved:
		players.saved[t].online = false
	# Anything somebody was holding stays reserved for them.
	for id: int in d.props.over:
		var sp: Dictionary = d.props.over[id]
		if sp.holder > 0:
			sp.holder = -1
			if sp.slot != Props.GADGET:
				sp.slot = Props.POCKET
	props.restore(d.props)
	Game.loaded = {}


# --- Hooks for doors, residents, links and gadgets ------------------------------------

func props_link(from: int, to: int, c: float) -> void:
	req_link.rpc_id(1, from, to, c)


## Pull size straight out of one object and into another.
@rpc("any_peer", "call_local", "reliable")
func req_link(from: int, to: int, c: float) -> void:
	if not Net.is_host():
		return
	var p := players.get_player(Net.sender())
	var a := props.spec(from)
	var b := props.spec(to)
	if p == null or a.is_empty() or b.is_empty() or from == to or a.slot != Props.WORLD or b.slot != Props.WORLD:
		return
	if a.get("locked", false) or b.get("locked", false) or props._busy.has(from) or props._busy.has(to):
		return
	if props.pos_of(from).distance_to(props.pos_of(to)) > p.reach() * 6.0 or props.pos_of(to).distance_to(p.global_position) > p.reach() * 1.6 + b.size / 1000.0:
		p.host_tell("The tether is too long.")
		return
	var spare := int(a.size) - PropDefs.min_mm(a)
	var target := props.fit(b, Props.preview(b, true, clampf(c, 0, 1), spare, 0))
	var moved := target - int(b.size)
	if moved <= 0:
		p.host_tell("Nothing left to pull, or no room to put it.")
		return
	props.commit(from, int(a.size) - moved, props.pos_of(to), p.peer)
	props.commit(to, target, props.pos_of(from), p.peer)


func actor_zapped(id: int, give: bool, c: float) -> void:
	if id >= 600 and id < 700:
		shows.req_zap.rpc_id(1, id, give, c)
	elif Folk.is_folk(id):
		folk.req_zap.rpc_id(1, id, give, c)
	elif id >= Story.MOUSE and id <= Story.SCALE:
		story.req_zap.rpc_id(1, id, give, c)
	else:
		residents.req_zap.rpc_id(1, id, give, c)


func actor_used(id: int) -> void:
	if residents.by_index(id) != "":
		hud.dialogue.open(residents.by_index(id))
		residents.req_met.rpc_id(1, residents.by_index(id))
	elif id >= 600 and id < 700:
		shows.req_use.rpc_id(1, id)
	elif Folk.is_folk(id):
		folk.use(id)
	elif id >= Story.MOUSE and id <= Story.SCALE:
		story.req_use.rpc_id(1, id)
	else:
		interiors.use(id)


func use_gadget(aim: Dictionary) -> void:
	gadgets.use(aim)


func try_door(p: Player) -> bool:
	return interiors.try_door(p, sizer.aim)


func door_hint(p: Player) -> String:
	return interiors.hint(p, sizer.aim)


# --- Opening ---------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _opening() -> void:
	opening = Opening.new()
	add_child(opening)
	opening.begin(Game.me())


## Host: the passenger falls out at their true size. What was taken is in the thief's vault, not gone.
@rpc("any_peer", "call_local", "reliable")
func req_opening_done() -> void:
	if not Net.is_host():
		return
	var p := players.get_player(Net.sender())
	var key: String = Net.roster[Net.sender()].token
	var seen: Dictionary = Game.flags.get("opened", {})
	if p == null or seen.has(key):
		return
	if seen.is_empty():
		var full := PropDefs.base_mm(PropDefs.dims_of("tram"))
		props.vault += full - 470
		props.spawn("tram", Transform3D(Basis(Vector3.UP, 0.4), Vector3(50, 0.4, 36)), 470, {"gen": full})
	seen[key] = true
	set_flag("opened", seen)
	props.vault += p.size_mm - Player.MIN_MM
	p.size_mm = Player.MIN_MM
	p.host_sync()
	p._resize_body()
	p.teleport.rpc(Opening.DROP)
