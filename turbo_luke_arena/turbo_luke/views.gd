extends Control
## Different ways of showing off the carnage behind Luke. F4 swaps between them.
## main.gd reports moments with moment(); this decides how to show them.

const T = preload("tuning.gd")
const K = preload("kit.gd")
const Fx = preload("fx.gd")
const STAGE := 16 # layer 5: only the replay camera can see it
const INK := Color("170c2b")
const CREAM := Color("fff3d6")

enum {OFF, ACTION, MIRROR, LOOK_BACK, COMIC}
const NAMES := ["Off", "Action cam", "Rear mirror", "Look back", "Comic panels"]
const BLURB := ["Just the road ahead", "Slow-motion replays of your handiwork", "See what's behind you", "Slow motion glance at the big ones", "Freeze frames of every smash"]

var g
var mode := -1
var ports: Array[SubViewport] = []
var cams: Array[Camera3D] = []

# action cam: records everyone's moves, then plays the good bits back slowly on a private stage
var frames: Array[Dictionary] = []
var tape: Array = [] # explosions and sparks, recorded by fx.gd
var ghosts := {} # id -> {node, body, bat}
var props: Array[Dictionary] = [] # walls that hadn't been knocked down yet at the time
var fx2: Node3D
var rope: MeshInstance3D
var star := 0 # id of the raider being filmed
var play := -1.0 # the moment being shown, or -1 when idle
var until := 0.0
var born := 0.0
var fi := 0
var ti := 0
var last := Vector3.ZERO
var slide := 0.0
var words: Array = [] # [time, caption]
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
	g.fx.tape = tape if mode == ACTION else null
	match mode:
		ACTION:
			_port(Vector2i(720, 405))
			cams[0].cull_mask = 1 | STAGE
		MIRROR:
			_port(Vector2i(1100, 200))
			ports[0].render_target_update_mode = SubViewport.UPDATE_ALWAYS
			cams[0].cull_mask = 0xFFFFF & ~2 & ~STAGE # Luke is on layer 2, so he doesn't block his own mirror
		COMIC:
			for i in 3:
				_port(Vector2i(420, 280))
				panels.append({"t": 0.0, "word": "", "tilt": 0.0, "col": K.GOLD})

func clear() -> void:
	_strike()
	frames.clear()
	tape.clear()
	slide = 0.0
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
	c.cull_mask = 0xFFFFF & ~STAGE
	v.add_child(c)
	c.current = true
	ports.append(v)
	cams.append(c)

## How much of the bottom of the screen is in use, so the heat bar can move up.
func bottom() -> float:
	return 196.0 if mode == MIRROR else 0.0

## Something worth seeing. size: 1 a raider thrown, 2 tumbling or smashed, 3 or more a pile-up.
func moment(r, size_of: int, word: String) -> void:
	var where: Vector3 = r.spot()
	match mode:
		ACTION:
			if play >= 0.0:
				# already showing this one: keep rolling to take it in
				until = maxf(until, minf(g.time + 1.5, born + 5.0))
				words.append([g.time, word])
			elif size_of >= 2 and frames.size() > 3:
				_roll(r, word)
		LOOK_BACK:
			if size_of >= 3 and glance <= 0.0 and glance_rest <= 0.0 and not g.player.vert_air:
				glance = 1.15
				glance_rest = 6.0
				glance_at = where
				caption = word
		COMIC:
			if gap > 0.0:
				return
			gap = 0.4
			_snap(r, where, word)

func _process(dt: float) -> void:
	if g == null or g.world == null:
		return
	if g.halted():
		dt = 0.0
	gap -= dt
	match mode:
		ACTION: _show(dt)
		MIRROR: _mirror()
		LOOK_BACK:
			glance -= dt
			glance_rest -= dt
		COMIC:
			for p in panels:
				p.t -= dt
	queue_redraw()

# ---------------------------------------------------------------- action cam

