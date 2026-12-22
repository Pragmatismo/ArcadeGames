extends Control
## The opening, start to finish in 14.3 seconds, and the title screen it lands on.
##    0.0  Stella at Turbo Command calls Luke
##    3.2  closer: "You're our only hope"
##    6.5  Luke pulls his goggles down
##    8.8  in the game world: Luke at full tilt, the gang right behind him
##   10.6  he leaps their blockade across the face of the sun, jets blazing
##   14.3  logo
## Any key skips it. Leave the title alone for a while and it plays again.
## The cuts sit on the beat of art/intro.ogg, which art_source/soundtrack.py makes. No file, no matter: it plays silent.

const T = preload("tuning.gd")
const K = preload("kit.gd")
const C = preload("controls.gd")
const Models = preload("models.gd")
const Raider = preload("raider.gd")
const INK := Color("170c2b")
const CREAM := Color("fff3d6")
const LOGO = preload("art/logo.webp")
const CUTS := [0.0, 3.231, 6.462, 8.769, 10.615]
const GOGGLES := 6.923
const CREST := 10.915 # wheels leave the ramp and time slows down
const LAND := 13.515 # and speeds up again
const END := 14.308
const WALL_X := 72.0
const RAMP_X := 40.0

const LINES := [
	[0.16, 3.20, "COMMAND", "Turbo Luke, come in! The Backfires have us surrounded!"],
	[3.37, 6.43, "COMMAND", "You're our only hope. Break that blockade and save the day!"],
	[7.22, 8.75, "LUKE", "Keep the line open, Stella."],
]
## Mouth shapes, 24 a second: 0 shut, 1 half, 2 open. Printed by soundtrack.py from the voices themselves.
const SPEECH := [
	"002221122211000000002220000000000000000110000221110011122221111022200000",
	"02221122211200111000000000000000000001122001110000001110011000001100000",
	"00000002221111001112210022110000",
]

var g
var t := 0.0
var shot := -1
var idle := 0.0
var landed := 0.0 # seconds since the logo hit
var back: ColorRect
var back_m: ShaderMaterial
var set_dressing: Node3D
var put_away: Array = []
var gang: Array = []
var line_z := 0.0
var slow := 1.0
var hit := 0 # raiders that have met the wall
var goggles := false
var sound: AudioStreamPlayer
var fade: Tween
var follow := true # keeps the picture in step with the music
var x_was := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	back = ColorRect.new()
	back.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	back.mouse_filter = MOUSE_FILTER_IGNORE
	back.show_behind_parent = true
	back_m = ShaderMaterial.new()
	back_m.shader = preload("art/panel.gdshader")
	back.material = back_m
	add_child(back)
	sound = AudioStreamPlayer.new()
	add_child(sound)
	if ResourceLoader.exists("res://turbo_luke/art/intro.ogg"):
		sound.stream = load("res://turbo_luke/art/intro.ogg")

func start() -> void:
	t = 0.0
	shot = -1
	hit = 0
	goggles = false
	g.state = "intro"
	visible = true
	if g.hud:
		g.hud.fetch("COMMAND")
		g.hud.fetch("LUKE", ["rest", "down", "downmid", "downopen"])
	_dress()
	if fade:
		fade.kill()
	if sound.stream:
		g.sfx.level = 0.4 # the track has its own bangs
		if not g.sfx.muted:
			sound.volume_db = linear_to_db(maxf(0.0001, T.v.volume * 1.3))
			sound.play()

func _input(e: InputEvent) -> void:
	if g == null or g.state != "intro" or t < 0.4 or not e.is_pressed() or e.is_echo():
		return
	if e is InputEventKey and e.physical_keycode == KEY_M:
		sound.stop()
		return
	if e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton:
		_finish(true)

## True once the title has been up long enough that the key that skipped the film can't start the game too.
func ready_to_go() -> bool:
	return landed > 0.3

func time_scale() -> float:
	return slow if g.state == "intro" else 1.0

# ---------------------------------------------------------------- the scene

