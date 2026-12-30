extends Node
## Shared session state: seed, clock, saves and the size ledger.

const DAY := 1200.0        ## Seconds per in-game day.
const SAVE_DIR := "user://saves"

var seed_value := 20251
var time := 0.0            ## Shared seconds, synchronised from the host.
const START := 0.771       ## 18:30, golden hour.
var world: World
var save_name := "city"
var loaded := {}           ## Save data waiting for the world to pick it up.
var flags := {}            ## Host-side story flags, replicated by World.
var args := {}


func _enter_tree() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	reset()


func reset() -> void:
	time = DAY * START
	flags = {}
	loaded = {}
	Events.log.clear()


func _process(d: float) -> void:
	if Net.active:
		time += d
	RenderingServer.global_shader_parameter_set("g_time", fmod(time, 3600.0))


## Hour of day, 0..24. The game starts at 18:30.
func hour() -> float:
	return fposmod(time / DAY, 1.0) * 24.0


func day() -> int:
	return int(time / DAY) + 1


func clock() -> String:
	var h := hour()
	return "%02d:%02d" % [int(h), int(fmod(h, 1.0) * 60.0)]


func me() -> Player:
	return world.players.local if world else null


static func size_text(mm: int) -> String:
	if absi(mm) < 1000:
		return "%.1f cm" % (mm / 10.0)
	return "%.2f m" % (mm / 1000.0) if absi(mm) < 100000 else "%.0f m" % (mm / 1000.0)


func save_path() -> String:
	return "%s/%s.dat" % [SAVE_DIR, save_name]


func has_save() -> bool:
	return FileAccess.file_exists(save_path())


func write_save(d: Dictionary) -> void:
	if Settings.transient and not args.has("allow_save"):
		return
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var tmp := save_path() + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		Events.say("The city could not be saved (error %d)." % FileAccess.get_open_error(), Color.ORANGE)
		return
	f.store_var(d)
	f.close()
	# Write to a temporary file first so a crash can never eat the old save.
	DirAccess.rename_absolute(tmp, save_path())


func read_save() -> Dictionary:
	var f := FileAccess.open(save_path(), FileAccess.READ)
	if f == null:
		return {}
	var d: Variant = f.get_var()
	return d if d is Dictionary and d.has("seed") else {}
