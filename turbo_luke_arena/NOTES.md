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

## EASY and NORMAL
Left and right pick one on the title screen and on the wiped-out screen; it's in F2 too. The best score is kept separately for each.

- **EASY**: Luke heals by himself after a few seconds without a knock.
- **NORMAL**: only crystals heal. `Health in a crystal` in F2 sets how much. Bosses spill crystals whenever a big piece comes off them.

## Replay
The last five minutes are always being recorded, so nothing has to be switched on.

| Key | |
|---|---|
| B | While playing: mark this moment, to find it later |
| V | Open the replay, from the game or the wiped-out screen. V or Esc goes back to exactly where you were |
| 1 2 3 4 | Camera: as you played it, follow, fly, from above |
| Space, left and right, `,` and `.` | Play and stop, five seconds either way (one with Shift), one frame |
| Up, down | Speed |
| `[` `]` | Last or next thing that happened: a wreck, a knock or a mark |
| Tab, or click someone | Who to follow |
| Drag and wheel | Look round, closer and further. In fly, W A S D Q E move |
| L | Labels: what each raider is thinking, and how rattled they are |

On the timeline gold is a wreck Luke caused, violet is one they managed by themselves, and red is Luke being hurt. `Save this replay` writes a `.tlr` file (about 400 KB a minute) into the game's user folder, and `Show saved files` opens that folder. `replay.gd` does it all.

## Seeing the old look
`main` has the new look. The prototype's look is kept on the `old-look` branch, as it was before the art went in. To have both side by side:

```
git fetch
git worktree add ../ArcadeGames-old old-look
```

That makes a second folder next to this one. Open `turbo_luke_arena/project.godot` in each. The old one doesn't have anything added since.

## The art
**The idea:** a 1940s pin-up airbrush artist who woke up in 1987. Creamy highlights, violet shadows and hard rim light on the people and machines; neon, chrome and a permanent sunset behind them.

**Colours mean something**, so the picture can be read at 200 mph:

| Colour | Means |
|---|---|
| Teal and white | Luke, and anything he can use: posts, crystals, the way out |
| Gold | Edges and ramp lips: things to launch from |
| Orange stripes | Jump it or smash it |
| Hot pink glow, stacks of televisions | Smash it |
| Red with a flame | It explodes |
| Plain dark blue | Solid. Go round |
| Orange and red machines with a hot rim light | Trouble |

- Ground and sky stay dark or soft where the action is, so bright always means "look here".
- Each level has one palette (`levels.gd`): sky, sun, clouds, ground, grid, zigzag and wall. Change it there and everything follows.

**Kept light on purpose.** No real-time lights, shadows or glow pass: the light is painted into the models and shaders. Scenery is drawn in batches, and effects are done by the graphics card. It asks for about half as many draw calls as the old look, with a third as many nodes. If a machine still struggles, the PICTURE group at the bottom of F2 has edge smoothing, resolution and smoke. `Show FPS` is up at the top.

## The opening
14.3 seconds, any key skips it, and it plays again if the title is left alone for 45 seconds. F2 has a button for it too.

Stella at Turbo Command calls Luke; he snaps his goggles down; The Backfires chase him to their own blockade and he jumps it.

- `intro.gd` is the film. The cuts, lines and mouth shapes are listed at the top.
- `art/intro.ogg` is the soundtrack. The voices are made by a computer, as stand-ins. To use actors, put recordings with the same names in `art_source/voices/` and run `soundtrack.py`. It prints new mouth shapes to paste into `intro.gd`.

## Making the art again
Everything in `turbo_luke/art/` is made by the scripts in `art_source/`, which Godot ignores. You only need them to change something.

| Script | Makes |
|---|---|
| `luke.py`, `raiders.py`, `charlie.py`, `bosses.py`, `props.py` | The 3D models. Shared parts are in `kit.py`, `parts.py`, `people.py` and `figure.py` |
| `sky.py`, `textures.py`, `decals.py`, `ads.py`, `logo.py` | Clouds, smoke and fire, paintwork, billboards, logo |
| `portraits.py` (Stella, Luke, Gemma, Charlie), `portraits2.py` (the rest), then `paintover.py` | The portraits: photographed in 3D, then painted over |
| `voices.py`, then `soundtrack.py` | The opening's voices and music |

They need Python with `bpy`, `numpy`, `scipy`, `opencv-python`, and a C compiler. The people also need the free MakeHuman body data (`mpfb2`), whose location is set at the top of `people.py`.

## Credits
- Body shapes: MakeHuman, CC0
- Lettering: Kanit (Cadson Demak) and Mr Dafoe (Sudtipos), both under the Open Font License, in `art/fonts`. The logo is drawn from TeX Gyre Heros
- Stand-in voices: Kokoro, Apache 2.0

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

**Calm and rattled.** Left alone they drive well: they look ahead and steer round things. Luke is what puts them off. Every grab, wreck, blast and fast pass through the middle of them takes some of their nerve, and a rattled raider spots things late, swerves and weaves into its mates. It comes back over a few seconds. So the pile-ups are his doing. `How well they drive`, `How easily they panic` and `Time to calm down` are sliders under RAIDERS.