func _dress() -> void:
	_strike()
	line_z = g.world.start.z
	set_dressing = Node3D.new()
	g.add_child(set_dressing)
	var paint: ShaderMaterial = g.look.one("many")
	for i in 9:
		var b := Models.put(set_dressing, Models.mesh("props", "blockade"), paint)
		b.position = Vector3(WALL_X, 0, line_z + (i - 8) * 8.0) # it stops just this side of him, so it never hides the leap
		b.rotation.y = PI / 2.0
	var r := Models.put(set_dressing, Models.mesh("props", "ramp_s"), paint)
	r.position = Vector3(RAMP_X, 0, line_z)
	r.rotation.y = -PI / 2.0
	# clear the road
	var w = g.world
	for l in [w.posts, w.rocks, w.bars, w.ramps, w.gems, w.drums, w.bricks]:
		for o in l:
			if o.p.x > -190.0 and o.p.x < 200.0 and absf(o.p.z - line_z) < 34.0 and o.node.visible:
				o.node.visible = false
				put_away.append(o)
	for q in g.raiders.duplicate():
		q.dead = true
		q.queue_free()
	g.raiders.clear()
	g.packs.clear()
	var kinds := ["bruiser", "bruiser", "skimmer", "bruiser", "rocketeer", "bruiser", "bruiser"]
	var spots := [Vector2(-8.5, -5.5), Vector2(-12, 3.4), Vector2(-15, -11), Vector2(-19, -2.5), Vector2(-22, 6), Vector2(-26, -8), Vector2(-30, 1)]
	for i in kinds.size():
		var n := Raider.new()
		g.add_child(n)
		n.setup(g, kinds[i])
		n.set_meta("spot", spots[i])
		n.cd = 99.0
		g.raiders.append(n)
		gang.append(n)
	var p = g.player
	p.place(Vector3(-130, 0, line_z), -PI / 2.0, 64.0)
	p.visible = true

func _strike() -> void:
	for o in put_away:
		if not o.get("dead", false):
			o.node.visible = true
	put_away.clear()
	for r in gang:
		if is_instance_valid(r):
			g.raiders.erase(r)
			r.dead = true
			r.queue_free()
	gang.clear()
	if set_dressing:
		set_dressing.queue_free()
		set_dressing = null

## Clears the film set away, however the film ended.
func leave(hush := true) -> void:
	if hush and sound.playing:
		if fade:
			fade.kill()
		fade = create_tween()
		fade.tween_property(sound, "volume_db", -60.0, 0.5)
		fade.tween_callback(sound.stop)
	g.sfx.level = 1.0
	if g.hud:
		g.hud.forget()
	_strike()
	back.visible = false
	visible = false
	slow = 1.0

func _finish(cut_short := false) -> void:
	leave(cut_short) # left alone, the last chord rings out under the title
	visible = true
	g.state = "title"
	landed = 0.0
	idle = 0.0
	g.fx.explode(g.world.start + Vector3(-9, 1.5, -16), 1.2)
	g.player.place(g.world.start, -2.35, 20.0)
	g.player.heat = 45.0
	g.player.caught = 0.0

## Called by main.gd once a frame, before it places the camera.
func tick(dt: float) -> void:
	visible = g.state in ["intro", "title"]
	if not visible or g.halted():
		return
	dt = minf(dt, 0.1)
	if g.state == "title":
		landed += dt
		idle += dt
		_idle_bike(dt)
		if idle > 45.0 and not g.menu.visible:
			start()
	else:
		t += dt
		if follow and sound.playing:
			var off := sound.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency() - t
			t += off if absf(off) > 0.25 else off * minf(dt * 4.0, 1.0)
		_play(dt)
	queue_redraw()

func _play(dt: float) -> void:
	var now := 0
	for i in CUTS.size():
		if t >= CUTS[i]:
			now = i
	if now != shot:
		shot = now
		if sound.stream == null:
			g.sfx.play(["gem", "gem", "gem", "rev", "whip"][shot])
	back.visible = shot < 3
	if shot < 3:
		back_m.set_shader_parameter("clock", t)
		back_m.set_shader_parameter("ratio", size.x / maxf(size.y, 1.0))
		back_m.set_shader_parameter("heart", Vector2(0.70, 0.40) if shot < 2 else Vector2(0.36, 0.42))
		back_m.set_shader_parameter("glow", Vector3(0.86, 0.16, 0.55) if shot < 2 else Vector3(0.10, 0.62, 0.72))
		back_m.set_shader_parameter("deep", Vector3(0.10, 0.04, 0.26) if shot < 2 else Vector3(0.06, 0.05, 0.28))
	if shot == 2 and t >= GOGGLES and not goggles:
		goggles = true
		if sound.stream == null:
			g.sfx.play("clang")
	_ride(dt)
	if t >= END:
		_finish()

