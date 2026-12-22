extends RefCounted
## Every level: its shape, its colours, what's lying about and who turns up.
## Positions are metres from the middle, for an arena of radius 520. North (the tunnel) is negative y.
##
## bowl: r floor radius, v wall height, skirt length of the outer slope, mouths gaps in the wall (degrees)
## half: a half-pipe. r half the floor width, half its half length, turn its direction (degrees)
## boss: which boss waits here. soft: scales the damage his crew do.
## wave: rollers you can pump over. box: a flat-topped jump.

const LEVELS := [
	{
		"name": "RUSTBOWL FLATS", "kills": 0, "size": 8,
		"radio": [["GEMMA", "Well, well. Turbo Luke, all alone out here. Boys? Girls? Fetch."]],
		"foes": {"bruiser": 7, "rocketeer": 1}, "new": "",
		"ditch": true, "river": false, "berms": 7,
		"parks": [{"kind": "bowl", "at": [0, 0], "r": 62, "v": 15, "skirt": 44, "mouths": [90, 270]}],
		"waves": [{"at": [410, -20], "turn": 0, "half": 85, "w": 20}, {"at": [-410, -20], "turn": 0, "half": 85, "w": 20}],
		"boxes": [{"at": [165, 0], "top": 9, "side": 17, "h": 6}, {"at": [-165, 0], "top": 9, "side": 17, "h": 6}],
		"stuff": {"ramps": 16, "posts": 30, "rocks": 9, "walls": 20, "towers": 14, "bars": 8, "drums": 24},
		"sky": ["ff5c73", "9e1f8c", "1a0a42"], "ground": ["130926", "3d1745"], "grid": "f22e9e", "zig": "29d9cc", "wall": ["2b0f4d", "9e2980"],
	},
	{
		"name": "THE DRAINS", "kills": 5, "size": 9,
		"radio": [["GEMMA", "Cute scarf. Let's see it catch my Skimmers."]],
		"foes": {"bruiser": 5, "skimmer": 3, "rocketeer": 1}, "new": "skimmer",
		"ditch": true, "river": true, "berms": 7,
		"parks": [{"kind": "half", "at": [128, 0], "r": 19, "v": 12, "skirt": 24, "half": 92, "turn": 0},
			{"kind": "half", "at": [-128, 0], "r": 19, "v": 12, "skirt": 24, "half": 92, "turn": 0}],
		"waves": [{"at": [300, 280], "turn": 47, "half": 80, "w": 18}, {"at": [-300, 280], "turn": -47, "half": 80, "w": 18}],
		"boxes": [],
		"stuff": {"ramps": 18, "posts": 32, "rocks": 7, "walls": 16, "towers": 12, "bars": 10, "drums": 24},
		"sky": ["ff9a5c", "1f8c8c", "08244a"], "ground": ["061a26", "17404d"], "grid": "2ee6f2", "zig": "ff7a3d", "wall": ["0b2f4d", "2196a0"],
	},
	{
		"name": "SCRAPHEAP SKATEPARK", "kills": 8, "size": 10,
		"radio": [["GEMMA", "You're costing me bikes, Luke. Bertha, darling? Sit on him."], ["COMMAND", "Massive heat signatures ahead! They're slow, Luke. Out-turn them!"]],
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
		"sky": ["ffd15c", "d9417a", "3a1060"], "ground": ["1f0f1c", "573046"], "grid": "ffc93c", "zig": "35e6d5", "wall": ["47153f", "d9588a"],
	},
	{
		"name": "MISSILE ROW", "kills": 12, "size": 11,
		"radio": [["CHARLIE", "Evenin', hero. Hornets are loaded. Hope that scarf's washable."], ["COMMAND", "Incoming! Whole streams of them! Whip them back, Luke!"]],
		"foes": {"bruiser": 3, "skimmer": 2, "hornet": 3, "miner": 2, "bertha": 1}, "new": "hornet",
		"ditch": false, "river": true, "berms": 7,
		"parks": [{"kind": "bowl", "at": [-205, -40], "r": 56, "v": 15, "skirt": 38, "mouths": [0, 180]},
			{"kind": "half", "at": [200, 60], "r": 22, "v": 14, "skirt": 28, "half": 105, "turn": 25}],
		"waves": [{"at": [160, -300], "turn": 62, "half": 80, "w": 20}],
		"boxes": [{"at": [-150, 230], "top": 11, "side": 19, "h": 7}, {"at": [160, 285], "top": 11, "side": 19, "h": 7}, {"at": [-190, -270], "top": 11, "side": 19, "h": 7}],
		"stuff": {"ramps": 14, "posts": 34, "rocks": 5, "walls": 34, "towers": 24, "bars": 8, "drums": 30},
		"sky": ["ff3d3d", "6a1f9e", "0a0a2e"], "ground": ["0f0a24", "33205c"], "grid": "ff4d5e", "zig": "ffc93c", "wall": ["1a1147", "6a3dd9"],
	},
	{
		"name": "CHARLIE'S PIT", "kills": 0, "size": 5, "boss": "charlie", "soft": 0.7,
		"radio": [["CHARLIE", "Name's Carburetor Charlie. Three carbs, no brakes, and I never lose."], ["COMMAND", "He's too heavy to tip, Luke. Throw his own crew at him!"]],
		"foes": {"bruiser": 4, "skimmer": 1}, "new": "",
		"ditch": false, "river": false, "berms": 7,
		"parks": [{"kind": "bowl", "at": [0, 0], "r": 105, "v": 20, "skirt": 52, "mouths": [0, 90, 180, 270]}],
		"waves": [], "boxes": [{"at": [235, 235], "top": 11, "side": 19, "h": 7}, {"at": [-235, 235], "top": 11, "side": 19, "h": 7}, {"at": [235, -235], "top": 11, "side": 19, "h": 7}, {"at": [-235, -235], "top": 11, "side": 19, "h": 7}],
		"stuff": {"ramps": 8, "posts": 30, "rocks": 0, "walls": 10, "towers": 34, "bars": 0, "drums": 18},
		"sky": ["ffb52e", "c22a12", "2b0508"], "ground": ["1f0a08", "5c2014"], "grid": "ff7a1f", "zig": "ffe08a", "wall": ["45100c", "d9481f"],
	},
]

const INTRO := {
	"skimmer": "NEW: SKIMMERS.  Fast, fragile and all over you",
	"bertha": "NEW: BIG BERTHAS.  Slow to turn, brutal up close, very hard to tip",
	"hornet": "NEW: HORNETS AND MINE LAYERS.  One good whip sends the whole stream back",
}

static func of(zone: int) -> Dictionary:
	return LEVELS[(zone - 1) % LEVELS.size()]

## 0 the first time through, 1 on the second lap, and so on.
static func lap(zone: int) -> int:
	return (zone - 1) / LEVELS.size()