| Kind | From level | What they're like |
|---|---|---|
| Bruiser | 1 | Bats and bars. The backbone of the pack |
| Rocketeer | 1 | One big rocket at a time |
| Skimmer | 2 | Fast, light, darts in from far off. Tips over easily |
| Big Bertha | 4 | Huge hammer, slow to turn, very hard to tip. Takes two rockets to finish |
| Hornet | 6 | Streams of six small missiles. One good whip can send a whole stream back |
| Mine layer | 6 | Races ahead and drops mines, which hurt raiders too |
| Trooper | 10 | Turbo Command's own. Quick, and nobody told them to panic |

To add a kind, add a line to `KINDS` in `raider.gd` and put it in a level's `foes`.

## Levels
All in `levels.gd`: shape, colours, clutter, who turns up, what's said over the radio.

| | Level | |
|---|---|---|
| 1 | Rustbowl Flats | A big bowl, ditches, rollers |
| 2 | The Drains | Twin half-pipes and a river. Skimmers |
| 3 | Charlie's Pit | **Carburetor Charlie** |
| 4 | Scrapheap Skatepark | Five bowls, two half-pipes. Big Berthas |
| 5 | The Substation | **The Sparkplug Twins** |
| 6 | Missile Row | Walls and towers. Hornets and mine layers |
| 7 | Mother's Yard | **Big Bertha's Mother** |
| 8 | Redline Ridge | Everybody at once |
| 9 | The Last Gasoline | **Gasoline Gemma** |
| 10 | Turbo Command | **The Juggernaut** |

After that it goes round again, faster and with bigger packs. Dying carries on from the same level with the score back at zero. F2 has a button for each boss.

## Bosses
One health bar in three parts. It only ever goes down. The basic rules are in `boss.gd`, and each boss bends them:

| What hurts them | Out of 100 |
|---|---|
| Throwing one of their own crew at them, or swinging him into them | 14 |
| Crashing while spinning or charging: towers, rocks, the edge ramp | 12, or 5 for a fuel drum |
| Being hauled on with the scarf until they spin out | 6, and then they often crash too |
| Fire: jets or the flame trail | about 4 a second |
| Missiles whipped back | 2 each |

Each boss also has its own `stamina`, which divides all of that.

- The crew is replaced quickly, because they're the ammunition. A thrown raider bends towards the boss, so a rough aim is enough.
- Every third of the bar breaks something off and makes the boss faster and meaner.
- All of it is in F2 under BOSSES. `Damage bosses take` and `Rest between attacks` are the quickest ways to make the fight easier or harder.
- To add a boss, write a script that extends `boss.gd` with a model and some moves, add it to `BOSSES` in `main.gd` and name it in a level.

**Carburetor Charlie** (`charlie.gd`) changes with every carburettor he loses:
1. A red line shows where he's about to charge. Get a tower or the edge ramp in the way. Short streams of missiles.
2. His crew close in round him as a shield. Pull one away and hit him through the gap. His side pipes belch fire if you sit beside him.
3. On fire: faster, charges twice, leaves burning oil (jump it), and spins out far more easily.

**The Sparkplug Twins**, Zip and Zap (`twins.gd`), share one bar.
- They weave round each other, then split and sweep a live wire back at Luke. Jump it, or whip it as it arrives (Q or E).
- If it catches him they hang on either side: he's slower, his steering wanders and they shock him. They aren't looking where they're going, so steer one into something, or someone. After seven seconds they let go with a big one.
- A twin who's been smashed cartwheels off, and the other goes back for them. That's the time to grab one. Throwing one into the other is the best hit of all.

**Big Bertha's Mother** (`mother.gd`) is plated all round. The plan of her armour is at the end of her bar.
- Hit a plate with something heavy (crew, a missile sent back, a tower she swipes by mistake) and it comes loose and blinks. Hook it from that side and pull, and it rips off.
- Where it's gone the furnace shows, and there everything hurts her. Hooking a gap pulls her pipes out.
- She leans before she swipes, drops mines when he's behind her, and has an oven full of missiles. With a third left every plate shakes loose.

**Gasoline Gemma** (`gemma.gd`) rides like Luke.
- When she winds up her whip a ring closes on her side of the screen. Q or E as it closes tangles her; then grab her and throw her into something. Miss it and she slings him. Q or E also cuts him loose.
- She swings round posts and comes straight at him, and burns the road in front of him.
- With a third left she sends the crew home and it's just the two of them.

**The Juggernaut** (`juggernaut.gd`), with Gemma on Luke's side (`friend.gd`).
- Three cores behind hatches. Stella opens them one at a time; a thrown trooper or a big rocket sent back blows one open too.
- Hook an open core and pull. Gemma takes the other side and pulls the opposite way. Turbo helps.
- With all three out: hook Gemma, and she throws him straight through it.

