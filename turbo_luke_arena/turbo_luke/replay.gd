extends Control
## The tape deck. Everything that happens is recorded while you play, and can be watched back from any angle.
##   V      open and close it        B   (while playing) mark this moment, to find it again later
## While it's open the game waits, exactly as it was. Tapes can be saved to a file and opened on another machine:
## they hold what happened rather than a video, so they're small, and they show what each rider was thinking.

const T = preload("tuning.gd")
const K = preload("kit.gd")
const Fx = preload("fx.gd")
const Glints = preload("glints.gd")
const Flames = preload("flames.gd")
const Scarf = preload("scarf.gd")
const Models = preload("models.gd")
const STAGE := 16
const INK := Color("170c2b")
const CREAM := Color("fff3d6")
const GAP := 1.0 / 30.0
const LONGEST := 300.0 # seconds of tape
const FOLDER := "user://turbo_luke_replays"

# how a frame is laid out: this, then ROW numbers for everyone else who was there
const HEAD := 27 # time, camera 9, Luke: where 7, jet, heat, health, speed, flags, hook 1+3, boss bar
const ROW := 17 # who, where 7, bat 3, state, nerve, heat, balance, thought, parts
const STATES := ["ride", "windup", "swing", "held", "loose", "tumble", "burning"]

enum {GAME, FOLLOW, FLY, ABOVE}
const CAMS := ["As played", "Follow", "Fly about", "From above"]
const SPEEDS := [0.1, 0.25, 0.5, 1.0, 2.0, 4.0]
const KINDS := {"friend": "Gemma", "juggernaut": "The Juggernaut", "bruiser": "Bruiser", "rocketeer": "Rocketeer", "skimmer": "Skimmer", "bertha": "Bertha", "hornet": "Hornet", "miner": "Mine layer"}

var g
var on := false
var tape := {} # the one being recorded
var shown := {} # the one being watched
var older: Array = [] # the last few rides
var last_t := -9.0
var roles := {} # instance id -> place in the cast

# watching
var now := 0.0
var rolling := true
var pace := 3
var view := FOLLOW
var star := -1 # who is being followed: -1 is Luke, otherwise a place in the cast
var orbit := Vector3(0.6, 0.35, 26.0) # round, up and distance
var fly_at := Vector3.ZERO
var fly_look := Vector2.ZERO
var labels := true
var fi := 0
var ei := 0
var stage: Node3D
var ghosts := {}
var luke := {}
var fx2: Node3D
var gl2: Node3D
var fire2: MultiMeshInstance3D
var oil2: MultiMeshInstance3D
var scarf2: MeshInstance3D
var mines := {}
var was_at := 0.0 # where the playhead was last frame
var put_by: Array = []
var door_y := 0.0
var visiting := false # looking at a tape from somewhere else, so the level had to be changed
var home := [1, 520.0, 5.0]
var shut_at := -9 # the key that closes it shouldn't do anything else
var seats := {} # where everyone is on this frame, for the labels
var tools: HBoxContainer
var menu_b: MenuButton
var note := ""
var note_t := 0.0
var scrub := false
var keep_cam := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	tools = HBoxContainer.new()
	tools.position = Vector2(34, 118)
	tools.add_theme_constant_override("separation", 10)
	add_child(tools)
	tools.add_child(g.menu._button("Save this replay", save_file, true))
	menu_b = MenuButton.new()
	menu_b.text = "Watch another"
	menu_b.flat = false
	menu_b.focus_mode = FOCUS_NONE
	menu_b.add_theme_font_size_override("font_size", 19)
	menu_b.add_theme_stylebox_override("normal", g.menu._box(Color("3a2352")))
	for st in ["hover", "pressed"]:
		menu_b.add_theme_stylebox_override(st, g.menu._box(Color("553577")))
	menu_b.about_to_popup.connect(_list)
	menu_b.get_popup().id_pressed.connect(_pick)
	tools.add_child(menu_b)
	tools.add_child(g.menu._button("Show saved files", func():
		DirAccess.make_dir_recursive_absolute(FOLDER)
		OS.shell_open(ProjectSettings.globalize_path(FOLDER))))
	tools.add_child(g.menu._button("Back to the game (V)", close))
	theme = g.menu.theme

# ---------------------------------------------------------------- recording

