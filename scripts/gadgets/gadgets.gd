class_name Gadgets
extends RefCounted


static func multiplier(_p: Player, _what: String) -> float:
	return 1.0


static func title(_g: String) -> String:
	return ""


static func grant(p: Player, g: String) -> void:
	if not g in p.gadgets:
		p.gadgets.append(g)
		p.host_sync()
