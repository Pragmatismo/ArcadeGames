extends Control
## The short scenes after each boss: Luke on the left, whoever he's talking to on the right, like two panels of a comic.
## The lines are in levels.gd, under "scene". SPACE hurries them along; ESC skips the lot.

const T = preload("tuning.gd")
const K = preload("kit.gd")
const INK := Color("140a2e")
const CREAM := Color("fff2dc")
const TURNED := ["COMMAND", "CHARLIE", "ZIP", "REDLINE"] # painted facing out of the picture on the right

var g
var on := false
var lines: Array = []
var i := 0
var t := 0.0 # since this line began
var into := 0.0 # since the scene began
var wait := -1.0 # seconds of game still to play before it starts
var guest := "" # who's on the right
var guest_t := 0.0
var ending := false
var the_end := 0.0
var shut_at := -9

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false

## Starts once the explosions have had their moment.
func soon(l: Array, last := false) -> void:
	lines = l
	ending = last
	wait = 1.9

func clear() -> void:
	wait = -1.0
	on = false
	visible = false

func begin() -> void:
	wait = -1.0
	if lines.is_empty():
		return
	on = true
	visible = true
	i = 0
	t = 0.0
	into = 0.0
	the_end = 0.0
	guest = ""
	guest_t = 9.0
	g.radio_q.clear()
	g.radio_t = 0.0
	g.player.let_go(false)
	for l in lines:
		g.hud.fetch(l[0])
	_line()

func skip() -> void:
	if ending and the_end <= 0.0:
		the_end = 0.01
	else:
		finish()

func finish() -> void:
	on = false
	visible = false
	shut_at = Engine.get_process_frames()
	g.msg_t = 0.0
	g.say("TUNNEL OPEN!  FOLLOW THE BEAM", K.TEAL, 3.0)

func _line() -> void:
	t = 0.0
	g.sfx.play("beep")
	var who: String = lines[i][0]
	if who != "LUKE" and who != guest:
		guest = who
		guest_t = 0.0

func said() -> float:
	return lines[i][1].length() / 34.0

## Called every frame while it's up.
func run(dt: float) -> void:
	t += dt
	into += dt
	guest_t += dt
	queue_redraw()
	if Input.is_action_just_pressed("tl_pause"):
		skip()
		return
	var hurry := Input.is_action_just_pressed("tl_grapple") or Input.is_action_just_pressed("tl_click_l")
	if the_end > 0.0:
		the_end += dt
		if the_end > 1.2 and hurry:
			finish()
		return
	if into < 0.5:
		return
	if hurry and t < said():
		t = said()
	elif hurry or t > said() + 1.5 + lines[i][1].length() * 0.012:
		i += 1
		if i >= lines.size():
			i = lines.size() - 1
			if ending:
				the_end = 0.01
			else:
				finish()
			return
		_line()

func _draw() -> void:
	if not on:
		return
	var w := size.x
	var h := size.y
	var hud = g.hud
	var e := 1.0 - pow(1.0 - clampf(into / 0.4, 0.0, 1.0), 3.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.62 * e))
	if the_end > 0.0:
		_the_end(w, h)
		return
	var who: String = lines[i][0]
	var talking := t < said()
	var mouth := func(name_: String) -> String: return hud.lips(name_, talking and who == name_, g.time + into)
	# the cut between them, with their colours behind
	var top := w * 0.57
	var low := w * 0.43
	var tint: Color = hud.TINTS.get(guest, K.PINK)
	var slide := (1.0 - e) * w * 0.6
	_ground(PackedVector2Array([Vector2(-slide, 0), Vector2(top - slide, 0), Vector2(low - slide, h), Vector2(-slide, h)]), Color("123a5c"), Color("2a1660"), h)
	_zig(Vector2(-slide, h * 0.30), top * 0.9, K.TEAL, 1.0)
	if guest != "":
		var ge := 1.0 - pow(1.0 - clampf(guest_t / 0.35, 0.0, 1.0), 3.0)
		_ground(PackedVector2Array([Vector2(top + slide, 0), Vector2(w + slide, 0), Vector2(w + slide, h), Vector2(low + slide, h)]), tint.darkened(0.55), Color("2a0c3c"), h)
		_zig(Vector2(w * 0.55 + slide, h * 0.22), w * 0.5, tint, -1.0)
		var tex: Texture2D = hud.face(guest, mouth.call(guest))
		if tex:
			var tall := h * (0.98 if guest != "COMMAND" else 0.92) * (1.03 if who == guest else 0.97)
			var wd := tall * tex.get_width() / tex.get_height()
			var x := w * 0.775 - wd * 0.5 + (1.0 - ge) * w * 0.4 + slide
			hud.slice(self, tex, Rect2(x, h - tall, wd, tall), top + slide, low + slide, false, guest in TURNED, h)
	var me: Texture2D = hud.face("LUKE", mouth.call("LUKE"))
	if me:
		var tall2 := h * (0.95 if who == "LUKE" else 0.90)
		var wd2 := tall2 * me.get_width() / me.get_height()
		hud.slice(self, me, Rect2(w * 0.235 - wd2 * 0.5 - slide, h - tall2, wd2, tall2), top - slide, low - slide, true, true, h)
	for k in 2:
		var o: float = [0.0, 24.0][k]
		var q: float = [14.0, 5.0][k]
		var c: Color = [CREAM, tint][k]
		draw_colored_polygon(PackedVector2Array([Vector2(top + o - q, -4), Vector2(top + o + q, -4), Vector2(low + o + q, h + 4), Vector2(low + o - q, h + 4)]), Color(c, e))
	# whoever isn't talking steps back into the shade
	var shade := PackedVector2Array([Vector2(top, 0), Vector2(w, 0), Vector2(w, h), Vector2(low, h)] if who == "LUKE" else [Vector2(0, 0), Vector2(top, 0), Vector2(low, h), Vector2(0, h)])
	draw_colored_polygon(shade, Color(INK, 0.42 * clampf(t / 0.2, 0.0, 1.0)))
	_say(w, h, who, lines[i][1])