## A new level means a new tape. The last few are kept.
func fresh() -> void:
	if tape.has("frames") and tape.frames.size() > 90:
		older.push_front(tape)
		if older.size() > 4:
			older.pop_back()
	tape = {"v": 1, "zone": g.zone, "name": g.level.name, "size": T.v.arena_size, "depth": T.v.ditch_depth, "when": Time.get_datetime_string_from_system().replace("T", " "),
		"mode": T.opts.get("mode", 0), "settings": T.to_text(), "cast": [], "frames": [], "events": [], "gone": {}, "thoughts": [""]}
	roles.clear()
	last_t = -9.0
	g.fx.also = tape.events

## Something that happened, with when. what is one of fx.gd's effects, or one of ours.
func log_it(what: String, args: Array) -> void:
	if tape.has("events"):
		tape.events.append({"t": g.time, "what": what, "args": args})

func _role(o, kind: String) -> int:
	var id: int = o.get_instance_id()
	if not roles.has(id):
		roles[id] = tape.cast.size()
		tape.cast.append({"kind": kind, "who": o.get("who") if o.get("who") else ""})
	return roles[id]

func _where(f: PackedFloat32Array, x: Transform3D) -> void:
	var q := x.basis.orthonormalized().get_rotation_quaternion()
	f.append_array([x.origin.x, x.origin.y, x.origin.z, q.x, q.y, q.z, q.w])

## Called once a frame by main.gd.
func record() -> void:
	if on or not g.state in ["play", "dead"] or g.halted() or g.time - last_t < GAP or not tape.has("frames"):
		return
	last_t = g.time
	var f := PackedFloat32Array()
	f.append(g.time)
	_where(f, g.cam.global_transform)
	f.append_array([g.cam.fov, 0.0])
	var p = g.player
	_where(f, p.body.global_transform)
	var hook := 0.0
	var tip := Vector3.ZERO
	if p.defend_t > 0.0:
		hook = 2.0
	elif p.hook != null and (p.on_post() or g.still_there(p.hook)):
		hook = 1.0
		tip = p.hook_pos()
	elif p.throw_t > 0.0:
		hook = 1.0
		tip = p.scarf.pts[p.scarf.pts.size() - 1]
	f.append_array([p.jet_long, p.heat, 100.0 - p.caught, p.speed(), 1.0 if g.state == "play" else 0.0, hook, tip.x, tip.y, tip.z])
	f.append(g.boss.hp if g.boss != null and is_instance_valid(g.boss) else -1.0)
	for r in g.raiders + g.pals:
		if not is_instance_valid(r) or r.dead:
			continue
		f.append(_role(r, r.casting if r.kind in ["boss", "pal"] else r.kind))
		_where(f, r.body.global_transform)
		var idea: int = tape.thoughts.find(r.doing)
		if idea < 0:
			idea = tape.thoughts.size()
			tape.thoughts.append(r.doing)
		f.append_array([r.bat.rotation.x, r.bat.rotation.y, r.bat.rotation.z, maxi(STATES.find(r.state), 0), r.nerve, r.heat, r.balance, idea, r.wear()])
	for r in g.rockets:
		f.append(_role(r, "missile" if r.small else "rocket"))
		_where(f, r.transform)
		f.append_array([0, 0, 0, 0, 1, 1.0 if r.deflected else 0.0, 0, 0, 0])
	tape.frames.append(f)
	# keep the last few minutes, but remember what had already been knocked down
	if tape.frames.size() > int(LONGEST / GAP) + 300:
		tape.frames = tape.frames.slice(300)
		var from: float = tape.frames[0][0]
		var n := 0
		for e in tape.events:
			if e.t >= from:
				break
			n += 1
			if e.what == "break":
				tape.gone[e.args[0]] = true
			elif e.what == "back":
				tape.gone.erase(e.args[0])
		var rest: Array = tape.events.slice(n)
		tape.events.clear()
		tape.events.append_array(rest) # the same array, because fx.gd is writing to it

func bookmark() -> void:
	log_it("mark", [])
	g.toast = "MARKED"
	g.toast2 = "Press V when you're ready to look at it"
	g.toast_t = 1.6
	g.sfx.play("beep")

# ---------------------------------------------------------------- files

