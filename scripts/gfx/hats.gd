class_name Hats
extends RefCounted
## Things people wear on their heads, and on their faces. Built in head space: the skull is centred at y 0.17, about 0.19 across.

## id: [name, where it hides, riddle shown in the wardrobe until somebody finds it]
const HATS := {
	"cone": ["Road Works", "tiny:bench", "Under a bench on the plaza, for somebody very small."],
	"propeller": ["Propeller Beanie", "roof:0", "Spinning on the highest roof in the Grand Measure."],
	"wizard": ["Accountant's Pointy Hat", "roof:3", "On the tallest roof in Voltage, where it is bright later."],
	"crown": ["Crown, Probably Real", "land:museum", "The museum keeps it on the roof, as a precaution."],
	"chef": ["Emergency Chef", "land:pizzeria", "Someone is cooking on top of the pizzeria."],
	"cake": ["Slice of Cake", "roof:1", "Thimble Row, the tallest chimney pot of all."],
	"lampshade": ["Lampshade", "tiny:planter", "Beneath a planter. It was a good party."],
	"bowl": ["Goldfish Bowl", "roof:2", "Drying out on the highest shed at Lower Quay."],
	"viking": ["Longboat Helmet", "land:lighthouse", "As high as the lighthouse goes."],
	"top": ["Extremely Top Hat", "sky:0", "Floating over the crossroads by the plaza. Glide, climb, or be enormous."],
	"party": ["Office Party", "land:bank", "The bank's roof. They had a very good quarter."],
	"bucket": ["Bucket", "tiny:hydrant", "Behind a fire hydrant, naturally."],
	"nest": ["Nest, Occupied", "roof:4", "The tallest roof in Plumb Gardens. Do not disturb."],
	"antenna": ["Good Reception", "roof:5", "The Works, up where the signal is."],
	"halo": ["Halo (Returned)", "land:chapel", "On the chapel. It was handed in."],
	"sombrero": ["Personal Shade", "roof:6", "Civic Hill, highest roof. Form 12B required."],
	"cactus": ["Low-Maintenance Friend", "tiny:postbox", "Asleep against a postbox."],
	"city": ["Smaller City", "sky:1", "High above the crossroads east of the bank. It has its own traffic."],
	"duck": ["Bath Companion", "land:court", "On the courthouse, as evidence."],
	"teapot": ["Teapot", "tiny:stall", "Under a food cart. Still warm."],
	"clockhat": ["Time Piece", "land:clock", "Above the clock face. Mind the bell."],
	"balloon": ["Lifted Spirits", "sky:2", "Over Thimble Row, higher than any roof there."],
	"traffic": ["Right of Way", "tiny:signal", "At the foot of a traffic light."],
	"moon": ["Slightly Moon", "moon", "Not on this planet. Wait for it to come closer."],
}
const FACES := {"": "Nothing", "round": "Round glasses", "shades": "Serious shades", "monocle": "Monocle", "tache": "Moustache", "beard": "Beard", "nose": "Clown nose", "plaster": "Plaster", "mask": "Duck bill"}

const M := Vector2(0.88, 0)
const G := Vector2(0.5, 1.7)


