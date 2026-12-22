extends RefCounted
## Every level: its shape, its colours, what's lying about and who turns up.
## Positions are metres from the middle, for an arena of radius 520. North (the tunnel) is negative y.
##
## bowl: r floor radius, v wall height, skirt length of the outer slope, mouths gaps in the wall (degrees)
## half: a half-pipe. r half the floor width, half its half length, turn its direction (degrees)
## boss: which boss waits here. soft: scales the damage his crew do.
## wave: rollers you can pump over. box: a flat-topped jump.
## Colours: sky low, middle, top; sun top, bottom; haze is the horizon away from the sun;
## cloud lit, dark; shade is what shadows lean towards; zig is the painted zigzag.

const LEVELS := [
	{
		"seed": 1, "name": "RUSTBOWL FLATS", "kills": 0, "size": 8,
		"radio": [["GEMMA", "Well, well. Turbo Luke, all alone out here. Boys? Girls? Fetch."]],
		"foes": {"bruiser": 7, "rocketeer": 1}, "new": "",
		"ditch": true, "river": false, "berms": 7,
		"parks": [{"kind": "bowl", "at": [0, 0], "r": 62, "v": 15, "skirt": 44, "mouths": [90, 270]}],
		"waves": [{"at": [410, -20], "turn": 0, "half": 85, "w": 20}, {"at": [-410, -20], "turn": 0, "half": 85, "w": 20}],
		"boxes": [{"at": [165, 0], "top": 9, "side": 17, "h": 6}, {"at": [-165, 0], "top": 9, "side": 17, "h": 6}],
		"stuff": {"ramps": 16, "posts": 30, "rocks": 9, "walls": 20, "towers": 14, "bars": 8, "drums": 24},
		"sky": ["ff7a4d", "c0257f", "170a3f"], "sun": ["ffe27a", "ff2f7e"], "haze": "7a2a8a", "cloud": ["ffd0a0", "54186c"], "shade": "4a2a8c",
		"ground": ["0c0620", "2a1046"], "grid": "ff2f9e", "zig": "35e6d5", "wall": ["240c44", "8f2580"],
	},
	{
		"seed": 2, "name": "THE DRAINS", "kills": 5, "size": 9,
		"radio": [["GEMMA", "Cute scarf. Let's see it catch my Skimmers."]],
		"foes": {"bruiser": 5, "skimmer": 3, "rocketeer": 1}, "new": "skimmer",
		"ditch": true, "river": true, "berms": 7,
		"parks": [{"kind": "half", "at": [128, 0], "r": 19, "v": 12, "skirt": 24, "half": 92, "turn": 0},
			{"kind": "half", "at": [-128, 0], "r": 19, "v": 12, "skirt": 24, "half": 92, "turn": 0}],
		"waves": [{"at": [300, 280], "turn": 47, "half": 80, "w": 18}, {"at": [-300, 280], "turn": -47, "half": 80, "w": 18}],
		"boxes": [],
		"stuff": {"ramps": 18, "posts": 32, "rocks": 7, "walls": 16, "towers": 12, "bars": 10, "drums": 24},
		"sky": ["ffbf85", "2aa7a5", "06203f"], "sun": ["fff0b0", "ff7a5c"], "haze": "1d6f86", "cloud": ["ffd9b0", "14506b"], "shade": "1f5a8c",
		"ground": ["041520", "0d3442"], "grid": "2ee6f2", "zig": "ff7a3d", "wall": ["082a42", "1d8a94"],
	},
	{
		"seed": 5, "name": "CHARLIE'S PIT", "kills": 0, "size": 5, "boss": "charlie", "villain": "CHARLIE", "soft": 0.7, "card": "TOO HEAVY TO TIP.  THROW HIS CREW AT HIM",
		"scene": [["CHARLIE", "Beaten. By a man in a SCARF. Mother was right about me."], ["LUKE", "Outpost's got its lights back, Stella. Where next?"], ["COMMAND", "You're a marvel! The Commander says keep those crystals coming."], ["GEMMA", "And did the Commander say what they're FOR, handsome?"]],
		"won": [["COMMAND", "Outpost saved! Tunnel's open, Luke. Go, go, go!"], ["GEMMA", "You broke my favourite, Turbo Luke. Now I'm interested."]],
		"radio": [["CHARLIE", "Name's Carburetor Charlie. Three carbs, no brakes, and I never lose."], ["COMMAND", "He's too heavy to tip, Luke. Throw his own crew at him!"]],
		"foes": {"bruiser": 4, "skimmer": 1}, "new": "",
		"ditch": false, "river": false, "berms": 7,
		"parks": [{"kind": "bowl", "at": [0, 0], "r": 105, "v": 20, "skirt": 52, "mouths": [0, 90, 180, 270]}],
		"waves": [], "boxes": [{"at": [235, 235], "top": 11, "side": 19, "h": 7}, {"at": [-235, 235], "top": 11, "side": 19, "h": 7}, {"at": [235, -235], "top": 11, "side": 19, "h": 7}, {"at": [-235, -235], "top": 11, "side": 19, "h": 7}],
		"stuff": {"ramps": 8, "posts": 30, "rocks": 0, "walls": 10, "towers": 34, "bars": 0, "drums": 18},
		"sky": ["ffb03c", "d8302a", "2a0a26"], "sun": ["fff0b0", "ff5a1f"], "haze": "8a1f38", "cloud": ["ffc07a", "5a1030"], "shade": "4a2a7c",
		"ground": ["0d0718", "2c1234"], "grid": "ff6a1f", "zig": "ffe08a", "wall": ["340d22", "c23a2a"],
	},
	{
		"seed": 3, "name": "SCRAPHEAP SKATEPARK", "kills": 6, "size": 10,
		"radio": [["GEMMA", "You're costing me bikes, Luke. Berthas? Sit on him."], ["COMMAND", "Massive heat signatures ahead! They're slow, Luke. Out-turn them!"]],
		"foes": {"bruiser": 4, "skimmer": 2, "bertha": 2, "rocketeer": 1}, "new": "bertha",
		"ditch": false, "river": false, "berms": 5,
		"parks": [{"kind": "bowl", "at": [0, 0], "r": 74, "v": 18, "skirt": 46, "mouths": [0, 180]},
			{"kind": "bowl", "at": [196, 196], "r": 44, "v": 13, "skirt": 32, "mouths": [45, 225]},
			{"kind": "bowl", "at": [-196, 196], "r": 44, "v": 13, "skirt": 32, "mouths": [135, 315]},
			{"kind": "bowl", "at": [196, -196], "r": 44, "v": 13, "skirt": 32, "mouths": [135, 315]},
			{"kind": "bowl", "at": [-196, -196], "r": 44, "v": 13, "skirt": 32, "mouths": [45, 225]},
			{"kind": "half", "at": [285, 0], "r": 20, "v": 13, "skirt": 26, "half": 80, "turn": 0},
			{"kind": "half", "at": [-285, 0], "r": 20, "v": 13, "skirt": 26, "half": 80, "turn": 0}],
		"waves": [{"at": [0, 270], "turn": 90, "half": 80, "w": 22}, {"at": [0, -270], "turn": 90, "half": 80, "w": 22}],
		"boxes": [],
		"stuff": {"ramps": 12, "posts": 30, "rocks": 4, "walls": 16, "towers": 12, "bars": 6, "drums": 20},
		"sky": ["ffc95c", "e0457e", "3a1060"], "sun": ["fff6c8", "ff8a3d"], "haze": "a03a7a", "cloud": ["ffedc0", "8a2f6a"], "shade": "6a2f8c",
		"ground": ["1a0b22", "47233f"], "grid": "ffb52e", "zig": "35e6d5", "wall": ["42133a", "c94c80"],
	},
	{
		"seed": 6, "name": "THE SUBSTATION", "kills": 0, "size": 2, "boss": "twins", "villain": "TWINS", "soft": 0.6, "card": "THEY'LL TIE YOU UP.  SCRAPE ONE OFF ON SOMETHING",
		"scene": [["ZIP", "That was the best day EVER!"], ["ZAP", "Second best! Remember the generator?"], ["LUKE", "Who wired you two up like this?"], ["ZIP", "Nice man! Shiny buttons!"], ["ZAP", "Bzzt! We weren't supposed to SAY!"], ["COMMAND", "Shiny buttons...?"]],
		"radio": [["ZIP", "Hello, handsome! Bzzt! We're Zip..."], ["ZAP", "...and Zap! She licked the plug first!"], ["ZIP", "HE licked it first! Come here, come here, come here!"]],
		"won": [["ZAP", "Again! AGAIN! Do it again!"], ["COMMAND", "Power's back on at the Substation. Luke... Gemma's been calling our private line. I hung up."], ["GEMMA", "Ask her who built the cage they kept those two in, Luke. It wasn't me."]],
		"foes": {"bruiser": 2, "skimmer": 1}, "new": "",
		"ditch": true, "river": false, "berms": 6,
		"parks": [{"kind": "bowl", "at": [0, 0], "r": 70, "v": 16, "skirt": 46, "mouths": [45, 225]}],
		"waves": [{"at": [330, 0], "turn": 0, "half": 80, "w": 20}], "boxes": [{"at": [0, 230], "top": 11, "side": 19, "h": 6}, {"at": [0, -230], "top": 11, "side": 19, "h": 6}],
		"stuff": {"ramps": 12, "posts": 32, "rocks": 16, "walls": 16, "towers": 34, "bars": 0, "drums": 14},
		"sky": ["d8ff5a", "2a5ac8", "0a0632"], "sun": ["fbffd0", "9dff3d"], "haze": "2a3aa8", "cloud": ["d6ff9a", "23207a"], "shade": "2a2a9c",
		"ground": ["060a22", "161a52"], "grid": "8a5bff", "zig": "d8ff3d", "wall": ["10104a", "3b3bc8"],
	},
	{
		"seed": 4, "name": "MISSILE ROW", "kills": 9, "size": 11,
		"radio": [["GEMMA", "Did your Commander ever tell you what those crystals are for, handsome? No? Hornets, please."], ["COMMAND", "Don't listen to her. Incoming! Whip them back, Luke!"]],
		"foes": {"bruiser": 3, "skimmer": 2, "hornet": 3, "miner": 2, "bertha": 1}, "new": "hornet",
		"ditch": false, "river": true, "berms": 7,
		"parks": [{"kind": "bowl", "at": [-205, -40], "r": 56, "v": 15, "skirt": 38, "mouths": [0, 180]},
			{"kind": "half", "at": [200, 60], "r": 22, "v": 14, "skirt": 28, "half": 105, "turn": 25}],
		"waves": [{"at": [160, -300], "turn": 62, "half": 80, "w": 20}],
		"boxes": [{"at": [-150, 230], "top": 11, "side": 19, "h": 7}, {"at": [160, 285], "top": 11, "side": 19, "h": 7}, {"at": [-190, -270], "top": 11, "side": 19, "h": 7}],
		"stuff": {"ramps": 14, "posts": 34, "rocks": 5, "walls": 34, "towers": 24, "bars": 8, "drums": 30},
		"sky": ["ff4a3d", "5a1fa8", "07071f"], "sun": ["ffb06b", "ff1f4e"], "haze": "3a2a8a", "cloud": ["ff8a7a", "1f1456"], "shade": "2f2f9c",
		"ground": ["070818", "1b1d4a"], "grid": "3d7bff", "zig": "ffc93c", "wall": ["141040", "4c34b8"],
	},
	{
		"seed": 7, "name": "MOTHER'S YARD", "kills": 0, "size": 4, "boss": "mother", "villain": "MOTHER", "soft": 0.42, "card": "SMASH HER ARMOUR LOOSE.  THEN RIP IT OFF",
		"scene": [["MOTHER", "You've been nicely brought up. So I'll tell you something, dear."], ["MOTHER", "My girls RAN those outposts. He cut the power himself, and blamed us."], ["LUKE", "Who did?"], ["MOTHER", "Sit up straight, and ask your Commander."], ["COMMAND", "Luke... I've just been locked out of the crystal store."]],
		"radio": [["MOTHER", "So YOU'RE the boy who's been tipping my girls over."], ["COMMAND", "She's plated all round! Knock a plate loose, then hook it and rip it off!"], ["MOTHER", "Speak up, dear. I've got the engine on."]],
		"won": [["MOTHER", "Hmph. You drive like my late husband. Badly, and right at me."], ["COMMAND", "Third outpost clear! The Commander's very pleased. He keeps asking how many crystals you've got."], ["GEMMA", "I bet he does."]],
		"foes": {"bruiser": 2, "bertha": 1, "skimmer": 1}, "new": "",
		"ditch": false, "river": false, "berms": 7,
		"parks": [{"kind": "bowl", "at": [0, 0], "r": 96, "v": 18, "skirt": 50, "mouths": [0, 120, 240]}],
		"waves": [], "boxes": [{"at": [250, 0], "top": 12, "side": 20, "h": 7}, {"at": [-250, 0], "top": 12, "side": 20, "h": 7}],
		"stuff": {"ramps": 12, "posts": 30, "rocks": 0, "walls": 18, "towers": 40, "bars": 0, "drums": 26},
		"sky": ["ffd23c", "5a9a3a", "102a1e"], "sun": ["fffbd0", "ffb03c"], "haze": "4a7a2a", "cloud": ["ffe9a0", "2f4a2a"], "shade": "3a5a4c",
		"ground": ["0c140c", "28301a"], "grid": "ffb52e", "zig": "ff4a8a", "wall": ["1c2c16", "7a8a2a"],
	},
	{
		"seed": 8, "name": "REDLINE RIDGE", "kills": 12, "size": 12,
		"radio": [["GEMMA", "Everyone I've got left, Luke. I'd rather talk, but you don't seem the type."], ["COMMAND", "Talk about WHAT? Luke, be careful. Something's not adding up here."]],
		"foes": {"bruiser": 3, "skimmer": 3, "bertha": 2, "hornet": 2, "rocketeer": 1, "miner": 1}, "new": "",
		"ditch": true, "river": false, "berms": 7,
		"parks": [{"kind": "half", "at": [0, 0], "r": 24, "v": 15, "skirt": 30, "half": 120, "turn": 0},
			{"kind": "bowl", "at": [220, 170], "r": 48, "v": 14, "skirt": 34, "mouths": [60, 240]}, {"kind": "bowl", "at": [-220, -170], "r": 48, "v": 14, "skirt": 34, "mouths": [60, 240]}],
		"waves": [{"at": [230, -200], "turn": 40, "half": 80, "w": 20}, {"at": [-230, 200], "turn": 40, "half": 80, "w": 20}],
		"boxes": [],
		"stuff": {"ramps": 18, "posts": 34, "rocks": 8, "walls": 24, "towers": 24, "bars": 8, "drums": 26},
		"sky": ["ffe08a", "ff3a5a", "3a0830"], "sun": ["fffbe0", "ff5a2e"], "haze": "a02a5a", "cloud": ["ffe0c0", "7a1a4a"], "shade": "5a1f6c",
		"ground": ["180612", "401028"], "grid": "ff4a5a", "zig": "ffd23c", "wall": ["3a0a26", "c8284a"],
	},
	{
		"seed": 9, "name": "THE LAST GASOLINE", "kills": 0, "size": 4, "boss": "gemma", "villain": "GEMMA", "soft": 0.55, "card": "SHE CAN GRAB YOU, TOO.  WHIP HER BACK",
		"scene": [["GEMMA", "Go on, then. Finish it. You're wearing his colours."], ["LUKE", "You ride like one of us."], ["GEMMA", "I WAS one of you. Ask Stella who taught her to drive."], ["COMMAND", "Gemma? They told me you'd sold us out!"], ["GEMMA", "I found out what the crystals are for. He's building the Juggernaut. One machine, to own every road there is."], ["REDLINE", "And Luke has just delivered the last one it needed. Good boy."], ["LUKE", "Stella. Gemma. Anybody fancy one more ride?"]],
		"radio": [["GEMMA", "No more messing about, handsome. You and me."], ["COMMAND", "That bike... Luke, that's one of OURS."], ["GEMMA", "She recognises it! Hello, Stella. It's been a while."]],
		"won": [],
		"foes": {"bruiser": 2, "skimmer": 2}, "new": "",
		"ditch": true, "river": true, "berms": 7,
		"parks": [{"kind": "bowl", "at": [0, 0], "r": 84, "v": 18, "skirt": 50, "mouths": [90, 270]}],
		"waves": [{"at": [300, 240], "turn": 50, "half": 80, "w": 18}], "boxes": [{"at": [-240, 210], "top": 11, "side": 19, "h": 7}, {"at": [240, -210], "top": 11, "side": 19, "h": 7}],
		"stuff": {"ramps": 14, "posts": 38, "rocks": 10, "walls": 14, "towers": 28, "bars": 0, "drums": 20},
		"sky": ["ff7ac0", "5a1a8a", "05041a"], "sun": ["ffffff", "ff9ad8"], "haze": "6a1f7c", "cloud": ["ffc0e8", "2a1050"], "shade": "3a2a9c",
		"ground": ["0a0518", "240c40"], "grid": "ff2f8a", "zig": "ffd9f0", "wall": ["220a40", "a0288a"],
	},
	{
		"seed": 10, "name": "TURBO COMMAND", "kills": 0, "size": 4, "boss": "juggernaut", "villain": "REDLINE", "soft": 0.5, "card": "HOOK A CORE.  GEMMA PULLS THE OTHER WAY",
		"scene": [["REDLINE", "I made you, Luke. I painted my NAME on that bike!"], ["LUKE", "Then you can have the paint back."], ["COMMAND", "The outposts are lighting up. All of them. You did it! You BOTH did it!"], ["GEMMA", "Not bad, handsome. Same time tomorrow?"], ["ZIP", "Can we be good guys now?"], ["ZAP", "Can we be good guys with EXPLOSIONS?"], ["LUKE", "Stella, better put the kettle on. We're bringing friends."]],
		"last": true,
		"radio": [["REDLINE", "Turbo Luke. My best delivery boy. Hand over the crystals, son."], ["GEMMA", "I'll take the left. You take the right. Try to keep up."], ["COMMAND", "I'm switching off his shields from in here. Get him, both of you!"]],
		"won": [],
		"foes": {"trooper": 4}, "new": "",
		"ditch": false, "river": false, "berms": 7,
		"parks": [{"kind": "bowl", "at": [0, 0], "r": 110, "v": 20, "skirt": 54, "mouths": [0, 90, 180, 270]}],
		"waves": [], "boxes": [{"at": [260, 0], "top": 12, "side": 20, "h": 7}, {"at": [-260, 0], "top": 12, "side": 20, "h": 7}],
		"stuff": {"ramps": 12, "posts": 34, "rocks": 0, "walls": 14, "towers": 34, "bars": 0, "drums": 22},
		"sky": ["ff5a4a", "4a2a8a", "040818"], "sun": ["ffd0a0", "ff2a3a"], "haze": "3a2a7a", "cloud": ["ff9a8a", "14184a"], "shade": "2a3a9c",
		"ground": ["050a18", "101f3c"], "grid": "ff3a4a", "zig": "e8f4ff", "wall": ["0c1a34", "3a5a9c"],
	},
]

const INTRO := {
	"skimmer": "NEW: SKIMMERS.  Fast, fragile and all over you",
	"bertha": "NEW: BIG BERTHAS.  Slow to turn, brutal up close, very hard to tip",
	"hornet": "NEW: HORNETS AND MINE LAYERS.  One good whip sends the whole stream back",
}

## The number the layout grows from. The same level always comes out the same, however far down the list it moves.
static func seed_of(zone: int) -> int:
	return int(of(zone).seed) + lap(zone) * 100

static func of(zone: int) -> Dictionary:
	return LEVELS[(zone - 1) % LEVELS.size()]

## 0 the first time through, 1 on the second lap, and so on.
static func lap(zone: int) -> int:
	return (zone - 1) / LEVELS.size()
