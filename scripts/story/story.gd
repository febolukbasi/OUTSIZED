class_name Story
extends Node3D
## The main storyline. Little Bernard sits by the plaza, far too large, and hands out one size puzzle at a time.
## Quests hold the words and the progress; this holds the places, and decides when a puzzle is solved.
## Everything here is built from Game.flags, so late joiners and loaded games see the same thing.

const CHAIN := ["lunch", "post", "weigh", "attic", "locks", "shrinkage"]
const HOST := "bernard"
const FEET := Vector3(60, 0.15, 29)
const MOUTH := Vector3(60, 10.4, 19.5)
const TRUE_MM := 1620            ## What he was on Monday.
const MOUSE := 510
const SHED := 511
const LETTER := 512
const KEY := 513
const DOOR := 514
const SCALE := 515

const LUNCH_MM := 2000
const RING := Vector3(57, 0.15, 57)
const RING_R := 26.0
const MOUSE_MM := 300
const MOUSE_V := 15.0
const SHED_AT := Vector3(76, 0.15, 59)
const SHED_MM := 1600
const SHED_MAX := 9000
const HOLE := 0.15               ## Doorway, as a share of the shed's height.
const READ_MM := 3000
const SCALE_AT := Vector3(80, 0.15, 35)
const PAN := 4.0                 ## From the middle of the scale to each pan.
const JAR_MM := 5000
const SLACK := 200
const HUT_AT := Vector3(40, 24, 62)
const DOOR_AT := Vector3(56, 0.15, 95)
const KEY_MM := 300
## The three locks: key size in mm, and where the keyhole is painted on the door.
const LOCKS := [[3600, Vector3(-1.4, 3.0, 0)], [500, Vector3(1.9, 1.7, 0)], [20, Vector3(1.9, 0.35, 0)]]
const FIT := 0.13                ## A key turns if it is within 13 % of the lock.

var sets := {}                   ## quest -> Node3D
var mouse: Node3D
var shed: Node3D
var beam: Node3D
var pans: Array[AnimatableBody3D] = []
var read_out: Label3D
var leaf: Node3D
var lamps: Array[Node3D] = []
var letter: Node3D
var hung: Node3D                 ## The key on its hook.
var _shed_mm := 0
var _tilt := 0.0
var _hold := 0.0
var _scan := 0.0
var _said := 0.0
var _grace := 0.0
var _busy := false
var _t := 0.0


# --- Where the story is --------------------------------------------------------------------------

## The chapter in hand, or the next one to ask for; "" when the story is over.
static func current() -> String:
	# Games saved before Bernard existed may already be past him.
	if Quests.stage("shrinkage") is int:
		return "shrinkage"
	if str(Quests.stage("shrinkage")) == "done":
		return ""
	for q: String in CHAIN:
		if str(Quests.stage(q)) != "done":
			return q
	return ""


static func waiting() -> bool:
	return current() != "" and Quests.stage(current()) == null


## What the corner of the screen should say: [title, text], or empty.
static func goal() -> Array:
	var q := current()
	if q == "":
		return []
	if waiting():
		return ["The story", "Talk to Little Bernard. He is the big one." if q == "lunch" else "Little Bernard has the next part."]
	var d: Dictionary = QuestData.ALL[q]
	var hint: String = d.stages[Quests.stage(q)].hint
	if q == "locks":
		hint = "%d of 3 open. " % open_locks() + hint
	var who := wanted()
	if who != "" and Game.world.residents.asleep(who):
		hint += " (%s is asleep until half past six.)" % Cast.ALL[who].name
	return [d.title, hint]


## Who you need to talk to next, if anybody.
static func wanted() -> String:
	if waiting():
		return HOST
	if current() == "shrinkage":
		return ["lucia", "null", "", "null", ""][Quests.stage("shrinkage")]
	return ""


## Where the marker on the screen points.
func target() -> Vector3:
	var q := current()
	if q == "":
		return Vector3.INF
	var who := wanted()
	if who == HOST:
		return Vector3(60, 11, 20)
	if who != "":
		return Game.world.residents.pos(who)
	var s: Variant = Quests.stage(q)
	match q:
		"lunch": return FEET
		"post":
			if s == 0: return mouse_pos()
			if s == 2 and find_marked("letter") != 0: return FEET + Vector3(0, 6, 0)
			return SHED_AT
		"weigh": return SCALE_AT + Vector3(0, 3.6, 0)
		"attic": return HUT_AT
		"locks": return DOOR_AT + Vector3(0, 6, 0)
	return Interiors.HATCH


static func data() -> Dictionary:
	return Game.flags.get("story", {})


func _store(k: String, v: Variant) -> void:
	var f := data()
	f[k] = v
	Game.world.set_flag("story", f)


static func open_locks() -> int:
	return (data().get("locks", []) as Array).size()


## The prop that belongs to the story, wherever it has got to. 0 if there is none.
func find_marked(k: String) -> int:
	for id: int in Game.world.props.over:
		if Game.world.props.over[id].get("story", "") == k:
			return id
	return 0


# --- Building ------------------------------------------------------------------------------------

