extends Control
const T = preload("tuning.gd")
const K = preload("kit.gd")
const C = preload("controls.gd")
const INK := Color("170c2b")
const CREAM := Color("fff3d6")
var g
var bold := FontVariation.new()
var plain := FontVariation.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 1.1
	bold.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.22, 1), Vector2.ZERO)
	plain.base_font = ThemeDB.fallback_font
	plain.variation_embolden = 0.4

func text(s: String, p: Vector2, size_px: int, c: Color, align := 0, f: Font = null) -> void:
	text_on(self, s, p, size_px, c, align, f)

## Draws on any control, so other overlays can share the lettering.
func text_on(on: CanvasItem, s: String, p: Vector2, size_px: int, c: Color, align := 0, f: Font = null) -> void:
	f = f if f else bold
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	p.x -= w * 0.5 * align
	on.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, maxi(6, size_px / 5), INK)
	on.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, c)

func bar(p: Vector2, w: float, h: float, f: float, c: Color, mark := -1.0) -> void:
	var sl := h * 0.4
	var shape := func(x0: float, x1: float, pad: float) -> PackedVector2Array:
		return PackedVector2Array([p + Vector2(x0 + sl - pad, -pad), p + Vector2(x1 + sl + pad, -pad), p + Vector2(x1 + pad, h + pad), p + Vector2(x0 - pad, h + pad)])
	draw_colored_polygon(shape.call(0.0, w, 5.0), INK)
	draw_colored_polygon(shape.call(0.0, w, 0.0), Color("3a2352"))
	if f > 0.005:
		draw_colored_polygon(shape.call(0.0, w * f, 0.0), c)
	if mark >= 0.0:
		draw_line(p + Vector2(w * mark + sl, -8), p + Vector2(w * mark, h + 8), CREAM, 4)

func _world_mark(p: Vector3, label: String, c: Color) -> void:
	if g.cam.is_position_behind(p):
		return
	var s: Vector2 = g.cam.unproject_position(p)
	# the 3D view and this layer can use different units when the window is stretched
	s *= size / g.get_viewport().get_visible_rect().size
	var r := 30.0 + 4.0 * sin(g.time * 12.0)
	for i in 4:
		draw_arc(s, r, i * PI / 2 + g.time * 2.0, i * PI / 2 + 1.0 + g.time * 2.0, 10, INK, 11)
		draw_arc(s, r, i * PI / 2 + g.time * 2.0, i * PI / 2 + 1.0 + g.time * 2.0, 10, c, 6)
	text(label, s + Vector2(0, -44), 26, c, 1)

