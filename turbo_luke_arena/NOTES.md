# Turbo Luke: working notes

## Running it
Open `project.godot` in Godot 4.8 and press F5.

To add it to the main game, copy the `turbo_luke` folder to the root of that project (paths expect `res://turbo_luke/`) and instance `turbo_luke.tscn`. It can sit inside a SubViewport for the cabinet screen. It emits `game_over(score, zone)` when a run ends.

## Controls
F3 swaps between four styles while you play. Steering (A / D), turbo (W), powerslide (S while steering) and F2 are the same in all of them.

| Style | Scarf | Jump | Defend |
|---|---|---|---|
| Classic | Space while steering | Space | Q / E |
| Quick Scarf | Space, always flies out | Shift | Q / E |
| Two Hands | Q left, E right | Space | Shift: spin all round |
| Sharpshooter | Left click where you point | Space | Right click: spin all round |

Gamepad: left stick steers, triggers are turbo and slide. Classic and Quick Scarf use A for the scarf, X to jump and the bumpers to defend. Two Hands throws with the bumpers, jumps with A and spins with X. Sharpshooter aims with the right stick, throws with the right bumper and spins with the left.

A thrown scarf catches the first thing it brushes past, and picks up crystals. It works in the air too: grab a post off the vert ramp to haul Luke back in, or take a raider up with you.

In the air above a bowl or half-pipe, jump again to go out over the top instead of dropping back in.

## Action views
F4 swaps between them: Off, Action cam (slow-motion replay, top left; speed, distance and width are sliders), Rear mirror (along the bottom), Look back (slow-motion shot of Luke with the crash behind him, for pile-ups and nothing smaller), Comic panels (freeze frames down the left).

## The core idea
Luke isn't stronger than the pack, he outclasses it. In range of the bats he lasts seconds. So he zooms past, whips round a pole, hooks one raider, drags it away from its mates and burns it while they wrestle side by side.

## The core loop
- Momentum: engines only add speed. Luke keeps what he has until he hits, grinds or climbs something. It should feel like dogfighting: turning circles and angles of attack.
- Turbo makes heat. Heat lengthens the scarf, and hot jets leave a trail of fire with a flamethrower straight behind.
- Burning raiders, slingshots, parries, deflections, crystals and vert air all cool the engine. At 100 heat it cuts out.

## Raiders
- They ride in a goose-flight formation behind an invisible leader with a wide turning circle.
- Bruisers raise a bat or bar (it glows), then swing. Q or E parries. Rocketeers ride at the back.
- They have 100 balance. A hard pull across their path uses it up, and then they go over: tumbling, bouncing and bowling into their mates. Let go of a wobbling one (under 75) and it goes over too. A tumbling raider still on the scarf is a wrecking ball.
- Each tumbling bike can take down two mates, and it can pass on twice. See the TUMBLING sliders.
- They take 100 heat or 100 crash damage. Crashes hurt far more when they are grabbed, thrown or burning.
- A grabbed raider blocks rockets.

| Kind | From level | What they're like |
|---|---|---|
| Bruiser | 1 | Bats and bars. The backbone of the pack |
| Rocketeer | 1 | One big rocket at a time |
| Skimmer | 2 | Fast, light, darts in from far off. Tips over easily |
| Big Bertha | 3 | Huge hammer, slow to turn, very hard to tip. Takes two rockets to finish |
| Hornet | 4 | Streams of six small missiles. One good whip can send a whole stream back |
| Mine layer | 4 | Races ahead and drops mines, which hurt raiders too |

To add a kind, add a line to `KINDS` in `raider.gd` and put it in a level's `foes`.

## Levels
All in `levels.gd`: shape, colours, clutter, who turns up, what's said over the radio.

1. **Rustbowl Flats**: a big bowl in the middle, ditches, rollers.
2. **The Drains**: twin half-pipes and a river. Skimmers arrive.
3. **Scrapheap Skatepark**: five bowls and two half-pipes. Big Berthas arrive.
4. **Missile Row**: walls and towers everywhere. Hornets and mine layers arrive.
5. **Charlie's Pit**: the boss.

After Charlie it goes round again, faster and with bigger packs. Dying carries on from the same level with the score back at zero.