func _ready() -> void:
	for t: Array in [[MOUSE, "mouse", "Clockwork mouse", "Grab"], [SHED, "shed", "Sorting Office", "Look"], [LETTER, "letter", "The letter", "Take"], [KEY, "key", "Brass key", "Take"], [DOOR, "door", "Door with three locks", "Look"], [SCALE, "scale", "Honest scale", "Look"]]:
		Game.world.interiors.things[t[0]] = {"key": "story_" + t[1], "title": t[2], "hint": t[3], "room": null, "pos": Vector3.ZERO, "lines": []}


## A chapter's place stays up until the next chapter begins, so nobody has the floor taken from under them.
static func wants(q: String) -> bool:
	var s: Variant = Quests.stage(q)
	if s == null:
		return false
	if s is int:
		return true
	var i := CHAIN.find(q)
	return Quests.stage(CHAIN[i + 1]) == null


func _sync() -> void:
	for q: String in ["post", "weigh", "attic", "locks"]:
		if wants(q) == sets.has(q):
			continue
		if sets.has(q):
			(sets[q] as Node3D).queue_free()
			sets.erase(q)
			match q:
				"post":
					mouse = null
					shed = null
					letter = null
					_shed_mm = 0
				"weigh":
					beam = null
					pans.clear()
				"attic": hung = null
				"locks":
					leaf = null
					lamps.clear()
		else:
			var n := Node3D.new()
			add_child(n)
			sets[q] = n
			match q:
				"post": _build_post(n)
				"weigh": _build_scale(n)
				"attic": _build_hut(n)
				"locks": _build_door(n)


func _solid(p: Node3D, at: Vector3, s: Vector3, id := 0, moving := false) -> PhysicsBody3D:
	var b: PhysicsBody3D = AnimatableBody3D.new() if moving else StaticBody3D.new()
	if b is AnimatableBody3D:
		(b as AnimatableBody3D).sync_to_physics = false
	b.collision_layer = 8 if moving else 1
	b.collision_mask = 0
	if id:
		b.set_meta("actor", id)
		b.set_meta("title", Game.world.interiors.things[id].title)
	var c := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = s
	c.shape = sh
	b.add_child(c)
	b.position = at
	p.add_child(b)
	return b


func _label(p: Node3D, t: String, at: Vector3, px: float, yaw := 0.0, col := Ui.INK) -> Label3D:
	var l := Label3D.new()
	l.font = Ui.title_font()
	l.font_size = 64
	l.outline_size = 0
	l.pixel_size = px
	l.modulate = col
	l.text = t
	l.position = at
	l.rotation.y = yaw
	p.add_child(l)
	return l


const MAT := Vector2(0.9, 0)
const BRASS := Color("d9a441")
const CREAM := Color("fff1d6")
const TIMBER := Color("9a6a42")


func _build_post(n: Node3D) -> void:
	mouse = Node3D.new()
	n.add_child(mouse)
	var k := MeshKit.new()       # One unit long, nose to the front.
	var fur := Color("8f97a8")
	k.ball(Vector3(0, 0.26, 0.05), Vector3(0.24, 0.25, 0.38), fur, MAT, 18).ball(Vector3(0, 0.24, -0.34), Vector3(0.14, 0.14, 0.17), fur.lightened(0.1), MAT, 14)
	k.ball(Vector3(0, 0.24, -0.51), Vector3.ONE * 0.04, Color("ef7f9b"), MAT, 8)
	for sx: int in [-1, 1]:
		k.ball(Vector3(sx * 0.14, 0.44, -0.2), Vector3(0.11, 0.12, 0.03), Color("ef9fb3"), MAT, 12)
		k.ball(Vector3(sx * 0.07, 0.32, -0.44), Vector3.ONE * 0.05, Color.WHITE, MAT, 10).ball(Vector3(sx * 0.07, 0.32, -0.485), Vector3.ONE * 0.022, Color("2b2030"), MAT, 8)
		k.cyl(Vector3(sx * 0.2, 0.08, 0.12), 0.09, 0.05, BRASS, MAT, 12)
	k.box(Vector3(0, 0.55, 0.08), Vector3(0.34, 0.03, 0.24), CREAM, MAT, 0.01).ball(Vector3(0, 0.57, 0.08), Vector3(0.04, 0.02, 0.04), Color("d9534a"), MAT, 8)
	k.box(Vector3(0.0, 0.3, 0.52), Vector3(0.04, 0.04, 0.24), BRASS, MAT, 0.01).box(Vector3(0, 0.3, 0.66), Vector3(0.26, 0.12, 0.04), BRASS, MAT, 0.02)
	Critters.Pigeon._add(mouse, k)
	var b := _solid(mouse, Vector3(0, 0.3, 0), Vector3(0.7, 0.7, 1.2), MOUSE)
	b.collision_layer = 4
	shed = Node3D.new()
	shed.position = SHED_AT
	n.add_child(shed)
	_shed_mm = 0
	_grace = 2.0