static func hat(k: MeshKit, id: String) -> void:
	var at := Vector3(0, 0.3, 0)
	match id:
		"cone":
			k.box(at + Vector3(0, 0.0, 0), Vector3(0.36, 0.03, 0.36), Color("e8662e"), M, 0.01).cyl(at + Vector3(0, 0.2, 0), 0.14, 0.38, Color("f0743a"), M, 16, 0.035)
			k.cyl(at + Vector3(0, 0.17, 0), 0.125, 0.09, Color("fff3e0"), M, 16, 0.1)
		"propeller":
			k.ball(at - Vector3(0, 0.03, 0), Vector3(0.195, 0.13, 0.195), Color("e2574c"), M, 16)
			for i in 3: k.at(Vector3.ZERO, Vector3(0, i * 120, 0)).ball(at + Vector3(0.09, 0.01, 0), Vector3(0.1, 0.1, 0.07), [Color("ffc94d"), Color("4f9ed9"), Color("66b56a")][i], M, 10)
			k.home().cyl(at + Vector3(0, 0.14, 0), 0.012, 0.09, Color("555060"), M, 8)
			for sx: int in [-1, 1]: k.at(at + Vector3(sx * 0.12, 0.19, 0), Vector3(sx * 18, 0, 0)).box(Vector3.ZERO, Vector3(0.22, 0.012, 0.06), Color("ffc94d"), M, 0.004)
			k.home()
		"wizard":
			k.cyl(at, 0.33, 0.025, Color("5a4a9c"), M, 20)
			k.loft([[at, 0.19, 0.19], [at + Vector3(0, 0.2, 0.02), 0.12, 0.12], [at + Vector3(0.02, 0.38, 0.06), 0.055, 0.055], [at + Vector3(0.08, 0.48, 0.12), 0.008, 0.008]], Color("6a58b4"), M, 14)
			for i in 5: k.ball(at + Vector3(cos(i * 1.9) * 0.14, 0.1 + i * 0.045, sin(i * 1.9) * 0.14 + 0.01), Vector3.ONE * 0.02, Color("ffe08a"), G, 6)
		"crown":
			k.lathe(at, [Vector2(0.185, -0.03), Vector2(0.2, 0.09)], Color("f5c542"), M, 20)
			for i in 6:
				var a := i * PI / 3
				k.cyl(at + Vector3(cos(a) * 0.19, 0.13, sin(a) * 0.19), 0.04, 0.12, Color("f5c542"), M, 6, 0.004).ball(at + Vector3(cos(a) * 0.19, 0.2, sin(a) * 0.19), Vector3.ONE * 0.022, [Color("e2574c"), Color("4f9ed9")][i % 2], M, 8)
		"chef":
			k.cyl(at + Vector3(0, 0.05, 0), 0.18, 0.15, Color("fffaf0"), M, 18)
			for i in 5: k.ball(at + Vector3(cos(i * 1.257) * 0.1, 0.18, sin(i * 1.257) * 0.1), Vector3(0.13, 0.11, 0.13), Color("fffaf0"), M, 10)
		"cake":
			k.cyl(at + Vector3(0, 0.05, 0), 0.2, 0.13, Color("f6d7a7"), M, 18).cyl(at + Vector3(0, 0.125, 0), 0.21, 0.035, Color("f59ab5"), M, 18)
			for i in 7: k.ball(at + Vector3(cos(i * 0.9) * 0.2, 0.09, sin(i * 0.9) * 0.2), Vector3(0.03, 0.05, 0.03), Color("f59ab5"), M, 8)
			k.cyl(at + Vector3(0, 0.2, 0), 0.012, 0.12, Color("7cc4e8"), M, 8).ball(at + Vector3(0, 0.28, 0), Vector3(0.018, 0.032, 0.018), Color("ffb84d"), G, 8)
		"lampshade":
			k.lathe(at + Vector3(0, 0.02, 0), [Vector2(0.27, -0.1), Vector2(0.13, 0.2)], Color("ffe6a8"), Vector2(0.8, 1.35), 20).cyl(at + Vector3(0, 0.23, 0), 0.03, 0.03, Color("b98a48"), M, 10)
			k.lathe(at + Vector3(0, 0.02, 0), [Vector2(0.13, 0.2), Vector2(0.27, -0.1)], Color("f2cf86"), M, 20)
		"bowl":
			k.lathe(at, [Vector2(0.15, -0.02), Vector2(0.21, 0.08), Vector2(0.2, 0.18), Vector2(0.14, 0.25)], Color("a9dff0"), M, 18).cyl(at + Vector3(0, 0.19, 0), 0.185, 0.01, Color("dff6fb"), M, 18)
			k.ball(at + Vector3(0.03, 0.24, 0), Vector3(0.07, 0.045, 0.035), Color("f58a3c"), M, 10).ball(at + Vector3(-0.055, 0.25, 0), Vector3(0.035, 0.05, 0.012), Color("f58a3c"), M, 8)
		"viking":
			k.ball(at - Vector3(0, 0.02, 0), Vector3(0.205, 0.17, 0.205), Color("a7adb8"), M, 16).lathe(at - Vector3(0, 0.02, 0), [Vector2(0.205, -0.02), Vector2(0.215, 0.03)], Color("b98a48"), M, 18)
			for sx: int in [-1, 1]: k.loft([[at + Vector3(sx * 0.18, 0.03, 0), 0.05, 0.05], [at + Vector3(sx * 0.29, 0.08, 0), 0.04, 0.04], [at + Vector3(sx * 0.33, 0.25, 0), 0.006, 0.006]], Color("fff3dc"), M, 10)
		"top":
			k.cyl(at, 0.29, 0.025, Color("3b3546"), M, 22).cyl(at + Vector3(0, 0.33, 0), 0.165, 0.64, Color("3b3546"), M, 22, 0.185).cyl(at + Vector3(0, 0.07, 0), 0.172, 0.07, Color("c94f5c"), M, 22)
		"party":
			k.cyl(at + Vector3(0, 0.15, 0), 0.13, 0.34, Color("5bb7c9"), M, 16, 0.006)
			for i in 6: k.ball(at + Vector3(cos(i * 2.1) * (0.115 - i * 0.014), 0.04 + i * 0.045, sin(i * 2.1) * (0.115 - i * 0.014)), Vector3.ONE * 0.022, [Color("ffc94d"), Color("ef7f9b")][i % 2], M, 8)
			k.ball(at + Vector3(0, 0.33, 0), Vector3.ONE * 0.045, Color("ef7f9b"), M, 8)
		"bucket": k.lathe(at, [Vector2(0.23, -0.12), Vector2(0.24, -0.1), Vector2(0.165, 0.2), Vector2(0.165, 0.2), Vector2(0, 0.2)], Color("8fa3b5"), M, 18)
		"nest":
			for i in 26: k.at(at + Vector3(cos(i * 0.97) * 0.16, 0.02 + (i % 4) * 0.02, sin(i * 0.97) * 0.16), Vector3((i * 37) % 30 - 15, -i * 55 + 90, (i * 53) % 24 - 12)).box(Vector3.ZERO, Vector3(0.2, 0.018, 0.018), [Color("a47a4c"), Color("8a643c"), Color("bd9560")][i % 3], M)
			k.home()
			for i in 3: k.ball(at + Vector3(cos(i * 2.1) * 0.06, 0.07, sin(i * 2.1) * 0.06), Vector3(0.042, 0.055, 0.042), Color("cfe8ec"), M, 8)
		"antenna":
			k.box(at + Vector3(0, 0.12, 0), Vector3(0.38, 0.27, 0.22), Color("b0714a"), M, 0.02).box(at + Vector3(-0.04, 0.12, -0.112), Vector3(0.24, 0.2, 0.01), Color("bfe3e0"), Vector2(0.4, 1.3), 0.004)
			for sx: int in [-1, 1]: k.loft([[at + Vector3(0, 0.25, 0), 0.008, 0.008], [at + Vector3(sx * 0.16, 0.5, 0), 0.008, 0.008]], Color("8f96a3"), M, 6).ball(at + Vector3(sx * 0.16, 0.5, 0), Vector3.ONE * 0.022, Color("e2574c"), M, 8)
		"halo":
			for i in 18: k.at(Vector3.ZERO, Vector3(0, i * 20, 0)).box(at + Vector3(0, 0.2, 0.17), Vector3(0.068, 0.03, 0.03), Color("ffe27a"), G, 0.01)
			k.home().loft([[at + Vector3(0, 0, 0.19), 0.006, 0.006], [at + Vector3(0, 0.2, 0.17), 0.006, 0.006]], Color("c9c4b8"), M, 5)
		"sombrero": k.lathe(at, [Vector2(0.18, 0.02), Vector2(0.4, -0.01), Vector2(0.46, 0.07)], Color("eac06a"), M, 24).lathe(at, [Vector2(0.46, 0.065), Vector2(0.4, -0.02), Vector2(0.18, 0.0)], Color("cf9f4c"), M, 24).loft([[at, 0.18, 0.18], [at + Vector3(0, 0.15, 0), 0.14, 0.14], [at + Vector3(0, 0.25, 0), 0.07, 0.07]], Color("eac06a"), M, 18).lathe(at, [Vector2(0.183, 0.02), Vector2(0.176, 0.06)], Color("c94f5c"), M, 18)
		"cactus":
			k.cyl(at + Vector3(0, 0.04, 0), 0.12, 0.12, Color("cc7a4e"), M, 14, 0.15).ball(at + Vector3(0, 0.25, 0), Vector3(0.085, 0.19, 0.085), Color("5fa463"), M, 12)
			k.ball(at + Vector3(0.12, 0.26, 0), Vector3(0.045, 0.08, 0.045), Color("5fa463"), M, 8).ball(at + Vector3(-0.11, 0.3, 0), Vector3(0.04, 0.07, 0.04), Color("5fa463"), M, 8).ball(at + Vector3(0, 0.45, 0), Vector3(0.05, 0.03, 0.05), Color("ef7f9b"), M, 8)
		"city":
			k.cyl(at, 0.28, 0.04, Color("8b93a0"), M, 20)
			for i in 11:
				var hh := 0.08 + fmod(i * 0.377, 0.26)
				var q := at + Vector3(cos(i * 2.4) * 0.045 * sqrt(i * 3.0), hh * 0.5 + 0.02, sin(i * 2.4) * 0.045 * sqrt(i * 3.0))
				k.box(q, Vector3(0.07, hh, 0.07), [Color("e0a070"), Color("9aaed0"), Color("e6d9b8"), Color("8fb8c4")][i % 4], M, 0.004).box(q + Vector3(0, 0.01, -0.036), Vector3(0.04, hh * 0.6, 0.004), Color("ffe6a0"), G)
		"duck":
			k.ball(at + Vector3(0, 0.08, 0.02), Vector3(0.15, 0.1, 0.18), Color("ffd23f"), M, 14).ball(at + Vector3(0, 0.23, -0.08), Vector3.ONE * 0.09, Color("ffd23f"), M, 12).ball(at + Vector3(0, 0.22, -0.18), Vector3(0.045, 0.018, 0.045), Color("f58a3c"), M, 8)
			for sx: int in [-1, 1]: k.ball(at + Vector3(sx * 0.045, 0.26, -0.15), Vector3.ONE * 0.016, Color("2a2230"), M, 6)
		"teapot":
			k.ball(at + Vector3(0, 0.12, 0), Vector3(0.17, 0.14, 0.17), Color("7ab8d8"), M, 16).cyl(at + Vector3(0, 0.25, 0), 0.08, 0.025, Color("5a9cc0"), M, 12).ball(at + Vector3(0, 0.28, 0), Vector3.ONE * 0.025, Color("fffaf0"), M, 8)
			k.loft([[at + Vector3(0.14, 0.08, 0), 0.035, 0.035], [at + Vector3(0.24, 0.14, 0), 0.025, 0.025], [at + Vector3(0.28, 0.24, 0), 0.02, 0.02]], Color("7ab8d8"), M, 8)
			k.loft([[at + Vector3(-0.13, 0.19, 0), 0.016, 0.016], [at + Vector3(-0.25, 0.19, 0), 0.016, 0.016], [at + Vector3(-0.25, 0.07, 0), 0.016, 0.016], [at + Vector3(-0.14, 0.05, 0), 0.016, 0.016]], Color("5a9cc0"), M, 6)
		"clockhat":
			k.at(at + Vector3(0, 0.18, 0), Vector3(90, 0, 0)).cyl(Vector3.ZERO, 0.2, 0.1, Color("d9634f"), M, 20).cyl(Vector3(0, -0.052, 0), 0.165, 0.01, Color("fffaf0"), M, 20).home()
			k.box(at + Vector3(0, 0.22, -0.062), Vector3(0.018, 0.1, 0.008), Color("3b3546"), M).box(at + Vector3(0.035, 0.18, -0.062), Vector3(0.08, 0.018, 0.008), Color("3b3546"), M)
			for sx: int in [-1, 1]: k.ball(at + Vector3(sx * 0.11, 0.38, 0), Vector3(0.07, 0.05, 0.06), Color("f5c542"), M, 10)
		"balloon":
			for i in 3:
				var q := at + Vector3((i - 1) * 0.17, 0.5 + (i % 2) * 0.12, (i % 2) * 0.05)
				k.ball(q, Vector3(0.12, 0.145, 0.12), [Color("ef7f9b"), Color("ffc94d"), Color("5bb7c9")][i], M, 12).loft([[at + Vector3(0, 0.02, 0), 0.004, 0.004], [q - Vector3(0, 0.14, 0), 0.004, 0.004]], Color("fffaf0"), M, 4)
		"traffic":
			k.box(at + Vector3(0, 0.22, 0), Vector3(0.16, 0.42, 0.14), Color("3b3546"), M, 0.02)
			for i in 3: k.ball(at + Vector3(0, 0.09 + i * 0.13, -0.07), Vector3(0.05, 0.05, 0.025), [Color("5fd07a"), Color("ffc94d"), Color("f0564a")][i], G, 10)
		"moon":
			k.ball(at + Vector3(0, 0.17, 0), Vector3.ONE * 0.2, Color("e9e4d2"), Vector2(0.8, 1.25), 18)
			for i in 5: k.ball(at + Vector3(0, 0.17, 0) + Vector3(cos(i * 1.4) * 0.8, sin(i * 2.2) * 0.5, sin(i * 1.4) * 0.8).normalized() * 0.185, Vector3.ONE * (0.03 + i * 0.006), Color("c9c2ab"), M, 8)


