extends "boss.gd"
## Commander Redline's Juggernaut: forty metres of it, powered by three cores full of the crystals Luke has been delivering.
## Ordinary hits hardly scratch it. The cores are the way in:
##   Each sits behind a hatch. Stella opens them one at a time from inside; a trooper or a returned rocket opens one too.
##   Hook an open core and pull. Gemma hooks the other side and hauls the opposite way until it tears out.
## With all three gone it goes berserk, and there's one way to finish it: hook Gemma, and be thrown straight through it.

const Friend = preload("friend.gd")
const CORES := [["LEFT CORE", Vector3(-4.75, 11.3, 1.5), PI], ["RIGHT CORE", Vector3(4.75, 11.3, 1.5), 0.0], ["REAR CORE", Vector3(0, 8.0, 16.0), -PI * 0.5]]
const FLOOR := [12.0, 16.0, 42.0, 72.0] # the bar can't drop past here until the next core is out
const SHUT := 0
const OPEN := 1
const GONE := 2

var cores: Array[Node3D] = []
var hatches: Array[MeshInstance3D] = []
var state_of := [0, 0, 0]
var open_t := [0.0, 0.0, 0.0]
var hatch_t := 10.0 # until Stella gets another open
var tied_to := -1
var rip := 0.0
var gemma = null
var line: MeshInstance3D
var aim_yaw := 0.0
var flames: Array[MeshInstance3D] = []
var screen: MeshInstance3D
var screen_m: StandardMaterial3D
var bolts := 0
var bolt_t := 0.0
var final := false
var throw_t := -1.0 # counts through the big throw
var scrap: Array = []
var said_t := 12.0
var last_attack := ""
var charge_t := 0.0 # until it may charge again

func setup(game, _k: String) -> void:
	g = game
	kind = "boss"
	casting = "juggernaut"
	title = "THE JUGGERNAUT"
	about = {"scale": 1.0, "tough": 1.0, "weight": 60.0, "fast": 0.9, "agile": 0.4, "hit": 2.0, "reach": 1.6, "gap": 1.4, "score": 0, "hull": "e8ecf8", "lamp": "ff2a3a"}
	rad = 10.0
	long = 9.0
	weight = 60.0
	stamina = 2.6
	escorted = false
	tall = 16.0
	lamp_c = Color("ff2a3a")
	body = Node3D.new()
	add_child(body)
	skin = Node3D.new()
	body.add_child(skin)
	skin.name = "Skin"
	var paint: ShaderMaterial = g.look.one("paint")
	bits = [Models.put(skin, Models.mesh("bosses", "jug"), paint, 8)]
	for l in CORES:
		var n := Node3D.new()
		n.position = l[1]
		n.rotation.y = l[2]
		skin.add_child(n)
		bits.append(Models.put(n, Models.mesh("bosses", "core"), paint, 8))
		var c := Models.put(n, Models.mesh("bosses", "hatch"), paint, 8)
		bits.append(c)
		hatches.append(c)
		cores.append(n)
	for b in bits:
		b.set_instance_shader_parameter("rim", Color(1.0, 0.45, 0.4, 0.75))
	for s in [-1.0, 1.0]: # what comes out of the turbines if you sit behind
		var f := Models.put(skin, Models.mesh("luke", "jet"), g.look.one("jet"), 8)
		f.position = Vector3(7.4 * s, 9.4, 12.6)
		f.rotation.x = 0.30
		f.scale = Vector3(2.3, 2.3, 1.0)
		f.extra_cull_margin = 40.0
		f.set_instance_shader_parameter("heat", 0.6)
		f.set_instance_shader_parameter("push", 1.0)
		flames.append(f)
	# his face on the bow
	screen = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(5.0, 5.0)
	screen.mesh = q
	screen_m = StandardMaterial3D.new()
	screen_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	screen_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	screen_m.albedo_color = Color(1.25, 1.0, 1.05)
	screen.material_override = screen_m
	screen.position = Vector3(0, 12.25, -8.75)
	screen.rotation = Vector3(deg_to_rad(-18.0), PI, 0)
	screen.layers = 8
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	skin.add_child(screen)
	bat = Node3D.new()
	skin.add_child(bat)
	bat.name = "Bat"
	line = K.put(self, K.box(19.0, 0.15, 110.0), K.glow(Color(1, 0.15, 0.1, 0.35), true), Vector3(0, 0.3, -74))
	line.visible = false