func _draw() -> void:
	var w := size.x
	var h := size.y
	var p = g.player
	if g.state == "title":
		_title(w, h)
		return
	if g.state == "play" and g.views.glance > 0.0:
		text(g.views.caption, Vector2(w * 0.5, h * 0.93 + 44), 64, K.GOLD, 1)
		return # nothing else on screen while he looks back
	_scarf_marks(p)
	if C.uses_mouse() and g.state == "play" and not g.menu.visible:
		var m: Vector2 = g.aim_at
		var mc := K.ORANGE if g.pointed != null else CREAM
		for i in 4:
			var q := Vector2.RIGHT.rotated(i * PI / 2)
			draw_line(m + q * 9, m + q * 26, INK, 9)
			draw_line(m + q * 11, m + q * 24, mc, 4)
	# rocket warnings
	for s in [-1.0, 1.0]:
		var n: float = g.incoming[s]
		if n > 0.0 and g.state == "play":
			var on := fmod(g.time, lerpf(0.4, 0.12, n)) < lerpf(0.4, 0.12, n) * 0.6
			var x := 0.0 if s < 0 else w
			var c := Color(K.PINK, 0.85 if on else 0.25)
			for i in 4:
				var y0 := h * 0.24 + i * h * 0.11
				draw_colored_polygon(PackedVector2Array([Vector2(x, y0), Vector2(x - s * 90, y0 + h * 0.055), Vector2(x, y0 + h * 0.11)]), c)
			var can: bool = n > 1.0 - clampf((T.v.defend_radius - 6.0) / 60.0, 0.0, 0.95) - 0.12
			text(C.defend_label(s), Vector2(x - s * 165, h * 0.5), (130 if can else 90) if C.defend_label(s).length() < 2 else (72 if can else 50), K.TEAL if can else CREAM, 1)
			text("ROCKET", Vector2(x - s * 165, h * 0.5 + 44), 32, K.PINK, 1)
	# top line
	text("ZONE %d" % g.zone, Vector2(50, 76), 52, K.GOLD)
	_boss_bar(w)
	_radio(w)
	_card(w, h)
	var goal := "WRECKS  %d / %d" % [mini(g.kills, g.need), g.need]
	if g.phase == "open":
		goal = "GET TO THE TUNNEL!  %d m" % int(K.flat(g.world.GATE - p.pos).length())
	elif g.phase == "dash":
		goal = "ESCAPE!"
	elif g.level.has("boss"):
		goal = "THROW HIS CREW AT HIM" if g.boss else "HERE HE COMES"
	text(goal, Vector2(50, 122), 34, CREAM)
	text("%07d" % g.score, Vector2(w - 50, 76), 52, CREAM, 2)
	text("BEST %07d" % maxi(g.best, g.score), Vector2(w - 50, 118), 26, K.TEAL, 2)
	if g.combo > 1:
		text("COMBO x%d" % g.combo, Vector2(w - 50, 170), 44, K.PINK, 2)
	# message
	if g.msg_t > 0.0 and g.card_t < 0.2:
		text(g.msg, Vector2(w * 0.5, h * 0.235), 62, Color(g.msg_col, minf(1.0, g.msg_t * 4.0)), 1)
	# tug of war
	if p.has_raider():
		var o = p.hook
		var at2: Vector3 = o.global_position + o.global_basis.y * (11.0 if o == g.boss else 5.6 * o.about.scale)
		if not g.cam.is_position_behind(at2):
			var s2: Vector2 = g.cam.unproject_position(at2) * (size / g.get_viewport().get_visible_rect().size)
			var big: bool = o == g.boss
			if not big: # a boss has the long bar at the top of the screen
				bar(s2 + Vector2(-70, 0), 140, 13, clampf(maxf(o.heat, o.damage) / 100.0, 0, 1), K.ORANGE)
			bar(s2 + Vector2(-74, 24), 140, 9, clampf((o.steady if big else o.balance) / 100.0, 0, 1), K.TEAL)
			var tip := "HAUL!"
			if big:
				tip = "PULL AWAY! SPIN HIM OUT"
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
			text(tip, s2 + Vector2(0, -14), 26, K.GOLD, 1)
	# heat and speed
	var hb: float = h - g.views.bottom()
	var hx := w * 0.5 - 330.0
	var hot: float = p.heat / 100.0
	var hc := K.TEAL.lerp(K.GOLD, clampf(hot * 2.0, 0, 1)).lerp(K.PINK, clampf(hot * 2.0 - 1.0, 0, 1))
	if hot > 0.82 and fmod(g.time, 0.16) < 0.08:
		hc = Color.WHITE
	text("HEAT", Vector2(hx, hb - 92), 30, CREAM)
	if p.cutout > 0.0:
		text("ENGINE OUT", Vector2(w * 0.5, hb - 92), 34, K.PINK, 1)
		bar(Vector2(hx, hb - 80), 660, 34, 1.0 - p.cutout / maxf(T.v.cutout_time, 0.01), Color("8f86ad"))
	else:
		if hot > 0.82:
			text("REDLINE x2", Vector2(w * 0.5, hb - 92), 34, K.PINK, 1)
		bar(Vector2(hx, hb - 80), 660, 34, hot, hc, T.v.burn_from / 100.0)
	text("%d" % int(p.speed() * 4.0), Vector2(hx + 660, hb - 90), 58, CREAM, 2)
	text("MPH", Vector2(hx + 675, hb - 90), 24, K.TEAL)
	# caught
	if p.caught > 1.0:
		var c2 := K.PINK if fmod(g.time, 0.3) < 0.2 or p.caught < 55.0 else Color.WHITE
		text("DANGER", Vector2(w * 0.5 - 200, 36), 26, c2)
		bar(Vector2(w * 0.5 - 60, 18), 260, 20, p.caught / 100.0, c2)
	_radar(Vector2(w - 170, h - 170), 125.0)
	if not g.menu.visible:
		text("F2  TUNING", Vector2(50, h - 44), 24, CREAM, 0, plain)
		text("F4  VIEW: " + g.views.NAMES[T.opts.view].to_upper(), Vector2(50, h - 78), 24, CREAM, 0, plain)
		text("F3  CONTROLS: " + C.NAMES[C.mode()].to_upper(), Vector2(50, h - 112), 24, CREAM, 0, plain)
	if g.toast_t > 0.0:
		text(g.toast, Vector2(w * 0.5, h * 0.36), 54, Color(K.TEAL, minf(1.0, g.toast_t * 3.0)), 1)
		text(g.toast2, Vector2(w * 0.5, h * 0.36 + 46), 32, Color(CREAM, minf(1.0, g.toast_t * 3.0)), 1, plain)
	if g.flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.85, 1, 0.97, g.flash))
	if g.state == "dead":
		draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.55))
		text("WIPED OUT!", Vector2(w * 0.5, h * 0.42), 150, K.PINK, 1)
		text("SCORE  %d      ZONE  %d" % [g.score, g.zone], Vector2(w * 0.5, h * 0.52), 52, CREAM, 1)
		text("SPACE TO CARRY ON FROM HERE      R TO START OVER", Vector2(w * 0.5, h * 0.62), 40, K.TEAL, 1)
	elif g.paused:
		text("PAUSED", Vector2(w * 0.5, h * 0.45), 120, CREAM, 1)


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
	_world_mark(o.p + Vector3.UP * 3.0 if post else o.global_position + Vector3.UP * 2.0, label, c if strong else Color(c, 0.4))

