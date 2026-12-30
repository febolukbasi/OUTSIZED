# OUTSIZED

A calm, cartoony city where size can be stolen, stored, traded and given away. Godot 4, for 1-8 players.

**Status: every feature in the plan exists in a first version.** It passes its automated tests, and has had one short real playtest (see the feedback section), but little else is checked on a real
graphics card, on Windows, or with sound on. Expect rough edges and things that need tuning. See "Things only you can test".

**The idea:** your Sizer takes size out of one thing and puts it into another. Nothing is ever lost, so growing something means
shrinking something else. The city is an open sandbox: do what you like. If you want a story, talk to **Little Bernard**, the 20 m man
sitting beside the plaza. He explains everything and hands out the storyline.

![Little Bernard](screenshots/bernard.png)
![Balloon 9](screenshots/story_hut.png)
![Menu](screenshots/menu.png)
![The Founder](screenshots/founder.png)
![Dominoes](screenshots/dominoes.png)
![The Hand](screenshots/hand.png)
![Voltage by night](screenshots/voltage_night.png)
![Residents](screenshots/style_faces.png)

## Setup
1. Install **Godot 4.8 stable** (built with `4.8.stable.official.6b1d9928d`).
2. Import `project.godot` and press F5.

## Controls
| | |
|---|---|
| Hold left / right mouse | Steal size from / give size to what you point at. Hold longer for more; Ctrl cancels |
| Hold Z / X | Shrink / grow yourself |
| Middle mouse | Tether an object, then give to another to move size straight across |
| WASD, Shift, Space | Move, sprint, jump. Hold Space in the air to glide, or against a wall to climb |
| Ctrl | Crouch; slide while running; **slam** in the air (jump as you land to bounce higher) |
| Shift in the air | **Somersault**. Finish it and any fall is soft; land halfway and you ragdoll |
| Q, R | Grapple, ragdoll |
| E, F, C | Ride or carry, pocket, throw (Ctrl+C puts down gently). Mouse wheel picks the pocket item |
| T, V | Chat, ping |
| E near a resident, then 1-9 | Talk, choose a reply |
| G | Use the selected gadget (hold for laser, blower and jet) |
| Tab, J, M | Bag and workbench, journal, map (also starts minigames and spectacles) |
| B, then flick the mouse or press a number | Emotes |
| P, O | Photo mode, instant replay in slow motion |
| Y / N | Answer when a friend asks to resize, pocket or play with you |
| Esc | Menu, room code, settings, save and leave |
| F1, F3 | Controls, frame rate |

Keys can be changed in Settings. Linking different moves without stopping builds a **flow** score, worth coins when banked.
To skip the menu: `OUTSIZED.exe -- --new`.

## Playing with friends
- **Same Wi-Fi:** choose "Play with friends" and share the 10-character code.
- **Over the internet, free:** everyone installs Tailscale and joins the same Tailscale network (or the host shares their PC with them), then
  the same code works. With Tailscale on, the code uses its address, so friends on the same Wi-Fi need it too, or the host turns it off first.
- **Over the internet, without Tailscale:** either forward the UDP port (24680), or run the included relay so nobody has to:
  `godot --headless --script tools/relay/relay_server.gd -- --port=24690`. Everyone enters its address in Settings; codes are then 6 letters.
The host finds the room code in the Esc menu, with a copy button.

**For you to decide later:** a small server for the relay (a monthly cost, plus HTTPS for a `wss://` address), or Steam
(needs a Steamworks account and its app fee). Neither has been set up.

## The story
Six chapters, all from Little Bernard, always shown first in the corner with a marker on screen. Each is a puzzle about size with more than one answer:
1. **A Proper Lunch:** grow food until it is big enough for a giant.
2. **The Midnight Post:** stop a clockwork mouse, burgle a post office with a mouse-sized door, then make the letter big enough to read.
3. **An Honest Weight:** balance a scale with exactly 5 m of anything, yourself and friends included.
4. **Room at the Top:** reach a hut held up by balloons. Growing something under your feet throws you upwards.
5. **One Key, Three Locks:** one key, resized for a giant's lock, a person's and a pea's.
6. **The Man with the Jar:** find out who has been shrinking the city, and choose one of three endings.