func go(m: String, t: float) -> void:
	super(m, t)
	line.visible = m == "rev"

func left() -> int:
	return state_of.count(SHUT) + state_of.count(OPEN)

## The bar only gives way a core at a time.
func take(amount: float, why := "", points := 0) -> void:
	if throw_t < 1.0:
		amount = minf(amount, maxf(0.0, hp - float(FLOOR[left()])) * stamina / T.v.boss_damage)
	super(amount, why, points)

# ---------------------------------------------------------------- the cores

## Which core is nearest to this spot on the map.
func core_at(p: Vector3) -> int:
	var d := K.flat(p - pos)
	var x := d.dot(K.right(yaw))
	var z := -d.dot(K.fwd(yaw))
	if z > 13.0 and absf(x) < z * 0.9:
		return 2
	return 0 if x < 0.0 else 1

## Whichever one Luke is on. It's settled when he hooks it, so he can swing as wide as he likes while he pulls.
func his() -> int:
	return tied_to if tied_to >= 0 and g.player.has_raider() and g.player.hook == self else core_at(g.player.pos)

func grabbed() -> void:
	super()
	tied_to = core_at(g.player.pos)

func ripe(p: Vector3) -> bool:
	return state_of[core_at(p)] == OPEN

func tie_point() -> Vector3:
	return cores[his()].global_transform * Vector3(4.4, 0, 0)

func tie_ahead() -> float:
	return -30.0 if his() == 2 else -1.5

func open_up(i: int, t: float) -> void:
	if state_of[i] == GONE:
		return
	if state_of[i] == SHUT:
		g.sfx.play("gate")
		g.fx.burst(cores[i].global_position, 24, K.TEAL, 26)
	state_of[i] = OPEN
	open_t[i] = t

func tear(i: int) -> void:
	state_of[i] = GONE
	rip = 0.0
	var p = g.player
	var x := cores[i].global_transform
	cores[i].visible = false
	var m := Models.put(g, Models.mesh("bosses", "core"), g.look.one("paint"), 8)
	m.global_transform = x
	var away: Vector3 = (x.basis * Vector3.RIGHT).normalized()
	scrap.append({"node": m, "v": away * 30.0 + vel * 0.5 + Vector3.UP * 20.0, "t": 0.0})
	p.drop(self)
	gemma.hold_on = null
	g.slow_t = 0.7
	g.shake(1.5)
	g.flash = 0.4
	g.sfx.play("boom")
	for k in 4:
		g.fx.explode(x.origin + Vector3(randf_range(-4, 4), randf_range(-3, 4), randf_range(-4, 4)), 2.0)
	g.fx.debris(x.origin, 40, K.TEAL)
	g.world.spill(p.pos + p.fwd() * 30.0, 12)
	g.moment(self, 6, "CORE RIPPED OUT!")
	g.score_up(5000, "%s RIPPED OUT!" % CORES[i][0], K.TEAL)
	go("stunned", 2.6)
	hatch_t = 9.0
	var n := left()
	super.take(maxf(0.0, hp - [12.0, 33.0, 66.0][n]) * stamina / T.v.boss_damage)
	if n == 2:
		g.radio("REDLINE", "That is Turbo Command property!")
		g.radio("GEMMA", "Finders keepers, Commander.")
	elif n == 1:
		g.radio("REDLINE", "I made you, Luke! That bike has MY name on it!")
		g.radio("COMMAND", "One more core! I'm on the last lock!")
	else:
		_berserk()

func _berserk() -> void:
	final = true
	gemma.ready_to_throw = true
	g.radio_q.clear()
	g.radio("REDLINE", "NO! All units... anybody... COLLECT THOSE CRYSTALS!")
	g.radio("GEMMA", "He's wide open, handsome. Hook me. I'll throw you right through him.")
	g.radio("COMMAND", "That is the worst plan I've ever heard. DO IT!")