## The Sorting Office at its present size. Its door is a mouse hole; how big a mouse is up to you.
func _raise_shed(mm: int) -> void:
	_shed_mm = mm
	for c in shed.get_children():
		c.queue_free()
	var h := mm / 1000.0
	var w := h * 1.25
	var t := h * 0.05
	var o := h * HOLE
	var wall := h * 0.8
	var side := (w - o) * 0.5
	# The hole faces the statue.
	var parts := [[Vector3(-(o + side) * 0.5, wall * 0.5, -w * 0.5), Vector3(side, wall, t)], [Vector3((o + side) * 0.5, wall * 0.5, -w * 0.5), Vector3(side, wall, t)],
		[Vector3(0, (wall + o * 1.25) * 0.5, -w * 0.5), Vector3(o, wall - o * 1.25, t)], [Vector3(0, wall * 0.5, w * 0.5), Vector3(w, wall, t)],
		[Vector3(-w * 0.5, wall * 0.5, 0), Vector3(t, wall, w + t)], [Vector3(w * 0.5, wall * 0.5, 0), Vector3(t, wall, w + t)], [Vector3(0, wall + t * 0.5, 0), Vector3(w * 1.12, t, w * 1.12)]]
	var k := MeshKit.new()
	for i in parts.size():
		_solid(shed, parts[i][0], parts[i][1], SHED)
		k.box(parts[i][0], parts[i][1], Color("c8503f") if i < 6 else Color("5a6270"), MAT, t * 0.3)
	k.box(Vector3(0, h * 0.9, 0), Vector3(w * 0.8, h * 0.12, w * 0.8), Color("5a6270"), MAT, t * 0.6)
	k.box(Vector3(0, wall * 0.72, -w * 0.5 - t), Vector3(w * 0.72, h * 0.16, t * 0.6), CREAM, MAT, t * 0.2)
	# Inside: pigeonholes nobody has emptied since the mouse was hired, and a night light.
	for i in 6:
		k.box(Vector3(w * 0.42, h * (0.1 + i * 0.1), 0), Vector3(w * 0.12, t * 0.3, w * 0.8), TIMBER, MAT)
		k.box(Vector3(w * 0.4, h * (0.135 + i * 0.1), w * (0.3 - i * 0.11)), Vector3(w * 0.07, h * 0.02, w * 0.1), CREAM if i % 2 else Color("9fd0e0"), MAT)
	k.box(Vector3(0, h * 0.04, w * 0.3), Vector3(w * 0.3, h * 0.08, w * 0.16), TIMBER, MAT, t * 0.2)
	Critters.Pigeon._add(shed, k)
	_label(shed, "SORTING OFFICE", Vector3(0, wall * 0.72, -w * 0.5 - t * 1.4), h * 0.0017, PI)
	var l := OmniLight3D.new()
	l.position = Vector3(0, wall * 0.8, 0)
	l.omni_range = h * 1.1
	l.light_energy = 1.2
	l.light_color = Color(1, 0.85, 0.6)
	shed.add_child(l)
	letter = Node3D.new()
	letter.position = Vector3(0, h * 0.08 + 0.02, w * 0.3)
	shed.add_child(letter)
	k = MeshKit.new()
	k.box(Vector3.ZERO, Vector3(0.09, 0.012, 0.06), CREAM, Vector2(0.9, 1.1), 0.003).ball(Vector3(0, 0.007, 0), Vector3(0.01, 0.004, 0.01), Color("d9534a"), MAT, 8)
	Critters.Pigeon._add(letter, k)
	var b := _solid(letter, Vector3.ZERO, Vector3(0.12, 0.06, 0.1), LETTER)
	b.collision_layer = 4


## True inside the walls, whatever size they are.
func in_shed(p: Vector3) -> bool:
	var h: float = data().get("shed", SHED_MM) / 1000.0
	var l := p - SHED_AT
	return absf(l.x) < h * 0.625 and absf(l.z) < h * 0.625 and l.y > -0.3 and l.y < h * 0.8


func _build_scale(n: Node3D) -> void:
	var k := MeshKit.new()
	k.at(SCALE_AT).box(Vector3(0, 0.15, 0), Vector3(2.4, 0.3, 1.6), TIMBER, MAT, 0.06).cyl(Vector3(0, 1.9, 0), 0.16, 3.4, BRASS, MAT, 16).ball(Vector3(0, 3.7, 0), Vector3.ONE * 0.28, BRASS, MAT, 14)
	k.box(Vector3(0, 4.7, 0), Vector3(3.6, 1.3, 0.14), CREAM, MAT, 0.05).home()
	Critters.Pigeon._add(n, k)
	_solid(n, SCALE_AT + Vector3(0, 1.8, 0), Vector3(0.5, 3.6, 0.5), SCALE)
	_solid(n, SCALE_AT + Vector3(0, 0.15, 0), Vector3(2.4, 0.3, 1.6), SCALE)
	read_out = _label(n, "", SCALE_AT + Vector3(0, 4.7, 0.09), 0.0052)
	var back := _label(n, "", SCALE_AT + Vector3(0, 4.7, -0.09), 0.0052, PI)
	read_out.set_meta("back", back)
	beam = Node3D.new()
	beam.position = SCALE_AT + Vector3(0, 3.5, 0)
	n.add_child(beam)
	k = MeshKit.new()
	k.box(Vector3.ZERO, Vector3(PAN * 2.0 + 0.4, 0.18, 0.18), BRASS, MAT, 0.05)
	Critters.Pigeon._add(beam, k)
	for i in 2:
		var b := _solid(n, SCALE_AT, Vector3(4.2, 0.16, 4.2), SCALE, true) as AnimatableBody3D
		pans.append(b)
		k = MeshKit.new()
		k.cyl(Vector3.ZERO, 2.15, 0.16, BRASS.darkened(0.1), MAT, 28)
		for a in 3:
			var q := Vector3(cos(a * TAU / 3 + PI / 2), 0, sin(a * TAU / 3 + PI / 2)) * 2.0
			k.loft([[q, 0.03, 0.03], [Vector3(0, 2.6, 0), 0.03, 0.03]], TIMBER.darkened(0.3), MAT, 6)
		if i == 0:
			k.cyl(Vector3(0, 0.85, 0), 0.8, 1.5, Color("9fd8dd"), Vector2(0.2, 0.0), 24).cyl(Vector3(0, 1.7, 0), 0.62, 0.24, TIMBER, MAT, 20).box(Vector3(0, 0.85, 0.82), Vector3(0.8, 0.5, 0.05), CREAM, MAT, 0.02)
		Critters.Pigeon._add(b, k)
		if i == 0:
			_label(b, "W. & M.", Vector3(0, 0.85, 0.86), 0.0024)
	_place_pans()


