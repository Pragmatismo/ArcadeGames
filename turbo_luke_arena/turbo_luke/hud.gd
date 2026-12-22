extends Control
## Everything drawn over the picture. Teal is Luke, gold is information, pink and red are trouble.

const T = preload("tuning.gd")
const K = preload("kit.gd")
const C = preload("controls.gd")
const INK := Color("170c2b")
const CREAM := Color("fff3d6")
const RED := Color("ff2f5a")
const BIG = preload("art/fonts/Kanit-BlackItalic.ttf")
const SMALL = preload("art/fonts/Kanit-SemiBold.ttf")
const SCRIPT = preload("art/fonts/MrDafoe-Regular.ttf")
const NAMES := {"ZIP": "Zip Sparkplug", "ZAP": "Zap Sparkplug", "TWINS": "The Sparkplug Twins", "MOTHER": "Big Bertha's Mother", "REDLINE": "Commander Redline", "GEMMA": "Gasoline Gemma", "CHARLIE": "Carburetor Charlie", "COMMAND": "Stella, Turbo Command", "LUKE": "Turbo Luke"}
const TINTS := {"ZIP": Color("d8ff3d"), "ZAP": Color("6ab8ff"), "TWINS": Color("d8ff3d"), "MOTHER": Color("ffb52e"), "REDLINE": Color("ff4a4a"), "GEMMA": Color("ff2f8a"), "CHARLIE": Color("ff8a2a"), "COMMAND": Color("35e6d5"), "LUKE": Color("35e6d5")}
const FACES = preload("art/faces/small.webp") # a row for each of them, in the frames rest, mid, open, blink
const ROWS := ["COMMAND", "LUKE", "GEMMA", "CHARLIE", "ZIP", "ZAP", "MOTHER", "REDLINE"]
## What they say when they've got you
const GLOATS := {
	"GEMMA": ["Is that all you've got, handsome?", "Sweep him up, boys. Mind the hair.", "Out of gas already, sugar?", "Same time tomorrow, Turbo Luke?"],
	"CHARLIE": ["Nobody scratches my carbs!", "That's what you get, pretty boy!", "Eight barrels, baby. Count 'em."],
	"TWINS": ["Is he broken? Can we keep him?", "Bzzt! Got him! Bzzt! Got him!", "His hair's standing up! Like OURS!"],
	"MOTHER": ["That's what comes of not wearing a coat.", "Sit up straight when you're being run over.", "My girls send their love."],
	"REDLINE": ["Collect the crystals. Leave the boy.", "You were always just the courier, son.", "Good soldiers don't ask questions."]}

var g
var bold: Font = BIG
var plain: Font = SMALL
var over: ColorRect # speed streaks and damage, under everything else
var over_m: ShaderMaterial
var faces := {}
var coming := {} # big portraits on their way
var msg_was := ""
var msg_at := -9.0
var hp_ghost := 100.0
var hurt := 0.0
var rush := 0.0
var last := 0.0
var spoke := "" # who is on the radio, kept while the panel slides away
var said := ""
var slide := 0.0
var count_fps := false
var healed := 0.0 # flash when a crystal does him good
var gone := 0.0 # seconds since he was wiped out
var gloat := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	over = ColorRect.new()
	over.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	over.mouse_filter = MOUSE_FILTER_IGNORE
	over.show_behind_parent = true
	over_m = ShaderMaterial.new()
	over_m.shader = preload("art/screen.gdshader")
	over.material = over_m
	add_child(over)

func _file(who: String, frame: String) -> String:
	return "res://turbo_luke/art/faces/%s_%s.webp" % [{"COMMAND": "stella"}.get(who, who.to_lower()), frame]

## Starts loading somebody's big portraits in the background, so that showing them never drops a frame.
func fetch(who: String, frames := ["rest", "mid", "open", "blink"]) -> void:
	for f in frames:
		var k := _file(who, f)
		if not faces.has(k) and not coming.has(k) and ResourceLoader.exists(k) and ResourceLoader.load_threaded_request(k) == OK:
			coming[k] = true

## The big portraits are only kept while they're needed.
func forget() -> void:
	for k in coming:
		ResourceLoader.load_threaded_get(k)
	coming.clear()
	faces.clear()

## A big portrait. frame: rest, mid, open or blink; Luke also has down, downmid and downopen, for his goggles
func face(who: String, frame := "rest") -> Texture2D:
	var k := _file(who, frame)
	if not faces.has(k):
		if not ResourceLoader.exists(k):
			return face(who) if frame != "rest" else null
		faces[k] = ResourceLoader.load_threaded_get(k) if coming.has(k) else load(k)
		coming.erase(k)
	return faces[k]

## Which frame to show for someone in the middle of talking.
func lips(who: String, talking: bool, t: float) -> String:
	if fmod(t + who.length() * 0.7, 3.4) < 0.13:
		return "blink"
	return ["rest", "mid", "open", "mid"][int(absf(sin(t * 7.3) + sin(t * 11.9 + 1.0)) * 2.0) % 4] if talking else "rest"

# ---------------------------------------------------------------- lettering and shapes

