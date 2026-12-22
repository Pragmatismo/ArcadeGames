extends RefCounted
## Every number that affects how the game feels lives here.
## The F2 menu builds its sliders from this list, so adding a line adds a slider.
## [key, label, min, max, step, default, tooltip]

const SAVE_PATH := "user://turbo_luke_tuning_v3.txt"

const GROUPS := [
	["LUKE'S HEALTH", [
		["heal_rate", "Healing speed", 0, 40, 0.5, 4, "Damage healed per second. 0 means it never heals during a level"],
		["heal_wait", "Wait before healing", 0, 20, 0.5, 3, "Seconds without being hit before healing starts"],
		["gem_heal", "Health in a crystal", 0, 50, 1, 6, "NORMAL only. The healing sliders above are for EASY"],
		["swing_damage", "Bat damage", 0, 60, 1, 15, "Luke can take 100"],
	]],
	["SPEED", [
		["cruise_speed", "Cruise speed", 15, 90, 1, 44, "Speed Luke reaches by himself, without turbo"],
		["top_speed", "Turbo top speed", 30, 150, 1, 78, "Speed with turbo held"],
		["accel", "Acceleration", 5, 100, 1, 26, "How quickly he gets to cruise speed"],
		["turbo_accel", "Turbo acceleration", 5, 160, 1, 38, "How hard turbo kicks"],
		["coast_drag", "Natural slow down", 0, 40, 0.1, 0.5, "0 keeps speed forever once you have it"],
		["over_drag", "Slow down above turbo speed", 0, 40, 1, 7, "Fades slingshot boosts back to turbo top speed"],
		["brake_power", "Brake power", 5, 120, 1, 16, "S with no steering"],
	]],
	["STEERING", [
		["turn_slow", "Turning at low speed", 30, 240, 1, 95, "Degrees per second"],
		["turn_fast", "Turning at top speed", 10, 200, 1, 44, "Degrees per second. Lower makes the scarf matter more"],
		["steer_response", "Steering response", 1, 30, 0.5, 6, "Low is heavy and smooth, high is twitchy"],
		["grip", "Grip", 0.5, 15, 0.1, 4.2, "Low slides, high is on rails"],
		["slide_grip", "Powerslide grip", 0.1, 8, 0.1, 2.2, "Grip while holding S and steering"],
		["slide_turn", "Powerslide turning", 1, 4, 0.05, 1.6, "Multiplies turning during a powerslide"],
		["slide_keep", "Speed kept in slides", 0, 1, 0.01, 0.93, "1 loses nothing when sliding"],
	]],
	["HEAT", [
		["heat_gain", "Turbo heat per second", 2, 80, 1, 21, "The gauge holds 100"],
		["heat_cool", "Cooling per second", 0, 40, 0.5, 6, "When turbo is off"],
		["cutout_time", "Engine cut-out time", 0.3, 5, 0.1, 1.6, "Seconds without engine after overheating"],
		["cutout_drag", "Cut-out slow down", 2, 60, 1, 12, "How quickly speed drops with no engine"],
		["burn_from", "Heat needed to burn", 0, 90, 1, 25, "Exhausts burn raiders above this heat"],
		["burn_rate", "Burn power", 10, 400, 5, 45, "How fast raiders catch fire"],
		["burn_cool", "Heat lost by burning", 0, 100, 1, 20, "Heat moved out of Luke's engine per second"],
	]],
	["SCARF: GRAPPLE", [
		["reach_cold", "Reach when cold", 10, 90, 1, 34, "Metres"],
		["reach_hot", "Reach at redline", 10, 130, 1, 56, "Metres"],
		["throw_time", "Throw speed", 0.1, 1.5, 0.05, 0.4, "Seconds for the scarf to fly out and back when it hits nothing"],
		["throw_width", "Catch width", 1, 15, 0.5, 5, "How near the flying scarf must pass to grab something"],
		["zip_pull", "Pull towards posts in the air", 0, 150, 5, 60, "Grab a post while flying off the vert ramp to haul Luke back in"],
		["swing_reel", "Swing pull-in", 0, 50, 1, 6, "How fast the scarf shortens during a swing"],
		["swing_min", "Tightest swing", 4, 40, 1, 11, "Smallest swing radius in metres"],
		["swing_hold", "Longest hold", 0.5, 8, 0.1, 3, "Seconds before the scarf lets go"],
		["sling_boost", "Slingshot boost", 0, 60, 1, 14, "Speed added on release"],
		["sling_cool", "Slingshot cooling", 0, 80, 1, 18, "Heat lost on release"],
	]],
	["SCARF: TUG OF WAR", [
		["raider_weight", "Raider weight", 0.5, 8, 0.1, 2.4, "Higher is harder to drag about"],
		["tug_power", "Scarf strength", 10, 250, 5, 90, "The most it can pull"],
		["tug_luke", "Pull felt by Luke", 0, 2, 0.05, 0.4, "How much the raider drags Luke about"],
		["tug_reel", "Reel-in speed", 0, 40, 0.5, 13, "How fast the two bikes are drawn together. Turbo adds half again"],
		["tug_hold", "Longest hold", 1, 20, 0.5, 7, "Seconds before the scarf lets go"],
		["burn_range", "Burn distance", 3, 15, 0.5, 7, "How close a grabbed raider must be for the jets to burn it"],
		["burn_held", "Burn boost when grabbed", 0.2, 5, 0.1, 1.1, "Multiplies burn power on a grabbed raider"],
		["crash_damage", "Crash damage", 0, 10, 0.1, 2.2, "Damage per unit of impact speed. Raiders can take 100"],
		["topple_rate", "Pull off balance", 0, 200, 5, 90, "How fast a hard pull uses up a raider's balance. They have 100"],
		["fling_power", "Fling power", 5, 100, 1, 16, "How hard a raider is thrown on release"],
	]],
	["SCARF: JUMP AND DEFEND", [
		["jump_power", "Jump power", 4, 40, 0.5, 13, ""],
		["jump_drift", "Sideways jump drift", 0, 40, 1, 11, "Side push when jumping while steering"],
		["gravity", "Gravity", 10, 90, 1, 34, "Also affects ramp jumps"],
		["defend_radius", "Defend reach", 3, 30, 0.5, 11, "Metres"],
		["defend_time", "Defend swipe time", 0.1, 1.2, 0.05, 0.35, "How long the swipe stays active"],
		["defend_cooldown", "Defend recovery", 0, 2, 0.05, 0.3, "Wait before the next swipe"],
		["defend_cool", "Deflect cooling", 0, 60, 1, 12, "Heat lost by hitting a rocket"],
		["deflect_luck", "Deflect luck", 0, 1, 0.05, 0.65, "Chance a hit rocket goes after a raider"],
	]],
	["TUMBLING", [
		["tumble_time", "Tumble lasts", 0.3, 6, 0.1, 2.0, "Seconds before the bike blows up"],
		["tumble_reach", "Bowling width", 2, 12, 0.2, 5.4, "How near a tumbling bike must pass to take out a mate"],
		["tumble_chain", "Longest chain", 0, 6, 1, 2, "How many times a tumble can pass from bike to bike"],
		["tumble_mates", "Mates per tumble", 0, 8, 1, 2, "How many others each tumbling bike can take down"],
		["tumble_bounce", "Tumble bounce", 0, 30, 0.5, 10, "How high tumbling bikes leap"],
	]],
	["FLAME TRAIL", [
		["flame_time", "Trail lasts", 0.2, 6, 0.1, 2.2, "Seconds"],
		["flame_width", "Trail width", 1, 10, 0.2, 4, "Metres"],
		["flame_burn", "Trail burn power", 10, 400, 5, 110, "Heat per second for raiders in it"],
		["jet_length", "Jet flame reach", 0, 40, 1, 15, "The flamethrower straight behind Luke"],
	]],
	["ARENA AND JUMPS", [
		["vert_size", "Vert ramp size", 8, 40, 1, 20, "Radius of the curve. Press Rebuild arena"],
		["vert_gravity", "Vert gravity", 15, 120, 1, 48, "Lower means higher, longer air"],
		["vert_steer", "Vert air drift", 0, 80, 1, 24, "Steering along the ramp in the air"],
		["arena_size", "Arena size", 350, 900, 10, 520, "Radius in metres. Press Rebuild arena to see it"],
		["ditch_depth", "Ditch depth", 0, 12, 0.5, 5, "Press Rebuild arena to see it"],
		["launch_cap", "Biggest launch", 5, 60, 1, 24, "Limits how high slopes and ramps throw you"],
		["bank_pull", "Bank turning help", 0, 4, 0.1, 1.2, "How strongly slopes steer Luke round"],
	]],
	["RAIDERS", [
		["raider_count", "Pack size", 0, 24, 1, 8, "8 is normal. Levels add to this"],
		["kill_target", "Wrecks to open tunnel", 1, 60, 1, 12, "For level 1. Later levels ask for more"],
		["raider_speed", "Raider speed", 15, 130, 1, 60, ""],
		["raider_accel", "Raider agility", 10, 150, 1, 44, ""],
		["pack_turn", "Pack turning circle", 5, 150, 1, 32, "Degrees per second. Lower is easier to out-fly"],
		["pack_gap", "Formation spacing", 5, 25, 0.5, 8.5, "Metres"],
		["driver_skill", "How well they drive", 0, 1, 0.05, 1, "When calm. 0 is the old lot, who crashed by themselves all the time"],
		["nerve_hit", "How easily they panic", 0, 3, 0.1, 1, "From being grabbed, burned, or having Luke cut through the group"],
		["nerve_back", "Time to calm down", 0.5, 20, 0.5, 6, "Seconds from blind panic to driving properly"],
		["swing_range", "Bat reach", 3, 20, 0.5, 8, "Metres"],
		["swing_gap", "Time between swings", 0.2, 5, 0.1, 1.1, "Seconds"],
		["rocket_gap", "Time between rockets", 0.5, 15, 0.1, 4.5, "Seconds"],
		["stream_size", "Missiles in a stream", 1, 20, 1, 6, "Hornets fire this many at a time"],
		["mine_gap", "Time between mines", 0.3, 10, 0.1, 2.2, "Seconds"],
		["level_pace", "Speed-up per level", 0, 0.2, 0.01, 0.04, "0.04 makes everyone 4% faster and meaner each level"],
		["rocket_speed", "Rocket speed", 30, 200, 1, 96, ""],
		["rocket_turn", "Rocket homing", 0, 240, 1, 75, "Degrees per second"],
		["caught_speed", "Danger speed", 0, 60, 1, 20, "Below this, nearby raiders swarm Luke"],
		["caught_rate", "Swarm damage", 0, 100, 1, 22, "Per raider, per second. Luke can take 100"],
	]],
	["BOSSES", [
		["boss_damage", "Damage bosses take", 0.2, 5, 0.1, 1, "Multiplies everything that hurts them. Higher is an easier fight"],
		["boss_strike", "Thrown raider damage", 0, 60, 1, 14, "They have 100, and never heal"],
		["boss_crash", "Crash damage", 0, 60, 1, 12, "Spinning or charging into something solid"],
		["boss_spin", "Spin-out damage", 0, 40, 1, 6, "Just for being hauled off line"],
		["boss_burn", "Burn damage", 0, 30, 0.5, 4, "Per second in the jets"],
		["boss_missile", "Returned missile damage", 0, 30, 0.5, 2, "For each small one"],
		["boss_steady", "Hauling to spin them out", 0.3, 8, 0.1, 2, "Seconds of hard pulling. Much quicker during a charge"],
		["boss_grip", "Hold before they shake you off", 0.5, 12, 0.1, 4, "Seconds"],
		["boss_calm", "Rest between attacks", 0.2, 4, 0.1, 1, "Multiplies the breathers. Higher is an easier fight"],
		["boss_speed", "Speed", 20, 120, 1, 60, "Goes up a little as the bar goes down"],
		["boss_charge", "Charge speed", 50, 220, 1, 110, ""],
		["oil_burn", "Burning oil", 0, 100, 1, 26, "Damage a second to Luke for driving through it. Jump it instead"],
		["twin_drag", "Twins: how hard they hang on", 0, 3, 0.1, 1, "Slows him, pulls him about and shocks him"],
		["throw_help", "Throw aim help", 0, 1, 0.05, 0.6, "Bends a thrown raider towards the boss. 0 is off"],
	]],
	["CAMERA", [
		["cam_dist", "Distance", 4, 30, 0.5, 10.5, ""],
		["cam_height", "Height", 1, 20, 0.25, 4.75, ""],
		["cam_follow", "Turn follow", 1, 25, 0.5, 6, "Low swings wide, high is locked behind"],
		["cam_fov", "Field of view", 40, 110, 1, 72, ""],
		["cam_fov_speed", "Extra view at speed", 0, 50, 1, 24, "Widens the view at top speed"],
		["cam_tilt", "Lean into turns", 0, 25, 0.5, 7, "Degrees"],
		["cam_shake", "Shake", 0, 3, 0.05, 1, ""],
		["replay_speed", "Crash cam speed", 0.15, 1, 0.05, 0.55, "1 is full speed, lower is slower motion"],
		["replay_dist", "Crash cam distance", 8, 80, 1, 30, "How far back the crash cam stands"],
		["replay_zoom", "Crash cam width", 5, 50, 1, 17, "How much of the scene it takes in, in metres"],
		["volume", "Sound volume", 0, 1, 0.05, 0.6, ""],
	]],
	["PICTURE: TURN THESE DOWN IF IT STUTTERS", [
		["sharp", "Resolution", 0.4, 1, 0.05, 1, "1 is full. Only the 3D picture gets softer; the lettering stays crisp"],
		["edges", "Edge smoothing", 0, 2, 1, 2, "2 is smoothest, 0 is off. The one to try first on a small graphics card"],
		["smoke", "Smoke and fire", 0.2, 1, 0.1, 1, "How much of it there is"],
	]],
]

