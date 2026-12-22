extends Node3D
## Runs the whole minigame. Self-contained: instance turbo_luke.tscn anywhere,
## including inside a SubViewport for an in-game cabinet screen.

signal game_over(score: int, zone: int)

const T = preload("tuning.gd")
const K = preload("kit.gd")
const World = preload("world.gd")
const Terrain = preload("terrain.gd")
const Player = preload("player.gd")
const Raider = preload("raider.gd")
const Rocket = preload("rocket.gd")
const Twins = preload("twins.gd")
const BOSSES := {"charlie": preload("charlie.gd"), "twins": Twins, "zip": Twins, "zap": Twins, "mother": preload("mother.gd"), "gemma": preload("gemma.gd"),
	"juggernaut": preload("juggernaut.gd"), "friend": preload("friend.gd")}
const Levels = preload("levels.gd")
const Pack = preload("pack.gd")
const Flames = preload("flames.gd")
const Glints = preload("glints.gd")
const Fx = preload("fx.gd")
const Sfx = preload("sfx.gd")
const Hud = preload("hud.gd")
const Menu = preload("menu.gd")
const Controls = preload("controls.gd")
const Views = preload("views.gd")
const Intro = preload("intro.gd")
const Replay = preload("replay.gd")
const Story = preload("story.gd")
const BEST_PATHS := ["user://turbo_luke_best.txt", "user://turbo_luke_best_normal.txt"] # EASY, NORMAL

var world: Node3D
var player: Node3D
var fx: Node3D
var sfx: Node
var hud: Control
var menu: Control
var views: Control
var intro: Control
var deck: Control # the replay
var story: Control # the scenes after each boss
var cam := Camera3D.new()
var raiders: Array = []
var pals: Array = [] # anyone on Luke's side
var rockets: Array = []
var packs: Array = []
var flames: MultiMeshInstance3D
var oil: MultiMeshInstance3D # the bosses' burning trails
var glints: Node3D
var cam_up := Basis.IDENTITY
var cam_room := 0.0 # a boss can ask the camera to stand further back, 0 to 1
var cam_duel := 0.0 # eases to 1 while Luke is wrestling a raider
var cam_side := Vector3.ZERO
var cam_over := 0.0 # eases to 1 when a raider is blocking the view

var state := "title" # intro, title, play, dead
var phase := "zone" # zone, open, dash
var paused := false
var time := 0.0
var zone := 1
var kills := 0
var need := 8
var score := 0
var best := 0
var combo := 1
var combo_t := 0.0
var spawn_t := 0.0
var slow_t := 0.0
var flash := 0.0
var beep_t := 0.0
var next_ter = null
var next_job := -1
var shake_amt := 0.0
var cam_yaw := 0.0
var cam_roll := 0.0
var cam_y := 0.0
var msg := ""
var msg_col := Color.WHITE
var msg_t := 0.0
var level := {} # this zone's entry in levels.gd
var boss = null
var boss_t := 0.0 # countdown to his entrance
var look := preload("look.gd").new()
var card_t := 0.0 # the level's title card
var radio_q: Array = [] # [who, words], waiting to be said
var radio_who := ""
var radio_say := ""
var radio_t := 0.0

var toast := ""
var toast2 := ""
var toast_t := 0.0
var pile := 0 # bikes taken down in the current pile-up
var pile_t := 0.0

# where the Sharpshooter style is aiming
var aim_at := Vector2.ZERO # on screen
var aim_dir := Vector3.FORWARD # on the map
var pointed = null # what's under the crosshair
var pad_aim := false
var last_mouse := Vector2.ZERO

var incoming := {-1.0: 0.0, 1.0: 0.0} # how close a rocket is on each side, 0 to 1
var warning := {-1.0: "MISSILE!", 1.0: "MISSILE!"} # and what to call it
var warned := {-1.0: 0.0, 1.0: 0.0} # the same for a boss's whip

# switches in the F2 menu
var peaceful := false
var invincible := false

func _ready() -> void:
	T.setup()
	_actions()
	add_child(look.sky())
	sfx = Sfx.new()
	add_child(sfx)
	fx = Fx.new()
	add_child(fx)
	fx.eye_cam = cam
	flames = Flames.new()
	add_child(flames)
	flames.setup(self)
	oil = Flames.new()
	add_child(oil)
	oil.foe = true
	oil.last = 5.0
	oil.setup(self)
	oil.fire.set_shader_parameter("foe", 1.0)
	glints = Glints.new()
	add_child(glints)
	glints.setup(self)
	player = Player.new()
	add_child(player)
	player.setup(self)
	add_child(cam)
	cam.far = 3000
	cam.cull_mask = 0xFFFFF & ~16 # layer 5 is the replay camera's private stage
	cam.current = true
	var layer := CanvasLayer.new()
	add_child(layer)
	views = Views.new()
	views.g = self
	layer.add_child(views)
	hud = Hud.new()
	hud.g = self
	layer.add_child(hud)
	intro = Intro.new()
	intro.g = self
	layer.add_child(intro)
	story = Story.new()
	story.g = self
	layer.add_child(story)
	menu = Menu.new()
	menu.g = self
	layer.add_child(menu)
	deck = Replay.new()
	deck.g = self
	layer.add_child(deck)
	_load_best()
	new_game()
	apply_style()
	intro.start()