func struck_by(a) -> void:
	if dead or mode == "dying" or a.dead:
		return
	var i := core_at(a.pos)
	g.sfx.play("bonk")
	g.shake(0.5)
	g.wreck(a, "STRIKE!")
	g.fx.explode(cores[i].global_position, 1.4)
	take(T.v.boss_strike * 0.7)
	if state_of[i] == SHUT and not final:
		open_up(i, 15.0)
		g.say("HATCH BLOWN!  HOOK THE CORE", K.TEAL, 1.6)

func blast(amount: float, _label: String) -> void:
	var i := core_at(struck_at)
	g.fx.explode(struck_at, 0.9)
	take(T.v.boss_missile * (0.6 if amount < 100.0 else 3.0), "RETURN TO SENDER!", 200)
	if amount >= 100.0 and state_of[i] == SHUT and not final:
		open_up(i, 15.0)
		g.say("HATCH BLOWN!  HOOK THE CORE", K.TEAL, 1.6)

func _held(dt: float, p) -> void:
	if not (p.has_raider() and p.hook == self):
		held_t = 0.0
		rip = maxf(0.0, rip - dt * 0.15)
		steady = 100.0
		if gemma != null:
			gemma.hold_on = null
		return
	held_t += dt
	steady = 100.0 * (1.0 - rip)
	var i := his()
	if state_of[i] != OPEN:
		if held_t > 0.5:
			p.drop(self)
			g.say("HATCH IS SHUT!" if state_of[i] == SHUT else "THAT ONE'S GONE!", K.ORANGE)
			g.sfx.play("clang")
		return
	open_t[i] = maxf(open_t[i], 2.0)
	p.hook_t = minf(p.hook_t, 1.0) # as long as it takes
	if gemma != null:
		gemma.hold_on = cores[i].global_transform * Vector3(-3.0, 0.5, 0)
	var together: bool = gemma != null and K.flat(gemma.pos - pos).length() < 60.0
	rip += dt * (0.21 if together else 0.09) * (1.0 + 0.5 * p.strain + (0.45 if p.turbo_on else 0.0))
	if rip >= 1.0:
		tear(i)
		return
	if held_t > 0.3 and fmod(held_t, 0.5) < dt:
		g.fx.burst(tie_point(), 10, K.TEAL, 20)
		g.shake(0.2)

## The pulling is counted in _held, because it's a job for two.
func unbalance(_amount: float, _side: float) -> void:
	pass

func tug_tip() -> String:
	return "PULL!  GEMMA'S GOT THE OTHER END" if state_of[his()] == OPEN else "SHUT TIGHT!"

func add_heat(a: float, _why := "") -> void:
	take(a / 80.0 * T.v.boss_burn * 0.4)

func covered(_from: Vector3) -> bool:
	return false

func want_side() -> float: # for whoever's steering: where the open core is
	for i in 3:
		if state_of[i] == OPEN:
			return [-1.0, 1.0, 0.0][i]
	return 1.0

# ---------------------------------------------------------------- the big finish

func throw_luke() -> void:
	if throw_t >= 0.0:
		return
	throw_t = 0.0
	g.radio_q.clear()
	g.radio("GEMMA", "Hold on to your scarf!")
	g.sfx.play("whip")

