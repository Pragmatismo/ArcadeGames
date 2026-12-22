extends RefCounted
## The different ways of controlling Luke. Each one turns the same raw buttons into the same
## set of orders, so the rest of the game doesn't care which is in use. F3 swaps between them.

const T = preload("tuning.gd")
const K = preload("kit.gd")

enum {CLASSIC, QUICK, HANDS, SHARP}
const NAMES := ["Classic", "Quick Scarf", "Two Hands", "Sharpshooter"]
const BLURB := ["Space does everything", "Scarf on Space, jump on Shift", "Q and E throw the scarf left and right", "Aim the scarf with the mouse"]
const ROWS := [
	[["A or D + SPACE", "Scarf grabs that side. Hold, then let go"], ["SPACE", "Jump"], ["Q  E", "Whip away rockets and bats"]],
	[["SPACE", "Throw the scarf. Steer to pick a side"], ["SHIFT", "Jump"], ["Q  E", "Whip away rockets and bats"]],
	[["Q  E", "Throw the scarf left or right, any time"], ["SPACE", "Jump"], ["SHIFT", "Spin the scarf: whips all round"]],
	[["LEFT CLICK", "Throw the scarf where you point"], ["SPACE", "Jump"], ["RIGHT CLICK", "Spin the scarf: whips all round"]],
]

static func mode() -> int:
	return clampi(int(T.opts.controls), 0, NAMES.size() - 1)

static func uses_mouse() -> bool:
	return mode() == SHARP

## What to press to defend a given side, for the rocket warning.
static func defend_label(side: float) -> String:
	match mode():
		HANDS: return "SHIFT"
		SHARP: return "CLICK R"
	return "Q" if side < 0 else "E"

## What to press to grab the thing on a given side, for the scarf markers.
static func grab_label(side: float, chosen: bool) -> String:
	match mode():
		CLASSIC: return "A + SPACE" if side < 0 else "D + SPACE"
		QUICK: return "SPACE" if chosen else ("A" if side < 0 else "D")
		HANDS: return "Q" if side < 0 else "E"
	return "CLICK" if chosen else ""

static func read(g) -> Dictionary:
	var hit := func(a: String) -> bool: return Input.is_action_just_pressed(a)
	var down := func(a: String) -> bool: return Input.is_action_pressed(a)
	var inp := {
		"steer": Input.get_axis("tl_left", "tl_right"),
		"turbo": down.call("tl_turbo"), "brake": down.call("tl_brake"),
		"grab": false, "grab_held": false, "jump": false,
		"throw": false, "side": 0.0, "aim": Vector3.ZERO, "target": null,
		"def_l": false, "def_r": false, "spin": false,
	}
	match mode():
		CLASSIC:
			inp.grab = hit.call("tl_grapple")
			inp.grab_held = down.call("tl_grapple")
			inp.def_l = hit.call("tl_def_l")
			inp.def_r = hit.call("tl_def_r")
		QUICK:
			inp.throw = hit.call("tl_grapple")
			inp.grab_held = down.call("tl_grapple")
			inp.side = signf(inp.steer) if absf(inp.steer) > 0.25 else 0.0
			inp.jump = hit.call("tl_jump")
			inp.def_l = hit.call("tl_def_l")
			inp.def_r = hit.call("tl_def_r")
		HANDS:
			var l: bool = hit.call("tl_def_l")
			var r: bool = hit.call("tl_def_r")
			inp.throw = l or r
			inp.side = -1.0 if l else 1.0
			# only the hand that threw it can let go of it
			var p = g.player
			var busy: bool = p.hook != null or p.throw_t > 0.0 or p.waiting != 0.0
			inp.grab_held = down.call("tl_def_l" if p.hand < 0.0 else "tl_def_r") if busy and not inp.throw else down.call("tl_def_l") or down.call("tl_def_r")
			if busy:
				inp.throw = false
			inp.jump = hit.call("tl_grapple")
			inp.spin = hit.call("tl_jump")
		SHARP:
			inp.throw = hit.call("tl_click_l")
			inp.grab_held = down.call("tl_click_l")
			inp.jump = hit.call("tl_grapple") or hit.call("tl_jump")
			inp.spin = hit.call("tl_click_r")
			inp.target = g.pointed
			inp.aim = g.aim_dir
	return inp