## Where Luke is along the run-up and the leap, by the clock.
func _track(at: float) -> float:
	if at < CUTS[4]:
		return -112.0 + maxf(at - CUTS[3], 0.0) * 66.0
	if at < CREST:
		return 41.5 - (CREST - at) * 66.0 # to the top of the ramp
	if at < LAND:
		var k := (at - CREST) / (LAND - CREST)
		return 41.5 + 58.0 * (k + 0.05 * sin(k * TAU)) # hanging in front of the sun
	return 99.5 + (at - LAND) * 74.0

func _height(x: float) -> float:
	if x < RAMP_X - 14.1:
		return 0.0
	if x < RAMP_X:
		return 3.8 * (x - RAMP_X + 14.1) / 14.1
	return maxf(3.8 + 6.4 * (1.0 - pow((x - WALL_X) / 32.0, 2.0)) - 0.0, 0.0)

func _ride(dt: float) -> void:
	var p = g.player
	var x := _track(t)
	var flying := x > RAMP_X
	slow = 0.34 if t > CREST and t < LAND - 0.1 else 1.0
	var real := maxf(dt * slow, 0.0001)
	var v := 66.0
	p.area = 0
	p.pos = Vector3(x, _height(x), line_z)
	p.vel = Vector3(v, 0, 0)
	p.vy = (_height(x + 0.6) - _height(x - 0.6)) / 1.2 * v
	p.yaw = -PI / 2.0
	p.grounded = not flying
	p.heat = 88.0 if shot >= 3 else 30.0
	p.turbo_on = shot >= 3
	p.cutout = 0.0
	p.steer = 0.0
	p._pose(real)
	if shot < 3:
		return
	# show off: a lazy tilt towards the camera at the top of the jump
	var air := clampf((x - RAMP_X) / 60.0, 0.0, 1.0)
	p.body.rotation.z += -0.55 * sin(air * PI)
	p.body.rotation.y += 0.30 * sin(air * PI)
	p.jet_long = lerpf(p.jet_long, 10.5 if flying else 7.0, 0.2)
	if not flying and randf() < 0.8:
		g.flames.drop(p.pos - Vector3(3, 0, 0), 0, p.yaw)
	g.flames.tick(real)
	if flying and randf() < real * 95.0:
		var at: Vector3 = p.body.global_transform * Vector3([-1.2, 1.2].pick_random(), 0.7, 5.5 + randf() * 4.0)
		g.fx._put(g.fx.FIRE, at, Vector3(v * 0.55, randf_range(-2, 2), randf_range(-2, 2)), randf_range(0.7, 1.3), randf_range(0.30, 0.55), Color("ff7a1f"), 1.0, -4.0, 2.0, randf_range(-2, 2))
		g.fx._put(g.fx.SPARK, at, Vector3(v * 0.35, 0, 0) + g.fx._rand() * 14.0, 0.05, 0.6, K.GOLD, 0.0, 16.0)
	for i in gang.size():
		var r = gang[i]
		if not is_instance_valid(r) or r.dead:
			continue
		var s: Vector2 = r.get_meta("spot")
		# they don't slow down with him: they pile in underneath while he hangs there
		var chase := x + s.x if t < CREST else 41.5 + s.x + (t - CREST) * (30.0 + i * 1.2)
		r.pos = Vector3(chase, 0.0, line_z + s.y * (1.0 if t > CUTS[4] else 0.85) + sin(t * 3.0 + i) * 0.6)
		if absf(r.pos.z - line_z) < 8.0:
			r.pos.y = 3.8 * (1.0 - clampf((absf(chase - RAMP_X) - 0.9) / 14.1, 0.0, 1.0)) # over the ramp after him
		r.vel = Vector3(v, 0, sin(t * 4.0 + i * 2.0) * 5.0)
		r.vy = 0.0
		r.state = "windup" if fmod(t * 1.3 + i * 0.37, 1.0) < 0.45 else "ride"
		r._pose(real)
		if chase > WALL_X - 4.0:
			g.fx.explode(r.at + Vector3(1.5, 2.2, 0), 1.35)
			g.shake(0.9)
			r.dead = true
			r.visible = false
			hit += 1