func text(s: String, p: Vector2, size_px: int, c: Color, align := 0, f: Font = null) -> void:
	text_on(self, s, p, size_px, c, align, f)

## Draws on any control, so other overlays can share the lettering.
func text_on(on: CanvasItem, s: String, p: Vector2, size_px: int, c: Color, align := 0, f: Font = null) -> void:
	f = f if f else bold
	p.x -= f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x * 0.5 * align
	var ink := Color(INK, c.a)
	if size_px >= 30:
		on.draw_string_outline(f, p + Vector2(size_px, size_px) * 0.05, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, maxi(6, size_px / 6), ink)
	on.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, maxi(5, size_px / 6), ink)
	on.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, c)

func wide(s: String, size_px: int, f: Font = null) -> float:
	return (f if f else bold).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x

func slab(p: Vector2, w: float, h: float, c: Color, lean := 0.28) -> void:
	var s := h * lean
	draw_colored_polygon(PackedVector2Array([p + Vector2(s, 0), p + Vector2(w + s, 0), p + Vector2(w, h), p + Vector2(0, h)]), c)

## A slanted ink panel with the company's two-colour rule along the bottom.
func plate(p: Vector2, w: float, h: float, a := Color("35e6d5"), b := Color("ff2f8a"), dark := 0.80) -> void:
	slab(p + Vector2(5, 6), w, h, Color(0, 0, 0, 0.25))
	slab(p, w, h, Color(INK, dark))
	var r := 6.0
	var s := h * 0.28
	var k := r / h * s
	slab(p + Vector2(0, h - r), w * 0.5, r, a)
	slab(p + Vector2(w * 0.5, h - r), w * 0.5, r, b)

func bar(p: Vector2, w: float, h: float, f: float, c: Color, mark := -1.0) -> void:
	slab(p + Vector2(-5, -5), w + 10, h + 10, INK)
	slab(p, w, h, Color("3a2352"))
	if f > 0.005:
		slab(p, w * f, h, c)
		slab(p + Vector2(h * 0.17, 0), w * f, h * 0.38, Color(1, 1, 1, 0.22))
	if mark >= 0.0:
		var sl := h * 0.28
		draw_line(p + Vector2(w * mark + sl, -8), p + Vector2(w * mark, h + 8), CREAM, 4)