func save_file() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var path := "%s/zone%d_%s.tlr" % [FOLDER, shown.zone, Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")]
	var f := FileAccess.open_compressed(path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		_say("COULDN'T SAVE IT")
		return
	f.store_var(shown)
	f.close()
	_say("SAVED:  " + path.get_file())
	print("Turbo Luke replay saved to ", ProjectSettings.globalize_path(path))

static func open_file(path: String) -> Dictionary:
	var f := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return {}
	var d = f.get_var()
	return d if typeof(d) == TYPE_DICTIONARY and d.get("v", 0) == 1 and d.get("frames", []).size() > 1 else {}

func _say(s: String) -> void:
	note = s
	note_t = 4.0

func _files() -> PackedStringArray:
	var out := DirAccess.get_files_at(FOLDER) if DirAccess.dir_exists_absolute(FOLDER) else PackedStringArray()
	out = PackedStringArray(Array(out).filter(func(x): return x.ends_with(".tlr")))
	out.reverse()
	return out

func _list() -> void:
	var m := menu_b.get_popup()
	m.clear()
	m.add_theme_font_size_override("font_size", 19)
	m.add_item("This ride", 0)
	for i in older.size():
		var o: Dictionary = older[i]
		m.add_item("Earlier: zone %d, %s long" % [o.zone, _clock(o.frames[-1][0] - o.frames[0][0])], 1 + i)
	var files := _files()
	if not files.is_empty():
		m.add_separator("Saved")
		for i in mini(files.size(), 14):
			m.add_item(files[i].get_basename(), 100 + i)

func _pick(id: int) -> void:
	var t := {}
	if id == 0:
		t = tape
	elif id < 100:
		t = older[id - 1]
	else:
		t = open_file(FOLDER + "/" + _files()[id - 100])
	if t.is_empty() or t.frames.size() < 2:
		_say("CAN'T OPEN THAT ONE")
		return
	_strike()
	_load(t)

# ---------------------------------------------------------------- opening and closing

func can_open() -> bool:
	return tape.has("frames") and tape.frames.size() > 5 and g.state in ["play", "dead"]

func toggle() -> void:
	if on:
		close()
	elif can_open():
		open()

func open(which := {}) -> void:
	on = true
	visible = true
	keep_cam = {"x": g.cam.global_transform, "fov": g.cam.fov, "mask": g.cam.cull_mask}
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	g.hud.visible = false
	g.views.visible = false
	g.menu.visible = false
	g.sfx.hum(0, false, false, 0)
	_load(which if which else tape)

func close() -> void:
	if not on:
		return
	_strike()
	on = false
	visible = false
	g.hud.visible = true
	g.views.visible = true
	g.cam.cull_mask = keep_cam.mask
	g.cam.h_offset = 0.0
	shut_at = Engine.get_process_frames()
	if visiting:
		visiting = false
		T.v.arena_size = home[1]
		T.v.ditch_depth = home[2]
		g.new_game(home[0])
		g.paused = true
	else:
		g.cam.global_transform = keep_cam.x
		g.cam.fov = keep_cam.fov
		if g.state == "play":
			g.paused = true # a moment to get your hands back on the keys

func _load(t: Dictionary) -> void:
	shown = t
	if t.zone != g.zone or t.size != T.v.arena_size or t.depth != T.v.ditch_depth:
		# a different place: build it. The game that was going on is over
		if not visiting:
			home = [g.zone, T.v.arena_size, T.v.ditch_depth]
		visiting = true
		T.v.arena_size = t.size
		T.v.ditch_depth = t.depth
		g.peaceful_visit(t.zone)
	g.cam.cull_mask = 1 | STAGE
	g.cam.h_offset = 0.0
	g.cam.v_offset = 0.0
	stage = Node3D.new()
	g.add_child(stage)
	fx2 = Fx.new()
	fx2.layer = STAGE
	fx2.silent = true
	fx2.eye_cam = g.cam
	g.add_child(fx2)
	gl2 = Glints.new()
	g.add_child(gl2)
	gl2.setup(g)
	for m in gl2.get_children():
		m.layers = STAGE
	fire2 = Flames.new()
	g.add_child(fire2)
	fire2.setup(g)
	fire2.layers = STAGE
	oil2 = Flames.new()
	g.add_child(oil2)
	oil2.foe = true
	oil2.last = 5.0
	oil2.setup(g)
	oil2.fire.set_shader_parameter("foe", 1.0)
	oil2.layers = STAGE
	# Luke
	var b: Node3D = g.player.body.duplicate(0)
	stage.add_child(b)
	b.top_level = true
	var bits := []
	for m in b.find_children("*", "MeshInstance3D", true, false):
		m.layers = STAGE
		bits.append(m)
	luke = {"body": b, "bits": bits}
	scarf2 = Scarf.new()
	stage.add_child(scarf2)
	scarf2.layers = STAGE
	scarf2.cloth = g.look.one("scarf")
	# anything that has been laid during the game itself has no business here
	put_by.clear()
	for o in g.world.drums:
		if o.get("mine", false) and o.node.visible:
			put_by.append(o.node)
			o.node.visible = false
	door_y = g.world.door.position.y
	var end: float = shown.frames[-1][0]
	var from := maxf(shown.frames[0][0], end - 8.0)
	now = from
	was_at = -INF
	rolling = true
	seats.clear()
	_show(0.0)

func _strike() -> void:
	for n in [stage, fx2, gl2, fire2, oil2]:
		if n:
			n.queue_free()
	stage = null
	fx2 = null
	gl2 = null
	fire2 = null
	oil2 = null
	ghosts.clear()
	mines.clear()
	for n in put_by:
		if is_instance_valid(n):
			n.visible = true
	# put the world back as the game left it
	if g.world and g.world.things.size() > 0:
		for o in g.world.things:
			o.node.visible = not o.dead
		g.world.door.position.y = door_y

# ---------------------------------------------------------------- playing back

func begin() -> float:
	return shown.frames[0][0]

func finish() -> float:
	return shown.frames[-1][0]

func jump(t: float) -> void:
	now = clampf(t, begin(), finish())

## The next or last thing worth seeing: a mark, a hit or a wreck.
func hop(way: int) -> void:
	var goal := now
	var list: Array = shown.events
	if way > 0:
		for e in list:
			if e.what in ["mark", "hurt", "wreck"] and e.t > now + 1.6:
				goal = e.t - 1.0
				break
	else:
		for i in range(list.size() - 1, -1, -1):
			if list[i].what in ["mark", "hurt", "wreck"] and list[i].t < now - 0.2:
				goal = list[i].t - 1.0
				break
	jump(goal)

## Runs every frame while the deck is open, instead of the game.
func run(dt: float) -> void:
	note_t -= dt
	if rolling and not scrub:
		now += dt * SPEEDS[pace]
		if now >= finish():
			now = finish()
			rolling = false
	_show(dt)
	queue_redraw()

func _mat(f: PackedFloat32Array, i: int) -> Transform3D:
	return Transform3D(Basis(Quaternion(f[i + 3], f[i + 4], f[i + 5], f[i + 6]).normalized()), Vector3(f[i], f[i + 1], f[i + 2]))

func _mix(a: PackedFloat32Array, i: int, b: PackedFloat32Array, j: int, k: float) -> Transform3D:
	return _mat(a, i).interpolate_with(_mat(b, j), k)

func _show(dt: float) -> void:
	var fr: Array = shown.frames
	# find the pair of frames either side of now
	var lo := 0
	var hi := fr.size() - 1
	while hi - lo > 1:
		var m := (lo + hi) / 2
		if fr[m][0] <= now:
			lo = m
		else:
			hi = m
	fi = lo
	var a: PackedFloat32Array = fr[lo]
	var b: PackedFloat32Array = fr[hi]
	var k := clampf((now - a[0]) / maxf(b[0] - a[0], 0.0001), 0.0, 1.0)
	var step := now - was_at
	var cut := step < 0.0 or step > 0.6
	_events(cut)
	seats.clear()
	# Luke
	var here := _mix(a, 10, b, 10, k)
	var alive: bool = a[21] > 0.5
	luke.body.visible = alive
	luke.body.global_transform = here
	var h: float = lerpf(a[18], b[18], k) / 100.0
	for i in luke.bits.size():
		var m: MeshInstance3D = luke.bits[i]
		m.set_instance_shader_parameter("heat", h)
		if i >= 2:
			m.visible = a[17] > 0.06
			m.set_instance_shader_parameter("reach", a[17] * (0.34 if i == 4 else 1.0) * randf_range(0.9, 1.1))
			m.set_instance_shader_parameter("push", 1.0 if a[17] > 2.0 else 0.25)
	seats[-1] = {"at": here.origin, "x": here, "speed": a[20], "heat": a[18], "health": a[19], "alive": alive}
	# everyone else
	var next := {}
	for j in range(HEAD, b.size(), ROW):
		next[int(b[j])] = j
	for j in range(HEAD, a.size(), ROW):
		var who := int(a[j])
		var x := _mix(a, j + 1, b, next[who] + 1, k) if next.has(who) else _mat(a, j + 1)
		seats[who] = {"at": x.origin, "x": x, "bat": Vector3(a[j + 8], a[j + 9], a[j + 10]), "state": STATES[int(a[j + 11])], "nerve": a[j + 12], "heat": a[j + 13], "balance": a[j + 14], "idea": shown.thoughts[int(a[j + 15])], "wear": a[j + 16],
			"vel": (_mat(b, next[who] + 1).origin - _mat(a, j + 1).origin) / maxf(b[0] - a[0], 0.001) if next.has(who) else Vector3.ZERO}
	for who in ghosts:
		ghosts[who].visible = seats.has(who)
	var moved := clampf(step, 0.0, 0.1)
	gl2.np = 0
	gl2.nh = 0
	for who in seats:
		if who >= 0:
			_ghost(who, seats[who], moved)
	if alive:
		var pj := clampf(a[17] / 5.0, 0.0, 1.3)
		var jc := Color(0.15, 0.75, 1.0).lerp(Color(1.0, 0.45, 0.10), smoothstep(0.18, 0.55, h))
		for s in [-1.0, 1.0]:
			gl2.halo(here * Vector3(1.2 * s, 0.72, 2.5), 1.3 + 1.5 * pj, jc, 0.45 + 0.5 * pj)
		var fp := Vector3(here.origin.x, g.world.ground(here.origin), here.origin.z)
		if here.origin.y - fp.y < 12.0 and g.world.rho(here.origin) < 0.0:
			gl2.pool(Transform3D(Basis(Vector3.UP, here.basis.get_euler().y), fp), Vector2(3.0, 4.6), Color.BLACK, 0.7)
	gl2.pools.visible_instance_count = gl2.np
	gl2.halos.visible_instance_count = gl2.nh
	# scarf
	var neck: Vector3 = here * g.player.NECK
	var v: Vector3 = (_mat(b, 10).origin - _mat(a, 10).origin) / maxf(b[0] - a[0], 0.001)
	if cut:
		scarf2.snap_to(neck)
	var hook := int(a[22])
	var tip := Vector3(a[23], a[24], a[25])
	if hook == 2:
		tip = here * Vector3(9.0 * sin(now * 20.0), 1.5, -9.0 * cos(now * 20.0))
	scarf2.visible = alive
	if moved > 0.0 or cut:
		scarf2.tick(maxf(moved, 0.001), neck, 3.6, v, ["loose", "grab", "swipe"][hook], tip, now)
	fx2.tick(moved)
	for f in [fire2, oil2]:
		f.clock += moved
		f.draw()
	_camera(dt, a, b, k)
	scarf2.draw(g.cam.position, h, now)
	was_at = now

## Catches the world up with the playhead: what's been smashed, what's exploding.
func _events(cut: bool) -> void:
	var list: Array = shown.events
	var w = g.world
	if cut:
		# jumped: work out the state of everything from the start of the tape
		fx2.clear()
		fire2.clear()
		oil2.clear()
		for id in mines:
			mines[id].queue_free()
		mines.clear()
		for o in w.things:
			o.node.visible = not shown.gone.has(o.id)
		w.door.position.y = 0.0
		ei = 0
	while ei < list.size() and list[ei].t <= now:
		var e: Dictionary = list[ei]
		ei += 1
		match e.what:
			"break":
				if e.args[0] < w.things.size():
					w.things[e.args[0]].node.visible = false
				elif mines.has(e.args[0]):
					mines[e.args[0]].visible = false
			"back":
				if e.args[0] < w.things.size():
					w.things[e.args[0]].node.visible = true
			"mine":
				if now - e.t < 16.0:
					var n := Node3D.new()
					n.position = e.args[1]
					stage.add_child(n)
					Models.put(n, Models.mesh("props", "mine"), g.look.one("many"), STAGE)
					mines[e.args[0]] = n
			"flame":
				if now - e.t < T.v.flame_time and not cut:
					fire2.drop(e.args[0], e.args[1], e.args[2])
			"oil":
				if now - e.t < 5.0 and not cut:
					oil2.drop(e.args[0], e.args[1], e.args[2])
			"gem":
				if now - e.t < 14.0:
					mines[e.args[0]] = w.loose_gem(e.args[1], stage)
			"gate":
				w.door.position.y = -90.0
			"mark", "hurt", "wreck", "words":
				pass
			_:
				if not cut or now - e.t < 0.05:
					fx2.callv(e.what, e.args)

func _ghost(who: int, s: Dictionary, moved: float) -> void:
	var c: Dictionary = shown.cast[who]
	var flying: bool = c.kind in ["rocket", "missile"]
	if not ghosts.has(who):
		var n: Node3D
		if flying:
			n = Node3D.new()
			stage.add_child(n)
			var small: bool = c.kind == "missile"
			Models.put(n, Models.mesh("props", c.kind), g.look.one("paint")).scale = Vector3.ONE * (0.85 if small else 1.15)
			var f := Models.put(n, Models.mesh("luke", "jet"), g.look.one("jet"))
			f.position.z = 0.8
			f.scale = Vector3(0.25, 0.25, 1.0)
			f.set_instance_shader_parameter("heat", 0.5)
			f.set_instance_shader_parameter("push", 1.0)
			f.set_instance_shader_parameter("reach", 2.0)
		else:
			n = (g.BOSSES[c.kind] if g.BOSSES.has(c.kind) else g.Raider).new()
			n.who = c.who
			stage.add_child(n)
			n.setup(g, c.kind)
		for m in n.find_children("*", "GeometryInstance3D", true, false):
			m.layers = STAGE
		ghosts[who] = n
	var gh: Node3D = ghosts[who]
	gh.visible = true
	if flying:
		gh.transform = s.x
		if moved > 0.0 and randf() < moved * 30.0:
			fx2.puff(s.at + s.x.basis.z * 1.5, K.TEAL if s.heat > 0.5 else Color("ffb7d2"))
		gl2.halo(s.at + s.x.basis.z * 1.6, 2.4, Color("35e6d5") if s.heat > 0.5 else Color("ff5a3c"), 0.9)
		return
	gh.transform = s.x
	gh.body.transform = Transform3D.IDENTITY
	gh.bat.rotation = s.bat
	gh.at = s.at
	gh.pos = s.at
	gh.yaw = s.x.basis.get_euler().y
	gh.vel = s.vel
	gh.state = s.state
	gh.heat = s.heat
	gh.nerve = s.nerve
	gh.balance = s.balance
	gh.as_was(s.wear, moved)
	if g.world.rho(s.at) < 0.0:
		gh.glow(gl2)

# ---------------------------------------------------------------- camera

func _target() -> Vector3:
	return seats[star].at if seats.has(star) else (ghosts[star].position if ghosts.has(star) else seats[-1].at)

func _camera(dt: float, a: PackedFloat32Array, b: PackedFloat32Array, k: float) -> void:
	var c: Camera3D = g.cam
	match view:
		GAME:
			c.global_transform = _mix(a, 1, b, 1, k)
			c.fov = lerpf(a[8], b[8], k)
		FOLLOW, ABOVE:
			var at := _target() + Vector3.UP * 1.5
			var up := 1.45 if view == ABOVE else orbit.y
			var far := orbit.z * (3.4 if view == ABOVE else 1.0)
			var from := at + Vector3(sin(orbit.x) * cos(up), sin(up), cos(orbit.x) * cos(up)) * far
			if view == FOLLOW and g.world.rho(from) < 0.0:
				from.y = maxf(from.y, g.world.ground(from) + 1.0)
			c.look_at_from_position(from, at)
			c.fov = 50.0
			fly_at = from
			fly_look = Vector2(c.rotation.y, c.rotation.x)
		FLY:
			var quick := 160.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 45.0
			var go := Vector3(Input.get_axis("tl_left", "tl_right"), 0, 0)
			go.z = float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
			go.y = float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))
			var turn := Basis.from_euler(Vector3(fly_look.y, fly_look.x, 0))
			fly_at += turn * go * quick * dt
			fly_at.y = maxf(fly_at.y, 0.6)
			c.global_transform = Transform3D(turn, fly_at)
			c.fov = 62.0

