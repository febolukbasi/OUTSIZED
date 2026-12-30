# OUTSIZED

A calm, cartoony city where size can be stolen, stored, traded and given away. Godot 4, for 1-8 players.

**Status: every feature in the plan exists in a first version.** It passes its automated tests, but nobody has played it on a real
graphics card, on Windows, or with sound on. Expect rough edges and things that need tuning. See "Things only you can test".

![Residents](screenshots/style_faces.png)
![The cat](screenshots/cat.png)
![Sofa race](screenshots/race.png)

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
| Ctrl | Crouch; slide while running |
| Q, R | Grapple, ragdoll |
| E, F, C | Ride or carry, pocket, throw (Ctrl+C puts down gently). Mouse wheel picks the pocket item |
| T, V | Chat, ping |
| E near a resident, then 1-9 | Talk, choose a reply |
| G | Use the selected gadget (hold for laser, blower and jet) |
| Tab, J, M | Bag and workbench, journal, map (also starts minigames and spectacles) |
| B, then 1-6 | Emotes |
| P, O | Photo mode, instant replay in slow motion |
| Y / N | Answer when a friend asks to resize, pocket or play with you |
| Esc | Menu, room code, settings, save and leave |

## Playing with friends
- **Same network or a VPN such as Tailscale:** choose "New city, with friends" and share the 10-character code.
- **Over the internet:** either forward the UDP port (24680), or run the included relay so nobody has to:
  `godot --headless --script tools/relay/relay_server.gd -- --port=24690`. Everyone enters its address in Settings; codes are then 6 letters.
The host finds the room code in the Esc menu, with a copy button.

**For you to decide later:** a small server for the relay (a monthly cost, plus HTTPS for a `wss://` address), or Steam
(needs a Steamworks account and its app fee). Neither has been set up.

## What there is to do
- **Tiny worlds (be 20 cm or less, press E):** fridge, rug, arcade machine, piano, vending machine, hydrant, wedding cake, suitcase, the bank's lock, and the shoebox.
- **Shoebox base:** put anything you shrank inside it and it stays. Keep a pizzeria there and the bell delivers.
- **34 gadgets** from pocketed parts, or coins for missing parts. Wheel, wing, rocket and leg kits turn any furniture into a vehicle.
- **5 spectacles:** the Cat, Bath Time, Red Light Green Light, the Big Steal, Size Storm. One starts by itself about every 7 minutes, or from the map.
- **4 minigames, alone or together:** hide and seek, sofa race, pigeon joust, car bowling.
- **38 residents, 19 quests**, and the main mystery, which begins with Ivo at the clock tower and has three endings.

## Decisions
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
5. **Difficulty:** tiny-world climbs and quests were tested by moving the player to each goal, not by playing the route.

## Progress
Tested automatically:
- [x] Resizing, conservation, pockets, tether, consent, saving, reconnecting, relay
- [x] Climb, slide, grapple, glide, ragdoll, drive, boats, flying, bus surfing, riding the metro
- [x] All 11 tiny worlds load, can be entered and left, and everything in them can be used
- [x] All 34 gadgets can be made; most effects are checked
- [x] All 5 spectacles and 4 minigames, start to finish
- [x] Main mystery to all three endings; about half of the quests played through, the rest checked for valid steps
- [x] Two real game processes: resizing, joust, the cat, pocketing and throwing a friend, a tiny world

Not tested, or known to be thin:
- [ ] More than two players at once, and the tram opening with several players
- [ ] A controller (buttons are mapped; menus need a mouse)
- [ ] The replay leaves traffic, crowds and residents in the present; only players and nearby objects rewind
- [ ] Giant lightning, flood and cat do not damage buildings

## Assets
All models, shaders, sounds and music are original and generated by code in this repository (`tools/bake_assets.py`). CC0.
To swap a model, put `assets/models/<kind>.glb` in place; it is scaled to fit.