func _radar(c: Vector2, r: float) -> void:
	draw_circle(c, r + 5, Color(INK, 0.9))
	draw_circle(c, r, Color(0.2, 0.1, 0.32, 0.85))
	draw_arc(c, r, 0, TAU, 48, K.VIOLET, 3)
	var p = g.player
	var put := func(q: Vector3, clamp_it: bool) -> Vector2:
		var d: Vector3 = q - p.pos
		var v := Vector2(d.dot(p.right()), -d.dot(p.fwd())) * (r / 230.0)
		if v.length() > r - 8 and clamp_it:
			v = v.normalized() * (r - 8)
		return c + v if v.length() <= r - 6 or clamp_it else Vector2.INF
	for f in g.world.ter.parks:
		if K.flat(f.c - p.pos).length() < 230.0 + f.reach:
			var line: PackedVector2Array = []
			for i in 25:
				var a := TAU * i / 24.0
				var q0: Vector3 = f.c + (Vector3(cos(a), 0, sin(a)) * f.r if f.kind == "bowl" else f.side * f.r * (1.0 if i < 12 else -1.0) + f.dir * f.half * (lerpf(-1, 1, i / 11.0) if i < 12 else lerpf(1, -1, (i - 12) / 12.0)))
				line.append(put.call(q0, true))
			draw_polyline(line, K.VIOLET, 4)
	for o in g.world.ditch_dots:
		var dq: Vector2 = put.call(o, false)
		if dq.is_finite():
			draw_circle(dq, 5, Color("23708f"))
	for o in g.world.posts:
		var q: Vector2 = put.call(o.p, false)
		if q.is_finite():
			draw_circle(q, 3, K.TEAL)
	for o in g.raiders:
		draw_circle(put.call(o.spot(), true), 14 if o == g.boss else (10 if o.kind == "bertha" else 7), Color.WHITE if o.state == "held" else Color(o.about.lamp))
	for o in g.rockets:
		draw_circle(put.call(o.pos, true), 5, K.TEAL if o.deflected else K.PINK)
	if g.phase == "open":
		draw_circle(put.call(g.world.GATE, true), 9 + 3 * sin(g.time * 8.0), Color.WHITE)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -11), c + Vector2(8, 9), c + Vector2(-8, 9)]), CREAM)

func _title(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), Color(INK, 0.35))
	text("TURBO LUKE", Vector2(w * 0.5, h * 0.24), 190, K.TEAL, 1)
	text("REDLINE PROTOTYPE", Vector2(w * 0.5, h * 0.31), 48, K.PINK, 1)
	var rows := [["A  D", "Steer"], ["W", "Turbo. Hot jets leave a trail of fire"], ["S", "With A or D: powerslide"]]
	rows.append_array(C.ROWS[C.mode()])
	rows.append_array([["F3", "Controls: " + C.NAMES[C.mode()]], ["F4", "View: " + g.views.NAMES[T.opts.view]],
		["F2", "Tuning sliders"], ["R / ESC / M", "Restart / pause / mute"]])
	var y := h * 0.41
	for r in rows:
		text(r[0], Vector2(w * 0.2, y), 32, K.GOLD, 2)
		text(r[1], Vector2(w * 0.2 + 36, y), 30, CREAM, 0, plain)
		y += 48
	if fmod(g.time, 1.0) < 0.65:
		text("PRESS SPACE TO RIDE", Vector2(w * 0.5, h * 0.93), 54, CREAM, 1)