func camera(cam: Camera3D, _dt: float) -> void:
	var p = g.player
	var x := _track(t)
	cam.h_offset = 0.0
	if t < CUTS[4]:
		# riding just ahead of him, looking back at the pack
		var u := clampf((t - CUTS[3]) / (CUTS[4] - CUTS[3]), 0.0, 1.0)
		var at := Vector3(x + lerpf(11.5, 7.6, u), 1.35 + 0.1 * sin(t * 31.0), line_z + lerpf(4.8, 3.1, u))
		cam.look_at_from_position(at, Vector3(x - 5.0, 2.0, line_z - 0.8))
		cam.rotate_object_local(Vector3.FORWARD, -0.10)
		cam.fov = 58.0
	else:
		# down in the dirt by the wall, with the sun straight behind it; closing in on him as he hangs there
		var u := clampf((t - CUTS[4]) / (END - CUTS[4]), 0.0, 1.0)
		var e := smoothstep(0.0, 1.0, u)
		var close := smoothstep(0.08, 0.42, u) * (1.0 - smoothstep(0.55, 0.82, u))
		var at := Vector3(lerpf(WALL_X - 15.0, WALL_X + 8.0, e), lerpf(1.3, 2.2, e), line_z + lerpf(30.0, 24.0, e))
		var look := Vector3(lerpf(clampf(p.position.x, at.x - 16.0, at.x + 15.0) * 0.55 + at.x * 0.45, p.position.x + 1.0, close * 0.8), lerpf(4.4, 6.0, smoothstep(0.1, 0.5, u)) + close * 1.6, line_z)
		cam.look_at_from_position(at, look)
		cam.fov = lerpf(50.0, 33.0, close)
	var j: float = g.shake_amt * 0.05
	cam.h_offset = randf_range(-j, j)
	cam.v_offset = randf_range(-j, j)

## The title: he hovers with the sun behind him, scarf flying, engine ticking over.
func _idle_bike(dt: float) -> void:
	var p = g.player
	p.vel = K.fwd(p.yaw) * 26.0
	p.vy = 0.0
	p.pos = g.world.start
	p.turbo_on = false
	p.heat = 42.0 + 10.0 * sin(g.time * 0.7)
	p._pose(dt)

func title_camera(cam: Camera3D) -> void:
	var a: float = 0.16 + 0.10 * sin(g.time * 0.16)
	var at: Vector3 = g.player.position
	cam.v_offset = 0.0
	cam.h_offset = -2.35
	cam.look_at_from_position(at + Vector3(sin(a) * 9.6, 1.05, cos(a) * 9.6), at + Vector3(0, 2.15, 0))
	cam.fov = 50.0

# ---------------------------------------------------------------- drawing

func _draw() -> void:
	if g == null or g.hud == null:
		return
	var w := size.x
	var h := size.y
	if g.state == "title":
		_title(w, h)
		return
	if shot < 2:
		_stella(w, h)
	elif shot == 2:
		_luke(w, h)
	else:
		# letterbox
		var b := h * 0.085
		draw_rect(Rect2(0, 0, w, b), INK)
		draw_rect(Rect2(0, h - b, w, b), INK)
		draw_rect(Rect2(0, b, w, 5), K.TEAL)
		draw_rect(Rect2(0, h - b - 5, w, 5), K.PINK)
	_wipe(w, h)
	if t > END - 0.14:
		draw_rect(Rect2(0, 0, w, h), Color(1, 1, 1, (t - END + 0.14) / 0.14))
	if t > 1.0:
		var s := "ANY KEY TO SKIP"
		draw_string(g.hud.plain, Vector2(w - 40 - g.hud.wide(s, 20, g.hud.plain), h - 26), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(CREAM, 0.55))

