extends Node
## Global event bus. The host records what players did; quests, NPC memory and the news listen here.

signal happened(e: Dictionary)          ## Host only: every gameplay event.
signal toast(text: String, color: Color)
signal caption(who: String, text: String)
signal resized(e: Dictionary)           ## All peers: resize effect hit its WHOMP moment.

var log: Array[Dictionary] = []


## Host: record that something happened. type is e.g. "steal", "give", "pocket", "talk", "quest_done".
func emit_event(type: String, d := {}) -> void:
	d["type"] = type
	d["t"] = Game.time
	log.append(d)
	if log.size() > 600:
		log = log.slice(200)
	happened.emit(d)


func say(text: String, color := Color(1, 0.95, 0.85)) -> void:
	toast.emit(text, color)