func _build_hut(n: Node3D) -> void:
	var k := MeshKit.new()
	k.at(HUT_AT).box(Vector3(0, -0.2, 0), Vector3(9, 0.4, 9), TIMBER, MAT, 0.08)
	for i in 6: k.box(Vector3(-3.7 + i * 1.48, 0.01, 0), Vector3(0.05, 0.02, 9), TIMBER.darkened(0.3), MAT)
	k.box(Vector3(0, 1.5, 3.2), Vector3(5, 3, 0.2), Color("6aa38a"), MAT, 0.05).box(Vector3(-2.5, 1.5, 1.9), Vector3(0.2, 3, 2.6), Color("6aa38a"), MAT, 0.05).box(Vector3(2.5, 1.5, 1.9), Vector3(0.2, 3, 2.6), Color("6aa38a"), MAT, 0.05)
	k.box(Vector3(0, 3.1, 1.8), Vector3(5.8, 0.24, 3.8), Color("c8503f"), MAT, 0.08).box(Vector3(0, 2.6, 0.55), Vector3(2.6, 0.6, 0.1), CREAM, MAT, 0.03)
	k.box(Vector3(0, 1.75, 3.05), Vector3(0.1, 0.1, 0.25), BRASS, MAT)
	var cols := [Color("d9534a"), Color("ffc94d"), Color("5bb7c9"), Color("7fc08a"), Color("b58ad0"), Color("f27a4b")]
	for i in 9:
		var a := i * TAU / 9
		var c := Vector3(cos(a) * (3.0 + i % 3), 9.0 + (i * 5 % 4) * 1.5, sin(a) * (3.0 + i % 3))
		k.ball(c, Vector3(1.5, 1.8, 1.5), cols[i % 6], Vector2(0.5, 0), 18)
		k.loft([[Vector3(signf(c.x) * 4.3, 0, signf(c.z) * 4.3), 0.025, 0.025], [c - Vector3(0, 1.7, 0), 0.025, 0.025]], CREAM, MAT, 5)
	k.home()
	Critters.Pigeon._add(n, k)
	_solid(n, HUT_AT + Vector3(0, -0.2, 0), Vector3(9, 0.4, 9))
	_solid(n, HUT_AT + Vector3(0, 1.5, 3.2), Vector3(5, 3, 0.2))
	for sx: int in [-1, 1]: _solid(n, HUT_AT + Vector3(sx * 2.5, 1.5, 1.9), Vector3(0.2, 3, 2.6))
	_solid(n, HUT_AT + Vector3(0, 3.1, 1.8), Vector3(5.8, 0.24, 3.8))
	_label(n, "BALLOON 9", HUT_AT + Vector3(0, 2.6, 0.48), 0.005, PI)
	_label(n, "PRIVATE. NOT A KEY STORE.", HUT_AT + Vector3(0, -0.42, 0), 0.009).rotation = Vector3(PI / 2, 0, 0)
	hung = Node3D.new()
	hung.position = HUT_AT + Vector3(0, 1.45, 2.9)
	n.add_child(hung)
	if DisplayServer.get_name() != "headless":
		var mi := MeshInstance3D.new()
		mi.mesh = PropDefs.mesh("key", 0, PropDefs.dims_of("key"))
		mi.scale = Vector3.ONE * 6.0
		hung.add_child(mi)
	var b := _solid(hung, Vector3.ZERO, Vector3(0.8, 0.9, 0.5), KEY)
	b.collision_layer = 4


