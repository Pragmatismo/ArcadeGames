extends Control
## Different ways of showing off the carnage behind Luke. F4 swaps between them.
## main.gd reports moments with moment(); this decides how to show them.

const T = preload("tuning.gd")
const K = preload("kit.gd")
const INK := Color("170c2b")
const CREAM := Color("fff3d6")

enum {OFF, ACTION, MIRROR, LOOK_BACK, COMIC}
const NAMES := ["Off", "Action cam", "Rear mirror", "Look back", "Comic panels"]
const BLURB := ["Just the road ahead", "Pop-up TV coverage of your handiwork", "See what's behind you", "Slow motion glance at the big ones", "Freeze frames of every smash"]

var g
var mode := -1
var ports: Array[SubViewport] = []
var cams: Array[Camera3D] = []

# action cam
var star = null # the raider being filmed
var star_id := 0
var last := Vector3.ZERO
var weight := 0
var hold := 0.0
var shot_t := 0.0
var slide := 0.0
var caption := ""
var tripod := Vector3.ZERO

# look back
var glance := 0.0
var glance_rest := 0.0
var glance_at := Vector3.ZERO

# comic panels
var panels: Array[Dictionary] = []
var next := 0
var gap := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

func set_mode(m: int) -> void:
	if m == mode:
		return
	mode = m
	for p in ports:
		p.queue_free()
	ports.clear()
	cams.clear()
	panels.clear()
	next = 0
	clear()
	match mode:
		ACTION:
			_port(Vector2i(640, 360))
		MIRROR:
			_port(Vector2i(1100, 200))
			ports[0].render_target_update_mode = SubViewport.UPDATE_ALWAYS
			cams[0].cull_mask = 0xFFFFF & ~2 # Luke is on layer 2, so he doesn't block his own mirror
		COMIC:
			for i in 3:
				_port(Vector2i(420, 280))
				panels.append({"t": 0.0, "word": "", "tilt": 0.0, "col": K.GOLD})

func clear() -> void:
	star = null
	star_id = 0
	hold = 0.0
	slide = 0.0
	weight = 0
	glance = 0.0
	for p in panels:
		p.t = 0.0

func _port(sz: Vector2i) -> void:
	var v := SubViewport.new()
	v.size = sz
	v.msaa_3d = Viewport.MSAA_2X
	v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(v)
	var c := Camera3D.new()
	c.far = 2500
	v.add_child(c)
	c.current = true
	ports.append(v)
	cams.append(c)

## How much of the bottom of the screen is in use, so the heat bar can move up.
func bottom() -> float:
	return 196.0 if mode == MIRROR else 0.0

## Something worth seeing. size: 1 a raider thrown, 2 tumbling or smashed, 3 or more a pile-up.
func moment(r, at: Vector3, size_of: int, word: String) -> void:
	match mode:
		ACTION:
			if hold > 0.0 and size_of <= weight:
				hold = maxf(hold, 1.5)
				if size_of >= 2:
					caption = word
				return
			caption = word
			weight = size_of
			hold = 2.2
			if star == null or not is_instance_valid(star):
				star = r
				star_id = r.get_instance_id() if r else 0
				last = at
				_new_shot()
		LOOK_BACK:
			if size_of >= 3 and glance <= 0.0 and glance_rest <= 0.0 and not g.player.vert_air:
				glance = 1.15
				glance_rest = 6.0
				glance_at = at
				caption = word
		COMIC:
			if gap > 0.0:
				return
			gap = 0.4
			_snap(r, at, word)

func _process(dt: float) -> void:
	if g == null or g.world == null:
		return
	if g.halted():
		dt = 0.0
	gap -= dt
	match mode:
		ACTION: _film(dt)
		MIRROR: _mirror()
		LOOK_BACK:
			glance -= dt
			glance_rest -= dt
		COMIC:
			for p in panels:
				p.t -= dt
	queue_redraw()

# ---------------------------------------------------------------- action cam