## A key, drawn as a key.
func cap(s: String, c: Vector2, size_px: int, on := true) -> void:
	var w := maxf(wide(s, size_px, plain) + size_px * 0.7, size_px * 1.35)
	var h := size_px * 1.35
	var r := Rect2(c.x - w * 0.5, c.y - h * 0.5, w, h)
	draw_rect(r.grow(5), INK)
	draw_rect(Rect2(r.position + Vector2(0, h * 0.14), r.size), Color("b9a98c") if on else Color(0.5, 0.45, 0.6, 0.5))
	draw_rect(r, CREAM if on else Color(0.7, 0.66, 0.8, 0.5))
	draw_string(plain, Vector2(c.x - wide(s, size_px, plain) * 0.5, c.y + size_px * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, INK)

func flame_icon(c: Vector2, r: float, col: Color) -> void:
	var o := PackedVector2Array()
	for q in [Vector2(0, -1.25), Vector2(0.28, -0.55), Vector2(0.62, -0.78), Vector2(0.85, 0.1), Vector2(0.62, 0.72), Vector2(0, 1.0), Vector2(-0.62, 0.72), Vector2(-0.85, 0.1), Vector2(-0.5, -0.5), Vector2(-0.22, -0.35)]:
		o.append(c + q * r)
	draw_colored_polygon(o, col)

## A little face in a slanted frame.
func portrait(who: String, frame: String, p: Vector2, size_px: float, tint: Color, wash := Color.WHITE) -> void:
	if who == "TWINS":
		who = "ZIP" if fmod(g.time, 2.4) < 1.2 else "ZAP"
	var s := size_px * 0.10
	var box := PackedVector2Array([p + Vector2(s, 0), p + Vector2(size_px + s, 0), p + Vector2(size_px, size_px), p + Vector2(0, size_px)])
	var grown := PackedVector2Array([box[0] + Vector2(-5, -6), box[1] + Vector2(7, -6), box[2] + Vector2(5, 6), box[3] + Vector2(-7, 6)])
	draw_colored_polygon(grown, INK)
	draw_polygon(box, PackedColorArray([tint.darkened(0.25), tint.darkened(0.5), tint.darkened(0.72), tint.darkened(0.6)]))
	var at := Vector2(maxi(["rest", "mid", "open", "blink"].find(frame), 0), ROWS.find(who)) * Vector2(0.25, 1.0 / ROWS.size())
	var uv := PackedVector2Array()
	for q in box:
		uv.append(at + (q - p) / size_px * Vector2(0.25, 1.0 / ROWS.size()) / 1.12)
	draw_polygon(box, PackedColorArray([wash, wash, wash, wash]), uv, FACES)
	draw_polyline(PackedVector2Array([box[0], box[1], box[2], box[3], box[0]]), tint, 4.0, true)

func _on_screen(p: Vector3) -> Vector2:
	# the 3D view and this layer can use different units when the window is stretched
	return g.cam.unproject_position(p) * (size / g.get_viewport().get_visible_rect().size)

func _world_mark(p: Vector3, label: String, c: Color) -> void:
	if g.cam.is_position_behind(p):
		return
	var s := _on_screen(p)
	var r := 30.0 + 3.0 * sin(g.time * 12.0)
	for i in 3:
		var a: float = i * TAU / 3.0 + g.time * 2.4
		draw_arc(s, r, a, a + 1.35, 12, INK, 12)
		draw_arc(s, r, a, a + 1.35, 12, c, 6)
	if label != "":
		cap(label, s + Vector2(0, -r - 24), 24, c.a > 0.7)

# ---------------------------------------------------------------- the lot

func _process(dt: float) -> void:
	if g == null or g.player == null:
		return
	var p = g.player
	var playing: bool = g.state == "play"
	var fast := clampf((p.speed() - 60.0) / 40.0, 0.0, 1.0) * (1.0 if p.turbo_on else 0.55)
	rush = lerpf(rush, fast if playing and not g.halted() else 0.0, 1.0 - exp(-5.0 * dt))
	if p.caught > last + 0.4:
		hurt = maxf(hurt, clampf((p.caught - last) / 22.0, 0.25, 1.0))
	last = p.caught
	gone = gone + dt if g.state == "dead" else 0.0
	if gone > 0.0 and gloat == "":
		gloat = GLOATS[_villain()].pick_random()
	elif gone <= 0.0:
		gloat = ""
	hurt = maxf(0.0, hurt - dt * 1.8)
	healed = maxf(0.0, healed - dt * 1.3)
	var low := maxf(0.0, (p.caught - 60.0) / 40.0) * (0.55 + 0.45 * sin(g.time * 9.0)) if playing else 0.0
	hp_ghost = maxf(100.0 - p.caught, move_toward(hp_ghost, 100.0 - p.caught, dt * (6.0 if hurt > 0.2 else 45.0)))
	over.visible = playing
	over_m.set_shader_parameter("rush", rush)
	over_m.set_shader_parameter("hurt", maxf(hurt, low * 0.7))
	over_m.set_shader_parameter("shine", clampf(g.flash, 0.0, 1.0))
	if g.msg != msg_was or g.msg_t > 0.95 and g.time - msg_at > 0.6:
		msg_was = g.msg
		msg_at = g.time
	var talking: bool = g.radio_say != "" and g.radio_t > 0.0
	if talking:
		spoke = g.radio_who
		said = g.radio_say
	slide = move_toward(slide, 1.0 if talking and playing else 0.0, dt * 5.5)

func _draw() -> void:
	var w := size.x
	var h := size.y
	var p = g.player
	if count_fps:
		text("%d FPS" % Engine.get_frames_per_second(), Vector2(w * 0.5, 34), 24, K.GOLD, 1, plain)
	if g.state in ["title", "intro"]:
		return # these have their own pictures: see intro.gd
	if g.state == "play" and g.views.glance > 0.0:
		text(g.views.caption, Vector2(w * 0.5, h * 0.93 + 44), 72, K.GOLD, 1)
		return # nothing else on screen while he looks back
	_scarf_marks(p)
	if C.uses_mouse() and g.state == "play" and not g.menu.visible:
		var m: Vector2 = g.aim_at
		var mc := K.ORANGE if g.pointed != null else CREAM
		for i in 4:
			var q := Vector2.RIGHT.rotated(i * PI / 2)
			draw_line(m + q * 9, m + q * 26, INK, 9)
			draw_line(m + q * 11, m + q * 24, mc, 4)
	_rockets(w, h)
	_goal()
	# score
	plate(Vector2(w - 416, 26), 372, 92, K.PINK, K.TEAL)
	text("%07d" % g.score, Vector2(w - 62, 84), 60, CREAM, 2)
	text("BEST  %07d" % maxi(g.best, g.score), Vector2(w - 70, 108), 21, K.TEAL, 2, plain)
	if g.combo > 1:
		var pop := 1.0 + 0.25 * clampf((g.combo_t - 4.2) / 0.3, 0.0, 1.0)
		draw_set_transform(Vector2(w - 118, 166), 0.0, Vector2(pop, pop))
		slab(Vector2(-86, -30), 160, 52, K.PINK)
		slab(Vector2(-86, 22), 160 * clampf(g.combo_t / 4.5, 0.0, 1.0), 6, CREAM)
		text("COMBO x%d" % g.combo, Vector2(0, 11), 34, CREAM, 1)
		draw_set_transform(Vector2.ZERO)
	_boss_bar(w)
	_radio(w)
	_card(w, h)
	# message
	if g.msg_t > 0.0 and g.card_t < 0.2:
		var age: float = g.time - msg_at
		var pop2 := 1.0 + 0.55 * pow(1.0 - clampf(age / 0.14, 0.0, 1.0), 2.0)
		draw_set_transform(Vector2(w * 0.5, h * 0.255), -0.03, Vector2(pop2, pop2))
		text(g.msg, Vector2(0, 0), 68, Color(g.msg_col, minf(1.0, g.msg_t * 4.0)), 1)
		draw_set_transform(Vector2.ZERO)
	_tug(p)
	_engine(p, w, h - g.views.bottom())
	_luke(p, h)
	_radar(Vector2(w - 168, h - 168), 122.0)
	if g.toast_t > 0.0:
		var a := minf(1.0, g.toast_t * 3.0)
		text(g.toast, Vector2(w * 0.5, h * 0.36), 54, Color(K.TEAL, a), 1)
		text(g.toast2, Vector2(w * 0.5, h * 0.36 + 44), 30, Color(CREAM, a), 1, plain)
	if g.state == "dead":
		_wiped_out(w, h)
	elif g.paused:
		draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.45))
		text("PAUSED", Vector2(w * 0.5, h * 0.48), 130, CREAM, 1)