static func face(k: MeshKit, id: String) -> void:
	var ink := Color("3b3546")
	match id:
		"round", "shades":
			for sx: int in [-1, 1]:
				if id == "shades": k.box(Vector3(sx * 0.075, 0.2, -0.205), Vector3(0.125, 0.075, 0.015), ink, M, 0.02)
				else:
					for i in 12: k.at(Vector3(sx * 0.073, 0.2, -0.212), Vector3(0, 0, i * 30)).box(Vector3(0, 0.062, 0), Vector3(0.036, 0.012, 0.012), Color("b98a48"), M)
				k.home().box(Vector3(sx * 0.165, 0.21, -0.1), Vector3(0.01, 0.012, 0.2), ink, M)
			k.box(Vector3(0, 0.21, -0.215), Vector3(0.03, 0.012, 0.012), ink, M)
		"monocle":
			for i in 14: k.at(Vector3(0.073, 0.2, -0.212), Vector3(0, 0, i * 25.7)).box(Vector3(0, 0.066, 0), Vector3(0.034, 0.014, 0.014), Color("f5c542"), M)
			k.home().loft([[Vector3(0.13, 0.18, -0.2), 0.004, 0.004], [Vector3(0.17, 0.02, -0.12), 0.004, 0.004]], Color("f5c542"), M, 4)
		"tache":
			for sx: int in [-1, 1]: k.loft([[Vector3(0, 0.115, -0.195), 0.024, 0.02], [Vector3(sx * 0.07, 0.108, -0.19), 0.022, 0.018], [Vector3(sx * 0.125, 0.14, -0.165), 0.004, 0.004]], Color("5a3d28"), M, 8)
		"beard": k.ball(Vector3(0, 0.05, -0.09), Vector3(0.15, 0.13, 0.12), Color("c8b8a4"), M, 14)
		"nose": k.ball(Vector3(0, 0.145, -0.205), Vector3.ONE * 0.05, Color("e8483c"), M, 12)
		"plaster": k.at(Vector3(0.1, 0.1, -0.15), Vector3(0, 32, 24)).box(Vector3.ZERO, Vector3(0.09, 0.032, 0.012), Color("f3cfa6"), M, 0.01).home()
		"mask": k.ball(Vector3(0, 0.125, -0.21), Vector3(0.075, 0.022, 0.08), Color("f58a3c"), M, 12).ball(Vector3(0, 0.1, -0.2), Vector3(0.062, 0.016, 0.065), Color("d9702a"), M, 12)