func _throw(dt: float, p) -> void:
	var was := throw_t
	throw_t += dt
	p.caught = minf(p.caught, 80.0)
	if throw_t < 1.0:
		# round they go, once, picking up speed
		g.cam_room = 1.0
		p.heat = lerpf(p.heat, 96.0, 1.0 - exp(-3.0 * dt))
		var to := K.flat(pos - p.pos).normalized()
		p.vel = p.vel.lerp(to * 80.0, 1.0 - exp(-3.0 * dt))
		p.yaw = lerp_angle(p.yaw, K.yaw_of(p.vel), 1.0 - exp(-8.0 * dt))
		if randf() < dt * 60.0:
			g.fx.burst(p.spot() + Vector3.UP * 1.5, 3, K.TEAL, 20)
		return
	if was < 1.0:
		p.let_go(false)
		g.sfx.play("sling")
		g.shake(1.2)
		g.flash = 0.4
		g.say("REDLINE!", K.PINK, 2.0)
	var d := K.flat(pos - p.pos)
	var l := d.length()
	p.heat = 97.0
	p.cutout = 0.0
	if throw_t < 90.0:
		p.vel = d.normalized() * 150.0
		p.yaw = K.yaw_of(p.vel)
		p.grounded = false
		p.vy = 0.0
		p.pos.y = lerpf(p.pos.y, 7.5, 1.0 - exp(-5.0 * dt))
		if randf() < dt * 90.0:
			g.fx.burst(p.spot() + Vector3.UP, 4, K.ORANGE, 24)
		if l < 14.5 or throw_t > 5.0:
			throw_t = 100.0
			g.slow_t = 1.4
			g.shake(1.6)
			g.flash = 1.0
			for k in 8:
				g.fx.explode(at + Vector3(randf_range(-9, 9), randf_range(3, 13), randf_range(-14, 14)), 2.6)
			g.fx.debris(at + Vector3.UP * 8.0, 60, K.TEAL)
			g.moment(self, 9, "STRAIGHT THROUGH!")
			p.vel = p.vel.normalized() * 110.0
			super.take(999.0, "STRAIGHT THROUGH!", 10000)

# ---------------------------------------------------------------- talking

func goal() -> String:
	if throw_t >= 0.0:
		return "HOLD ON!"
	if final:
		return "HOOK GEMMA!"
	for i in 3:
		if state_of[i] == OPEN:
			return ["HOOK THE LEFT CORE", "HOOK THE RIGHT CORE", "HOOK THE CORE AT THE BACK"][i]
	return "THROW A TROOPER AT IT"

func _tips() -> Array:
	if final:
		return ["Hook Gemma, Luke! She's right beside you!"]
	return ["Get alongside an open core, hook it and pull!", "Throw a trooper at him! It'll blow a hatch open!", "Whip his big rockets back at him!"]

func _lose_part() -> void:
	if parts > 0:
		g.part_off(self, at + Vector3.UP * 12.0, "HE'S LOSING POWER!")

func _last_words() -> void:
	g.radio_q.clear()
	g.radio("REDLINE", "Courier... comes from a word meaning... to RUN...")
	if gemma != null:
		gemma.ready_to_throw = false

# ---------------------------------------------------------------- driving

func tick(dt: float) -> void:
	if gemma == null:
		gemma = Friend.new()
		g.add_child(gemma)
		gemma.setup(g, "friend")
		gemma.boss = self
		var p = g.player
		gemma.pos = K.flat(p.pos) + p.right() * 22.0 - p.fwd() * 20.0
		gemma.pos.y = g.world.ground(gemma.pos)
		gemma.vel = p.vel
		gemma.yaw = p.yaw
		gemma.transform = g.world.place(gemma.pos, 0, gemma.yaw)
		g.pals.append(gemma)
	if mode != "dying":
		_hatches(dt)
		if throw_t >= 0.0:
			_throw(dt, g.player)
	super(dt)
	if dead:
		return
	for s in scrap.duplicate():
		s.t += dt
		s.v.y -= 30.0 * dt
		s.node.position += s.v * dt
		s.node.rotate_object_local(Vector3(1, 0.4, 0.2).normalized(), dt * 6.0)
		if s.node.position.y < 1.5 and s.v.y < 0.0:
			s.v = Vector3(s.v.x * 0.7, -s.v.y * 0.45, s.v.z * 0.7)
		if s.t > 3.0:
			g.fx.explode(s.node.position, 1.6)
			s.node.queue_free()
			scrap.erase(s)

func _exit_tree() -> void:
	for s in scrap:
		if is_instance_valid(s.node):
			s.node.queue_free()

