class_name Cast
extends RefCounted
## The residents, written by hand. day = [[hour, spot], ...]; between spots they walk along the pavement.
## model: person or pigeon. rel = who they know. secret comes out once you have helped them.

const SPOTS := {
	"bank_door": Vector3(154, 0, 17.2), "bank_side": Vector3(161, 0, 17.4), "court_door": Vector3(-46, 0, 117.0), "court_steps": Vector3(-38, 0, 117.4),
	"pizzeria": Vector3(57.5, 0, 117.2), "pizzeria_table": Vector3(47, 0, 117.4), "clock_door": Vector3(-43, 0, 17.4),
	"cafe": Vector3(30, 0, 80), "cafe2": Vector3(35.5, 0, 81), "statue": Vector3(53, 0, 50), "statue2": Vector3(61, 0, 50.5), "stall": Vector3(44, 0, 28.2),
	"court_steps2": Vector3(-34, 0, 116.2), "phone": Vector3(72, 0, 25.5), "bench_n": Vector3(57, 0, 40.2), "piano": Vector3(85, 0, 58), "roof_gang": Vector3(80, 0, 84), "roof_gang2": Vector3(82, 0, 85.5), "roof_gang3": Vector3(78.4, 0, 85.6),
	"corner_w": Vector3(20, 0, 60), "corner_e": Vector3(92, 0, 40),
}