## What to do right now.
func _goal() -> void:
	plate(Vector2(34, 26), 430, 92)
	text("ZONE %d" % g.zone, Vector2(64, 62), 32, K.GOLD)
	text(g.level.name, Vector2(64 + wide("ZONE %d" % g.zone, 32) + 16, 61), 23, CREAM, 0, plain)
	var y := 96.0
	if g.phase == "open":
		var d := int(K.flat(g.world.GATE - g.player.pos).length())
		text("GET TO THE TUNNEL!  %d m" % d, Vector2(60, y + 6), 28, K.TEAL if fmod(g.time, 0.5) < 0.32 else Color.WHITE)
	elif g.phase == "dash":
		text("ESCAPE!", Vector2(60, y + 6), 30, K.TEAL)
	elif g.level.has("boss"):
		var what: String = g.boss.goal() if g.boss and is_instance_valid(g.boss) else "HERE IT COMES"
		text(what, Vector2(60, y + 6), 28 if what.length() < 24 else 24, CREAM)
	else:
		# one mark for every bike to wreck
		var n: int = g.need
		var span := 300.0
		var step := span / n
		for i in n:
			slab(Vector2(58 + i * step, y - 14), maxf(step - 4.0, 2.0), 20, K.ORANGE if i < g.kills else Color(0.45, 0.35, 0.65, 0.55))
		text("%d / %d" % [mini(g.kills, n), n], Vector2(458, y + 5), 28, CREAM, 2)

func _rockets(w: float, h: float) -> void:
	for s in [-1.0, 1.0]:
		var n: float = g.incoming[s]
		if n <= 0.0 or g.state != "play":
			continue
		var beat := lerpf(0.4, 0.12, n)
		var on := fmod(g.time, beat) < beat * 0.6
		var x := 0.0 if s < 0 else w
		var hot := Color(RED, (0.75 if on else 0.35) * clampf(n * 1.6, 0.3, 1.0))
		draw_polygon(PackedVector2Array([Vector2(x, h * 0.16), Vector2(x - s * 190, h * 0.30), Vector2(x - s * 190, h * 0.66), Vector2(x, h * 0.80)]), PackedColorArray([hot, Color(RED, 0), Color(RED, 0), hot]))
		var can: bool = n > 1.0 - clampf((T.v.defend_radius - 6.0) / 60.0, 0.0, 0.95) - 0.12
		var at := Vector2(x - s * 128, h * 0.47)
		if can:
			draw_arc(at, 74 + 8 * sin(g.time * 26.0), 0, TAU, 36, K.TEAL, 9)
		cap(C.defend_label(s), at, 62 if C.defend_label(s).length() < 2 else 38, can or on)
		text(g.warning[s], at + Vector2(0, 92), 32, K.TEAL if can else RED, 1)

## The little gauges over a raider on the end of the scarf.
func _tug(p) -> void:
	if not p.has_raider():
		return
	var o = p.hook
	var at: Vector3 = o.global_position + o.global_basis.y * (o.tall + 5.0 if o.kind in ["boss", "pal"] else 5.6 * o.about.scale)
	if g.cam.is_position_behind(at) and o.long <= 0.0:
		return
	var s := _on_screen(at)
	if o.long > 0.0: # too tall to fit: the gauge goes over Luke instead
		s = _on_screen(p.spot() + Vector3.UP * 6.5)
	var big: bool = o.kind in ["boss", "pal"]
	if not big: # a boss has the long bar at the top of the screen
		flame_icon(s + Vector2(-92, 7), 12, K.ORANGE)
		bar(s + Vector2(-70, 0), 146, 13, clampf(maxf(o.heat, o.damage) / 100.0, 0, 1), K.ORANGE)
	bar(s + Vector2(-74, 24), 146, 10, clampf((o.steady if big else o.balance) / 100.0, 0, 1), K.TEAL)
	var tip := "HAUL!"
	if big:
		tip = o.tug_tip()
	elif g.boss != null and o.state != "tumble" and o.balance >= 75.0:
		tip = "THROW HIM AT %s!" % g.boss.title.split(" ")[-1]
	elif o.state == "tumble":
		tip = "SWING IT! LET GO TO BOWL" if g.boss == null else "LET GO! HIT %s" % g.boss.title.split(" ")[-1]
	elif p.hot() and K.flat(o.pos - p.pos).length() < T.v.burn_range + 2.0:
		tip = "BURN: HOLD W"
	elif o.balance < 75.0:
		tip = "WOBBLING! LET GO"
	elif not p.hot():
		tip = "HEAT UP: HOLD W"
	text(tip, s + Vector2(0, -16), 30, K.GOLD, 1)