func _build_door(n: Node3D) -> void:
	var red := Color("4f86c6")
	var k := MeshKit.new()
	k.at(DOOR_AT)
	for sx: int in [-1, 1]: k.box(Vector3(sx * 3.4, 4.2, 0), Vector3(0.8, 8.4, 1.0), CREAM, MAT, 0.12)
	k.box(Vector3(0, 8.7, 0), Vector3(8.4, 1.0, 1.3), CREAM, MAT, 0.15).box(Vector3(0, 0.05, 0), Vector3(8, 0.1, 1.8), CREAM.darkened(0.15), MAT, 0.03)
	# What is behind it: a very thin cupboard and one very heavy ledger.
	k.box(Vector3(0, 4.1, 0.42), Vector3(6, 8.2, 0.12), Color("3c3350"), MAT).box(Vector3(0, 1.6, 0.25), Vector3(4.6, 0.12, 0.4), TIMBER, MAT).box(Vector3(0, 2.6, 0.2), Vector3(2.6, 1.9, 0.3), Color("8d3f3a"), MAT, 0.08)
	k.box(Vector3(0, 2.8, 0.04), Vector3(1.6, 0.5, 0.04), CREAM, MAT, 0.02).home()
	Critters.Pigeon._add(n, k)
	_label(n, "ALL OF IT", DOOR_AT + Vector3(0, 2.8, 0.01), 0.004, PI)
	for sx: int in [-1, 1]: _solid(n, DOOR_AT + Vector3(sx * 3.4, 4.2, 0), Vector3(0.8, 8.4, 1.0), DOOR)
	_solid(n, DOOR_AT + Vector3(0, 8.7, 0), Vector3(8.4, 1.0, 1.3), DOOR)
	_solid(n, DOOR_AT + Vector3(0, 4.1, 0.1), Vector3(6, 8.2, 0.8), DOOR)
	leaf = Node3D.new()
	leaf.position = DOOR_AT + Vector3(3.0, 0.1, -0.32)
	n.add_child(leaf)
	k = MeshKit.new()
	k.at(Vector3(-3.0, 0, 0)).box(Vector3(0, 4.05, 0), Vector3(5.96, 8.1, 0.18), red, MAT, 0.05)
	for q: Vector3 in [Vector3(-1.4, 6.6, -0.1), Vector3(1.4, 6.6, -0.1)]: k.box(q, Vector3(2.2, 2.2, 0.08), red.darkened(0.16), MAT, 0.05)
	for i in LOCKS.size():
		# A keyhole plate with the right key drawn on it, life size. Hold yours up and compare.
		var c: Vector3 = LOCKS[i][1]
		var h: float = LOCKS[i][0] / 1000.0
		k.box(c + Vector3(0, 0, -0.1), Vector3(h * 0.55 + 0.1, h * 1.12 + 0.05, 0.05), BRASS, MAT, 0.015)
		k.box(c + Vector3(0, -h * 0.12, -0.13), Vector3(h * 0.08, h * 0.76, 0.02), Color("3c2f3a"), MAT).box(c + Vector3(h * 0.1, -h * 0.4, -0.13), Vector3(h * 0.16, h * 0.18, 0.02), Color("3c2f3a"), MAT)
		k.at(Vector3(-3.0, 0, 0) + c + Vector3(0, h * 0.36, -0.13), Vector3(90, 0, 0)).cyl(Vector3.ZERO, h * 0.145, 0.02, Color("3c2f3a"), MAT, 18).at(Vector3(-3.0, 0, 0))
	k.home()
	Critters.Pigeon._add(leaf, k)
	for i in LOCKS.size():
		var c: Vector3 = LOCKS[i][1] + Vector3(-3.0, 0, -0.12)
		var h: float = LOCKS[i][0] / 1000.0
		var side := Vector3(0, h * 0.56 + 0.24, 0)
		_label(leaf, Game.size_text(LOCKS[i][0]), c + side, 0.0042 if i else 0.007, PI, CREAM)
		var lamp := Node3D.new()
		lamp.position = c + side + Vector3(-0.75 if i else -1.3, 0, 0)
		leaf.add_child(lamp)
		k = MeshKit.new()
		k.ball(Vector3.ZERO, Vector3.ONE * (0.11 if i else 0.18), Color("6bdc7c"), Vector2(0.8, 2.2), 12)
		Critters.Pigeon._add(lamp, k)
		lamps.append(lamp)


# --- The mouse -----------------------------------------------------------------------------------

static func mouse_mm() -> int:
	return data().get("mouse", {}).get("mm", MOUSE_MM)


## Legs that are shorter carry it more slowly.
static func mouse_speed(mm: int) -> float:
	return clampf(MOUSE_V * sqrt(float(mm) / MOUSE_MM), 1.2, 32.0)


static func mouse_angle(t: float) -> float:
	var m: Dictionary = data().get("mouse", {})
	return float(m.get("a", 0.0)) + (t - float(m.get("t", 0.0))) * mouse_speed(mouse_mm()) / RING_R


static func mouse_pos(t := Game.time) -> Vector3:
	var a := mouse_angle(t)
	return RING + Vector3(cos(a), 0, sin(a)) * RING_R


func _catch(p: Player, how: String) -> void:
	_solve("mouse", mouse_pos(), p.peer if p else 1, how)


# --- Every frame -----------------------------------------------------------------------------------