func _ground(p: PackedVector2Array, a: Color, b: Color, h: float) -> void:
	var c := PackedColorArray()
	for q in p:
		c.append(a.lerp(b, q.y / h))
	draw_polygon(p, c)

func _zig(p: Vector2, wide: float, c: Color, way: float) -> void:
	for k in 3:
		var l := PackedVector2Array()
		for n in 12:
			l.append(p + Vector2(n * wide / 11.0, (k * 58) + (34.0 if n % 2 else -34.0) + n * 9.0 * way))
		draw_polyline(l, Color(c, [0.55, 0.30, 0.14][k]), [16.0, 10.0, 6.0][k], true)

func _say(w: float, h: float, who: String, words: String) -> void:
	var hud = g.hud
	var tint: Color = hud.TINTS.get(who, CREAM)
	var u := clampf(t / 0.16, 0.0, 1.0)
	var left := who == "LUKE"
	var wide := w * 0.52
	var x := w * 0.05 if left else w * 0.95 - wide
	var px := 50
	var tall: float = hud.bold.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, wide - 96, px).y
	var y := h - 96.0 - tall
	var lean := Vector2((-50.0 if left else 50.0) * (1.0 - u), 0)
	var box := Rect2(Vector2(x, y - 62) + lean, Vector2(wide, tall + 84))
	draw_colored_polygon(PackedVector2Array([box.position + Vector2(26, 0), box.position + Vector2(box.size.x + 26, 0), box.end, box.position + Vector2(0, box.size.y)]), Color(INK, 0.90 * u))
	draw_colored_polygon(PackedVector2Array([box.position + Vector2(2, box.size.y - 9), box.position + Vector2(box.size.x + 2, box.size.y - 9), box.end, box.position + Vector2(0, box.size.y)]), Color(tint, u))
	hud.text_on(self, hud.NAMES.get(who, who), box.position + Vector2(44, 4), 58, Color(tint, u), 0, hud.SCRIPT)
	var n := int(clampf(t / maxf(said(), 0.01), 0.0, 1.0) * words.length())
	draw_multiline_string(hud.bold, box.position + Vector2(48, 62), words.substr(0, n), HORIZONTAL_ALIGNMENT_LEFT, wide - 96, px, -1, Color(CREAM, u))
	hud.text_on(self, "SPACE  next          ESC  skip", Vector2(w - 60, h - 22), 22, Color(CREAM, 0.6), 2, hud.plain)

func _the_end(w: float, h: float) -> void:
	var hud = g.hud
	var e := 1.0 - pow(1.0 - clampf(the_end / 0.5, 0.0, 1.0), 3.0)
	_ground(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]), Color("ff6a4d"), Color("2a0c4a"), h)
	draw_circle(Vector2(w * 0.5, h * 0.62), h * 0.36 * e, Color("ffe27a"))
	for k in 6:
		draw_rect(Rect2(0, h * (0.60 + k * 0.055), w, 5.0 + k * 3.0), Color("8a1f6a"))
	draw_rect(Rect2(0, h * 0.90, w, h * 0.1), INK)
	var x := 0.0
	for who in ["LUKE", "COMMAND", "GEMMA"]:
		var tex: Texture2D = hud.face(who, "rest")
		if tex == null:
			continue
		var tall := h * (0.80 if who == "LUKE" else 0.72)
		var wd := tall * tex.get_width() / tex.get_height()
		var mid := w * {"COMMAND": 0.22, "GEMMA": 0.79, "LUKE": 0.5}[who] as float
		x = mid - wd * 0.5
		draw_texture_rect(tex, Rect2(x, h * 1.0 - tall + (1.0 - e) * h * 0.4, wd, tall), false)
	draw_colored_polygon(PackedVector2Array([Vector2(0, h * 0.80), Vector2(w, h * 0.76), Vector2(w, h), Vector2(0, h)]), Color(INK, 0.86))
	hud.text_on(self, "The End", Vector2(w * 0.5, h * 0.20), int(190 * (1.6 - 0.6 * e)), K.PINK, 1, hud.SCRIPT)
	hud.text_on(self, "TURBO LUKE WILL RETURN", Vector2(w * 0.5, h * 0.865), 62, CREAM, 1)
	hud.text_on(self, "SCORE  %d" % g.score, Vector2(w * 0.5, h * 0.925), 44, K.GOLD, 1)
	if the_end > 1.2 and fmod(the_end, 1.0) < 0.65:
		hud.text_on(self, "SPACE  keep riding: everyone's back, and faster", Vector2(w * 0.5, h * 0.975), 28, K.TEAL, 1, hud.plain)