## Heat and speed.
func _engine(p, w: float, hb: float) -> void:
	var x := w * 0.5 - 340.0
	var y := hb - 74.0
	var hot: float = p.heat / 100.0
	plate(Vector2(x - 34, y - 48), 732, 104, K.TEAL, K.PINK, 0.72)
	var cells := 26
	var cw := 660.0 / cells
	var dead: bool = p.cutout > 0.0
	var fill: float = 1.0 - p.cutout / maxf(T.v.cutout_time, 0.01) if dead else hot
	for i in cells:
		var u := (i + 0.5) / cells
		var c := K.TEAL.lerp(K.GOLD, clampf(u * 2.0, 0, 1)).lerp(RED, clampf(u * 2.0 - 1.0, 0, 1))
		if dead:
			c = Color("8f86ad")
		elif hot > 0.82 and fmod(g.time, 0.16) < 0.08:
			c = Color.WHITE
		var on := u <= fill
		slab(Vector2(x + i * cw, y), cw - 5.0, 34, c if on else Color(c.darkened(0.72), 0.75))
		if on:
			slab(Vector2(x + i * cw + 6, y), cw - 5.0, 12, Color(1, 1, 1, 0.28))
	# above this mark his jets burn people
	var m: float = x + 660.0 * T.v.burn_from / 100.0
	var lit: bool = p.hot()
	draw_line(Vector2(m + 12, y - 6), Vector2(m - 2, y + 40), CREAM, 4)
	flame_icon(Vector2(m + 14, y - 20), 13, K.ORANGE if lit else Color(0.6, 0.5, 0.75))
	text("HEAT", Vector2(x + 2, y - 10), 28, CREAM)
	if dead:
		text("ENGINE OUT", Vector2(w * 0.5, y - 9), 36, RED, 1)
	elif hot > 0.82:
		text("REDLINE  x2", Vector2(w * 0.5, y - 9), 36, RED, 1)
	text("%d" % int(p.speed() * 4.0), Vector2(x + 612, y - 8), 62, CREAM, 2)
	text("MPH", Vector2(x + 622, y - 8), 26, K.TEAL)

## Luke's own health. Full is good.
func _luke(p, h: float) -> void:
	var y := h - 176.0
	var left: float = 100.0 - p.caught
	var c := K.TEAL if left > 55.0 else (K.GOLD if left > 28.0 else RED)
	if left <= 28.0 and fmod(g.time, 0.3) < 0.12:
		c = Color.WHITE
	plate(Vector2(96, y + 48), 352, 66, c, c)
	portrait("LUKE", lips("LUKE", false, g.time), Vector2(40, y), 118, c, Color.WHITE.lerp(Color(1.0, 0.35, 0.4), hurt))
	text("LUKE", Vector2(180, y + 40), 32, CREAM)
	text(["EASY", "NORMAL"][T.opts.mode], Vector2(442, y + 40), 19, Color(CREAM, 0.7), 2, plain)
	if healed > 0.0:
		text("+%d" % int(T.v.gem_heal), Vector2(300, y + 40 - 26.0 * (1.0 - healed)), 34, Color(K.TEAL, healed))
	elif p.hurt_t <= 0.0 and p.caught > 0.5 and g.easy():
		text("RECOVERING", Vector2(268, y + 40), 21, K.TEAL, 0, plain)
	slab(Vector2(176, y + 62), 250, 28, INK)
	slab(Vector2(176, y + 62), 250 * hp_ghost / 100.0, 28, CREAM)
	slab(Vector2(176, y + 62), 250 * left / 100.0, 28, c)
	slab(Vector2(179, y + 62), 250 * left / 100.0, 10, Color(1, 1, 1, 0.25))
	if not g.menu.visible:
		var hint := "V Replay     B Mark     F2 Tuning     F3 Controls     F4 View"
		draw_string_outline(plain, Vector2(40, h - 20), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 4, Color(INK, 0.7))
		draw_string(plain, Vector2(40, h - 20), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(CREAM, 0.75))

## Rings on the things the scarf could grab, with what to press.
func _scarf_marks(p) -> void:
	if g.state != "play" or p.hook != null:
		return
	if C.uses_mouse():
		if g.pointed != null and g.still_there(g.pointed):
			_mark(g.pointed, "CLICK", true)
		return
	var st := Input.get_axis("tl_left", "tl_right")
	var chosen = p.pick(signf(st) if absf(st) > 0.25 else 0.0)
	for s in [-1.0, 1.0]:
		var o = p.best[s]
		if typeof(o) == TYPE_DICTIONARY or is_instance_valid(o):
			var mine: bool = C.mode() != C.QUICK or is_same(o, chosen)
			_mark(o, C.grab_label(s, mine), mine)