Everything below is optional.

## What there is to do
- **Tiny worlds (be 20 cm or less, press E):** fridge, rug, arcade machine, piano, vending machine, hydrant, wedding cake, suitcase, the bank's lock, and the shoebox.
- **Shoebox base:** put anything you shrank inside it and it stays. Keep a pizzeria there and the bell delivers.
- **37 gadgets** from pocketed parts, or coins for missing parts. Wheel, wing, rocket and leg kits turn any furniture into a vehicle; balloons lift anything up to a small building.
- **10 spectacles:** the Founder (the plaza statue wakes up 170 m tall; climb him and open three valves), Dominoes (18 of them, up to nine storeys), the Cat, Bath Time, Red Light Green Light, the Big Steal, Size Storm, the Hand, Low Moon (low gravity), and gnomes that move when you look away. One starts by itself about every 7 minutes, or from the map.
- **6 minigames, alone or together:** Sticky Ball (roll up the city, everything is put back), hide and seek, sofa race, pigeon joust, car bowling, and Size Golf (grow the ball to go far, shrink it to fit the cup).
- **A large red button** on the plaza. The sign asks you not to press it. It only plays harmless jokes, including a pretend crash that ends by itself.
- **Twelve lost ducklings** within a few blocks of the plaza. They follow you home to the paddling pool.
- **Mischief:** 50 silly things worth trying, in the journal. **24 hidden hats**, with riddles in the wardrobe.
- **In the sky:** an airship that prints today's headline, four balloons, and a whale nobody mentions. All can be stood on.
- **39 residents and 18 errands** besides the story.

**Passers-by** (`scripts/life/`): 64 per block, some in pairs, some with dogs, umbrellas when it rains. They look, wave, dance and take photographs, talk in speech bubbles, fall over if you run into them, and can be shrunk (6 cm) or grown (12 m) with the Sizer. Being resized or knocked over is shared between players; glances and remarks are each player's own.

## Performance
Measured here without a graphics card, so these are workloads, not frame rates. Plaza view, High settings:

| | Before | Now |
|---|---|---|
| Triangles per frame, shadows included | 3.3 million | 0.46 million |
| Draw calls | 1,400 | about 530 |
| Game code and physics per frame | not measured | 1.3 ms average, 3.9 ms worst |
| Adding a city block while moving | up to 109 ms | about 1.3 ms, 5 ms worst |

Automatic resolution (Settings) lowers the render scale if the frame rate drops. `godot --headless --path . --fixed-fps 60 -- --test=perf` repeats the code timings.

## Decisions
- The sandbox is the game and the story is optional: one oversized storyteller gives all of it, nothing is locked behind it, and nothing expires.
- What Bernard eats, he grows by, and his extra size goes back at the end. Story objects return to where they started if lost.
- The Founder and the dominoes are moved by calculation, not physics, so every player sees the same thing and nothing jams.
- Each district has its own wall and roof colours, and things strung over its streets.
- The first goal after the opening is getting your own height back, beside somebody's abandoned lunch.
- Hats, mischief and records never expire and are never sold.
- Size is a whole number of millimetres along an object's longest side. A ledger must always sum to zero; tests check it.
- The look is cartoony and low-stimulation at the owner's request, not realistic, with a light layer of detail that fades with distance. Shake, flashes and warping start low.
- Creatures and storms borrow their extra size from the thief's jar (`props.vault`), so the ledger holds during spectacles too.
- Minigames may resize players, so friends are asked first, and everybody gets their own size back afterwards.
- Every landmark loses 0.3% of its height each morning (to 85% at most) until the mystery is settled.
- Tiny worlds are separate rooms magnified 30 times, far below the city, so physics stays stable at 6 cm.
- The metro is elevated, not underground.
- Players simulate their own movement; the host checks it and decides everything else.

