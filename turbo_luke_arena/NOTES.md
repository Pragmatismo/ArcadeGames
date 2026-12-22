# Turbo Luke: working notes

## Running it
Open `project.godot` in Godot 4.8 and press F5.

To add it to the main game, copy the `turbo_luke` folder to the root of that project (paths expect `res://turbo_luke/`) and instance `turbo_luke.tscn`. It can sit inside a SubViewport for the cabinet screen. It emits `game_over(score, zone)` when a run ends.

## Controls
| Action | Keyboard | Gamepad |
|---|---|---|
| Steer | A / D or arrows | Left stick |
| Turbo | W | Right trigger |
| Brake, or powerslide while steering | S | Left trigger |
| Grapple while steering, jump otherwise | Space | A |
| Defend left / right | Q / E | Bumpers |
| Tuning menu | F2 | |
| Restart / pause / mute | R / Esc / M | Back / Start |

## The core idea
Luke isn't stronger than the pack, he outclasses it. In range of the bats he lasts seconds. So he zooms past, whips round a pole, hooks one raider, drags it away from its mates and burns it while they wrestle side by side.

## The core loop
- Momentum: engines only add speed. Luke keeps what he has until he hits, grinds or climbs something. It should feel like dogfighting: turning circles and angles of attack.
- Turbo makes heat. Heat lengthens the scarf, and hot jets leave a trail of fire with a flamethrower straight behind.
- Burning raiders, slingshots, parries, deflections, crystals and vert air all cool the engine. At 100 heat it cuts out.
- Bats, rockets and crashes fill the danger bar. It drains once Luke is clear of the pack, or has one raider on its own.

## Raiders
- They ride in a goose-flight formation behind an invisible leader with a wide turning circle.
- Bruisers raise a bat or bar (it glows), then swing. Q or E parries. Rocketeers ride at the back.
- They take 100 heat or 100 crash damage. Crashes hurt far more when they are grabbed, thrown or burning.
- A grabbed raider blocks rockets.

## Decided
- Set in Luke's golden era, before he is knighted: goggles, scarf, chequers, jetbike.
- He carries turbo crystals to besieged outposts. "You're our only hope!"
- Battle zone (rough ring), then tunnel dash, then the next zone. Every third zone: a boss and an outpost saved.
- Rivals are The Backfires: hot leather and grease, led by Gasoline Gemma, with Carburetor Charlie as first boss.
- Art: Petty-style airbrushed pin-ups for title, intros and nose art. Neon zigzags and jet flame for the track.
- Single player first. Head-to-head maybe later.

## In the prototype
Large zone with a vert ramp all the way round, drainage ditches, curved banks, big jumps, breakable walls and scrap towers. Tunnel dash with four slingshot corners, heat, all scarf moves, flame trail, raider pack with Bruisers and Rocketeers, ramps, barricades, fuel drums, crystals, scoring, combos, tuning menu.

## Not built yet
Trappers, bosses, outposts, intro scene, leaderboard with initials, real art, music and proper sound.

## The arena
- About 1 km across. `Arena size` and `Ditch depth` in F2 change it (press Rebuild arena).
- At cruise speed Luke drops into a ditch and ramps out. With turbo, or a well-timed jump, he clears it.
- The edge is a quarter pipe. Luke rides up, flies, and lands with the speed he left with.
- Slopes turn Luke as well as pulling him down, so banks help him corner. `Bank turning help` sets how much.
- The layout shifts from zone to zone.

## Questions to answer by playing
1. Hit and run: is it thrilling, or is the pack too deadly or too easy to avoid?
2. Tug of war: is a raider heavy enough? See `Raider weight` and `Scarf strength`.
3. Vert: enough air? Is the camera clear at the top?
4. Is the turning circle right for dogfighting?
5. Do breakable walls turn up often enough to aim for?

## Files
| File | What it does |
|---|---|
| `tuning.gd` | Every slider and its default. Add a line, get a slider |
| `player.gd` | Handling, heat and scarf moves |
| `raider.gd`, `pack.gd`, `rocket.gd` | Raiders, their formation, rockets |
| `flames.gd` | Fire trail |
| `terrain.gd` | Shape of the ground: ditches, rim, banks |
| `world.gd` | Vert ramp, obstacles, tunnel and collisions |
| `main.gd` | Game flow, contacts, scoring, camera |
| `hud.gd`, `menu.gd` | Screen display and F2 menu |
| `scarf.gd`, `fx.gd`, `sfx.gd`, `kit.gd` | Scarf cloth, effects, sounds, mesh helpers |