func _hatches(dt: float) -> void:
	said_t -= dt
	charge_t -= dt
	if final:
		return
	var any := false
	for i in 3:
		if state_of[i] == OPEN:
			any = true
			open_t[i] -= dt
			if open_t[i] <= 0.0:
				state_of[i] = SHUT
				hatch_t = 5.0
				g.sfx.play("clang")
	if any:
		return
	hatch_t -= dt
	if hatch_t <= 0.0:
		hatch_t = 6.0
		var can := []
		for i in 3:
			if state_of[i] == SHUT:
				can.append(i)
		if can.is_empty():
			return
		var pick: int = can.pick_random()
		open_up(pick, 19.0)
		g.say(["LEFT HATCH OPEN!", "RIGHT HATCH OPEN!", "REAR HATCH OPEN!"][pick], K.TEAL, 1.6)
		if g.radio_q.is_empty() and said_t <= 0.0:
			said_t = 16.0
			g.radio("COMMAND", ["Left hatch is open! Go, Luke!", "Right hatch! It won't stay open long!", "The one at the back! Mind his exhaust!"][pick])

func _drive(dt: float, p, d: Vector3, dist: float) -> void:
	var fast: float = T.v.boss_speed * ([0.78, 0.84, 0.92][stage() - 1] if not final else 1.0)
	match mode:
		"chase":
			agile = 17.0
			var home: Vector3 = p.pos + p.vel * clampf(dist / 80.0, 0.0, 1.4)
			if dist < 55.0:
				home = pos + K.fwd(yaw) * 60.0 + K.right(yaw) * sin(g.time * 0.35) * 40.0 # rolls straight on through
			if g.world.rho(pos + K.fwd(yaw) * 80.0) > -20.0:
				home = Vector3.ZERO # turns back towards the middle in good time
			var line_up := K.flat(home - pos).normalized()
			if dist < 170.0 and p.speed() > 15.0 and home != Vector3.ZERO:
				# falls in beside him rather than turning to face him, so there's always a side to get at
				line_up = line_up.slerp(p.vel.normalized(), 0.75 if line_up.dot(p.vel) > -0.9 * p.speed() else 0.3).normalized()
			want = line_up * fast * (1.3 if dist > 150.0 else 1.0)
			if next_move <= 0.0 and throw_t < 0.0:
				_choose(p, d, dist)
		"rev":
			want = K.fwd(aim_yaw) * 8.0
			agile = 50.0
			var lead := K.yaw_of(p.pos + p.vel * clampf(dist / 95.0, 0.0, 1.0) * 0.8 - pos)
			aim_yaw = lerp_angle(aim_yaw, lead, 1.0 - exp(-(2.0 if mt > 0.7 else 0.0) * dt))
			if mt <= 0.0:
				vel = K.fwd(aim_yaw) * 92.0
				go("charge", 2.2)
				g.sfx.play("gate")
				g.shake(0.6)
		"charge":
			want = K.fwd(aim_yaw) * 92.0
			agile = 80.0
			g.shake(dt * 2.0)
			if g.world.rho(pos + K.fwd(yaw) * 18.0) > 4.0 or mt <= 0.0:
				vel *= 0.5
				go("chase", 0.0)
				next_move = _rest()
		"blaze", "heat":
			want = vel.normalized() * fast
			if mode == "heat" and mt <= 0.0:
				go("blaze", 1.7)
				g.sfx.play("ignite")
			elif mode == "blaze":
				var z := -d.dot(K.fwd(yaw))
				var x := absf(d.dot(K.right(yaw)))
				if z > 12.0 and z < 46.0 and x < 13.0 and p.pos.y < 9.0 and g.world.same(area, p.area):
					p.hurt(20.0 * dt)
					if randf() < dt * 12.0:
						g.shake(0.2)
				if mt <= 0.0:
					go("chase", 0.0)
					next_move = _rest()
	if bolts > 0:
		bolt_t -= dt
		if bolt_t <= 0.0:
			bolt_t = 0.55
			bolts -= 1
			var s := 1.0 if bolts % 2 else -1.0
			g.fire_rocket(self)
			var r = g.rockets[-1]
			r.pos = body.global_transform * Vector3(4.1 * s, 11.0, -17.0)
			r.vel = (p.spot() + p.vel * 0.3 - r.pos).normalized() * T.v.rocket_speed
			g.fx.burst(r.pos, 14, K.ORANGE, 18)