## One long bar in three parts. It only ever goes down.
func _boss_bar(w: float) -> void:
	var b = g.boss
	if b == null or not is_instance_valid(b):
		return
	var wide := 820.0
	var x := (w - wide) * 0.5
	var y := 118.0
	text(b.title, Vector2(w * 0.5, y - 12), 40, K.GOLD, 1)
	# what the last hit took shows white for a moment, then drains away
	bar(Vector2(x, y), wide, 34, b.hp_ghost / 100.0, CREAM)
	var full: float = b.hp / 100.0
	var c := Color("ff2a2a").lerp(K.GOLD, full).lerp(Color.WHITE, b.hit_flash * 0.7)
	var sl := 34.0 * 0.4
	if full > 0.004:
		draw_colored_polygon(PackedVector2Array([Vector2(x + sl, y), Vector2(x + wide * full + sl, y), Vector2(x + wide * full, y + 34), Vector2(x, y + 34)]), c)
	for i in [1, 2]:
		var m = x + wide * i / 3.0
		draw_line(Vector2(m + sl, y - 4), Vector2(m, y + 38), INK, 9)

## Voices over the radio, with a little portrait of whoever's talking.
func _radio(w: float) -> void:
	if g.radio_say == "" or g.radio_t <= 0.0:
		return
	var who: String = g.radio_who
	var tint: Color = {"GEMMA": Color("ff2f8a"), "CHARLIE": K.ORANGE, "COMMAND": K.TEAL}.get(who, CREAM)
	var box := Rect2(w - 640, 200, 590, 132)
	draw_rect(box.grow(5), INK)
	draw_rect(box, Color(0.1, 0.05, 0.2, 0.92))
	draw_rect(Rect2(box.position, Vector2(8, box.size.y)), tint)
	_face(who, box.position + Vector2(76, 70), tint)
	text(who, box.position + Vector2(148, 38), 26, tint)
	draw_multiline_string(ThemeDB.fallback_font, box.position + Vector2(148, 68), g.radio_say, HORIZONTAL_ALIGNMENT_LEFT, 425, 23, 3, CREAM)

func _face(who: String, c: Vector2, tint: Color) -> void:
	draw_circle(c, 54, tint.darkened(0.55))
	var skin := Color("f0b995") if who != "COMMAND" else Color("8f5a3c")
	var talk := 3.0 + 4.0 * absf(sin(g.time * 13.0))
	match who:
		"GEMMA":
			draw_circle(c + Vector2(0, -8), 44, Color("8f1230")) # big red waves
			draw_circle(c + Vector2(-32, 18), 20, Color("8f1230"))
			draw_circle(c + Vector2(32, 18), 20, Color("8f1230"))
			draw_circle(c + Vector2(0, 4), 29, skin)
			for s in [-1.0, 1.0]:
				draw_circle(c + Vector2(12 * s, 0), 9, INK) # round shades
			draw_line(c + Vector2(-4, 0), c + Vector2(4, 0), INK, 4)
			draw_circle(c + Vector2(0, 20), 3.0 + talk * 0.6, Color("e0173f"))
		"CHARLIE":
			draw_rect(Rect2(c + Vector2(-26, -20), Vector2(52, 58)), skin)
			draw_circle(c + Vector2(6, -32), 24, Color("1a0d12")) # quiff
			draw_circle(c + Vector2(-18, -24), 14, Color("1a0d12"))
			draw_rect(Rect2(c + Vector2(-25, -8), Vector2(50, 13)), INK)
			draw_rect(Rect2(c + Vector2(-14, 20), Vector2(28, talk)), INK)
		_:
			draw_circle(c + Vector2(0, 2), 30, skin)
			draw_arc(c + Vector2(0, 0), 36, PI, TAU, 20, CREAM, 8) # headset
			draw_circle(c + Vector2(-35, 4), 10, CREAM)
			draw_line(c + Vector2(-33, 10), c + Vector2(-8, 26), CREAM, 4)
			draw_circle(c + Vector2(-10, -4), 4, INK)
			draw_circle(c + Vector2(11, -4), 4, INK)
			draw_rect(Rect2(c + Vector2(-6, 13), Vector2(14, talk)), INK)

func _card(w: float, h: float) -> void:
	if g.card_t <= 0.0:
		return
	var a := clampf(g.card_t * 2.0, 0.0, 1.0)
	var push := pow(1.0 - clampf((4.5 - g.card_t) * 2.5, 0.0, 1.0), 3.0) * 900.0
	text("ZONE %d" % g.zone, Vector2(w * 0.5 - push, h * 0.29 - 26), 58, Color(K.GOLD, a), 1)
	text(g.level.name, Vector2(w * 0.5 + push, h * 0.29 + 104), 112, Color(CREAM, a), 1)
	var line: String = g.Levels.INTRO.get(g.level["new"], "")
	if g.level.has("boss"):
		line = "TOO HEAVY TO TIP.  THROW HIS CREW AT HIM"
	elif line == "":
		line = "WRECK %d RAIDERS" % g.need
	text(line, Vector2(w * 0.5 - push, h * 0.29 + 164), 38, Color(K.TEAL, a), 1)