## Slashes of teal and pink across every cut.
func _wipe(w: float, h: float) -> void:
	for i in CUTS.size():
		var u: float = (t - CUTS[i] + (0.14 if i > 0 else 0.0)) / 0.36
		if u <= 0.0 or u >= 1.0:
			continue
		var x := lerpf(-w * 0.75, w * 1.35, u)
		for k in 3:
			var o := x - k * 190.0
			draw_colored_polygon(PackedVector2Array([Vector2(o + 260, 0), Vector2(o + 260 + w * 0.42, 0), Vector2(o + w * 0.42 - 60, h), Vector2(o - 60, h)]), [K.TEAL, K.PINK, INK][k])

func _line() -> int:
	for i in LINES.size():
		if t >= LINES[i][0] and t < LINES[i][1]:
			return i
	return -1

func _mouth() -> int:
	var i := _line()
	if i < 0:
		return 0
	var n := int((t - LINES[i][0]) * 24.0)
	return int(SPEECH[i][n]) if n < SPEECH[i].length() else 0

## The words, a few at a time, on an ink plate.
func _words(p: Vector2, wide: float, size_px: int, tint: Color, name_: String) -> void:
	var hud = g.hud
	var i := _line()
	if i < 0:
		return
	var l: Array = LINES[i]
	var u: float = clampf((t - l[0]) / 0.18, 0.0, 1.0)
	var said: String = l[3]
	var n := int(clampf((t - l[0]) / (SPEECH[i].length() / 24.0 * 0.86), 0.0, 1.0) * said.length())
	draw_set_transform(p + Vector2(-60.0 * (1.0 - u), 0), 0.0)
	var f: Font = hud.bold
	var hgt := f.get_multiline_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, wide, size_px).y
	hud_plate(Vector2(-34, -size_px * 1.05), wide + 78, hgt + size_px * 0.72, tint)
	hud.text_on(self, name_, Vector2(4, -size_px * 1.05 - 14), int(size_px * 1.05), tint, 0, hud.SCRIPT)
	draw_multiline_string_outline(f, Vector2(0, 0), said.substr(0, n), HORIZONTAL_ALIGNMENT_LEFT, wide, size_px, -1, 9, INK)
	draw_multiline_string(f, Vector2(0, 0), said.substr(0, n), HORIZONTAL_ALIGNMENT_LEFT, wide, size_px, -1, CREAM)
	draw_set_transform(Vector2.ZERO)

func hud_plate(p: Vector2, w: float, h: float, tint: Color) -> void:
	var s := 26.0
	draw_colored_polygon(PackedVector2Array([p + Vector2(s, 0), p + Vector2(w + s, 0), p + Vector2(w, h), p + Vector2(0, h)]), Color(INK, 0.84))
	draw_colored_polygon(PackedVector2Array([p + Vector2(2, h - 8), p + Vector2(w * 0.5 + 2, h - 8), p + Vector2(w * 0.5, h), p + Vector2(0, h)]), tint)
	draw_colored_polygon(PackedVector2Array([p + Vector2(w * 0.5 + 2, h - 8), p + Vector2(w + 2, h - 8), p + Vector2(w, h), p + Vector2(w * 0.5, h)]), K.PINK)

## Somebody's picture in a slanted panel, like a comic: cut off along a line from top (at the top of the screen)
## to bottom, with the other side darkened for the words. left: which side of the line they're on.
## Both were painted looking outwards, so they're flipped here to face each other across the cut.
func _panel(tex: Texture2D, r: Rect2, top: float, bottom: float, left: bool, w: float, h: float) -> void:
	var line := func(y: float) -> float: return lerpf(top, bottom, y / h)
	if tex:
		var asp := Vector2(1.0 / r.size.x, 1.0 / r.size.y)
		for pass_ in 2: # first a hard neon shadow, slipped out to one side
			var q := Rect2(r.position + (Vector2(-24 if left else 26, 14) if pass_ == 0 else Vector2.ZERO), r.size)
			var a := q.position
			var b := q.end
			var pts: PackedVector2Array
			if left:
				pts = [a, Vector2(line.call(a.y), a.y), Vector2(line.call(b.y), b.y), Vector2(a.x, b.y)]
			else:
				pts = [Vector2(line.call(a.y), a.y), Vector2(b.x, a.y), b, Vector2(line.call(b.y), b.y)]
			var uv := PackedVector2Array()
			for p in pts:
				uv.append(Vector2(1.0, 0.0) + (p - a) * asp * Vector2(-1.0, 1.0))
			var c := Color.WHITE if pass_ else Color(0.08, 0.02, 0.22, 0.55)
			draw_polygon(pts, PackedColorArray([c, c, c, c]), uv, tex)
	var side := w if left else 0.0
	draw_colored_polygon(PackedVector2Array([Vector2(top, 0), Vector2(side, 0), Vector2(side, h), Vector2(bottom, h)]), Color(INK, 0.50))
	for i in 2:
		var o: float = [0.0, 22.0][i] * (1.0 if left else -1.0)
		var k: float = [13.0, 5.0][i]
		draw_colored_polygon(PackedVector2Array([Vector2(top + o - k, -4), Vector2(top + o + k, -4), Vector2(bottom + o + k, h + 4), Vector2(bottom + o - k, h + 4)]), [K.TEAL, K.PINK][i])