func _choose(p, d: Vector3, dist: float) -> void:
	next_move = 0.7
	if not g.world.same(area, p.area) or mode != "chase":
		return
	var z := -d.dot(K.fwd(yaw))
	var can := []
	if z > 12.0 and dist < 50.0:
		can = ["blaze", "blaze", "swarm"]
	else:
		if z < -10.0:
			can.append("cannons")
			can.append("cannons")
		if dist > 26.0:
			can.append("swarm")
		if stage() >= 2 and dist > 55.0 and dist < 190.0 and p.area == 0 and charge_t <= 0.0 and (not state_of.has(OPEN) or dist > 110.0):
			can.append("charge")
			can.append("charge")
	if can.is_empty():
		return
	var m: String = can.pick_random()
	if m == last_attack:
		m = can.pick_random()
	last_attack = m
	match m:
		"blaze":
			go("heat", 0.95)
			g.say("GET OUT FROM BEHIND HIM!", K.ORANGE, 1.1)
			g.sfx.play("rev")
		"cannons":
			bolts = 1 + stage()
			bolt_t = 0.4
			g.sfx.play("warn")
			next_move = _rest() * 1.1
		"swarm":
			salvo = 3 + 2 * stage()
			g.sfx.play("warn")
			next_move = _rest() * 1.1
		"charge":
			charge_t = 13.0
			aim_yaw = K.yaw_of(d)
			go("rev", 2.1)
			g.say("HE'S GOING TO CHARGE!", K.PINK, 1.3)
			g.sfx.play("rev")

## Nothing in the arena even slows it down.
func _bump(hit: Dictionary) -> void:
	match hit.kind:
		"bar":
			g.world.break_obj(hit.obj)
		"drum":
			g.world.break_obj(hit.obj)
			g.fx.explode(hit.obj.p + Vector3.UP, 1.2)
		"brick", "tower":
			g.smash(hit.obj, vel)
		"post":
			pass
		_:
			pos += hit.push * 0.6
			vel += hit.n * maxf(-vel.dot(hit.n), 0.0) * 1.05

func _move(dt: float) -> void:
	super(dt)
	for f in [Vector2(-14, 0), Vector2(-9, 7), Vector2(-9, -7), Vector2(9, 7), Vector2(9, -7)]:
		var hit: Dictionary = g.world.collide(pos - K.fwd(yaw) * f.x + K.right(yaw) * f.y, 4.0, null, area)
		if hit and hit.kind != "post":
			_bump(hit)

func _avoid() -> void:
	pass

# ---------------------------------------------------------------- looks

func _pose(dt: float) -> void:
	var face := aim_yaw if mode == "rev" else (K.yaw_of(vel) if vel.length() > 4.0 else yaw)
	yaw = lerp_angle(yaw, face, 1.0 - exp(-(2.4 if mode == "rev" else 1.3) * dt))
	transform = g.world.place(pos, area, yaw)
	at = position
	var buzz := 0.02 if mode in ["rev", "charge", "dying"] or final else 0.006
	body.rotation = Vector3(clampf(atan2(vy, maxf(vel.length(), 26.0)), -0.12, 0.12) + buzz * sin(g.time * 27.0), 0, buzz * sin(g.time * 21.0))
	_paint_up(g.time, dt)
	if mode == "dying" and randf() < dt * 10.0:
		g.fx.explode(at + Vector3(randf_range(-9, 9), randf_range(2, 14), randf_range(-14, 14)), 2.4)
	for i in 3:
		if state_of[i] == GONE and randf() < dt * 9.0:
			g.fx._put(g.fx.FIRE, cores[i].global_position + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)), Vector3.UP * 8.0 + vel * 0.7, randf_range(1.6, 2.6), 0.7, Color("ff7a1f"), 1.0, -5.0, 1.0, randf_range(-2, 2))
	if final and randf() < dt * 25.0:
		g.fx.smoke(at + Vector3(randf_range(-5, 5), 13, randf_range(-8, 8)), 1)

