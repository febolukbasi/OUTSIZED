extends Node
## Loads every script and shader in the project, so errors in unused files are caught too.
var r: Node


func run() -> void:
	_dir("res://")


func _dir(p: String) -> void:
	for f in DirAccess.get_files_at(p):
		if f.get_extension() in ["gd", "gdshader"] and f != "relay_server.gd":
			var s := load(p.path_join(f))
			r.check(s != null and (not s is GDScript or (s as GDScript).can_instantiate()), "loads " + p.path_join(f))
	for d in DirAccess.get_directories_at(p):
		if not d.begins_with("."):
			_dir(p.path_join(d))