const ALL := {
	"pell": {"name": "Mr. Pell", "job": "Manager, First Municipal Bank", "look": 11, "day": [[7, "bank_door"], [12.5, "cafe"], [13.5, "bank_door"], [18, "pizzeria_table"]],
		"rel": {"odette": "She has never once queued."}, "secret": "I have not opened the vault since March. I lost the key, and then I lost the nerve.",
		"lines": ["The bank is open. It is also load-bearing, so please leave it here.", "We offer three accounts: Current, Savings, and Regrettable.", "I measure the building every morning. For fun."]},
	"odette": {"name": "Odette Farthing", "job": "Retired, officially", "look": 5, "day": [[6.8, "bench_n"], [11, "bank_side"], [15, "cafe2"], [20, "bench_n"]],
		"rel": {"pell": "A lovely man. Terrible locks."}, "secret": "The deed box had no money in it. It had my mother's recipe for soup. Worth every hinge.",
		"lines": ["I used to be in banking. Usually at night.", "In my day you had to carry the safe out in pieces.", "People look up when you are tall and down when you are small. Nobody looks sideways."]},
	"tacet": {"name": "Lionel Tacet", "job": "Barrister for the defence", "look": 23, "day": [[7, "court_steps"], [13, "pizzeria_table"], [14, "court_steps"], [19, "statue"]],
		"rel": {"brack": "She has overruled me in the street."}, "secret": "I have never won a case. I once drew one.",
		"lines": ["Everybody deserves a defence. Even the thing on the roof.", "I object. Sorry, force of habit.", "The law is silent on hats for birds. I checked."]},
	"brack": {"name": "Justice Brack", "job": "Judge", "look": 40, "day": [[7.5, "court_door"], [12.5, "stall"], [13.5, "court_door"], [18.5, "piano"]],
		"rel": {"tacet": "He objects to lunch."}, "secret": "I play the piano in the square after dark. If anyone asks, it was the wind.",
		"lines": ["Order. That is a general request.", "I have sentenced a lamppost. It was the third offence.", "Size is not a defence. Nor is it a crime, since Thursday."]},
	"gerald": {"name": "Gerald", "job": "Defendant", "model": "pigeon", "size": 2600, "fancy": "", "look": 2, "day": [[0, "court_steps2"]],
		"rel": {}, "secret": "Coo. (He seems to mean it.)", "lines": ["Coo.", "Coo?", "(Gerald looks at the sandwich you may or may not have.)"]},
	"nonna": {"name": "Nonna Scala", "job": "Owner, Quattro Misure", "look": 61, "day": [[7, "pizzeria"], [22.5, "bench_n"]],
		"rel": {"don": "He tips in bread."}, "secret": "The secret ingredient is that the oven used to be bigger.",
		"lines": ["We deliver to any address and any altitude.", "A small pizza is not a pizza. It is a rumour.", "If you shrink my restaurant, the ovens stay on. I have a system."]},
	"ivo": {"name": "Ivo Lathe", "job": "Keeper, Correct Clock Tower", "look": 77, "day": [[6.6, "clock_door"], [12, "stall"], [13, "clock_door"], [20, "statue2"]],
		"rel": {"pell": "He measures too. We do not speak of it."}, "secret": "The tower is two millimetres shorter than last week. So is everything I measure it against.",
		"lines": ["It is always correct. The city drifts.", "I wind it daily. Fewer turns each time. Curious.", "Somebody is taking the tops off things."]},
	"tilly": {"name": "Tilly Moss", "job": "Child, freelance", "look": 90, "scale": 0.68, "day": [[7.5, "statue"], [16, "cafe"], [18, "stall"]],
		"rel": {"nonna": "She gives me the burnt ones. They are the best ones."}, "secret": "My cat is not lost. She is just very good at being elsewhere.",
		"lines": ["Can you make my shoe into a boat? Not this shoe.", "I was tall once. On some shoulders.", "Grown-ups say it is a mild inconvenience. I say it is a DINOSAUR SANDWICH."]},
	"bex": {"name": "Bex Ormolu", "job": "Hot dog vendor", "look": 33, "day": [[7, "stall"], [21, "phone"]],
		"rel": {"brack": "Extra onions. Judges you for asking."}, "secret": "I sold one hot dog to a tall person. They paid in lamppost.",
		"lines": ["Regular, large, or civic?", "Please do not enlarge the hot dogs near the hot dogs.", "Someone grew a napkin last week. We are still under part of it."]},
	"don": {"name": "Don Piccione", "job": "Imports, exports, crumbs", "model": "pigeon", "size": 420, "fancy": "boss", "look": 8, "day": [[0, "roof_gang"]],
		"rel": {"nonna": "A woman of respect. And crusts."}, "secret": "I was hatched on a windowsill. From there, everyone looks small. I got used to it.",
		"lines": ["You come to me, on this, the day of the bread.", "Small birds get small crumbs. You see my problem.", "Nobody chases a pigeon who is bigger than their car."]},
	"vinnie": {"name": "Vinnie Two-Toes", "job": "Associate", "model": "pigeon", "size": 330, "fancy": "mafia", "look": 9, "day": [[0, "roof_gang2"]],
		"rel": {"don": "The boss is a visionary. He has eyes on both sides."}, "secret": "I got three toes. It is a branding thing.",
		"lines": ["Nice statue you got here. Shame if something happened on it.", "Walk like you got somewhere to be. Head first."]},
	"lucia": {"name": "Lucia Grit", "job": "Accountant to the family", "model": "pigeon", "size": 310, "fancy": "mafia", "look": 10, "day": [[0, "roof_gang3"]],
		"rel": {"don": "He counts in crumbs. I convert."}, "secret": "I have seen the city's books. The total goes down every single day.",
		"lines": ["We are up four crusts this quarter.", "Bigger is not a strategy. I have told him. In writing."]},
}

## What residents say about something they saw. {who} and {what} are filled in.
const MEMORY := {
	"steal": ["I saw {who} shrink a {what}. I expect there was a form.", "{who} made the {what} small. I had just got used to it."],
	"give": ["{who} grew a {what}. The view has suffered.", "There is a very large {what} now. Thank {who}."],
	"pocket": ["{who} put a {what} in a pocket. An entire {what}.", "I looked away, and {who} had the {what}."],
	"stomp": ["{who} went by earlier. All of {who}. My tea is still moving.", "I felt {who} before I saw them."],
	"smash": ["Somebody broke a {what}. I did not see who. I saw everything else."],
	"crash": ["{who} drives with great confidence."],
	"kick_car": ["{who} kicked a car. It was parked in the air when I last saw it."],
}