`light.gd` is what the Twins and Gemma share: bosses on bikes, who can be thrown about.

**How hard are they?** A test bot that plays roughly like someone new, and never parries a bat, was run against each of them on NORMAL. It beat Charlie 13 times in 16, the Twins 5 in 8, Mother 6 in 14, Gemma 3 in 8 and the Juggernaut 3 in 8. Its wins took between 40 seconds and three and a half minutes. If one feels wrong, change `stamina` at the top of its file, or `soft` for its level (how hard the crew and rockets hit).

## The story
- Commander Redline of Turbo Command has Luke delivering crystals to outposts "cut off by the Backfires". In fact Redline cut the power himself, and the crystals are going into the Juggernaut, one machine to own every road there is.
- Gemma was Turbo Command's best rider and taught Stella to drive. She found out, and left. The Backfires are what she built instead. Stella was told she'd sold them out.
- It comes out a line at a time over the radio, and in a short scene after each boss (`story.gd`). Space hurries a scene along and Esc skips it.
- Every line is in `levels.gd`: `radio` when a level starts, `scene` and `won` after its boss. What the bosses shout is at the top of, or inside, their own files. All of it is easy to change if it clashes with the bigger story.

## Luke's health
Bats, rockets and crashes fill the danger bar. On EASY it heals slowly, and only after three seconds without a knock. On NORMAL only crystals do it. The numbers are at the top of F2.

## Decided
- Set in Luke's golden era, before he is knighted: goggles, scarf, chequers, jetbike.
- He carries turbo crystals to besieged outposts. "You're our only hope!"
- Battle zone (rough ring), then tunnel dash, then the next zone. A boss every other zone, and an outpost saved.
- Rivals are The Backfires: hot leather and grease, led by Gasoline Gemma, with Carburetor Charlie as first boss. The real villain is Commander Redline.
- Art: Petty-style airbrushed pin-ups for the people. Neon zigzags, chrome and jet flame for everything else.
- Luke's voice at Turbo Command is Stella. Gemma does the gloating when he's wiped out, and Charlie on his own level.
- Single player first. Head-to-head maybe later.

## In the game so far
Large zone with a vert ramp all the way round, drainage ditches, curved banks, big jumps, breakable walls and scrap towers. Tunnel dash with four slingshot corners, heat, all scarf moves, flame trail, six kinds of raider, five bosses, a story with an ending, replays, two modes, ramps, barricades, fuel drums, crystals, scoring, combos, tuning menu.

## Not built yet
Voices for the scenes after the opening, outposts you can see, leaderboard with initials, music during play and proper sound effects.

## The arena
- About 1 km across. `Arena size` and `Ditch depth` in F2 change it (press Rebuild arena).
- At cruise speed Luke drops into a ditch and ramps out. With turbo, or a well-timed jump, he clears it.
- The edge is a quarter pipe. Luke rides up, flies, and lands with the speed he left with.
- Slopes turn Luke as well as pulling him down, so banks help him corner. `Bank turning help` sets how much.
- The layout shifts from zone to zone.

## Questions to answer by playing
1. Do the raiders feel like good riders who fall apart because of Luke? Or have they gone too calm? See `How well they drive`.
2. NORMAL: are there enough crystals, and is each one worth going out of your way for?
3. The Twins: is being tied up fun or annoying? `Twins: how hard they hang on` is the slider.
4. Is it clear what to do about Mother's armour without reading this?
5. Gemma: is the moment to whip fair?
6. Does the last throw feel like an ending?

## Files
| File | What it does |
|---|---|
| `tuning.gd` | Every slider and its default. Add a line, get a slider |
| `player.gd` | Handling, heat and scarf moves |
| `raider.gd`, `pack.gd`, `rocket.gd` | Raiders, their formation, rockets |
| `boss.gd`, `light.gd` | What all bosses share, and what the ones on bikes share |
| `charlie.gd`, `twins.gd`, `mother.gd`, `gemma.gd`, `juggernaut.gd` | The bosses |
| `friend.gd` | Gemma on Luke's side |
| `cord.gd` | Live wires and whips |
| `story.gd` | The scenes after each boss, and the ending |
| `replay.gd` | Recording and the replay |
| `flames.gd` | Fire trails, his and theirs |
| `levels.gd` | Every level's layout, colours and line-up |
| `terrain.gd` | Shape of the ground: ditches, banks, bowls, half-pipes |
| `world.gd` | Vert ramp, obstacles, tunnel and collisions |
| `main.gd` | Game flow, contacts, scoring, camera |
| `controls.gd` | The four control styles |
| `views.gd` | The action views |
| `hud.gd`, `menu.gd` | Screen display and F2 menu |
| `intro.gd` | The opening film and the title screen |
| `look.gd`, `models.gd`, `batch.gd` | Materials and level colours, the 3D models, drawing lots of things at once |
| `scarf.gd`, `fx.gd`, `glints.gd` | Scarf cloth, explosions and smoke, shadows and pools of light |
| `sfx.gd`, `kit.gd` | Sounds, small helpers |
