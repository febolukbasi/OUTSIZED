# What to do next
Planning only; nothing here is built. Read this first in a new session, then the feedback section of `README.md`.

**Why the order is what it is:** the first real player said "I don't really like the game". There is already plenty in it,
so the first jobs are making the first ten minutes good and explaining things. New content comes last.

## How to work cheaply
- One stage per session. Finish, test, push, stop.
- Do not read the whole project. Each task names the file to start in.
- While working, run only `tools/check.sh` and the suites listed for the stage. Run all of `tests/run.sh` once, before the last push.
- One screenshot per visual change (`tests/shot.sh <name>`).
- After stages 1 and 2, wait for the owner to play before going on.

## Stage 1: fix what the player hit (small)
Suites: `core story feel`
1. **Fog at 6 cm.** Start: `burst()` in `scripts/gfx/fx.gd`, `_footstep` area of `scripts/player/player.gd`. First reproduce it with a shot of a 6 cm
   player running. Check whether particle size really follows the node's scale. If not, set the size on the process material. Also cap dust by
   how much of the screen it covers, and have no running dust below about 30 cm. Done when: the shot is clear.
2. **Pigeon through a building.** Start: curve points in `scripts/spectacles/opening.gd`. Add a test that samples the curve against building
   boxes with room for the wings, then move the points until it passes. Done when: the test passes for several seeds.
3. **Fullscreen.** On by default for new players, F11 to toggle, and a line for it in the Esc menu.
4. **Shrink and grow yourself.** Show Z and X beside the size jar at all times until each has been used three times.

## Stage 2: the first ten minutes (medium)
Suites: `story tale feel`
1. Teach one thing at a time, each by needing it: steal, grow, shrink to get through a gap, pocket a car, then Bernard.
2. Hide grapple, glide, somersault, slam and flow score until each is introduced. Each gets one short moment where it is the obvious answer
   (a gap to grapple, a roof to glide from). **If somersault still has no purpose after that, remove it.**
3. Climbing: a proper hand-over-hand pose, starting only when facing a wall and holding Space for a moment, with a small icon. Start: `M.CLIMB` in `player.gd`.
4. Fewer things on screen in the first ten minutes: no big event, tip or pop-up until Bernard has been met.
5. **Stop here and ask the owner:** what was fun, what was boring, where did you stop?

## Stage 3: speed (medium)
Suites: `core zones shows mp`
Measure first. Real numbers needed from the owner's PC: F3 in the plaza, downtown, as a 40 m giant, and in rain at night.
So far only processor time is known (about 2.4 ms a frame in the plaza, with no graphics card).
- **If the graphics card is the limit:** simpler shadows for far buildings, fewer lights with shadows at night, less overdraw from fog and particles,
  lower-detail crowds sooner, cheaper defaults for reflections and global illumination.
- **If the processor is the limit:** update far passers-by every few frames, put resting objects to sleep, spread chunk loading over more frames.
- **Loading:** warm up shaders on the loading screen so nothing hitches the first time it appears.
- Add a benchmark that visits those four places and writes one text file the owner can send back. This saves the most guessing.
- Pick quality automatically on first start.

## Stage 4: friends (small to medium)
Suites: `mp mp2 mp3 mp4 mp5 relay`
1. Try two real PCs over Wi-Fi, then Tailscale. Fix what breaks.
2. Clear messages when joining fails: wrong code, different version, blocked by the firewall.
3. Test two players resizing the same passer-by, and three or more players at once.
4. A ready-made Windows build, so friends do not need Godot. How to share it is the owner's decision.

## Stage 5: ideas, pick two or three at most
Every idea must use shrinking or growing as the point, not as decoration.
- **Heist night:** one giant lifts the roof, one tiny person opens the lock from inside, one drives the sofa. Different building each time.
- **Size tag:** whoever is "it" gets bigger with every catch, so they are stronger but easier to dodge.
- **Tiny golf in a giant's garden,** with holes that change size.
- **Lost property office:** residents ask for odd things back at the wrong size. Short jobs, endless supply, good for solo play.
- **Build a bridge:** cross the river with whatever you can grow, with limited size to spend.
- **Your own street:** things you leave resized become permanent, and residents comment and adapt.
- **Snow day** as a calm event: roll a snowball by moving size into it.
- **Prank shop:** a tiny doorbell, a huge squeaky chair.
- Smaller life touches: buskers, kites, residents chatting to each other, cars that brake.

## Think about cutting
Fewer good things beat many thin ones. Candidates: somersault, flow score, gadgets nobody uses, the weakest tiny worlds and minigames.
Decide after the owner has played, and ask before removing anything big.

## Rough size
| Stage | Size | Needs the owner? |
|---|---|---|
| 1 Fixes | one short session | A five-minute play afterwards |
| 2 First ten minutes | one or two sessions | Yes, their verdict decides the rest |
| 3 Speed | one session | Yes, frame rates from their PC |
| 4 Friends | one session | Yes, a friend with a PC |
| 5 New ideas | one session per idea | Pick the ideas |
