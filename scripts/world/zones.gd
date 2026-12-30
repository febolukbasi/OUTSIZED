class_name Zones
extends RefCounted
## Tiny interiors are separate places far below the city, built magnified so physics never runs at ant scale.
## A 6 cm player who enters the fridge is simulated at 6 cm x mag.

const DEPTH := -900.0
const ALL := {
	"fridge": {"at": Vector3(0, -1000, 0), "mag": 30.0, "title": "THE COLD SHELF", "sub": "An arctic expedition"},
	"carpet": {"at": Vector3(1000, -1000, 0), "mag": 30.0, "title": "THE PILE", "sub": "A jungle, regularly vacuumed"},
	"arcade": {"at": Vector3(2000, -1000, 0), "mag": 30.0, "title": "CABINET CITY", "sub": "Population: 1 UP"},
	"piano": {"at": Vector3(3000, -1000, 0), "mag": 30.0, "title": "THE UPRIGHT", "sub": "A dungeon in D minor"},
	"vending": {"at": Vector3(0, -1000, 1000), "mag": 30.0, "title": "SLOT B4", "sub": "A town behind the crisps"},
	"pipe": {"at": Vector3(1000, -1000, 1000), "mag": 30.0, "title": "THE PIPE", "sub": "Someone should call someone"},
	"cake": {"at": Vector3(2000, -1000, 1000), "mag": 30.0, "title": "SECOND TIER", "sub": "A one-bedroom sponge"},
	"suitcase": {"at": Vector3(3000, -1000, 1000), "mag": 30.0, "title": "LUGGAGE DISTRICT", "sub": "Formerly Pocket Street"},
	"lock": {"at": Vector3(0, -1000, 2000), "mag": 30.0, "title": "THE LOCK", "sub": "Five pins, one of them rude"},
	"shoebox": {"at": Vector3(1000, -1000, 2000), "mag": 30.0, "title": "THE SHOEBOX", "sub": "Home"},
	"shelf": {"at": Vector3(2000, -1000, 2000), "mag": 0.05, "title": "THE SHELF", "sub": "Outside"},
}


static func at(p: Vector3) -> String:
	if p.y > DEPTH + 300.0:
		return ""
	var best := ""
	var bd := 520.0
	for k: String in ALL:
		var a: Vector3 = ALL[k].at
		var dd := Vector2(p.x - a.x, p.z - a.z).length()
		if dd < bd:
			bd = dd
			best = k
	return best


static func mag(p: Vector3) -> float:
	if p.y > DEPTH + 300.0:
		return 1.0
	var z := at(p)
	return ALL[z].mag if z != "" else 1.0