func _input(e: InputEvent) -> void:
	if not on:
		return
	if e is InputEventKey and e.pressed:
		var used := true
		match e.physical_keycode if e.physical_keycode else e.keycode:
			KEY_SPACE: 
				rolling = not rolling
				if rolling and now >= finish() - 0.05:
					jump(begin())
			KEY_LEFT: jump(now - (1.0 if e.shift_pressed else 5.0))
			KEY_RIGHT: jump(now + (1.0 if e.shift_pressed else 5.0))
			KEY_COMMA:
				rolling = false
				jump(now - GAP)
			KEY_PERIOD:
				rolling = false
				jump(now + GAP)
			KEY_UP: pace = mini(pace + 1, SPEEDS.size() - 1)
			KEY_DOWN: pace = maxi(pace - 1, 0)
			KEY_BRACKETLEFT: hop(-1)
			KEY_BRACKETRIGHT: hop(1)
			KEY_1, KEY_2, KEY_3, KEY_4: view = e.physical_keycode - KEY_1
			KEY_TAB: _next_star()
			KEY_L: labels = not labels
			KEY_V, KEY_ESCAPE:
				if not e.echo:
					close()
			_: used = e.physical_keycode in [KEY_R, KEY_F2, KEY_F3, KEY_F4, KEY_M]
		if used:
			get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			orbit.z = maxf(orbit.z * 0.88, 6.0)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			orbit.z = minf(orbit.z * 1.14, 260.0)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			var m := _mouse()
			if e.pressed and _bar().grow(18).has_point(m):
				scrub = true
				_scrub(m)
				get_viewport().set_input_as_handled()
			elif not e.pressed:
				scrub = false
			elif not tools.get_rect().grow(6).has_point(m):
				_click(m)
	elif e is InputEventMouseMotion:
		if scrub:
			_scrub(_mouse())
		elif e.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT) and not menu_b.get_popup().visible:
			if view == FLY:
				fly_look -= Vector2(e.relative.x, e.relative.y) * 0.004
				fly_look.y = clampf(fly_look.y, -1.5, 1.5)
			elif view != GAME:
				orbit.x -= e.relative.x * 0.006
				orbit.y = clampf(orbit.y + e.relative.y * 0.005, 0.03, 1.45)