func _process(d: float) -> void:
	var me := Game.me()
	if me == null or not Game.world.started:
		return
	_t += d
	_sync()
	if mouse:
		var run: bool = Quests.stage("post") is int and Quests.stage("post") == 0
		mouse.visible = run
		var b: PhysicsBody3D = mouse.get_child(mouse.get_child_count() - 1)
		b.collision_layer = 4 if run else 0
		if run:
			var a := mouse_angle(Game.time)
			var s := lerpf(mouse.scale.x, mouse_mm() / 1000.0, 1.0 - exp(-7.0 * d))
			mouse.position = mouse_pos() + Vector3.UP * absf(sin(Game.time * 18.0)) * 0.1 * s
			mouse.scale = Vector3.ONE * maxf(s, 0.01)
			mouse.rotation = Vector3(0, -a + PI, sin(Game.time * 18.0) * 0.1)
			Game.world.interiors.things[MOUSE].pos = mouse.position
			_said -= d
			if _said <= 0.0:
				_said = 0.45
				Sfx.play("squeak", mouse.position, -16, 1.7, 26)
	if shed:
		var mm: int = data().get("shed", SHED_MM)
		if mm != _shed_mm:
			_raise_shed(mm)
			Game.world.interiors.things[SHED].pos = SHED_AT + Vector3.UP
		var there: bool = Quests.stage("post") is int and find_marked("letter") == 0
		letter.visible = there
		(letter.get_child(letter.get_child_count() - 1) as PhysicsBody3D).collision_layer = 4 if there else 0
		Game.world.interiors.things[LETTER].pos = letter.global_position
	if hung:
		hung.rotation.y = sin(Game.time * 1.3) * 0.35
		var there := Quests.stage("attic") is int
		hung.visible = there
		(hung.get_child(hung.get_child_count() - 1) as PhysicsBody3D).collision_layer = 4 if there else 0
		Game.world.interiors.things[KEY].pos = hung.global_position
	if leaf:
		var o: Array = data().get("locks", [])
		for i in lamps.size():
			lamps[i].visible = i in o
		leaf.rotation.y = lerpf(leaf.rotation.y, -2.0 if o.size() >= 3 else 0.0, 1.0 - exp(-1.6 * d))
		Game.world.interiors.things[DOOR].pos = DOOR_AT


func _physics_process(d: float) -> void:
	if Game.me() == null or not Game.world.started:
		return
	if beam and pans.size() == 2:
		var on := weighed()
		var over := clampf((on - JAR_MM) / 4000.0, -1.0, 1.0)
		if str(Quests.stage("weigh")) == "done":
			over = 0.0
		_tilt = lerpf(_tilt, signf(over) * sqrt(absf(over)) * 0.24, 1.0 - exp(-3.0 * d))
		_place_pans()
		var t := "JAR %s\nYOUR SIDE %s\n%s" % [Game.size_text(JAR_MM), Game.size_text(on), "BALANCED" if absi(on - JAR_MM) <= SLACK else ("too small" if on < JAR_MM else "too big")]
		if read_out.text != t:
			read_out.text = t
			(read_out.get_meta("back") as Label3D).text = t
	_scan -= d
	if _scan <= 0.0:
		_scan = 0.2
		if Net.is_host() and not _busy:
			_judge()


func _place_pans() -> void:
	beam.rotation.z = -_tilt
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		pans[i].position = SCALE_AT + Vector3(side * PAN * cos(_tilt), 1.0 - side * PAN * sin(_tilt) * 0.9, 0)


## Total size standing on the empty pan, people included.
func weighed() -> int:
	if pans.size() < 2:
		return 0
	var c := pans[1].global_position
	var sum := 0
	var on := func(p: Vector3) -> bool:
		return Vector2(p.x - c.x, p.z - c.z).length() < 2.3 and p.y > c.y - 0.1 and p.y < c.y + 14.0
	for id: int in Game.world.props.nodes:
		var n: Prop = Game.world.props.nodes[id]
		if n.spec.slot == Props.WORLD and on.call(n.global_position):
			sum += int(n.spec.size)
	for p: Player in Game.world.players.all():
		if on.call(p.global_position):
			sum += p.size_mm
	return sum


# --- Host: judging ----------------------------------------------------------------------------------

func _solve(key: String, at: Vector3, peer: int, how := "") -> void:
	var e := {"peer": peer, "key": key, "pos": at}
	if how != "":
		e["how"] = how
	_cheer.rpc(at)
	Events.emit_event("story", e)


@rpc("authority", "call_local", "reliable")
func _cheer(at: Vector3) -> void:
	Sfx.play("fanfare", at, -6, 1.0, 60)
	Game.world.fx.burst("confetti", at + Vector3.UP, 1.4)


func _judge() -> void:
	var q := current()
	var s: Variant = Quests.stage(q) if q != "" else null
	if not s is int:
		return
	match q:
		"lunch": _judge_lunch()
		"post":
			if s == 0: _judge_mouse()
			elif s == 2: _judge_letter()
		"weigh":
			_hold = _hold + 0.2 if absi(weighed() - JAR_MM) <= SLACK else 0.0
			if _hold >= 1.2:
				_hold = 0.0
				_solve("weigh", SCALE_AT + Vector3(-PAN, 2, 0), _nearest(SCALE_AT))
		"locks": _judge_key()
	for k: String in ["letter", "key"]:
		_keep(k)


func _nearest(at: Vector3) -> int:
	var best := 1
	var bd := INF
	for p: Player in Game.world.players.all():
		if p.global_position.distance_to(at) < bd:
			bd = p.global_position.distance_to(at)
			best = p.peer
	return best


## Story things cannot be lost: dropped down a drain or left across town, they turn up where they started.
func _keep(k: String) -> void:
	var id := find_marked(k)
	if id == 0:
		if k == "key" and Quests.stage("locks") is int:
			_make("key", DOOR_AT + Vector3(-2, 0.3, -4), KEY_MM)
		return
	var sp := Game.world.props.spec(id)
	var gone: bool = sp.slot == Props.WORLD and Game.world.props.pos_of(id).distance_to(RING) > 170.0
	var orphan: bool = sp.slot == Props.POCKET and Game.world.players.get_player(sp.holder) == null
	if (k == "letter" and not Quests.stage("post") is int) or (k == "key" and not Quests.stage("locks") is int and str(Quests.stage("attic")) != "done") or gone or orphan:
		Game.world.props.consume(id)