## Called once a frame by main.gd: notes where everyone is.
func record() -> void:
	if mode != ACTION or g.halted() or g.state != "play":
		return
	if not frames.is_empty() and g.time - frames[-1].t < 0.018:
		return
	var who := {}
	for r in g.raiders:
		if is_instance_valid(r) and not r.dead:
			who[r.get_instance_id()] = [r.transform, r.body.transform, r.bat.transform]
	var p = g.player
	who[0] = [p.transform, p.body.transform]
	var line := []
	if p.has_raider():
		line = [p.body.global_transform * p.NECK, p.hook_pos()]
	frames.append({"t": g.time, "who": who, "rope": line})
	# forget anything too old to be needed
	var keep: float = (play if play >= 0.0 else g.time) - 1.0
	while frames.size() > 2 and frames[1].t < keep:
		frames.pop_front()
		fi = maxi(0, fi - 1)
	if play < 0.0:
		while not tape.is_empty() and tape[0].t < keep:
			tape.pop_front()

## Starts a replay from just before the moment it all went wrong.
func _roll(r, word: String) -> void:
	born = g.time
	play = maxf(frames[0].t, g.time - 0.45)
	until = g.time + 2.0
	star = r.get_instance_id()
	words = [[g.time, word]]
	caption = ""
	fi = 0
	ti = 0
	while ti < tape.size() and tape[ti].t < play:
		ti += 1
	last = r.spot()
	for o in g.raiders:
		if is_instance_valid(o) and o.spot().distance_to(last) < 95.0:
			_ghost(o.get_instance_id(), o)
	_ghost(0, g.player)
	fx2 = Fx.new()
	fx2.layer = STAGE
	fx2.silent = true
	fx2.eye_cam = cams[0]
	g.add_child(fx2)
	rope = K.put(g, K.box(0.3, 0.3, 1.0), K.glow(K.TEAL))
	rope.layers = STAGE
	var v: Vector3 = r.vel
	tripod = _stand(last, last + v * 0.7, v, T.v.replay_dist)
	cams[0].position = tripod
	cams[0].fov = 45
	if tripod.distance_to(last) > 1.0:
		cams[0].look_at(last + Vector3(0.01, 1.8, 0.01))

func _ghost(id: int, o) -> void:
	var n := Node3D.new()
	var b: Node3D = o.body.duplicate(0)
	n.add_child(b)
	for m in b.find_children("*", "MeshInstance3D", true, false):
		m.layers = STAGE
	g.add_child(n)
	n.visible = false
	ghosts[id] = {"node": n, "body": b, "bat": b.get_node("Skin/Bat") if id != 0 else null}

## Clears the stage.
func _strike() -> void:
	for id in ghosts:
		ghosts[id].node.queue_free()
	ghosts.clear()
	for p in props:
		if is_instance_valid(p.node):
			p.node.queue_free()
	props.clear()
	if fx2:
		fx2.queue_free()
		fx2 = null
	if rope:
		rope.queue_free()
		rope = null
	play = -1.0

func _show(dt: float) -> void:
	var on: bool = play >= 0.0 and play < until and g.state == "play"
	slide = move_toward(slide, 1.0 if on else 0.0, dt * 5.0)
	ports[0].render_target_update_mode = SubViewport.UPDATE_ALWAYS if slide > 0.0 else SubViewport.UPDATE_DISABLED
	if play < 0.0:
		return
	if not on and slide <= 0.0:
		_strike()
		return
	var slow: float = dt * T.v.replay_speed
	play = minf(play + slow, g.time)
	while fi < frames.size() - 2 and frames[fi + 1].t <= play:
		fi += 1
	var a: Dictionary = frames[fi]
	var b: Dictionary = frames[mini(fi + 1, frames.size() - 1)]
	var k := clampf((play - a.t) / maxf(b.t - a.t, 0.001), 0.0, 1.0)
	for id in ghosts:
		var gh: Dictionary = ghosts[id]
		var there: bool = a.who.has(id) and b.who.has(id)
		gh.node.visible = there
		if not there:
			continue
		var x: Array = a.who[id]
		var y: Array = b.who[id]
		gh.node.transform = x[0].interpolate_with(y[0], k)
		gh.body.transform = x[1].interpolate_with(y[1], k)
		if gh.bat:
			gh.bat.transform = x[2].interpolate_with(y[2], k)
		if id == star:
			last = gh.node.position
	rope.visible = not a.rope.is_empty() and not b.rope.is_empty()
	if rope.visible:
		var p0: Vector3 = a.rope[0].lerp(b.rope[0], k)
		var p1: Vector3 = a.rope[1].lerp(b.rope[1], k)
		if p0.distance_to(p1) > 0.5:
			rope.scale = Vector3.ONE
			rope.look_at_from_position((p0 + p1) * 0.5, p1)
			rope.scale = Vector3(1, 1, p0.distance_to(p1))
	# walls that hadn't come down yet
	for w in g.world.broken:
		if w.t > play and not w.has("seen") and is_instance_valid(w.node):
			w["seen"] = true
			if w.node is Node3D:
				var d: Node3D = w.node.duplicate(0)
				d.visible = true
				for m in d.find_children("*", "MeshInstance3D", true, false):
					m.layers = STAGE
				g.world.add_child(d)
				props.append({"node": d, "t": w.t})
			else:
				for d in w.node.copies(g.world, STAGE):
					props.append({"node": d, "t": w.t})
	for w in props:
		if w.t <= play and is_instance_valid(w.node):
			w.node.visible = false
	while ti < tape.size() and tape[ti].t <= play:
		fx2.callv(tape[ti].what, tape[ti].args)
		ti += 1
	fx2.tick(slow)
	for w in words:
		if w[0] <= play:
			caption = w[1]
	var at := last + Vector3.UP * 1.8
	if tripod.distance_to(at) > T.v.replay_dist * 3.5:
		tripod = _stand(last, last, Vector3.ZERO, T.v.replay_dist)
	_aim(cams[0], tripod, at, T.v.replay_zoom, dt)