func _stella(w: float, h: float) -> void:
	var hud = g.hud
	var m := _mouth()
	var tex: Texture2D = hud.face("COMMAND", ["rest", "mid", "open"][m] if m > 0 or not (absf(t - 1.42) < 0.06 or absf(t - 4.72) < 0.06) else "blink")
	var near := shot == 1
	var u: float = t - (CUTS[1] if near else 0.0)
	var into := 1.0 - pow(1.0 - clampf(u / 0.45, 0.0, 1.0), 3.0)
	var tall := h * (1.62 if near else 1.04) * (1.0 + u * 0.018)
	var wd := tall * tex.get_width() / tex.get_height()
	var cx := w * 0.71 + (1.0 - into) * w * 0.35
	var edge := lerpf(w * 1.1, w * (0.40 if near else 0.43), into)
	_panel(tex, Rect2(cx - wd * 0.5, h - tall if not near else -h * 0.10 - u * 7.0, wd, tall), edge, edge - w * 0.075, false, w, h)
	# on the air
	hud_plate(Vector2(60, 54), 470, 82, K.TEAL)
	hud.text_on(self, "TURBO COMMAND", Vector2(150, 112), 42, K.TEAL)
	var on := fmod(t, 0.7) < 0.45
	draw_circle(Vector2(112, 97), 17, Color(K.PINK, 1.0 if on else 0.35))
	for i in 11:
		var a = absf(sin(t * 9.0 + i * 1.3) * sin(t * 5.3 + i * 0.7)) * [0.12, 0.6, 1.0][m]
		var x := 74.0 + i * 20.0
		draw_rect(Rect2(x, 178 - 34 * a, 11, 6 + 68 * a), K.PINK if i % 2 else K.TEAL)
	_words(Vector2(96, h * (0.60 if near else 0.62)), w * 0.43, 62, K.TEAL, "Stella")

func _luke(w: float, h: float) -> void:
	var hud = g.hud
	var u: float = t - CUTS[2]
	var into := 1.0 - pow(1.0 - clampf(u / 0.35, 0.0, 1.0), 3.0)
	var tex: Texture2D = hud.face("LUKE", ["down", "downmid", "downopen"][_mouth()] if goggles else "rest")
	var tall := h * 1.06 * (1.0 + u * 0.03 + (0.05 if goggles else 0.0))
	var wd := tall * tex.get_width() / tex.get_height()
	var cx := w * 0.35 - (1.0 - into) * w * 0.4
	var edge := lerpf(-w * 0.1, w * 0.66, into)
	_panel(tex, Rect2(cx - wd * 0.5, h - tall, wd, tall), edge, edge - w * 0.075, true, w, h)
	if goggles:
		# a glint as they snap into place
		var k := clampf((t - GOGGLES) / 0.45, 0.0, 1.0)
		var c := Vector2(cx + wd * 0.045, h - tall + tall * 0.365)
		var r := 330.0 * sin(k * PI)
		for q in 4:
			var d := Vector2.RIGHT.rotated(q * PI * 0.5 + 0.25)
			draw_colored_polygon(PackedVector2Array([c + d * r, c + d.orthogonal() * r * 0.045, c - d * r * 0.05, c - d.orthogonal() * r * 0.045]), Color(1, 1, 1, 0.95))
		draw_circle(c, r * 0.13, Color(1, 1, 0.92, 0.9))
	_words(Vector2(w * 0.60, h * 0.70), w * 0.33, 62, K.TEAL, "Luke")