func _film(dt: float) -> void:
	hold -= dt
	shot_t += dt
	var alive: bool = star != null and is_instance_valid(star) and not star.dead
	if alive:
		last = star.pos
		# keep rolling while it is still going over
		if star.state in ["tumble", "burning", "loose"] and shot_t < 6.0:
			hold = maxf(hold, 0.9)
	else:
		star = null
	var on: bool = hold > 0.0 and g.state == "play"
	if not on:
		weight = 0
	slide = move_toward(slide, 1.0 if on else 0.0, dt * 6.0)
	ports[0].render_target_update_mode = SubViewport.UPDATE_ALWAYS if slide > 0.0 else SubViewport.UPDATE_DISABLED
	if slide <= 0.0:
		return
	var at := _real(last) + Vector3.UP * 1.8
	if tripod.distance_to(at) > 75.0 and alive:
		_new_shot()
	_aim(cams[0], tripod, at, 11.0, dt)

## Sets up a trackside camera a little way ahead of the action.
func _new_shot() -> void:
	shot_t = 0.0
	var v: Vector3 = star.vel if star and is_instance_valid(star) else g.player.vel
	tripod = _stand(last, last + v * 0.75, v, 15.0)
	cams[0].position = tripod
	cams[0].fov = 50
	cams[0].look_at(_real(last) + Vector3.UP * 1.8 + Vector3(0.01, 0, 0.01))

## A clear spot near a point: not inside a rock, not over the edge.
func _stand(target: Vector3, around: Vector3, along: Vector3, far: float) -> Vector3:
	var a0 := K.yaw_of(along) if along.length() > 1.0 else randf() * TAU
	var tun: bool = g.world.in_tunnel(target)
	var out := around
	for i in 10:
		var a: float = a0 + (1.0 if i % 2 else -1.0) * (1.2 + 0.25 * i)
		var p := K.flat(around) + K.fwd(a) * far * (1.0 - 0.05 * i)
		out = p
		if g.world.depth(p, tun) < 2.5 or (not tun and g.world.rho(p) > -3.0):
			continue
		var clear := true
		for o in g.world.near(p):
			if not o.get("dead", false) and o.kind in ["rock", "tower", "brick", "ramp"] and K.flat(o.p - p).length() < o.get("r", 12.0) + 4.0:
				clear = false
		if clear:
			break
	return K.flat(out) + Vector3.UP * (maxf(0.0, g.world.ground(out, tun)) + 4.0)

func _real(p: Vector3) -> Vector3:
	return g.world.lift(p, g.world.in_tunnel(p))

func _aim(c: Camera3D, from: Vector3, at: Vector3, wide: float, dt: float) -> void:
	c.position = from
	var d := maxf(from.distance_to(at), 1.0)
	var want := c.global_transform.looking_at(at, Vector3.UP) if absf((at - from).normalized().y) < 0.98 else c.global_transform
	c.global_transform = c.global_transform.interpolate_with(want, 1.0 - exp(-14.0 * dt))
	c.position = from
	c.fov = lerpf(c.fov, clampf(rad_to_deg(2.0 * atan(wide / d)), 16.0, 75.0), 1.0 - exp(-6.0 * dt))

# ---------------------------------------------------------------- mirror

func _mirror() -> void:
	var p = g.player
	var fr: Basis = g.world.frame(p.pos, p.tun)
	var at: Vector3 = g.world.lift(p.pos, p.tun) + fr * (Vector3.UP * 6.0)
	var back: Vector3 = fr * (-K.fwd(g.cam_yaw) - Vector3.UP * 0.2)
	cams[0].fov = 27
	cams[0].look_at_from_position(at, at + back, fr * Vector3.UP)

# ---------------------------------------------------------------- look back

## Slows the whole game while Luke glances over his shoulder.
func time_scale() -> float:
	return 0.16 if glance > 0.0 else 1.0