## A clear spot near a point: not inside a rock, not over the edge, and looking down a little.
func _stand(target: Vector3, around: Vector3, along: Vector3, far: float) -> Vector3:
	var a0 := K.yaw_of(along) if along.length() > 1.0 else randf() * TAU
	var area: int = 1 if g.world.in_tunnel(target) else 0
	if area == 1:
		far = minf(far, 14.0)
	var spot := around
	for i in 12:
		var a: float = a0 + (1.0 if i % 2 else -1.0) * (1.1 + 0.2 * i)
		var p := K.flat(around) + K.fwd(a) * far * (1.0 - 0.04 * i)
		spot = p
		if g.world.depth(p, area) < 2.5 or (area == 0 and g.world.rho(p) > -3.0):
			continue
		var clear := true
		for o in g.world.near(p):
			if not o.get("dead", false) and o.kind in ["rock", "tower", "brick", "ramp"] and K.flat(o.p - p).length() < o.get("r", 12.0) + 4.0:
				clear = false
		if clear:
			break
	return K.flat(spot) + Vector3.UP * (maxf(0.0, g.world.ground(spot, area)) + 3.0 + far * 0.2)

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
	var fr: Basis = g.world.frame(p.pos, p.area)
	var at: Vector3 = g.world.lift(p.pos, p.area) + fr * (Vector3.UP * 6.0)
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
	var crash := glance_at
	var d := luke - crash
	d.y = 0
	d = d.normalized() if d.length() > 1.0 else g.player.fwd()
	var side := Vector3(-d.z, 0, d.x)
	var from := luke + d * 9.0 + side * 3.2 + Vector3.UP * 3.6
	from.y = maxf(from.y, g.world.ground(from, mini(g.player.area, 1)) + 1.5)
	cam.look_at_from_position(from, luke.lerp(crash, 0.65) + Vector3.UP * 1.5)
	cam.fov = clampf(rad_to_deg(2.0 * atan(16.0 / maxf(from.distance_to(crash), 1.0))), 32.0, 62.0)
	return true

# ---------------------------------------------------------------- comic panels

func _snap(r, at: Vector3, word: String) -> void:
	var i := next
	next = (next + 1) % panels.size()
	var v: Vector3 = r.vel if r and is_instance_valid(r) else g.player.vel
	var p := at + Vector3.UP * 1.8
	var c := cams[i]
	c.position = _stand(at, at, v, randf_range(17.0, 21.0))
	c.position.y -= 3.5 # low and heroic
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
				var r := Rect2(lerpf(-700.0, 46.0, e), 156, 620, 349)
				draw_rect(r.grow(9), INK)
				draw_rect(r.grow(5), K.TEAL)
				draw_texture_rect(ports[0].get_texture(), r, false)
				if fmod(g.time, 0.8) < 0.5:
					draw_circle(r.position + Vector2(24, 26), 9, K.PINK)
				h.text_on(self, "SLOW-MO REPLAY", r.position + Vector2(42, 36), 26, CREAM)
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