func _mouse() -> Vector2:
	return get_local_mouse_position()

func _bar() -> Rect2:
	return Rect2(70, size.y - 120, size.x - 140, 22)

func _scrub(m: Vector2) -> void:
	var r := _bar()
	jump(lerpf(begin(), finish(), clampf((m.x - r.position.x) / r.size.x, 0.0, 1.0)))

func _next_star() -> void:
	var c: Vector3 = _target()
	var list := seats.keys().filter(func(w): return w < 0 or not shown.cast[w].kind in ["rocket", "missile"])
	list.sort()
	var i := list.find(star)
	star = list[(i + 1) % list.size()] if not list.is_empty() else -1
	if view in [GAME, FLY]:
		view = FOLLOW

## Click on somebody to follow them.
func _click(m: Vector2) -> void:
	var near := 70.0
	for who in seats:
		var at: Vector3 = seats[who].at + Vector3.UP * 1.5
		if g.cam.is_position_behind(at):
			continue
		var l: float = g.hud._on_screen(at).distance_to(m)
		if l < near:
			near = l
			star = who
			if view in [GAME, FLY]:
				view = FOLLOW

# ---------------------------------------------------------------- drawing

func _clock(t: float) -> String:
	return "%d:%04.1f" % [int(t) / 60, fmod(t, 60.0)]