func _mark(o, label: String, strong: bool) -> void:
	var post := typeof(o) == TYPE_DICTIONARY
	var c := K.TEAL if post else K.ORANGE
	_world_mark(o.p + Vector3.UP * 3.0 if post else (o.tie_point() if o.long > 0.0 else o.global_position + Vector3.UP * 2.0), label, c if strong else Color(c, 0.4))

func _radar(c: Vector2, r: float) -> void:
	draw_circle(c + Vector2(4, 6), r + 9, Color(0, 0, 0, 0.25))
	draw_circle(c, r + 9, INK)
	draw_circle(c, r, Color(0.12, 0.06, 0.24, 0.88))
	for k in [0.36, 0.7]:
		draw_arc(c, r * k, 0, TAU, 40, Color(K.VIOLET, 0.28), 2)
	draw_colored_polygon(PackedVector2Array([c, c + Vector2(-r * 0.52, -r * 0.84), c + Vector2(0, -r * 0.985), c + Vector2(r * 0.52, -r * 0.84)]), Color(K.TEAL, 0.10))
	draw_arc(c, r + 4, PI * 0.5, PI * 1.5, 40, K.TEAL, 5, true)
	draw_arc(c, r + 4, -PI * 0.5, PI * 0.5, 40, K.PINK, 5, true)
	var p = g.player
	var put := func(q: Vector3, clamp_it: bool) -> Vector2:
		var d: Vector3 = q - p.pos
		var v := Vector2(d.dot(p.right()), -d.dot(p.fwd())) * (r / 230.0)
		if v.length() > r - 9 and clamp_it:
			v = v.normalized() * (r - 9)
		return c + v if v.length() <= r - 6 or clamp_it else Vector2.INF
	for f in g.world.ter.parks:
		if K.flat(f.c - p.pos).length() < 230.0 + f.reach:
			var line: PackedVector2Array = []
			for i in 25:
				var a := TAU * i / 24.0
				var q0: Vector3 = f.c + (Vector3(cos(a), 0, sin(a)) * f.r if f.kind == "bowl" else f.side * f.r * (1.0 if i < 12 else -1.0) + f.dir * f.half * (lerpf(-1, 1, i / 11.0) if i < 12 else lerpf(1, -1, (i - 12) / 12.0)))
				line.append(put.call(q0, true))
			draw_polyline(line, K.VIOLET, 3, true)
	for o in g.world.ditch_dots:
		var dq: Vector2 = put.call(o, false)
		if dq.is_finite():
			draw_circle(dq, 4, Color("23708f"))
	for o in g.world.posts:
		var q: Vector2 = put.call(o.p, false)
		if q.is_finite():
			draw_circle(q, 3.2, K.TEAL)
	for o in g.raiders:
		var b: Vector2 = put.call(o.spot(), true)
		var sz: float = 15.0 if o.kind == "boss" else (11.0 if o.kind == "bertha" else 8.0)
		var way := Vector2.UP.rotated(p.yaw - o.yaw)
		var col: Color = Color.WHITE if o.state == "held" else (RED if o.kind == "boss" else K.ORANGE)
		var tri := PackedVector2Array([b + way * sz, b + way.rotated(2.5) * sz, b + way.rotated(-2.5) * sz])
		draw_colored_polygon(tri, col)
	for o in g.pals:
		draw_circle(put.call(o.spot(), true), 9, INK)
		draw_circle(put.call(o.spot(), true), 7, K.PINK)
	for o in g.rockets:
		draw_circle(put.call(o.pos, true), 5, K.TEAL if o.deflected else K.PINK)
	if g.phase == "open":
		draw_circle(put.call(g.world.GATE, true), 9 + 3 * sin(g.time * 8.0), Color.WHITE)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -12), c + Vector2(9, 10), c + Vector2(0, 5), c + Vector2(-9, 10)]), CREAM)

## One long bar in three parts. It only ever goes down.
func _boss_bar(w: float) -> void:
	var b = g.boss
	if b == null or not is_instance_valid(b):
		return
	var long := 720.0
	var x := (w - long) * 0.5 + 34.0
	var y := 74.0
	var c := RED.lerp(K.GOLD, b.hp / 100.0).lerp(Color.WHITE, b.hit_flash * 0.7)
	plate(Vector2(x - 40, y - 48), long + 66, 98, K.ORANGE, RED)
	var who := _villain()
	portrait(who, lips(who, false, g.time), Vector2(x - 136, y - 56), 116, K.ORANGE, Color.WHITE.lerp(Color(1.6, 1.4, 1.2), b.hit_flash))
	text(b.title.capitalize(), Vector2(x + 2, y - 6), 46, K.GOLD, 0, SCRIPT)
	slab(Vector2(x - 5, y + 1), long + 10, 36, INK)
	slab(Vector2(x, y + 5), long * b.hp_ghost / 100.0, 28, CREAM)
	slab(Vector2(x, y + 5), long * b.hp / 100.0, 28, c)
	slab(Vector2(x + 3, y + 5), long * b.hp / 100.0, 10, Color(1, 1, 1, 0.25))
	for i in [1, 2]:
		slab(Vector2(x + long * i / 3.0 - 4, y + 1), 9, 36, INK)
	if b.guarded:
		# a shield for every one of the crew in the way
		var n: int = b.guards()
		for i in 5:
			var q := Vector2(x + long - 150 + i * 32, y - 24)
			var c2 := K.TEAL if i < n else Color(0.4, 0.3, 0.6)
			draw_colored_polygon(PackedVector2Array([q + Vector2(-11, -12), q + Vector2(11, -12), q + Vector2(11, 3), q + Vector2(0, 14), q + Vector2(-11, 3)]), c2)
	b.draw_extra(self, Vector2(x, y), long)