## Windows build
With the 4.8 export templates installed: `godot --headless --export-release Windows build/windows/OUTSIZED.exe` (about 107 MB, git-ignored).

## Tests
- `tests/run.sh` runs everything: logic, two real game processes over ENet, and the same pair through the relay.
- `tests/shot.sh plaza,street` renders screenshots using a software Vulkan driver.

## Things only you can test
None of this could be checked where the game was built (no graphics card, speakers, mouse or Windows).
1. **Frame rate at 1080p** (F3 shows it). The goal is 60 FPS and it has **never been measured**. Try: standing in the plaza; driving downtown; as a 40 m giant;
   at night in rain; during Bath Time and Size Storm; with a friend connected. If it is low, try Settings, Quality, then Render scale.
2. **Feel:** mouse, resizing, climbing, driving, the pigeon and the jet blower.
3. **Sound and music**, including the hush before a resize.
4. **The Windows .exe**, and playing with a friend on another PC and over the internet.
5. **Difficulty:** tiny-world climbs and quests were tested by moving the player to each goal, not by playing the route. The story puzzles were solved with real resizing, but nobody has judged how hard or how much fun they are.

The plan for what comes next is in `NEXT.md`.

## Feedback from the first real playtest
Notes only: the owner asked for nothing to be added or changed for now. None of this is fixed. Overall verdict: **"I don't really like the game."**
- [ ] **Opening:** the pigeon flies through a building with the tram. Path: the curve points in `scripts/spectacles/opening.gd`.
- [ ] **Fog at 6 cm:** each step just after landing fills the screen with cloud. Suspected, not confirmed: the running dust
  (`burst("dust", ...)` in `scripts/player/player.gd`) is drawn far too big, or too near the camera, for a tiny player.
- [ ] **Grapple and somersault feel random:** nothing in the game introduces them or gives a reason for them. Explain them, or cut them.
- [ ] **Climbing looks random.** Needs a proper look at the animation and at when it starts.
- [ ] **Fullscreen was not found.** It exists (Settings, Fullscreen) but is off by default and easy to miss.
- [ ] **How to shrink was not clear.** It is hold Z, but the first minute only teaches stealing size.

## Progress
Tested automatically:
- [x] Resizing, conservation, pockets, tether, consent, saving, reconnecting, relay
- [x] Climb, slide, grapple, glide, ragdoll, drive, boats, flying, bus surfing, riding the metro
- [x] All 11 tiny worlds load, can be entered and left, and everything in them can be used
- [x] All 37 gadgets can be made; most effects are checked
- [x] All 10 spectacles and 6 minigames, start to finish
- [x] The storyline from first lunch to last page, with every listed trick for the mouse, the post office and the scale; two players for chapters 1 to 5
- [x] Main mystery to all three endings; about half of the quests played through, the rest checked for valid steps
- [x] Two real game processes: resizing, joust, the cat, pocketing and throwing a friend, a tiny world, clothes, slam, somersault, the Hand, Low Moon, the Founder, dominoes, sticky ball, the button and a duckling
- [x] The packed game (not Windows itself) runs from menu through the opening to control

Not tested, or known to be thin:
- [ ] More than two players at once, and the tram opening with several players
- [ ] A controller (buttons are mapped; menus need a mouse)
- [ ] The replay leaves traffic, crowds and residents in the present; only players and nearby objects rewind
- [ ] Giant lightning, flood and cat do not damage buildings
- [ ] Size Golf, the gnomes and the sky rides with a second player

- [x] Reactive crowds with speech bubbles (test suite `folk`; resizing and bumping passers-by is tested solo only)
- [ ] Ideas not started, on request: street scenes (buskers, kites), small incidents near the player, residents chatting to each other, traffic that brakes

## Assets
All models, shaders, sounds and music are original and generated by code in this repository (`tools/bake_assets.py`). CC0.
Fonts: Fredoka and Titan One, SIL Open Font License 1.1 (licence texts in `assets/fonts`).
To swap a model, put `assets/models/<kind>.glb` in place; it is scaled to fit.