func _load_best() -> void:
	var path: String = BEST_PATHS[int(T.opts.mode)]
	best = int(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else 0

func set_mode(m: int) -> void:
	if m == int(T.opts.mode):
		return
	T.opts.mode = m
	T.save()
	_load_best()
	menu.paint_style()
	sfx.play("beep")

func _actions() -> void:
	var list := {
		"tl_left": [[KEY_A, KEY_LEFT], [], [JOY_AXIS_LEFT_X, -1.0]],
		"tl_right": [[KEY_D, KEY_RIGHT], [], [JOY_AXIS_LEFT_X, 1.0]],
		"tl_turbo": [[KEY_W, KEY_UP], [], [JOY_AXIS_TRIGGER_RIGHT, 1.0]],
		"tl_brake": [[KEY_S, KEY_DOWN], [], [JOY_AXIS_TRIGGER_LEFT, 1.0]],
		"tl_grapple": [[KEY_SPACE], [JOY_BUTTON_A], []],
		"tl_def_l": [[KEY_Q], [JOY_BUTTON_LEFT_SHOULDER], []],
		"tl_def_r": [[KEY_E], [JOY_BUTTON_RIGHT_SHOULDER], []],
		"tl_jump": [[KEY_SHIFT, KEY_CTRL], [JOY_BUTTON_X], []],
		"tl_controls": [[KEY_F3], [JOY_BUTTON_DPAD_UP], []],
		"tl_view": [[KEY_F4], [JOY_BUTTON_DPAD_DOWN], []],
		"tl_restart": [[KEY_R], [JOY_BUTTON_BACK], []],
		"tl_pause": [[KEY_ESCAPE], [JOY_BUTTON_START], []],
		"tl_menu": [[KEY_F2], [], []],
		"tl_mute": [[KEY_M], [], []],
		"tl_replay": [[KEY_V], [], []],
		"tl_mark": [[KEY_B], [], []],
	}
	var clicks := {"tl_click_l": [MOUSE_BUTTON_LEFT, JOY_BUTTON_RIGHT_SHOULDER], "tl_click_r": [MOUSE_BUTTON_RIGHT, JOY_BUTTON_LEFT_SHOULDER]}
	for a in clicks:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
			var mb := InputEventMouseButton.new()
			mb.button_index = clicks[a][0]
			InputMap.action_add_event(a, mb)
			var jb := InputEventJoypadButton.new()
			jb.button_index = clicks[a][1]
			InputMap.action_add_event(a, jb)
	for a in list:
		if InputMap.has_action(a):
			continue # so you can override these in Project Settings
		InputMap.add_action(a, 0.25)
		for k in list[a][0]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
		for b in list[a][1]:
			var j := InputEventJoypadButton.new()
			j.button_index = b
			InputMap.action_add_event(a, j)
		if list[a][2]:
			var m := InputEventJoypadMotion.new()
			m.axis = list[a][2][0]
			m.axis_value = list[a][2][1]
			InputMap.action_add_event(a, m)

# ---------------------------------------------------------------- flow

func new_game(from := 1) -> void:
	intro.leave()
	zone = from
	score = 0
	combo = 1
	player.heat = 0.0
	player.caught = 0.0
	player.hurt_t = 0.0
	player.cutout = 0.0
	player.visible = true
	_load_zone(20.0)
	state = "play"

## Everything gets a little quicker with every level.
func pace() -> float:
	return minf(1.0 + T.v.level_pace * (zone - 1), 1.6)

func skip_to(z: int) -> void:
	paused = false
	new_game(z)

func radio(who: String, words: String) -> void:
	radio_q.append([who, words])

## Works out the next zone's ground in the background so there is no pause at the end of a dash.
func _prepare(z: int) -> void:
	_finish_job()
	next_ter = Terrain.new()
	next_ter.setup(T.v.arena_size, Levels.seed_of(z), T.v.ditch_depth, Levels.of(z))
	next_job = WorkerThreadPool.add_task(next_ter.make_arrays)

func _finish_job() -> void:
	if next_job >= 0:
		WorkerThreadPool.wait_for_task_completion(next_job)
	next_job = -1

func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_finish_job()

func _load_zone(sp: float) -> void:
	level = Levels.of(zone)
	look.wear(level)
	if hud:
		hud.forget()
		hud.fetch(level.get("villain", "GEMMA"))
	boss = null
	cam_room = 0.0
	boss_t = 4.0
	radio_q = level.radio.duplicate()
	radio_t = -1.5
	radio_say = ""
	card_t = 4.5
	if world:
		world.queue_free()
	for r in raiders:
		r.queue_free()
	for r in rockets:
		r.queue_free()
	for r in pals:
		r.queue_free()
	pals.clear()
	if story:
		story.clear()
	raiders.clear()
	rockets.clear()
	packs.clear()
	flames.clear()
	oil.clear()
	views.clear()
	pile = 0
	cam_up = Basis.IDENTITY
	world = World.new()
	world.deck = deck
	add_child(world)
	_finish_job()
	var fits: bool = next_ter != null and next_ter.zone == Levels.seed_of(zone) and next_ter.size == T.v.arena_size and next_ter.depth == T.v.ditch_depth
	if not fits:
		next_ter = Terrain.new()
		next_ter.setup(T.v.arena_size, Levels.seed_of(zone), T.v.ditch_depth, level)
	world.build(Levels.seed_of(zone), next_ter, look)
	var y := -PI / 2.0
	phase = "zone"
	kills = 0
	need = target()
	player.place(world.start, y, sp)
	cam_yaw = y
	cam_y = 0.0
	flash = 1.0
	spawn_t = 2.0
	msg_t = 0.0
	deck.fresh()

## Somewhere for the replay to show a tape from another level.
func peaceful_visit(z: int) -> void:
	new_game(z)
	card_t = 0.0

## How many wrecks it takes to open the tunnel here.
func target() -> int:
	return int(T.v.kill_target) + int(level.kills) + Levels.lap(zone) * 6

func open_tunnel() -> void:
	if phase != "zone":
		return
	phase = "open"
	world.open_gate()
	fx.explode(world.GATE + Vector3(0, 8, 6), 2.5)
	sfx.play("gate")
	say("TUNNEL OPEN!  FOLLOW THE BEAM", K.TEAL, 3.0)

func _die() -> void:
	state = "dead"
	player.visible = false
	player.let_go(false)
	fx.explode(player.spot() + Vector3.UP, 2.0)
	slow_t = 0.5
	if score > best:
		best = score
		var f := FileAccess.open(BEST_PATHS[int(T.opts.mode)], FileAccess.WRITE)
		if f:
			f.store_string(str(best))
	game_over.emit(score, zone)

func say(s: String, c := Color.WHITE, t := 1.1) -> void:
	msg = s
	msg_col = c
	msg_t = t

## Something falls off a boss: a third of the bar gone.
func part_off(r, where: Vector3, words: String) -> void:
	fx.explode(where, 2.2)
	fx.debris(where, 40, K.GOLD)
	slow_t = 0.6
	shake(1.2)
	if easy():
		player.caught = maxf(0.0, player.caught - 25.0)
	else:
		world.spill(where, 7) # what they've been burning: Luke's crystals
	score_up(3000, words, K.GOLD)
	views.moment(r, 5, words)

func boss_beaten(r) -> void:
	r.dead = true
	boss = null
	cam_room = 0.0
	if r.blows_up:
		for i in 6:
			fx.explode(r.spot() + Vector3(randf_range(-7, 7), randf_range(0, 7), randf_range(-7, 7)), 2.4)
	deck.log_it("wreck", [r.spot(), "BEATEN!", r.casting, true])
	slow_t = 1.4
	shake(1.6)
	r.queue_free()
	for o in pals:
		o.boss = null
	for o in chiefs(): # a twin goes with the other twin
		o.dead = true
		fx.explode(o.spot() + Vector3.UP * 2.0, 2.4)
		o.queue_free()
	kills += 1
	score_up(20000, r.title + " IS DONE FOR!" if r.blows_up else r.title + " GIVES UP!", K.GOLD)
	msg_t = 3.0
	for l in level.get("won", []):
		radio(l[0], l[1])
	# the crew lose their nerve all at once
	for o in raiders:
		if not o.dead and o.kind != "boss":
			o.by_luke = 3.0
			o.topple(1.0 if randf() < 0.5 else -1.0, 9)
	open_tunnel()
	if state == "play" and level.has("scene"):
		story.soon(level.scene, level.get("last", false))

func shake(a: float) -> void:
	shake_amt = minf(1.6, shake_amt + a)

func score_up(n: int, label := "", c := Color.WHITE) -> void:
	var mult := combo * (2 if player.heat > 82.0 else 1)
	score += n * mult
	if label != "":
		say(label + "  +%d" % (n * mult), c)

# ---------------------------------------------------------------- loop

func _process(dt: float) -> void:
	if deck.on:
		deck.run(minf(dt, 0.1)) # the game waits
		return
	if Engine.get_process_frames() - deck.shut_at < 2 or Engine.get_process_frames() - story.shut_at < 2:
		return
	if story.on:
		story.run(minf(dt, 0.1))
		sfx.hum(0.0, false, false, 0.0)
		_camera(0.0, true)
		hud.queue_redraw()
		return
	if Input.is_action_just_pressed("tl_replay"):
		deck.toggle()
		if deck.on:
			return
	if Input.is_action_just_pressed("tl_mark") and state == "play":
		deck.bookmark()
	if Input.is_action_just_pressed("tl_menu"):
		menu.toggle()
	if Input.is_action_just_pressed("tl_pause") and state == "play":
		paused = not paused
	if Input.is_action_just_pressed("tl_mute"):
		sfx.muted = not sfx.muted
	if Input.is_action_just_pressed("tl_restart"):
		paused = false
		new_game()
	if (state == "title" and intro.ready_to_go()) or (state == "dead" and hud.gone > 0.8):
		if Input.is_action_just_pressed("tl_grapple") or (Controls.uses_mouse() and not menu.visible and Input.is_action_just_pressed("tl_click_l")):
			paused = false
			new_game(zone if state == "dead" else 1) # carry on from the level you reached
			return
	if state in ["title", "dead"] and not menu.visible:
		if Input.is_action_just_pressed("tl_left"):
			set_mode(0)
		elif Input.is_action_just_pressed("tl_right"):
			set_mode(1)
	if Input.is_action_just_pressed("tl_controls"):
		next_controls()
	if Input.is_action_just_pressed("tl_view"):
		next_view()
	toast_t -= dt
	var screen := get_viewport()
	if not is_equal_approx(screen.scaling_3d_scale, T.v.sharp):
		screen.scaling_3d_scale = T.v.sharp
	if screen.msaa_3d != int(T.v.edges):
		screen.msaa_3d = int(T.v.edges) as Viewport.MSAA
	var stopped := halted()
	_mouse_aim()
	sfx.hum(player.speed(), player.turbo_on, state == "play" and player.cutout <= 0.0 and not stopped, player.strain if player.has_raider() else 0.0)
	if not stopped:
		advance(minf(dt, 0.1) * views.time_scale() * intro.time_scale(), Controls.read(self))
	intro.tick(dt)
	_camera(dt, stopped)
	views.record()
	deck.record()
	hud.queue_redraw()

func halted() -> bool:
	return paused or (menu.visible and menu.pause_game) or story.on

func next_controls() -> void:
	T.opts.controls = (int(T.opts.controls) + 1) % Controls.NAMES.size()
	_tell("CONTROLS: " + Controls.NAMES[T.opts.controls].to_upper(), Controls.BLURB[T.opts.controls])

func next_view() -> void:
	T.opts.view = (int(T.opts.view) + 1) % Views.NAMES.size()
	_tell("VIEW: " + Views.NAMES[T.opts.view].to_upper(), Views.BLURB[T.opts.view])

func _tell(a: String, b: String) -> void:
	toast = a
	toast2 = b
	toast_t = 2.2
	player.let_go(false)
	apply_style()
	T.save()

## Puts the chosen control style and view into effect.
func apply_style() -> void:
	views.set_mode(int(T.opts.view))
	menu.paint_style()

## Sharpshooter: find what the crosshair (or right stick) is pointing at.
func _mouse_aim() -> void:
	var playing: bool = Controls.uses_mouse() and state == "play" and not halted() and not menu.visible
	var want := Input.MOUSE_MODE_HIDDEN if playing else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != want:
		Input.mouse_mode = want
	pointed = null
	if not playing:
		return
	var screen := get_viewport().get_visible_rect().size
	var mouse := get_viewport().get_mouse_position()
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	# whichever was touched last does the aiming
	if stick.length() > 0.4:
		pad_aim = true
	elif mouse != last_mouse:
		pad_aim = false
	last_mouse = mouse
	var me: Vector3 = world.lift(player.pos, player.area)
	if pad_aim:
		if stick.length() > 0.4:
			aim_dir = (K.right(cam_yaw) * stick.x - K.fwd(cam_yaw) * stick.y).normalized()
		var spot: Vector3 = me + world.frame(player.pos, player.area) * (aim_dir * 22.0 + Vector3.UP * 1.5)
		aim_at = cam.unproject_position(spot) if not cam.is_position_behind(spot) else screen * 0.5
	else:
		aim_at = mouse
		# where does that line of sight meet the ground Luke is riding on?
		var fr: Basis = world.frame(player.pos, player.area)
		var up := fr * Vector3.UP
		var from := cam.project_ray_origin(mouse)
		var ray := cam.project_ray_normal(mouse)
		var hit = Plane(up, me + up * 1.5).intersects_ray(from, ray)
		var d: Vector3 = (hit - me) if hit != null else ray
		d = K.flat(fr.inverse() * d)
		aim_dir = d.normalized() if d.length() > 0.5 else player.fwd()
	# nearest thing to the crosshair wins, and it doesn't have to be exact
	var near := screen.y * 0.15
	for o in player.in_reach:
		if not still_there(o):
			continue
		var at: Vector3 = o.p + Vector3.UP * 3.0 if typeof(o) == TYPE_DICTIONARY else o.global_position + Vector3.UP * 2.0
		if cam.is_position_behind(at):
			continue
		var l := cam.unproject_position(at).distance_to(aim_at)
		if l < near:
			near = l
			pointed = o

## Moves the game on by dt seconds, in small steps so fast things never skip through walls.
func advance(dt: float, inp: Dictionary) -> void:
	slow_t -= dt
	if slow_t > 0.0:
		dt *= 0.35
	var steps := maxi(1, ceili(dt / 0.0125))
	for i in steps:
		_step(dt / steps, inp)
		inp.grab = false
		inp.def_l = false
		inp.def_r = false
		inp["throw"] = false
		inp["jump"] = false
		inp["spin"] = false

func _step(dt: float, inp: Dictionary) -> void:
	time += dt
	msg_t -= dt
	card_t -= dt
	fx.now = time
	radio_t -= dt
	if radio_t <= 0.0 and radio_t > -0.2 or radio_t <= -0.2 and not radio_q.is_empty() and card_t < 0.3:
		radio_say = ""
		if not radio_q.is_empty():
			radio_who = radio_q[0][0]
			radio_say = radio_q[0][1]
			radio_q.pop_front()
			radio_t = 2.0 + radio_say.length() * 0.05
			sfx.play("beep")
	_tidy()
	if story.wait > 0.0 and state == "play":
		story.wait -= dt / (0.35 if slow_t > 0.0 else 1.0) # real seconds, even in slow motion
		if story.wait <= 0.0:
			story.begin()
	flash = maxf(0.0, flash - dt * 2.0)
	world.tick(dt, time)
	fx.tick(dt)
	if state in ["title", "intro"]:
		return
	if state == "play":
		player.tick(dt, inp)
		_defend()
		_gems()
		_pressure(dt)
		_phase()
	combo_t -= dt
	pile_t -= dt
	if pile_t <= 0.0:
		pile = 0
	if combo_t <= 0.0:
		combo = 1
	if state == "play":
		for k in packs:
			k.tick(dt)
	warned[-1.0] = 0.0
	warned[1.0] = 0.0
	for r in raiders.duplicate():
		if not r.dead:
			r.tick(dt)
	for r in pals.duplicate():
		r.tick(dt)
	flames.tick(dt)
	oil.tick(dt)
	if state == "play":
		_contacts(dt)
	for s in warned:
		incoming[s] = warned[s]
		if warned[s] <= 0.0:
			warning[s] = "MISSILE!"
	for r in rockets.duplicate():
		if not r.tick(dt):
			rockets.erase(r)
			r.queue_free()
		elif not r.deflected and r.target == player:
			var d: Vector3 = r.pos - player.spot()
			var s := 1.0 if (world.frame(player.pos, player.area).inverse() * d).dot(player.right()) >= 0.0 else -1.0
			var close: float = 1.0 - clampf((d.length() - 6.0) / 60.0, 0.0, 0.95)
			if close > incoming[s]:
				incoming[s] = close
				warning[s] = "MISSILE!"
	var near: float = maxf(incoming[-1.0], incoming[1.0])
	beep_t -= dt
	if near > 0.0 and beep_t <= 0.0:
		beep_t = lerpf(0.35, 0.07, near)
		sfx.play("beep")
	_spawn(dt)
	_tidy()

## Something other than a rocket that a whip of the scarf will stop. n: 0 to 1, 1 is now.
func warn(side: float, n: float, word: String) -> void:
	warned[side] = maxf(warned[side], maxf(n, 0.02))
	warning[side] = word

## Drops wrecked raiders from every list before anything can touch them again.
## Runs at both ends of a step, because Godot deletes them when the frame finishes.
func _tidy() -> void:
	raiders = raiders.filter(func(r): return is_instance_valid(r) and not r.dead)
	for s in player.best:
		if not still_there(player.best[s]):
			player.best[s] = null
	player.in_reach = player.in_reach.filter(still_there)
	if not still_there(pointed):
		pointed = null
	if not still_there(player.hook):
		player.hook = null
		player.taut = false

func still_there(o) -> bool:
	return typeof(o) == TYPE_DICTIONARY or (typeof(o) == TYPE_OBJECT and is_instance_valid(o) and not o.dead)

func _phase() -> void:
	if phase == "zone" and kills >= need and not level.get("boss", false):
		open_tunnel()
	elif phase == "open" and world.region(player.pos, player.area) > 0:
		phase = "dash"
		world.beam_on = false
		_prepare(zone + 1)
		say("TUNNEL DASH!  FLAT OUT!", K.PINK, 1.6)
	elif phase == "dash":
		var end: Vector3 = world.PATH[world.PATH.size() - 1]
		if world.region(player.pos, player.area) == world.PATH.size() - 1 and player.pos.z < end.z:
			zone += 1
			score_up(2000)
			if easy():
				player.caught = 0.0
			sfx.play("gate")
			_load_zone(maxf(player.speed(), T.v.cruise_speed))

func _defend() -> void:
	if player.defend_t <= 0.0:
		return
	var reach: float = T.v.defend_radius
	for r in rockets:
		var d := K.flat(world.frame(player.pos, player.area).inverse() * (r.pos - player.spot()))
		if not r.deflected and d.length() < reach and d.normalized().dot(player.right() * player.defend_side) > -0.35:
			r.deflect(player.defend_side if player.defend_side != 0.0 else (1.0 if d.dot(player.right()) >= 0.0 else -1.0))
			player.cool(T.v.defend_cool)
			score_up(200, "DEFLECTED!", K.TEAL)
			sfx.play("deflect")
			fx.burst(r.pos, 16, K.TEAL, 20)
			slow_t = 0.12
	for r in raiders:
		var d2 := K.flat(world.between(player, r))
		if r.state == "windup" and d2.length() < reach and d2.normalized().dot(player.right() * player.defend_side) > -0.1:
			r.shove(d2.normalized() * 26.0, true)
			player.cool(T.v.defend_cool * 0.5)
			score_up(100, "PARRIED!", K.TEAL)
			sfx.play("deflect")
			fx.burst(player.spot() + d2 * 0.6 + Vector3.UP * 2.0, 14, K.TEAL, 18)

## Luke has done something alarming here. Everyone close by flinches.
func scare(p: Vector3, far: float, amount: float, skip = null) -> void:
	for r in raiders:
		if r == skip or r.dead:
			continue
		var l: float = K.flat(r.pos - p).length()
		if l < far:
			r.rattle(amount * (1.0 - 0.5 * l / far), p)

## For the action views: something worth looking at.
func moment(r, size_of: int, word: String) -> void:
	views.moment(r, size_of, word)

## A raider has just gone over. Counts the pile-up if Luke started it.
func toppled(r) -> void:
	if r.by_luke <= 0.0:
		return
	scare(r.pos, 22.0, 0.5, r)
	pile = pile + 1 if pile_t > 0.0 else 1
	pile_t = 3.0
	if pile == 1:
		score_up(200, "OFF BALANCE!", K.TEAL)
		moment(r, 2, "OFF BALANCE!")
	else:
		score_up(300 * pile, "%d BIKE PILE-UP!" % pile, K.PINK)
		moment(r, 1 + pile, "%d BIKE PILE-UP!" % pile)
		slow_t = 0.12

## A thrown scarf picks up crystals it passes.
func snag(from: Vector3, dir: Vector3, ln: float, wide: float) -> void:
	for o in world.gems:
		if o.dead or absf(o.p.y - from.y) > 9.0:
			continue
		var d := K.flat(o.p - from)
		if d.length_squared() > (ln + wide) * (ln + wide):
			continue
		if d.distance_to(dir * clampf(d.dot(dir), 0.0, ln)) < wide:
			_take(o)

## EASY heals by itself. On NORMAL only crystals do it.
func easy() -> bool:
	return int(T.opts.mode) == 0

func _take(o: Dictionary) -> void:
	world.break_obj(o)
	player.cool(4.0)
	if not easy() and player.caught > 0.0:
		player.caught = maxf(0.0, player.caught - T.v.gem_heal)
		hud.healed = 1.0
	score_up(50)
	sfx.play("gem")
	fx.twinkle(o.p, 9, K.TEAL, player.vel * 0.8)

func bat_hit(r, power := 1.0) -> void:
	if state != "play":
		return
	power *= r.about.hit
	var d := K.flat(world.between(r, player)).normalized()
	player.hurt(T.v.swing_damage * power * pace() * level.get("soft", 1.0))
	power = minf(power, 2.0)
	player.vel += d * 7.0 * power
	player.vel *= 1.0 - 0.05 * power
	shake(0.5 * power)
	sfx.play("bonk")
	fx.burst(player.spot() - d + Vector3.UP * 1.8, 12, K.GOLD, 16)

## Knocks down a breakable wall section or tower.
func smash(o: Dictionary, v: Vector3) -> void:
	if o.dead:
		return
	world.break_obj(o)
	sfx.play("crumble")
	var tall: float = o.h
	for i in int(tall / 1.6):
		fx.rubble(o.p + Vector3.UP * (1.0 + i * 1.6), v * 0.5, 3, o.r)
	fx.smoke(o.p + Vector3.UP * 2.0, 5)
	if o.kind == "tower":
		shake(0.4)

func _gems() -> void:
	var here: Vector3 = player.spot() + Vector3.UP
	for o in world.gems:
		if not o.dead and o.p.distance_squared_to(here) < 14.0:
			_take(o)

## The pack is what kills Luke: bats up close, and a swarm if he is caught slow.
func _pressure(dt: float) -> void:
	var near := 0
	var closest := 999.0
	for r in raiders:
		if world.same(r.area, player.area) and r.state != "burning":
			var l: float = world.between(r, player).length()
			closest = minf(closest, l)
			if l < 12.0:
				near += 1
	player.hurt_t -= dt
	if player.speed() < T.v.caught_speed and near > 0 and not player.vert_air:
		player.hurt(T.v.caught_rate * near * dt)
	elif player.hurt_t > 0.0 or not easy():
		pass # still smarting, or crystals only
	elif closest > 25.0 or player.has_raider() and near <= 1:
		player.caught = maxf(0.0, player.caught - T.v.heal_rate * dt)
	if player.caught >= 100.0:
		if invincible:
			player.caught = 99.0
		else:
			_die()

func _contacts(dt: float) -> void:
	var f: Vector3 = player.fwd()
	var rt: Vector3 = player.right()
	for r in raiders:
		if r.dead or not world.same(r.area, player.area):
			continue
		var gap: Vector3 = world.between(player, r)
		if r.long > 0.0:
			gap += r.nearest(player.pos) - r.pos
		var d := K.flat(gap)
		var l := d.length()
		if l > 45.0 or absf(gap.y) > 2.0 + r.rad:
			continue
		var n := d / l if l > 0.01 else rt
		# cutting through the group at speed puts them off their stride
		if l < 9.0 and r.spook_t <= 0.0 and player.speed() > 56.0 and (player.vel - r.vel).length() > 14.0:
			r.spook_t = 1.6
			r.rattle(0.38, player.pos)
		if player.hot() and r.state != "burning":
			var power: float = 0.5 + 0.6 * player.heat / 100.0
			var held: bool = player.has_raider() and player.hook == r
			var cooked := 0.0
			# grabbed and dragged in close: open the throttle and roast it
			if held and l < T.v.burn_range + r.rad - 2.3:
				cooked = T.v.burn_rate * T.v.burn_held * power * (1.6 if player.turbo_on else 0.5)
			elif l < 2.7 + r.rad:
				cooked = T.v.burn_rate * power * (1.4 if player.turbo_on else 0.7)
			# the flamethrower straight out of the back
			if player.turbo_on and not held:
				var back := -d.dot(f)
				if back > 0.0 and back < T.v.jet_length and absf(d.dot(rt)) < 2.6 + back * 0.28:
					cooked = maxf(cooked, T.v.flame_burn * 1.3 * power)
			if cooked > 0.0:
				r.add_heat(cooked * dt)
				if l < T.v.burn_range + r.rad - 2.3:
					player.cool(T.v.burn_cool * dt)
				if randf() < dt * 45.0:
					fx.burst(r.spot() + Vector3.UP * 1.5, 3, K.ORANGE, 12)
		if l < 1.6 + r.rad:
			# they are the heavy ones, so Luke does most of the bouncing
			var push: float = 1.6 + r.rad - l
			player.pos -= n * push * 0.6
			r.pos += n * push * 0.4
			var closing: float = (player.vel - r.vel).dot(n)
			if closing > 0.0:
				player.vel -= n * closing * 0.75
				r.shove(n * closing * (1.5 if player.sliding else 1.0), player.vel.dot(n) > 32.0)
				if closing > 9.0:
					sfx.play("clang")
					shake(0.25)
					player.hurt(minf(closing * 0.15, 7.0)) # a twin coming the other way shouldn't be the end of him
					fx.burst(player.spot() + n * 1.5 + Vector3.UP, 10, K.GOLD, 15)
	# a raider thrown into its mates takes them down with it
	for a in raiders:
		if a.dead or not a.loose():
			continue
		if _hits_boss(a):
			continue
		if a.state == "tumble":
			_bowl(a)
			continue
		for b in raiders:
			if b == a or b.kind == "boss" or b.dead or b.area != a.area or a.pos.distance_squared_to(b.pos) > pow(a.rad + b.rad + 0.1, 2.0):
				continue
			var bump: float = (a.vel - b.vel).length()
			if bump > 13.0:
				# knocks a mate over rather than blowing it up on the spot
				var away := K.flat(b.pos - a.pos).normalized()
				b.by_luke = maxf(b.by_luke, a.by_luke)
				b.damage += bump * T.v.crash_damage * 0.25 / b.tough
				b.shove(away * bump, false)
				b.unbalance(bump * 1.6, signf(away.dot(K.right(b.yaw))))
				a._crash(bump * T.v.crash_damage * 0.4, "PILE UP!")
				if a.dead:
					break
				if a.state != "held":
					a.unbalance(bump * 2.0, a.hit_side)

## The bosses in play. Usually one.
func chiefs() -> Array:
	return raiders.filter(func(r): return r.kind == "boss" and not r.dead)

## Anyone Luke has thrown, or is swinging, does a boss real damage.
func _hits_boss(a) -> bool:
	if a.by_luke <= 0.0 or a.state == "burning" or a.kind == "boss":
		return false
	for b in raiders:
		if b.kind != "boss" or b.dead or a.area != b.area or not b.solid():
			continue
		var gap: Vector3 = b.nearest(a.pos) - a.pos
		if absf(gap.y) > b.rad + 3.0 or K.flat(gap).length() > b.rad + a.rad + (1.6 if a.state == "tumble" else 0.4):
			continue
		if a.state == "held" and (a.vel - b.vel).length() < 12.0:
			continue # only rubbing shoulders
		if b.covered(a.pos):
			continue # one of the crew is in the way
		b.struck_by(a)
		return true
	return false

## A cartwheeling bike takes the legs out from under anyone it meets.
func _bowl(a) -> void:
	if a.chain >= int(T.v.tumble_chain) or a.tum_age < 0.1:
		return
	var reach: float = T.v.tumble_reach
	for b in raiders:
		if a.bowled_n >= int(T.v.tumble_mates) + (2 if a.kind == "bertha" else 0):
			return
		if b == a or b.kind == "boss" or b.dead or b.area != a.area or b.state in ["tumble", "burning"]:
			continue
		if a.pos.distance_squared_to(b.pos) > pow(reach + a.rad + b.rad - 4.6, 2.0) or (player.has_raider() and player.hook == b):
			continue
		var bump: float = (a.vel - b.vel).length()
		if bump < 9.0:
			continue
		var away := K.flat(b.pos - a.pos).normalized()
		b.by_luke = maxf(b.by_luke, a.by_luke)
		b.cause = "PILE UP!"
		b.vel = b.vel * 0.75 + a.vel * 0.3 + away * minf(bump * 0.35, 14.0)
		a.vel *= 0.88
		a.bowled_n += 1
		b.bowled(signf(away.dot(K.right(b.yaw))), a.chain + 1)
		sfx.play("clang")
		fx.burst(b.spot() + Vector3.UP * 1.5, 16, K.GOLD, 20)
		shake(0.25)

func wreck(r, label := "") -> void:
	if r.dead:
		return
	if r.kind == "boss":
		return
	r.dead = true
	player.drop(r)
	kills += 1
	combo = mini(combo + 1, 9) if combo_t > 0.0 else 1
	combo_t = 4.5
	if label == "":
		label = r.cause if r.cause != "" else "WRECKED!"
	if r.by_luke > 0.0:
		moment(r, 2, label)
		if pile > 1 and pile_t > 0.0:
			label = "%d BIKE PILE-UP!" % pile
	score_up(r.about.score, label + ("  x%d" % combo if combo > 1 else ""), K.GOLD)
	deck.log_it("wreck", [r.spot(), label, r.kind, r.by_luke > 0.0])
	fx.explode(r.spot() + Vector3.UP * 1.5, 1.7 * r.about.scale)
	shake(0.3)
	slow_t = 0.09
	_blast(r.spot(), r)
	r.queue_free()

func _blast(p: Vector3, skip) -> void:
	for o in raiders:
		if o == skip or o.dead:
			continue
		var d: Vector3 = o.spot() - p
		if d.length() < 10.0:
			d = K.flat(d)
			if skip and skip.by_luke <= 0.0:
				o.vel += d.normalized() * 5.0 # one of their own accidents: annoying, not fatal
				continue
			o.by_luke = maxf(o.by_luke, skip.by_luke if skip else 0.0)
			o.shove(d.normalized() * 34.0, true)
			o.add_heat(30.0, "CHAIN REACTION!")

## by_luke: he hit it himself. who: the raider who did, if one did.
func boom_drum(o: Dictionary, by_luke: bool, who = null) -> void:
	if o.dead:
		return
	world.break_obj(o)
	fx.explode(o.p + Vector3.UP, 1.0 if o.get("mine", false) else 1.4)
	for r in raiders:
		if not r.dead and r.spot().distance_to(o.p) < 10.0:
			if who == null or r == who or who.by_luke > 0.0:
				r.add_heat(200.0, "BOOM!")
			else:
				r.add_heat(20.0, "BOOM!") # singed by a mate's mistake
	if by_luke:
		player.heat = minf(99.0, player.heat + 15.0)

func fire_rocket(from, small := false) -> void:
	var r := Rocket.new()
	add_child(r)
	r.setup(self, from, player, small)
	rockets.append(r)
	sfx.play("launch")

func rocket_hit_luke(r) -> void:
	var hard: bool = not r.small
	fx.explode(r.pos, 1.3 if hard else 0.6)
	player.vel *= 0.3 if hard else 0.9
	if hard:
		player.let_go(false)
		if not player.vert_air and player.area < 2:
			player.vy = 7.0
			player.grounded = false
	player.hurt(r.power())
	shake(1.0 if hard else 0.4)
	say("ROCKET HIT!" if hard else "HIT!", K.PINK)

func nearest_raider(p: Vector3, far: float):
	var out = null
	for r in raiders:
		var d: float = r.spot().distance_to(p)
		if not r.dead and d < far:
			far = d
			out = r
	return out

## Raiders arrive and ride as packs. Losses are replaced by riders who catch up from far away.
func _spawn(dt: float) -> void:
	if state != "play" or peaceful:
		return
	spawn_t -= dt
	if level.get("boss", false):
		boss_t -= dt
		if boss == null and phase == "zone" and boss_t <= 0.0:
			_enter_boss()
	var want := 0
	if T.v.raider_count >= 1.0:
		want = maxi(1, int(level.size) + int(T.v.raider_count) - 8 + Levels.lap(zone) * 2)
	if level.get("boss", false) and phase != "zone" or boss != null and is_instance_valid(boss) and boss.get("alone"):
		want = 0 # nobody left who fancies it
	for r in raiders:
		if r.kind == "boss":
			continue
		if r.pos.distance_to(player.pos) > (240.0 if phase == "dash" else 600.0):
			r.dead = true
			r.queue_free()
	if spawn_t > 0.0 or raiders.size() - chiefs().size() >= want:
		return
	var groups := maxi(1, ceili(want / 12.0))
	while packs.size() < groups:
		var at := _far_spot()
		if phase == "dash":
			at = player.pos - player.fwd() * 60.0
		if not at.is_finite():
			return
		var k := Pack.new()
		k.setup(self, at, mini(player.area, 1))
		k.leader = boss if boss != null and boss.escorted else null
		packs.append(k)
		for i in ceili(float(want) / groups):
			_add_raider(k, k.slot_pos(i))
		spawn_t = 2.0
		return
	spawn_t = 2.2 if boss == null else boss.crew_gap() # a boss never runs short of crew for long
	var pk = packs[0]
	for k in packs:
		if _count(k) < _count(pk):
			pk = k
	# join from behind the pack if Luke can't see it happen
	var spot: Vector3 = pk.pos - K.fwd(pk.yaw) * 55.0
	var sight: Vector3 = K.flat(spot - player.pos)
	if world.rho(spot) > -15.0 or sight.length() < 90.0 or (sight.length() < 260.0 and sight.normalized().dot(player.fwd()) > 0.35):
		spot = _far_spot()
	if phase == "dash":
		spot = pk.pos - K.fwd(pk.yaw) * 25.0
		if world.depth(spot, 1) < 4.0 or pk.area != 1:
			return
	if spot.is_finite():
		_add_raider(pk, spot)

func _count(k) -> int:
	return raiders.filter(func(r): return r.pack == k and not r.dead).size()

## Somewhere open, a good way off and out of sight.
func _far_spot() -> Vector3:
	for i in 30:
		var a := randf() * TAU
		var p: Vector3 = K.flat(player.pos) + Vector3(cos(a), 0, sin(a)) * randf_range(190.0, 320.0)
		if world.rho(p) < -30.0 and not world.ter.in_park(p, 5.0) and (p - player.pos).normalized().dot(player.fwd()) < 0.35:
			return p
	return Vector3.INF

func _add_raider(k, at: Vector3) -> void:
	var used := []
	var have := {}
	for r in raiders:
		if r.dead or r.kind == "boss":
			continue
		have[r.kind] = have.get(r.kind, 0) + 1
		if r.pack == k:
			used.append(r.slot)
	var i := 0
	while used.has(i):
		i += 1
	# send whichever kind this level is shortest of
	var kind := "bruiser"
	var short := -INF
	for f in level.foes:
		var gap: float = float(level.foes[f]) - have.get(f, 0) + (0.3 if f == "bruiser" else 0.0)
		if gap > short:
			short = gap
			kind = f
	var n := Raider.new()
	add_child(n)
	n.setup(self, kind)
	n.pack = k
	n.slot = i
	n.area = k.area
	n.pos = K.flat(at)
	n.pos.y = world.ground(n.pos, n.area)
	n.vel = k.vel
	n.yaw = k.yaw
	n.shooter_t = randf_range(2.0, 5.0)
	n.transform = world.place(n.pos, n.area, n.yaw)
	n.at = n.position
	raiders.append(n)

func _enter_boss() -> void:
	var from := _far_spot()
	if not from.is_finite():
		return
	boss = BOSSES[level.boss].new()
	add_child(boss)
	boss.setup(self, level.boss)
	boss.pos = K.flat(from)
	boss.yaw = K.yaw_of(player.pos - from)
	boss.vel = K.fwd(boss.yaw) * 50.0
	boss.transform = world.place(boss.pos, 0, boss.yaw)
	boss.at = boss.position
	raiders.append(boss)
	sfx.play("gate")
	say(boss.title + "!", K.ORANGE, 2.4)
	if boss.escorted:
		for k in packs:
			k.leader = boss

func _camera(dt: float, stopped: bool) -> void:
	var p: Vector3 = player.pos
	if state in ["title", "intro"]:
		if state == "title":
			intro.title_camera(cam)
		else:
			intro.camera(cam, dt)
		shake_amt = maxf(0.0, shake_amt - dt * 2.4)
		flames.draw()
		oil.draw()
		glints.draw()
		player.scarf.draw(cam.position, player.heat / 100.0, time)
		return
	cam.v_offset = 0.0
	cam.h_offset = 0.0
	if views.look_back(cam):
		flames.draw()
		oil.draw()
		glints.draw()
		player.scarf.draw(cam.position, player.heat / 100.0, time)
		return
	if stopped:
		dt = 0.0
	var sp: float = player.speed()
	var want: float = player.yaw
	if sp > 12.0:
		want = lerp_angle(want, K.yaw_of(player.vel), 0.35)
	cam_yaw = lerp_angle(cam_yaw, want, 1.0 - exp(-T.v.cam_follow * dt))
	cam_y = lerpf(cam_y, p.y, 1.0 - exp(-9.0 * dt))
	# on the vert ramp, "up" tips over with the surface
	var lean: Basis = world.frame(p, player.area)
	if player.vert_air and world.wall(p, player.area):
		# above the lip, ease back towards level so the arena swings into view on the way down
		var out: Vector3 = world.out
		var high := clampf((world.over - world.tall * PI * 0.5) / 12.0, 0.0, 1.0)
		lean = Basis(out.cross(Vector3.UP).normalized(), lerpf(PI * 0.5, 0.75, high))
	cam_up = cam_up.slerp(lean, 1.0 - exp(-10.0 * dt)).orthonormalized()
	var f := K.fwd(cam_yaw)
	var fast := clampf(sp / maxf(T.v.top_speed, 1.0), 0.0, 1.2)
	var mid: Vector3 = world.lift(K.flat(p), player.area)
	# pull back and frame both riders while one is on the scarf
	var duel := 0.0
	var side := Vector3.ZERO
	if player.has_raider() and not player.hook.dead:
		var gap: Vector3 = K.flat(player.hook.pos - p)
		duel = 1.0 - clampf((gap.length() - 10.0) / 14.0, 0.0, 1.0)
		if player.hook.kind == "boss":
			duel *= 1.7
		side = gap * 0.5
		if player.hook.long > 0.0: # out and away from the hull, with room to see what he's pulling on
			duel = 1.25
			side = -K.flat(player.hook.nearest(p) - p).normalized() * 7.0
	cam_duel = lerpf(cam_duel, maxf(duel, cam_room), 1.0 - exp(-4.0 * dt))
	cam_side = cam_side.lerp(side * duel, 1.0 - exp(-4.0 * dt))
	mid += cam_up * cam_side
	var back: Vector3 = -f * T.v.cam_dist * (1.0 + 0.55 * cam_duel)
	# if a raider rides into the gap between the camera and Luke, rise up and look over it
	var blocked := 0.0
	for r in raiders:
		if r.dead or r.area != player.area or (player.has_raider() and r == player.hook):
			continue
		var gap2: Vector3 = K.flat(r.pos - p)
		var behind := -gap2.dot(f)
		if behind > 1.0 and behind < T.v.cam_dist + 5.0:
			blocked = maxf(blocked, 1.0 - clampf((absf(gap2.dot(K.right(cam_yaw))) - 3.0) / 4.0, 0.0, 1.0))
	cam_over = lerpf(cam_over, blocked, 1.0 - exp(-(5.0 if blocked > cam_over else 2.0) * dt))
	if player.area == 1:
		var at := K.flat(p) + back
		var room: float = world.depth(at, 1)
		if room < 1.5:
			back += world.wall_normal(at, 1) * (1.5 - room)
	cam.position = mid + cam_up * (back + Vector3.UP * (cam_y + T.v.cam_height + 3.0 * cam_duel + 6.0 * cam_over))
	var under: float = world.ground(cam.position, mini(player.area, 1)) if world.rho(cam.position) < 0.0 else 0.0
	cam.position.y = maxf(cam.position.y, under + 2.2)
	cam.look_at(mid + cam_up * (f * 9.0 + Vector3.UP * (cam_y + 1.9)), cam_up * Vector3.UP)
	cam_roll = lerpf(cam_roll, player.bank / 0.85, 1.0 - exp(-6.0 * dt))
	cam.rotate_object_local(Vector3.FORWARD, deg_to_rad(-T.v.cam_tilt) * cam_roll)
	shake_amt = maxf(0.0, shake_amt - dt * 3.0)
	var s: float = shake_amt * T.v.cam_shake * 0.35 + (0.03 * T.v.cam_shake if player.turbo_on and dt > 0.0 else 0.0)
	cam.position += Vector3(randf_range(-s, s), randf_range(-s, s) * 0.6, randf_range(-s, s))
	cam.fov = lerpf(cam.fov, clampf(T.v.cam_fov + T.v.cam_fov_speed * fast * fast, 30, 140), 1.0 - exp(-6.0 * dt))
	flames.draw()
	oil.draw()
	glints.draw()
	player.scarf.draw(cam.position, player.heat / 100.0, time)
