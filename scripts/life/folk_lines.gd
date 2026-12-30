class_name FolkLines
extends RefCounted
## What the public has to say. The city takes itself completely seriously.

const ALL := {
	"idle": ["I have a two o'clock.", "Not on a Tuesday.", "Is that load-bearing?", "Someone will be billed for this.", "The council will write a letter.",
		"I had just swept there.", "My tram never came. It was carried.", "I am sure this door used to be taller.", "Milk, eggs, a smaller umbrella.",
		"My other coat is bigger. It was not yesterday.", "I left the oven on. It is a very small oven now.", "Do these shoes look a size up to you?",
		"I paid for a double bed.", "The pavement is shorter than it was.", "Lovely day for a queue.", "I only came out for a stamp.",
		"Somebody parked a sofa in my space.", "I counted the stairs again. One fewer."],
	"morning": ["Morning. Still the same size. Good.", "Have you seen the paper? I am in the background.", "I measured the kettle. It is fine. For now.", "Early start. Short street."],
	"night": ["You should be in bed. I should be in bed.", "I like the city at night. It holds still.", "Mind the dark. Somebody shrank a lamp.", "Can you hear a piano?"],
	"rain": ["Umbrella weather. Mine used to be a parasol.", "Large drops today.", "It is only wet on the outside.", "The gutters are full. People live down there, you know."],
	"hello": ["Good day.", "Hello. Nice height.", "Afternoon, neighbour.", "Lovely to see somebody life-size.", "Mind how you go."],
	"wave": ["Oh! Hello!", "Do I know you? Never mind. Hello.", "I have not waved since the wedding.", "Everybody else was doing it."],
	"tiny": ["Oh. Down there. Good day.", "Mind the cracks, dear.", "I nearly wore you home.", "You will want a bigger coat. Or a smaller wind.", "Is that a person or a very good button?", "My cousin is about your size. We keep him by the window."],
	"giant": ["Excuse me. You are blocking the weather.", "Do you have a permit for that height?", "Could you look and see if my bus is coming?", "They let anyone be tall these days.", "You have a pigeon on you. Several.", "Lovely shoes. Enormous."],
	"ride": ["Is that road legal?", "That has never been a vehicle.", "Indicate, please.", "My brother drives one of those. Badly."],
	"grew": ["That was smaller a moment ago.", "Oh, that is coming out of somebody's taxes.", "Very big. Very unnecessary.", "Who is going to dust that?", "I will need to walk round it now.", "Hold this. I want a photograph."],
	"shrank": ["I was using that.", "Well, now nobody can have it.", "It will fit in the hall, at least.", "Careful. Somebody will hoover it up.", "There goes the view. Oh. There is the view."],
	"noise": ["What was that?", "Not again.", "I felt that in my sandwich.", "Is it the pigeon? It is usually the pigeon."],
	"cheer": ["Hooray!", "Well done, whoever that was!", "Again! Again!", "I would like it noted that I helped."],
	"party": ["My knees! My beautiful knees!", "I do not dance. This is something else."],
	"bump": ["I was walking there.", "No, no. I was finished standing up.", "That is going in the letter.", "I have been knocked over by better.", "I dropped my dignity. Is it by your foot?", "I will have you know I am a witness."],
	"am_big": ["I can see my house. I can see into my house.", "I will never find trousers.", "Oh, this is going to play havoc with the tram.", "Finally. I have been asking since school.", "It is colder up here."],
	"am_small": ["Well, that is my lunch hour gone.", "I had a normal day planned.", "Everything is so detailed.", "Kindly do not sneeze.", "I shall be late. It is forty times as far.", "Is that a crumb? That is a bus shelter."],
	"chat": ["They say Bernard was ordinary before. He tested mattresses.", "If you want the truth, ask the clock tower. It measures.", "Never press the red button. I have pressed it twice.",
		"There is a town inside the vending machine. They are lovely. Very loud.", "The pigeons wear hats now. Nobody voted for that.", "I lost a hat on a roof. Everyone loses a hat on a roof.",
		"The gnomes only move when you blink.", "My flat is smaller, but so is the rent. By less.", "You could grow me a bit. I would not make a fuss.", "Somebody told me the city is shrinking. I said, speak up."],
}

const PAIRS := [
	["Have you lost weight?", "I have lost height."], ["Did you see the pigeon?", "Which part of it?"], ["How is the new flat?", "It was a new house on Monday."],
	["You are standing on my foot.", "I am standing where my foot used to be."], ["Is this the queue?", "It is now."], ["I am moving to the coast.", "The coast is moving to you."],
	["How tall is your son now?", "It depends who he has been talking to."], ["I heard the bank is gone.", "Not gone. In a pocket."], ["Sofa for sale?", "It left on its own."],
	["Cold today.", "It is the shade. Somebody is standing in it."], ["We should have lunch.", "We should have it before somebody grows it."], ["Did you hear that?", "I am choosing not to."],
	["My dog has a new trick.", "Is it being enormous?"], ["What time is it?", "Slightly less than usual."], ["You look well.", "I look up. It helps."],
	["I have written to the council.", "They have written to me, asking you to stop."], ["That is a nice hat.", "It was a nice tent."], ["Any news?", "We are probably it."],
]


static func pick(kind: String, k: Vector3i) -> String:
	if kind == "idle":
		var hr := Game.hour()
		var r := randf()
		if Game.world.sky.rainy > 0.35 and r < 0.4: kind = "rain"
		elif (hr > 21.0 or hr < 5.5) and r < 0.6: kind = "night"
		elif hr > 5.5 and hr < 10.0 and r < 0.4: kind = "morning"
		elif r > 0.85 and Game.flags.has("headline"):
			return "Did you read it? \"%s\"" % String(Game.flags.headline).capitalize()
		elif r > 0.7 and Folk.size_of(k) != Folk.natural(Folk.hash_of(k)):
			kind = "am_big" if Folk.size_of(k) > Folk.natural(Folk.hash_of(k)) else "am_small"
	return (ALL[kind] as Array).pick_random()
