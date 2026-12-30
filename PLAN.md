# OUTSIZED: plan

**One rule:** size is an integer number of millimetres. It moves; it is never created or destroyed.
`Ledger.audit()` must return 0 at all times, and the tests check it.

| Stage | Contents |
|---|---|
| 0 | Resizing prototype, two connected players, tests |
| 1 | One polished district: tram opening, three scales, a tiny world, 5 NPCs, 3 quests, 5 gadgets, sofa car, pigeon mafia, cat chase |
| 2 | Whole city: 7 districts, landmarks, metro, traffic, crowds, weather |
| 3 | 30+ NPCs, quests with several solutions, memories, morning news |
| 4 | 25+ gadgets, furniture vehicles, shoebox base |
| 5 | Spectacles: flood, toy war, suitcase district, size storm |
| 6 | Minigames |
| 7 | Main mystery and climbing out |
| 8 | Polish: photo mode, replay, settings, music, performance |

## Look (changed at the owner's request)
Cartoony and calm, not realistic: think Totally Accurate Battle Simulator or Schedule 1. Flat soft colours, chunky shapes,
googly eyes, wobbly walks, plain sky. No detail textures, reflections or heavy post-processing. Camera shake, flashes and
warping start low and stay adjustable. This replaces the "blockbuster" visual style in the original brief.

## Architecture
- **Everything is a prop.** Lampposts, cars and whole buildings share one spec: `{id, kind, v, dims, base, size, xf, holder, slot}`.
- **The city is a pure function of the seed.** Untouched props are *dormant*: MultiMesh instances plus shapes on one static
  body per chunk. Touching one creates an *override*. Saves, late joins and reconnects only carry overrides.
- **Traffic, metro and crowds are pure functions of shared time**, so they cost no bandwidth until someone steals one.
- **The host decides everything that changes the world.** Clients simulate only their own body; the host checks its speed.
- **Tiny interiors** are separate places, magnified, so physics never runs at ant scale.
- **The connection layer** is `Transport`: ENet and a self-hostable relay today, Steam later.
