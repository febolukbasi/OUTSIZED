class_name QuestData
extends RefCounted
## Quests as data. Each stage lists ways out; any of them can happen in any order, by any player.
## when: event fields to match. Special keys: gt / lt compare event.to; near = [spot, metres] on event.pos; size_gt on event.size.
## say: a dialogue option that produces that way out. next: stage number, or "done".

const ALL := {
	"bank": {"title": "A Small Withdrawal", "giver": "odette", "reward": 40,
		"offer": "I left a deed box in that bank in 1987. Could you get it back? Through the door, through the wall, I am not particular.",
		"stages": [{"hint": "Get Odette's deed box out of the First Municipal Bank. Ask Mr. Pell, or take the whole bank.",
			"ways": [
				{"when": {"type": "pocket", "kind": "bank"}, "text": "You have the deed box. You also have the bank.", "next": 1, "how": "pocketed the entire bank"},
				{"npc": "pell", "say": "I would like to withdraw a deed box.", "reply": "Certainly. Do you have form 12-B? No? Then please ask Odette for her signature.", "next": 2},
				{"npc": "pell", "say": "This is a robbery.", "reply": "I see. Is that a current robbery or a savings robbery? ...The savings queue is shorter. Here is your box.", "next": 1, "how": "robbed the bank and was put in the short queue"}]},
			{"hint": "Tell Odette the good news.", "ways": [{"npc": "odette", "say": "I have your box. Do not ask how.", "reply": "I never do, dear. Oh, look at it. Soup.", "next": "done"}]},
			{"hint": "Get Odette's signature for form 12-B. Or lose patience and take the bank.", "ways": [
				{"npc": "odette", "say": "I need your signature, for a form.", "reply": "Paperwork! In my day we used dynamite. There you are.", "next": 3},
				{"when": {"type": "pocket", "kind": "bank"}, "text": "Patience: lost. Bank: found.", "next": 1, "how": "lost patience and took the bank"}]},
			{"hint": "Return form 12-B to Mr. Pell.", "ways": [{"npc": "pell", "say": "Form 12-B, signed.", "reply": "In thirty years nobody has ever brought it back. I may cry. Here is the box.", "next": 1, "how": "filled in a form correctly, which made Mr. Pell cry"}]}]},
	"court": {"title": "The Crown v. A Pigeon", "giver": "tacet", "reward": 50,
		"offer": "My client Gerald is accused of being a large pigeon. He is a pigeon, and he is large. I need a miracle, or a witness.",
		"stages": [{"hint": "Defend Gerald. Argue with Justice Brack, change the evidence, or make the courthouse unavailable.",
			"ways": [
				{"npc": "brack", "say": "He is not large. The rest of us are far away.", "reply": "I find that perspective persuasive. I also find it is lunchtime. Not guilty.", "next": 1, "how": "won an argument about perspective"},
				{"npc": "brack", "say": "I have no further questions. Or earlier ones.", "reply": "Then the court finds Gerald guilty and sentences him to community service. He will be a landmark.", "next": 2, "how": "lost the case so badly that Gerald became a landmark"},
				{"when": {"type": "zap", "npc": "gerald", "lt": 600}, "text": "Exhibit A is now an ordinary pigeon. The case collapses, politely.", "next": 1, "how": "shrank the defendant until the case no longer applied"},
				{"when": {"type": "pocket", "kind": "court"}, "text": "The Hall of Justice has been pocketed. All cases are adjourned until it is put back.", "next": 1, "how": "adjourned the case by pocketing the courthouse"},
				{"when": {"type": "emote", "emote": "dance", "near": ["court_door", 9.0]}, "text": "Contempt of court! But it was good dancing. Justice Brack allows it.", "next": 1, "how": "danced in front of a judge until Gerald was released"}]},
			{"hint": "Tell Lionel Tacet that he won.", "ways": [{"npc": "tacet", "say": "Gerald is free.", "reply": "I won? I WON? I shall need a moment, and possibly a second client.", "next": "done"}]},
			{"hint": "Break it to Lionel Tacet.", "ways": [{"npc": "tacet", "say": "Gerald is a landmark now.", "reply": "Protected status! They cannot move him, clean him or ask him to leave. That is a better result than winning.", "next": "done"}]}]},
	"mafia": {"title": "An Offer of Crumbs", "giver": "don", "reward": 60,
		"offer": "I want to be bigger. This is a wonderful idea and nobody will tell me otherwise. You have the machine. Make me two metres.",
		"stages": [{"hint": "Give Don Piccione size until he is over 2 m tall. Or listen to Lucia. Or shrink him.",
			"ways": [
				{"when": {"type": "zap", "npc": "don", "gt": 2000}, "text": "Don Piccione can now see into first-floor windows. He starts making notes.", "next": 1, "how": "made a mafia pigeon two metres tall"},
				{"npc": "lucia", "say": "Is this a good idea?", "reply": "No. A bird that size eats a bakery a week. Make him smaller, and I will make it worth your while.", "next": 2},
				{"when": {"type": "zap", "npc": "don", "lt": 250}, "text": "Don Piccione is now a very small Don. His voice has gone up. So has his temper.", "next": 3, "how": "shrank a mafia boss to the size of a scone"}]},
			{"hint": "The Don wants to be 6 m tall. Oblige him, or quietly undo the whole thing.", "ways": [
				{"when": {"type": "zap", "npc": "don", "gt": 6000}, "text": "Nobody will ever chase Don Piccione off a bench again. He IS the bench.", "next": 4, "how": "made a mafia pigeon taller than a bus, on purpose"},
				{"when": {"type": "zap", "npc": "don", "lt": 600}, "text": "The Don is back to bird size. He says he meant to do that.", "next": 3, "how": "quietly deflated a mafia boss"}]},
			{"hint": "Shrink Don Piccione below 25 cm for Lucia, or tell him about her plan.", "ways": [
				{"when": {"type": "zap", "npc": "don", "lt": 250}, "text": "Lucia nods, exactly once.", "next": 3, "how": "staged a very small coup"},
				{"npc": "don", "say": "Lucia wants you smaller.", "reply": "Of course she does. She is the only one who tells me the truth. Promote her. And make me bigger anyway.", "next": 1}]},
			{"hint": "Report to Lucia Grit.", "ways": [{"npc": "lucia", "say": "He is smaller now.", "reply": "Expenses are down ninety percent. Welcome to the family. We meet on ledges.", "next": "done"}]},
			{"hint": "Collect your thanks from the Don, somewhere up there.", "ways": [{"npc": "don", "say": "Happy now?", "reply": "From up here, everyone looks like crumbs. I mean that with affection. Take this, friend.", "next": "done"}]}]},
	"pizza": {"title": "Any Address, Any Altitude", "giver": "nonna", "reward": 30,
		"offer": "Ivo at the clock tower ordered a pizza. He says the last one was small. Bring him one he cannot argue with.",
		"stages": [{"hint": "Drop a pizza next to Ivo Lathe at the clock tower. Over 1 m wide if you want to impress him.",
			"ways": [
				{"when": {"type": "drop", "kind": "pizza", "near_npc": "ivo", "size_gt": 1000}, "text": "Ivo stands beside a pizza wider than his table, then beside the table, then goes to get a ladder.", "next": 1, "how": "delivered a pizza that needed its own parking space"},
				{"when": {"type": "drop", "kind": "pizza", "near_npc": "ivo"}, "text": "Ivo accepts the pizza. He measures it. He sighs.", "next": 1, "how": "delivered a pizza of legal size"},
				{"when": {"type": "drop", "kind": "pizzeria", "near_npc": "ivo"}, "text": "You have delivered the restaurant. Ivo asks whether it comes with a menu.", "next": 1, "how": "delivered the entire pizzeria"}]},
			{"hint": "Tell Nonna Scala it arrived.", "ways": [{"npc": "nonna", "say": "Delivered.", "reply": "Good. Did he measure it? He always measures it. Here, for your trouble.", "next": "done"}]}]},
	"clock": {"title": "The Correct Height", "giver": "ivo", "reward": 40,
		"offer": "The tower is shorter than it was. Not wrong: shorter. Give it something back, before the hours start to fall off.",
		"stages": [{"hint": "Give the Correct Clock Tower any size at all. Or ask Mr. Pell what he measures every morning.",
			"ways": [
				{"when": {"type": "give", "kind": "clock"}, "text": "The tower stands a little straighter. The bells sound almost grateful.", "next": 1, "how": "topped up a clock tower"},
				{"npc": "pell", "say": "Is your bank shrinking too?", "reply": "Keep your voice down. Yes. Two millimetres a week. I moved the ruler. Then I found the ruler had shrunk.", "next": 1, "how": "discovered that the bank is shrinking as well"}]},
			{"hint": "Talk to Ivo Lathe.", "ways": [{"npc": "ivo", "say": "It is not only your tower.", "reply": "Then it is everything. Somebody is taking the size out of the whole city, a sliver at a time. I will keep measuring.", "next": "done"}]}]},
}