## Voices over the radio, with whoever's talking.
func _radio(w: float) -> void:
	if slide <= 0.0 or spoke == "":
		return
	var tint: Color = TINTS.get(spoke, CREAM)
	var e := 1.0 - pow(1.0 - slide, 3.0)
	var x := lerpf(w + 40.0, w - 664.0, e)
	var y := 318.0 # clear of the messages across the middle
	plate(Vector2(x + 86, y + 14), 530, 128, tint, tint, 0.86)
	portrait(spoke, lips(spoke, slide >= 1.0 and g.radio_t > 0.5, g.time), Vector2(x, y), 152, tint)
	text(NAMES.get(spoke, spoke), Vector2(x + 192, y + 48), 38, tint, 0, SCRIPT)
	draw_multiline_string(SMALL, Vector2(x + 184, y + 83), said, HORIZONTAL_ALIGNMENT_LEFT, 414, 25, 3, CREAM)

func _villain() -> String:
	return g.level.get("villain", "GEMMA")

## A big picture with its hard shadow, cut off along a line running from top (at the top of the screen) to bottom.
## left: keep what's left of the line. turn: mirror it. on: whoever is drawing.
func slice(on: CanvasItem, tex: Texture2D, r: Rect2, top: float, bottom: float, left: bool, turn: bool, h: float) -> void:
	for i in 2:
		var a := r.position + Vector2(-24 if left else 26, 13) * (1 - i)
		var b := a + r.size
		var x0 := lerpf(top, bottom, a.y / h)
		var x1 := lerpf(top, bottom, b.y / h)
		var pts := PackedVector2Array([a, Vector2(minf(x0, b.x), a.y), Vector2(minf(x1, b.x), b.y), Vector2(a.x, b.y)] if left
				else [Vector2(maxf(x0, a.x), a.y), Vector2(b.x, a.y), b, Vector2(maxf(x1, a.x), b.y)])
		if absf(pts[0].x - pts[1].x) < 2.0 or absf(pts[2].x - pts[3].x) < 2.0 or (pts[1].x < pts[0].x) or (pts[2].x < pts[3].x):
			continue # nothing left of it
		var uv := PackedVector2Array()
		for p in pts:
			var q := (p - a) / r.size
			uv.append(Vector2(1.0 - q.x, q.y) if turn else q)
		var c := Color.WHITE if i else Color(0.08, 0.02, 0.22, 0.58)
		on.draw_polygon(pts, PackedColorArray([c, c, c, c]), uv, tex)

## Somebody big, sliding in from the right. in_: 0 off the screen, 1 in place. They stay right of the line.
func _star(who: String, frame: String, middle: float, tall: float, in_: float, w: float, h: float, top := -9999.0, bottom := -9999.0) -> void:
	if who == "TWINS": # one peering round the other
		_star("ZAP", frame, middle + w * 0.055, tall * 0.98, in_, w, h, top, bottom)
		_star("ZIP", frame, middle - w * 0.095, tall * 0.90, in_, w, h, top, bottom)
		return
	var tex := face(who, frame)
	if tex == null or in_ <= 0.0:
		return
	var wd := tall * tex.get_width() / tex.get_height()
	var x := middle - wd * 0.5 + (1.0 - in_) * (w - middle + wd * 0.5)
	slice(self, tex, Rect2(x, h - tall, wd, tall), top, bottom, false, who in ["CHARLIE", "ZIP", "REDLINE"], h) # painted facing the other way