func _make(k: String, at: Vector3, mm: int) -> int:
	var sp := Game.world.props.spawn(k, Transform3D(Basis(), at), mm, {"story": k, "title": "the letter" if k == "letter" else "the brass key"})
	return sp.id


func _judge_lunch() -> void:
	for id: int in Game.world.props.nodes.keys():
		var n: Prop = Game.world.props.nodes[id]
		var sp: Dictionary = n.spec
		if sp.slot != Props.WORLD or int(Game.world.props.spec(id).size) < LUNCH_MM or n._anim >= 0.0 or Game.world.props._busy.has(id):
			continue
		if not PropDefs.has(sp.kind, "food") or PropDefs.has(sp.kind, "keep") or n.global_position.distance_to(FEET) > 15.0:
			continue
		_busy = true
		var from := n.global_position
		var mm: int = Game.world.props.spec(id).size
		var peer := _nearest(from)
		var gain: int = mm - int(Game.world.props.spec(id).gen)
		_eat.rpc(sp.kind, sp.v, from, mm)
		Game.world.props.consume(id)
		await get_tree().create_timer(1.6, false).timeout
		# He ate all of it, including the size. The books must balance.
		var b: Dictionary = Game.flags.get("beasts", {})
		b[HOST] = Game.world.residents.size_of(HOST) + gain
		Game.world.set_flag("beasts", b)
		Game.world.props.vault -= gain
		_busy = false
		_solve("fed", MOUTH, peer)
		return


@rpc("authority", "call_local", "reliable")
func _eat(kind: String, v: int, from: Vector3, mm: int) -> void:
	Sfx.play("whomp_small", from, 0, 0.8, 60)
	var n := Node3D.new()
	add_child(n)
	n.position = from
	if DisplayServer.get_name() != "headless":
		var mi := MeshInstance3D.new()
		mi.mesh = PropDefs.mesh(kind, v, PropDefs.dims_of(kind))
		n.add_child(mi)
	n.scale = Vector3.ONE * mm / 1000.0 / (PropDefs.base_mm(PropDefs.dims_of(kind)) / 1000.0)
	var tw := n.create_tween()
	tw.tween_method(func(f: float) -> void:
		n.position = from.lerp(MOUTH, f) + Vector3.UP * sin(f * PI) * 3.0
		n.rotation.x = f * 3.0, 0.0, 1.0, 1.1).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	tw.tween_property(n, "scale", n.scale * 0.05, 0.25)
	tw.tween_callback(func() -> void:
		Sfx.play("boom_step", MOUTH, 0, 0.7, 80)
		Game.world.fx.burst("dust", MOUTH, 2.0)
		n.queue_free())


func _judge_mouse() -> void:
	_grace -= 0.2
	if _grace > 0.0:
		return
	var at := mouse_pos()
	var slow := mouse_speed(mouse_mm()) <= 5.0
	for p: Player in Game.world.players.all():
		if p.zone != "":
			continue
		var gap := Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length()
		if p.global_position.y > at.y + 1.5 + p.h() or gap > 0.8 + p.h() * 0.4 + mouse_speed(mouse_mm()) * 0.12:
			continue
		if p.h() >= 4.0:
			_catch(p, "caught a clockwork mouse under one enormous shoe")
			return
		if slow:
			_catch(p, "shrank a mouse until its legs were too short to run away on")
			return
		if Game.time - float(data().get("slip", -9.0)) > 4.0:
			_store("slip", Game.time)
			p.host_tell("It goes straight between your legs. A bigger foot, a slower mouse, or something in its way?")
	# Anything large enough lying across the track will do.
	for id: int in Game.world.props.nodes:
		var n: Prop = Game.world.props.nodes[id]
		if n.spec.slot != Props.WORLD or n.spec.size < 1500 or n.spec.kind == "pigeon" or n.spec.kind == "tree":
			continue
		var e: Vector3 = n.spec.dims * PropDefs.scale_of(n.spec) * 0.5 + Vector3.ONE * 0.2
		for i in 6:
			var l: Vector3 = n.global_transform.affine_inverse() * (mouse_pos(Game.time - i * 0.033) + Vector3.UP * 0.2)
			if absf(l.x) < e.x and absf(l.y) < e.y + 0.2 and absf(l.z) < e.z:
				_catch(Game.world.players.get_player(_nearest(n.global_position)), "stopped the midnight post with a %s" % PropDefs.title(n.spec))
				return


func _judge_letter() -> void:
	var id := find_marked("letter")
	if id == 0 or Game.world.props._busy.has(id):
		return
	var sp := Game.world.props.spec(id)
	if sp.slot == Props.WORLD and sp.size >= READ_MM and Game.world.props.pos_of(id).distance_to(FEET) < 26.0:
		_solve("read", Game.world.props.pos_of(id), _nearest(Game.world.props.pos_of(id)))