func _title(w: float, h: float) -> void:
	var hud = g.hud
	if landed < 0.30:
		draw_rect(Rect2(0, 0, w, h), Color(1, 1, 1, 1.0 - landed / 0.30))
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w * 0.62, 0), Vector2(w * 0.40, h), Vector2(0, h)]), PackedColorArray([Color(INK, 0.55), Color(INK, 0.0), Color(INK, 0.0), Color(INK, 0.70)]))
	var k := clampf(landed / 0.22, 0.0, 1.0)
	var s := lerpf(2.1, 1.0, k * k) * (1.0 + 0.035 * exp(-landed * 5.0) * sin(landed * 40.0))
	var lw := minf(w * 0.50, 960.0)
	var lh = lw * LOGO.get_height() / LOGO.get_width()
	draw_set_transform(Vector2(w * 0.045 + lw * 0.5, h * 0.06 + lh * 0.5), 0.0, Vector2(s, s))
	draw_texture_rect(LOGO, Rect2(-lw * 0.5, -lh * 0.5, lw, lh), false, Color(1, 1, 1, k))
	draw_set_transform(Vector2.ZERO)
	if landed < 0.5:
		return
	var a := clampf((landed - 0.5) * 3.0, 0.0, 1.0)
	var y := h * 0.665
	if fmod(g.time, 1.1) < 0.78:
		hud.text_on(self, "PRESS", Vector2(w * 0.065, y), 58, Color(CREAM, a))
		_cap("SPACE", Vector2(w * 0.065 + 268, y - 20), 44, a)
		hud.text_on(self, "TO RIDE", Vector2(w * 0.065 + 378, y), 58, Color(CREAM, a))
	# the controls, two columns of keys
	var rows := [["A", "D", "Steer"], ["W", "", "Turbo: hot jets burn"], ["S", "", "Slide, while steering"]]
	for r in C.ROWS[C.mode()]:
		rows.append([r[0], "", r[1]])
	var f: Font = hud.plain
	var x := w * 0.065
	var yy := y + 62.0
	for i in rows.size():
		var r: Array = rows[i]
		var col := i / 3
		var px := x + col * 400.0
		var py := yy + (i % 3) * 46.0
		var kw := 0.0
		for key in [r[0], r[1]]:
			if key != "":
				kw += _cap(key, Vector2(px + kw, py - 9), 22, a, true) + 10.0
		draw_string_outline(f, Vector2(px + kw + 6, py), r[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 25, 6, Color(INK, a))
		draw_string(f, Vector2(px + kw + 6, py), r[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color(CREAM, a))
	var foot := "F2 Tuning     F3 Controls: %s     F4 View: %s     Esc Pause     M Mute" % [C.NAMES[C.mode()], g.views.NAMES[T.opts.view]]
	draw_string_outline(f, Vector2(x, h - 34), foot, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, 5, Color(INK, a))
	draw_string(f, Vector2(x, h - 34), foot, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(K.TEAL, a))
	hud.text_on(self, "DAMND AMUSEMENTS", Vector2(w - 48, h - 34), 26, Color(K.GOLD, a), 2)

## Draws a key and returns how wide it was. from_left puts its left edge at the point instead of its middle.
func _cap(s: String, c: Vector2, size_px: int, a := 1.0, from_left := false) -> float:
	var f: Font = g.hud.plain
	var tw := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	var wd := maxf(tw + size_px * 0.8, size_px * 1.5)
	var ht := size_px * 1.42
	var r := Rect2(c.x if from_left else c.x - wd * 0.5, c.y - ht * 0.5, wd, ht)
	draw_rect(r.grow(5), Color(INK, a))
	draw_rect(Rect2(r.position + Vector2(0, ht * 0.14), r.size), Color("b9a98c", a))
	draw_rect(r, Color(CREAM, a))
	draw_string(f, Vector2(r.position.x + (wd - tw) * 0.5, c.y + size_px * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, Color(INK, a))
	return wd