func _paint_up(t: float, dt: float) -> void:
	for b in bits:
		b.set_instance_shader_parameter("heat", (1.0 - hp / 100.0) * 0.5)
		b.set_instance_shader_parameter("flash", hit_flash * 0.6)
	for i in 3:
		cores[i].visible = state_of[i] != GONE
		hatches[i].visible = true
		# the lid swings up out of the way
		hatches[i].rotation.z = lerpf(hatches[i].rotation.z, 1.9 if state_of[i] == OPEN else 0.0, 1.0 - exp(-9.0 * dt))
		if state_of[i] == OPEN:
			bits[1 + i * 2].set_instance_shader_parameter("flash_c", Color(0.4, 1.0, 0.95, 1.0))
			bits[1 + i * 2].set_instance_shader_parameter("flash", 0.45 + 0.35 * sin(t * 12.0))
			bits[1 + i * 2].position.x = rip * 2.2 + (0.12 * sin(t * 40.0) if rip > 0.0 else 0.0)
	for f in flames:
		f.visible = true
		f.set_instance_shader_parameter("reach", {"blaze": 34.0, "heat": 7.0, "charge": 12.0}.get(mode, 2.6) * randf_range(0.88, 1.1))
	screen_m.albedo_texture = g.hud.face("REDLINE", g.hud.lips("REDLINE", g.radio_who == "REDLINE" and g.radio_t > 0.4, t))
	screen_m.albedo_color = Color(1.25, 1.0, 1.05) if randf() < 0.96 and not (final and randf() < 0.3) else Color(2.2, 0.8, 0.9)
	screen.visible = mode != "dying"

func wear() -> float:
	return hp + 1000.0 * (state_of[0] + 3 * state_of[1] + 9 * state_of[2]) + (100000.0 if mode == "blaze" else 0.0)

func as_was(worn: float, dt: float) -> void:
	mode = "blaze" if worn >= 100000.0 else "chase"
	worn = fmod(worn, 100000.0)
	hp = fmod(worn, 1000.0)
	var code := int(worn / 1000.0)
	for i in 3:
		state_of[i] = code % 3
		code /= 3
	_paint_up(g.deck.now, dt)

func draw_extra(hud, at_: Vector2, across: float) -> void:
	var c := at_ + Vector2(across + 78, 14)
	hud.plate(c + Vector2(-46, -62), 86, 124, K.ORANGE, K.PINK)
	hud.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -52), c + Vector2(16, -20), c + Vector2(16, 34), c + Vector2(-16, 34), c + Vector2(-16, -20)]), Color("5a6a9a"))
	for i in 3:
		var q: Vector2 = c + [Vector2(-24, 2), Vector2(24, 2), Vector2(0, 46)][i]
		var col := Color("3a3560")
		if state_of[i] == OPEN:
			col = K.TEAL if fmod(g.time, 0.36) < 0.2 else Color.WHITE
		elif state_of[i] == GONE:
			col = Color("ff5a1f").lerp(Color("5a1010"), 0.5 + 0.5 * sin(g.time * 9.0))
		hud.draw_circle(q, 13, Color("140a2e"))
		hud.draw_circle(q, 10, col)

func glow(gl) -> void:
	gl.shade(self, 15.0, 24.0)
	var x := body.global_transform
	for s in [-1.0, 1.0]:
		gl.halo(x * Vector3(7.4 * s, 9.6, 13.2), 8.0, Color(1.0, 0.45, 0.15), 0.85)
		gl.halo(x * Vector3(4.1 * s, 11.0, -16.6), 3.0, Color(1.0, 0.2, 0.2), 0.8)
	for i in 3:
		if state_of[i] == OPEN:
			gl.halo(x * (CORES[i][1] as Vector3), 9.0, Color(0.3, 1.0, 0.95), 0.8)
		elif state_of[i] == GONE:
			gl.halo(x * (CORES[i][1] as Vector3), 8.0, Color(1.0, 0.4, 0.1), 0.8)