## Puts the main camera in front of Luke, looking past him at the crash. Returns true if it did.
func look_back(cam: Camera3D) -> bool:
	if glance <= 0.0:
		return false
	var luke: Vector3 = g.player.global_position
	var crash := _real(glance_at)
	var d := luke - crash
	d.y = 0
	d = d.normalized() if d.length() > 1.0 else g.player.fwd()
	var side := Vector3(-d.z, 0, d.x)
	var from := luke + d * 9.0 + side * 3.2 + Vector3.UP * 3.6
	from.y = maxf(from.y, g.world.ground(from, g.player.tun) + 1.5)
	cam.look_at_from_position(from, luke.lerp(crash, 0.65) + Vector3.UP * 1.5)
	cam.fov = clampf(rad_to_deg(2.0 * atan(16.0 / maxf(from.distance_to(crash), 1.0))), 32.0, 62.0)
	return true

# ---------------------------------------------------------------- comic panels

func _snap(r, at: Vector3, word: String) -> void:
	var i := next
	next = (next + 1) % panels.size()
	var v: Vector3 = r.vel if r and is_instance_valid(r) else g.player.vel
	var p := _real(at) + Vector3.UP * 1.8
	var c := cams[i]
	c.position = _stand(at, at, v, randf_range(16.0, 20.0))
	c.position.y -= 1.5 # low and heroic
	c.fov = 44
	c.look_at(p)
	c.rotate_object_local(Vector3.FORWARD, randf_range(-0.22, 0.22))
	ports[i].render_target_update_mode = SubViewport.UPDATE_ONCE
	panels[i] = {"t": 3.2, "word": word, "tilt": randf_range(-0.07, 0.07), "col": [K.GOLD, K.TEAL, Color("ff7ab5")].pick_random()}

# ---------------------------------------------------------------- drawing

func _draw() -> void:
	if g.state != "play":
		return
	var h = g.hud
	match mode:
		ACTION:
			if slide > 0.0:
				var e := 1.0 - pow(1.0 - slide, 3.0)
				var r := Rect2(lerpf(-640.0, 46.0, e), 156, 560, 315)
				draw_rect(r.grow(9), INK)
				draw_rect(r.grow(5), K.TEAL)
				draw_texture_rect(ports[0].get_texture(), r, false)
				if fmod(g.time, 0.8) < 0.5:
					draw_circle(r.position + Vector2(24, 26), 9, K.PINK)
				h.text_on(self, "ACTION CAM", r.position + Vector2(42, 36), 26, CREAM)
				h.text_on(self, caption, r.position + Vector2(20, r.size.y - 18), 34, K.GOLD)
		MIRROR:
			var wd := 1000.0
			var ht := 1000.0 * 200.0 / 1100.0
			var r2 := Rect2(size.x * 0.5 - wd * 0.5, size.y - ht - 14.0, wd, ht)
			draw_rect(r2.grow(9), INK)
			draw_rect(r2.grow(5), K.PINK)
			# flipped left to right, like a real mirror
			draw_set_transform(Vector2(r2.end.x, r2.position.y), 0.0, Vector2(-1, 1))
			draw_texture_rect(ports[0].get_texture(), Rect2(Vector2.ZERO, r2.size), false)
			draw_set_transform(Vector2.ZERO)
		LOOK_BACK:
			if glance > 0.0:
				var b := size.y * 0.1
				draw_rect(Rect2(0, 0, size.x, b), INK)
				draw_rect(Rect2(0, size.y - b, size.x, b), INK)
		COMIC:
			for i in panels.size():
				var p := panels[i]
				if p.t <= 0.0:
					continue
				var pop := clampf((3.2 - p.t) / 0.16, 0.0, 1.0)
				var s := lerpf(1.7, 1.0, pop) * clampf(p.t / 0.2, 0.0, 1.0)
				var c := Vector2(236 + 16 * (i % 2), 272 + i * 232)
				draw_set_transform(c, p.tilt, Vector2(s, s))
				var box := Rect2(-172, -104, 344, 208)
				draw_rect(box.grow(11), INK)
				draw_rect(box.grow(7), CREAM)
				draw_texture_rect_region(ports[i].get_texture(), box, Rect2(0, 13, 420, 254))
				h.text_on(self, p.word, Vector2(0, 96), 42, p.col, 1)
				draw_set_transform(Vector2.ZERO)