static var v := {}
static var defs := {}
## Which control style and action view are in use. Saved and copied along with the sliders.
static var opts := {"controls": 1, "view": 1, "mode": 1}

static func setup() -> void:
	for g in GROUPS:
		for d in g[1]:
			defs[d[0]] = d
			v[d[0]] = float(d[5])
	if FileAccess.file_exists(SAVE_PATH):
		from_text(FileAccess.get_file_as_string(SAVE_PATH), true)

static func reset() -> void:
	for k in defs:
		v[k] = float(defs[k][5])
	save()

static func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(to_text())

static func is_changed(k: String) -> bool:
	return absf(v[k] - float(defs[k][5])) > 0.0001

static func to_text() -> String:
	var out := "TURBO LUKE SETTINGS v1\n\n[STYLE]\ncontrols = %d   # %s\nview = %d   # %s\nmode = %d   # %s\n" % [
		opts.controls, load("res://turbo_luke/controls.gd").NAMES[opts.controls],
		opts.view, load("res://turbo_luke/views.gd").NAMES[opts.view], opts.mode, ["EASY", "NORMAL"][opts.mode]]
	for g in GROUPS:
		out += "\n[%s]\n" % g[0]
		for d in g[1]:
			var k: String = d[0]
			out += "%s = %s" % [k, String.num(v[k], 3)]
			if is_changed(k):
				out += "   # was %s" % String.num(float(d[5]), 3)
			out += "\n"
	return out

## Reads the same text that to_text() writes. Returns how many settings it found.
## only_changed skips values nobody touched, so improved defaults still come through.
static func from_text(txt: String, only_changed := false) -> int:
	var n := 0
	for line in txt.split("\n"):
		var bits := line.split("#")[0].split("=")
		if bits.size() == 2 and opts.has(bits[0].strip_edges()):
			opts[bits[0].strip_edges()] = clampi(int(bits[1]), 0, {"controls": 3, "view": 4, "mode": 1}[bits[0].strip_edges()])
			n += 1
			continue
		if only_changed and not line.contains("# was"):
			continue
		if bits.size() != 2:
			continue
		var k := bits[0].strip_edges()
		var num := bits[1].strip_edges()
		if defs.has(k) and num.is_valid_float():
			v[k] = clampf(num.to_float(), defs[k][2], defs[k][3])
			n += 1
	return n