func _judge_key() -> void:
	var id := find_marked("key")
	if id == 0 or Game.world.props._busy.has(id):
		return
	var sp := Game.world.props.spec(id)
	var at := Game.world.props.pos_of(id)
	if sp.slot != Props.WORLD or at.distance_to(DOOR_AT) > 9.0:
		return
	var o: Array = data().get("locks", [])
	for i in LOCKS.size():
		if i in o or absf(float(sp.size) / LOCKS[i][0] - 1.0) > FIT:
			continue
		var now := o.duplicate()
		now.append(i)
		_store("locks", now)
		_click.rpc(i, now.size())
		if now.size() >= LOCKS.size():
			_solve("open", DOOR_AT + Vector3(0, 3, -1), _nearest(at))
		return


@rpc("authority", "call_local", "reliable")
func _click(i: int, n: int) -> void:
	var at: Vector3 = DOOR_AT + LOCKS[i][1] + Vector3(0, 0, -0.5)
	Sfx.play("bell", at, 0, 0.8 + 0.2 * n, 50)
	Game.world.fx.burst("spark", at, 1.5)
	if n < 3:
		Events.say("CLUNK. %d of 3." % n)


# --- Hands and Sizers --------------------------------------------------------------------------------

@rpc("any_peer", "call_local", "reliable")
func req_use(id: int) -> void:
	var p := Game.world.players._me()
	if p == null:
		return
	match id:
		MOUSE: p.host_tell("Too quick for fingers." if mouse_speed(mouse_mm()) > 5.0 else "Nearly. Get closer.")
		SHED: p.host_tell("The door is made for mice. Be a mouse, or make a bigger door: the Sizer works on the building.")
		SCALE: p.host_tell("Put %s of anything on the empty pan. You count as anything." % Game.size_text(JAR_MM))
		DOOR: p.host_tell("Three keyholes, one key. Drop the key by the door and make it the size on the label.")
		LETTER:
			if not Quests.stage("post") is int or find_marked("letter") != 0:
				return
			if not in_shed(p.global_position):
				p.host_tell("Your arm does not fit. You will have to go in.")
				return
			var made := _make("letter", p.global_position + Vector3.UP * 0.1, 60)
			_hand(p, made)
			if Quests.stage("post") == 1:
				_solve("letter", p.global_position, p.peer)
		KEY:
			if not Quests.stage("attic") is int:
				return
			if p.global_position.distance_to(hung.global_position) > 4.0 + p.h() * 1.4:
				p.host_tell("Out of reach. Get up there first.")
				return
			_hand(p, _make("key", p.global_position + Vector3.UP * 0.3, KEY_MM))
			_solve("key", HUT_AT + Vector3.UP, p.peer)


## Into their pocket if there is room, otherwise at their feet.
func _hand(p: Player, id: int) -> void:
	if Game.world.props.held_by(p.peer, Props.POCKET).size() < Players.POCKETS:
		Game.world.props.take(id, p.peer, Props.POCKET)


## The mouse and the Sorting Office can be resized. What they gain or lose goes through the thief's jar, so the books balance.
@rpc("any_peer", "call_local", "reliable")
func req_zap(id: int, give: bool, c: float) -> void:
	var p := Game.world.players._me()
	if p == null or not Quests.stage("post") is int or not id in [MOUSE, SHED]:
		if p: p.host_tell("It takes no notice.")
		return
	var at := mouse_pos() if id == MOUSE else SHED_AT
	if p.global_position.distance_to(at) > p.reach() * 1.6 + 8.0:
		return
	if id == MOUSE and Quests.stage("post") != 0:
		return
	var now: int = mouse_mm() if id == MOUSE else int(data().get("shed", SHED_MM))
	var low := 20 if id == MOUSE else 800
	var top := 2400 if id == MOUSE else SHED_MAX
	if id == SHED:
		for q: Player in Game.world.players.all():
			if in_shed(q.global_position):
				p.host_tell("Not while somebody is in there.")
				return
	var to: int
	if give: to = maxi(now, roundi(now * pow(float(mini(top, now + p.tank_mm)) / now, clampf(c, 0, 1))))
	else: to = mini(now, maxi(roundi(now * pow(float(low) / now, clampf(c, 0, 1))), now - (p.cap_mm - p.tank_mm)))
	if to == now:
		p.host_tell("Nothing happens." if give else "It is as small as it goes.")
		return
	p.host_tank(now - to)
	Game.world.props.vault += to - now
	if id == MOUSE: _store("mouse", {"a": fposmod(mouse_angle(Game.time), TAU), "t": Game.time, "mm": to})
	else: _store("shed", to)
	_zapped.rpc(at, p.eye(), now, to, p.peer)


@rpc("authority", "call_local", "reliable")
func _zapped(at: Vector3, src: Vector3, before: int, after: int, by: int) -> void:
	var big := maxi(before, after) / 1000.0
	Game.world.fx.resize_begin(at + Vector3.UP * big * 0.4, src, big, after > before, by)
	await get_tree().create_timer(Props.WHOMP, false).timeout
	Game.world.fx.resize_land(at + Vector3.UP * big * 0.4, big, Vector3.ONE, after > before)


## Host, at the end: what was hidden in Bernard goes back in the jar, and Bernard goes back to being Bernard.
func let_him_down() -> void:
	var b: Dictionary = Game.flags.get("beasts", {})
	var now := Game.world.residents.size_of(HOST)
	Game.world.props.vault += now - TRUE_MM
	b[HOST] = TRUE_MM
	Game.world.set_flag("beasts", b)
	_zapped.rpc(Vector3(60, 0.15, 18), Interiors.HATCH, now, TRUE_MM, 0)