## Bosses
One health bar in three parts. It only ever goes down. Every boss follows the same rules (`boss.gd`):

| What hurts them | Out of 100 |
|---|---|
| Throwing one of their own crew at them, or swinging him into them | 15 |
| Crashing while spinning or charging: towers, rocks, the edge ramp | 13, or 5 for a fuel drum |
| Being hauled on with the scarf until they spin out | 6, and then they often crash too |
| Fire: jets or the flame trail | about 4 a second |
| Missiles whipped back | 2 each |

- The crew rides around the boss and is replaced quickly, because they're the ammunition. A thrown raider bends towards the boss, so a rough aim is enough.
- Every third of the bar breaks something off and makes the boss faster and meaner.
- All of it is in F2 under BOSSES. `Damage bosses take` and `Rest between attacks` are the quickest ways to make the fight easier or harder.
- To add a boss, write a script that extends `boss.gd` with a model and some moves, add it to `BOSSES` in `main.gd` and name it in a level.

**Carburetor Charlie** (`charlie.gd`)
- A red line on the ground shows where he is about to charge. Get a tower or the edge ramp in the way.
- Short streams of missiles, longer each time he loses a carburettor.
- After the first carburettor goes, his side pipes belch fire if you sit beside him.

## Luke's health
Bats, rockets and crashes fill the danger bar. It heals slowly, and only after three seconds without a knock. Both numbers are at the top of F2.

## Decided
- Set in Luke's golden era, before he is knighted: goggles, scarf, chequers, jetbike.
- He carries turbo crystals to besieged outposts. "You're our only hope!"
- Battle zone (rough ring), then tunnel dash, then the next zone. Every fifth zone: a boss and an outpost saved.
- Rivals are The Backfires: hot leather and grease, led by Gasoline Gemma, with Carburetor Charlie as first boss.
- Art: Petty-style airbrushed pin-ups for title, intros and nose art. Neon zigzags and jet flame for the track.
- Single player first. Head-to-head maybe later.

## In the prototype
Large zone with a vert ramp all the way round, drainage ditches, curved banks, big jumps, breakable walls and scrap towers. Tunnel dash with four slingshot corners, heat, all scarf moves, flame trail, raider pack with Bruisers and Rocketeers, ramps, barricades, fuel drums, crystals, scoring, combos, tuning menu.

## Not built yet
Gasoline Gemma as a boss, outposts, intro scene, leaderboard with initials, real art, music and proper sound.

## The arena
- About 1 km across. `Arena size` and `Ditch depth` in F2 change it (press Rebuild arena).
- At cruise speed Luke drops into a ditch and ramps out. With turbo, or a well-timed jump, he clears it.
- The edge is a quarter pipe. Luke rides up, flies, and lands with the speed he left with.
- Slopes turn Luke as well as pulling him down, so banks help him corner. `Bank turning help` sets how much.
- The layout shifts from zone to zone.

## Questions to answer by playing
1. Is the crash cam slow and wide enough now?
2. Do the bowls and half-pipes keep the speed up, or get in the way?
3. Does each new kind of raider change how you play?
4. Charlie: is he about right now? Is throwing his crew at him fun?
5. Do the levels ramp up too fast, or not enough? See `Speed-up per level`.

## Files
| File | What it does |
|---|---|
| `tuning.gd` | Every slider and its default. Add a line, get a slider |
| `player.gd` | Handling, heat and scarf moves |
| `raider.gd`, `pack.gd`, `rocket.gd` | Raiders, their formation, rockets |
| `boss.gd`, `charlie.gd` | What all bosses share, and Carburetor Charlie |
| `flames.gd` | Fire trail |
| `levels.gd` | Every level's layout, colours and line-up |
| `terrain.gd` | Shape of the ground: ditches, banks, bowls, half-pipes |
| `world.gd` | Vert ramp, obstacles, tunnel and collisions |
| `main.gd` | Game flow, contacts, scoring, camera |
| `controls.gd` | The four control styles |
| `views.gd` | The action views |
| `hud.gd`, `menu.gd` | Screen display and F2 menu |
| `scarf.gd`, `fx.gd`, `sfx.gd`, `kit.gd` | Scarf cloth, effects, sounds, mesh helpers |