func _wiped_out(w: float, h: float) -> void:
	var who := _villain()
	var tint: Color = TINTS[who]
	draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.55 * minf(gone * 3.0, 1.0)))
	var e := 1.0 - pow(1.0 - clampf((gone - 0.45) / 0.45, 0.0, 1.0), 3.0)
	# a slash of their colours to stand in front of
	var x := lerpf(w + 200.0, w * 0.60, e)
	draw_colored_polygon(PackedVector2Array([Vector2(x + 210, 0), Vector2(w + 500, 0), Vector2(w + 500, h), Vector2(x - 110, h)]), Color(tint.darkened(0.62), 0.92))
	draw_colored_polygon(PackedVector2Array([Vector2(x + 196, 0), Vector2(x + 222, 0), Vector2(x - 98, h), Vector2(x - 124, h)]), tint)
	draw_colored_polygon(PackedVector2Array([Vector2(x + 160, 0), Vector2(x + 172, 0), Vector2(x - 148, h), Vector2(x - 160, h)]), K.TEAL)
	var talk := gone > 1.0 and gone < 2.9
	_star(who, lips(who, talk, g.time), w * (0.78 if who == "CHARLIE" else 0.805), h * 0.92, e, w, h, x + 222, x - 98)
	if gloat != "" and gone > 0.95:
		var u := clampf((gone - 0.95) / 0.15, 0.0, 1.0)
		plate(Vector2(w - 700 + 60 * (1.0 - u), h - 152), 640, 100, tint, K.TEAL, 0.9 * u)
		text(NAMES[who], Vector2(w - 656, h - 160), 46, Color(tint, u), 0, SCRIPT)
		text(gloat, Vector2(w - 652, h - 92), 33, Color(CREAM, u), 0, plain)
	var c := w * 0.32
	draw_set_transform(Vector2(c, h * 0.42), -0.05)
	text("Wiped out!", Vector2.ZERO, 200, K.PINK, 1, SCRIPT)
	draw_set_transform(Vector2.ZERO)
	text("SCORE  %d        ZONE  %d" % [g.score, g.zone], Vector2(c, h * 0.53), 50, CREAM, 1)
	cap("SPACE", Vector2(c - 330, h * 0.62), 32)
	text("CARRY ON FROM HERE", Vector2(c - 246, h * 0.62 + 13), 36, K.TEAL)
	cap("R", Vector2(c + 190, h * 0.62), 32)
	text("START OVER", Vector2(c + 228, h * 0.62 + 13), 36, CREAM)
	mode_pick(self, Vector2(c, h * 0.79), 1.0)
	cap("V", Vector2(c - 330, h * 0.70), 28)
	text("SEE HOW IT HAPPENED", Vector2(c - 246, h * 0.70 + 12), 32, K.GOLD)

## EASY or NORMAL, side by side. Left and right choose.
func mode_pick(on: CanvasItem, c: Vector2, a: float) -> void:
	for i in 2:
		var mine: bool = int(T.opts.mode) == i
		var p := c + Vector2(-235 + i * 240, -30)
		var s := 14.0
		var box := PackedVector2Array([p + Vector2(s, 0), p + Vector2(224 + s, 0), p + Vector2(224, 54), p + Vector2(0, 54)])
		on.draw_colored_polygon(box, Color(K.TEAL if mine else INK, a * (1.0 if mine else 0.75)))
		on.draw_string(bold, p + Vector2(119 - wide(["EASY", "NORMAL"][i], 34) * 0.5, 40), ["EASY", "NORMAL"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(INK if mine else CREAM, a))
	var why: String = ["Luke heals by himself after a breather", "Only crystals heal. Go and get them"][int(T.opts.mode)]
	on.draw_string_outline(plain, c + Vector2(-228, 54), why, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, 6, Color(INK, a))
	on.draw_string(plain, c + Vector2(-228, 54), why, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color(CREAM, a))
	if fmod(g.time, 1.0) < 0.6:
		for sd in [-1.0, 1.0]:
			var q := c + Vector2(262 * sd, -4)
			on.draw_colored_polygon(PackedVector2Array([q + Vector2(14 * sd, 0), q + Vector2(-6 * sd, -14), q + Vector2(-6 * sd, 14)]), Color(K.GOLD, a))

func _card(w: float, h: float) -> void:
	if g.card_t <= 0.0:
		return
	var a := clampf(g.card_t * 2.0, 0.0, 1.0)
	var push := pow(1.0 - clampf((4.5 - g.card_t) * 2.5, 0.0, 1.0), 3.0) * 1400.0
	var y := h * 0.30
	if g.level.has("boss") and g.card_t > 1.6: # the boss drops in to say hello
		var e := 1.0 - pow(1.0 - clampf((4.3 - g.card_t) / 0.4, 0.0, 1.0), 3.0)
		var who := _villain()
		_star(who, lips(who, g.card_t < 3.6, g.time), w * 0.80, h * 0.80, e * clampf((g.card_t - 1.6) / 0.25, 0.0, 1.0), w, h)
	# two paint strokes tear across behind the name
	draw_set_transform(Vector2(w * 0.5, y + 40), -0.05)
	slab(Vector2(-760 - push, -66), 1400, 118, Color(INK, 0.82 * a))
	slab(Vector2(-820 - push * 1.3, 50), 1200, 12, Color(K.TEAL, a))
	slab(Vector2(-420 + push * 1.3, -82), 1200, 12, Color(K.PINK, a))
	text("ZONE %d" % g.zone, Vector2(-560 - push, -84), 50, Color(K.GOLD, a))
	text(g.level.name.capitalize(), Vector2(push, 34), 138, Color(CREAM, a), 1, SCRIPT)
	var line: String = g.Levels.INTRO.get(g.level["new"], "")
	if g.level.has("boss"):
		line = g.level.card
	elif line == "":
		line = "WRECK %d RAIDERS" % g.need
	text(line, Vector2(40 - push, 108), 34, Color(K.TEAL, a), 1)
	draw_set_transform(Vector2.ZERO)