func _name(who: int) -> String:
	if who < 0:
		return "Turbo Luke"
	var k: String = shown.cast[who].kind
	return KINDS.get(k, k.capitalize())

func _draw() -> void:
	if not on or shown.is_empty():
		return
	var h = g.hud
	var w := size.x
	if labels:
		_labels(h)
	var y := size.y - 176.0
	draw_rect(Rect2(0, y, w, 176), Color(INK, 0.84))
	draw_rect(Rect2(0, y - 5, w * 0.5, 5), K.TEAL)
	draw_rect(Rect2(w * 0.5, y - 5, w * 0.5, 5), K.PINK)
	draw_rect(Rect2(0, 0, w, 106), Color(INK, 0.72))
	h.text_on(self, "REPLAY", Vector2(34, 66), 54, K.TEAL)
	h.text_on(self, "ZONE %d  %s" % [shown.zone, shown.get("name", "")], Vector2(250, 48), 28, K.GOLD)
	var who_: String = CAMS[view] + (": " + _name(star) if view in [FOLLOW, ABOVE] else "")
	h.text_on(self, who_, Vector2(250, 84), 26, CREAM, 0, h.plain)
	h.text_on(self, "%s / %s" % [_clock(now - begin()), _clock(finish() - begin())], Vector2(w - 40, 52), 40, CREAM, 2)
	h.text_on(self, ("PLAYING  x%s" if rolling else "STOPPED  x%s") % String.num(SPEEDS[pace], 2), Vector2(w - 40, 88), 26, K.TEAL if rolling else K.PINK, 2)
	# the timeline: hits on Luke hang below, wrecks stand above
	var r := _bar()
	draw_rect(r.grow(4), Color("3a2352"))
	var long := maxf(finish() - begin(), 0.1)
	draw_rect(Rect2(r.position, Vector2(r.size.x * (now - begin()) / long, r.size.y)), Color(K.TEAL, 0.55))
	for e in shown.events:
		if not e.what in ["mark", "hurt", "wreck"] or e.t < begin():
			continue
		var x: float = r.position.x + r.size.x * (e.t - begin()) / long
		match e.what:
			"wreck": draw_line(Vector2(x, r.position.y - 17), Vector2(x, r.position.y - 3), K.GOLD if e.args[3] else Color("a78bd0"), 3)
			"hurt": draw_line(Vector2(x, r.end.y + 3), Vector2(x, r.end.y + 6 + minf(e.args[0], 30.0) * 0.7), Color("ff2f5a"), 3)
			"mark":
				draw_line(Vector2(x, r.position.y - 30), Vector2(x, r.end.y), Color.WHITE, 3)
				draw_colored_polygon(PackedVector2Array([Vector2(x, r.position.y - 32), Vector2(x + 20, r.position.y - 25), Vector2(x, r.position.y - 17)]), Color.WHITE)
	var px: float = r.position.x + r.size.x * (now - begin()) / long
	draw_rect(Rect2(px - 4, r.position.y - 7, 8, r.size.y + 14), CREAM)
	var key := func(s: String, x: float, c: Color) -> float:
		draw_string(h.plain, Vector2(x, y + 28), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, c)
		return x + h.wide(s, 18, h.plain) + 26.0
	var kx := 70.0
	kx = key.call("Gold: wrecked by Luke", kx, K.GOLD)
	kx = key.call("Violet: own fault", kx, Color("a78bd0"))
	kx = key.call("Red: Luke hurt", kx, Color("ff6a86"))
	key.call("White flag: your marks (B while playing)", kx, Color.WHITE)
	var help := ["SPACE play/stop    LEFT RIGHT 5 seconds (with SHIFT, 1)    , .  one frame    UP DOWN speed    [ ]  last/next event",
		"1 as played   2 follow   3 fly   4 above    TAB or click: who to follow    drag: look round    wheel: distance    L labels    " + ("W A S D Q E  fly" if view == FLY else "V close")]
	for i in 2:
		draw_string(h.plain, Vector2(70, size.y - 46 + i * 28), help[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(CREAM, 0.85))
	if note_t > 0.0:
		h.text_on(self, note, Vector2(w * 0.5, 180), 38, Color(K.GOLD, minf(note_t, 1.0)), 1)

func _labels(h) -> void:
	for who in seats:
		var s: Dictionary = seats[who]
		if who >= 0 and shown.cast[who].kind in ["rocket", "missile"]:
			continue
		var top: Vector3 = s.at + Vector3.UP * (4.6 if who < 0 or not g.BOSSES.has(shown.cast[who].kind) else 9.0)
		if g.cam.is_position_behind(top):
			continue
		var far: float = g.cam.position.distance_to(top)
		if far > 260.0:
			continue
		var q: Vector2 = h._on_screen(top)
		var a := clampf(1.6 - far / 180.0, 0.35, 1.0)
		if who < 0:
			h.text_on(self, "LUKE", q - Vector2(0, 26), 26, Color(K.TEAL, a), 1)
			h.text_on(self, "health %d   heat %d   %d mph" % [s.health, s.heat, s.speed * 4.0], q, 20, Color(CREAM, a), 1, h.plain)
			continue
		var say: String = {"held": "ON THE SCARF", "loose": "SLIDING", "tumble": "TUMBLING", "burning": "ON FIRE", "windup": "WINDING UP A SWING", "swing": "SWINGING"}.get(s.state, s.idea)
		var c: Color = CREAM if s.state in ["ride", "windup", "swing"] else K.ORANGE
		if who == star:
			draw_arc(q + Vector2(0, 34), 13, 0, TAU, 20, K.TEAL, 4)
		h.text_on(self, _name(who), q - Vector2(0, 24), 21, Color(K.GOLD, a), 1, h.plain)
		h.text_on(self, say, q, 20, Color(c, a), 1, h.plain)
		# nerve: full is calm
		draw_rect(Rect2(q.x - 32, q.y + 9, 64, 7), Color(INK, a))
		draw_rect(Rect2(q.x - 31, q.y + 10, 62 * s.nerve, 5), Color(K.TEAL.lerp(K.PINK, 1.0 - s.nerve), a))
	# what just happened, written where it happened
	for i in range(mini(ei, shown.events.size()) - 1, -1, -1):
		var e: Dictionary = shown.events[i]
		if now - e.t > 3.0:
			break
		if e.what == "wreck" and not g.cam.is_position_behind(e.args[0]):
			var at: Vector2 = h._on_screen(e.args[0] + Vector3.UP * (3.0 + (now - e.t) * 1.5))
			var c2: Color = K.GOLD if e.args[3] else Color("c9aef0")
			h.text_on(self, "%s: %s" % [_name_of(e.args[2]), e.args[1]], at, 26, Color(c2, 3.0 - (now - e.t)), 1)
			h.text_on(self, "Luke did that" if e.args[3] else "all by itself", at + Vector2(0, 26), 20, Color(CREAM, 3.0 - (now - e.t)), 1, h.plain)

func _name_of(kind: String) -> String:
	return KINDS.get(kind, kind.capitalize())
