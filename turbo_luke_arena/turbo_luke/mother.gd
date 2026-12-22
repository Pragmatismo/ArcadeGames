extends "boss.gd"
## Big Bertha's Mother, in her armchair, on the back of a truck plated like a battleship.
## Nothing gets through the armour. Each of the six plates goes through three states:
##   on: hit it with something heavy (one of her own crew, a missile sent back, a tower) and it comes loose
##   loose: it hangs off, blinking. Hook it from that side and pull, and it rips clean away
##   gone: the furnace is showing. Now crew, missiles and jets really hurt her there, and so does yanking on her pipes
## Her moves: lean and slam sideways; an ovenful of missiles; fresh scones (mines) out of the back; a charge.

const PLATES := [ # what it's called, where it hangs, which way it faces, which model
	["LEFT WING", Vector3(-5.35, 4.5, -7.6), PI, "plate_side"], ["RIGHT WING", Vector3(5.35, 4.5, -7.6), 0.0, "plate_side"],
	["LEFT SIDE", Vector3(-5.75, 4.6, 7.1), PI, "plate_side"], ["RIGHT SIDE", Vector3(5.75, 4.6, 7.1), 0.0, "plate_side"],
	["NOSE", Vector3(0, 5.0, -13.1), PI * 0.5, "plate_end"], ["BACK DOOR", Vector3(0, 4.3, 14.1), -PI * 0.5, "plate_end"],
]
const ON := 2
const LOOSE := 1
const GONE := 0

var plates: Array[Node3D] = []
var hold := [2, 2, 2, 2, 2, 2]
var grip := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0] # small hits wear a plate's bolts down
var tied_to := -1
var rip := 0.0 # how far the hooked plate has come away, 0 to 1
var mum: Node3D
var ovens: Array[Node3D] = []
var line: MeshInstance3D
var aim_yaw := 0.0
var slam := 1.0 # which way she's about to swipe
var roll := 0.0
var clang_t := 0.0
var slam_hit := false
var scones := 0
var scone_t := 0.0
var scrap: Array = [] # plates on their way through the air
var ripped := 0

func setup(game, _k: String) -> void:
	g = game
	kind = "boss"
	casting = "mother"
	title = "BIG BERTHA'S MOTHER"
	about = {"scale": 1.0, "tough": 1.0, "weight": 16.0, "fast": 1.0, "agile": 0.5, "hit": 2.0, "reach": 1.6, "gap": 1.4, "score": 0, "hull": "7a2a6a", "lamp": "ffd45a"}
	rad = 5.4
	long = 8.6
	weight = 16.0
	stamina = 1.35
	tall = 9.0
	lamp_c = Color("ffd45a")
	axle = Vector2(2.5, 2.6)
	body = Node3D.new()
	add_child(body)
	skin = Node3D.new()
	body.add_child(skin)
	skin.name = "Skin"
	var paint: ShaderMaterial = g.look.one("paint")
	bits = [Models.put(skin, Models.mesh("bosses", "truck"), paint, 8)]
	mum = Node3D.new()
	mum.position = Vector3(0, 8.6, 5.8)
	mum.scale = Vector3.ONE * 1.12
	skin.add_child(mum)
	bits.append(Models.put(mum, Models.mesh("bosses", "r_mother"), paint, 8))
	for l in PLATES:
		var n := Node3D.new()
		n.position = l[1]
		n.rotation.y = l[2]
		skin.add_child(n)
		bits.append(Models.put(n, Models.mesh("bosses", l[3]), paint, 8))
		plates.append(n)
	for s in [-1.0, 1.0]:
		var o := Models.put(skin, Models.mesh("bosses", "rack"), paint, 8)
		o.position = Vector3(2.3 * s, 11.0, -1.6)
		o.visible = false
		ovens.append(o)
		bits.append(o)
	for b in bits:
		b.set_instance_shader_parameter("rim", Color(1.0, 0.62, 0.45, 0.8))
	bits[0].set_instance_shader_parameter("axles", Vector4(-7.6, 4.4, 0, 0))
	bat = Node3D.new()
	skin.add_child(bat)
	bat.name = "Bat"
	line = K.put(self, K.box(9.0, 0.15, 90.0), K.glow(Color(1, 0.15, 0.1, 0.4), true), Vector3(0, 0.3, -56))
	line.visible = false

func go(m: String, t: float) -> void:
	super(m, t)
	line.visible = m == "rev"

# ---------------------------------------------------------------- armour

## Which plate is nearest to this spot on the map.
func plate_at(p: Vector3) -> int:
	var d := K.flat(p - pos)
	var q := Vector3(d.dot(K.right(yaw)), 0, -d.dot(K.fwd(yaw)))
	var out := 0
	var far := INF
	for i in 6:
		var a: Vector3 = PLATES[i][1]
		var l := Vector2((q.x - a.x) * 1.6, q.z - a.z).length() if i < 4 else Vector2(q.x - a.x, (q.z - a.z) * 1.3).length() + 1.0
		if l < far:
			far = l
			out = i
	return out

## Whichever one Luke is on. It's settled when he hooks it, so he can swing as wide as he likes while he pulls.
func his() -> int:
	return tied_to if tied_to >= 0 and g.player.has_raider() and g.player.hook == self else plate_at(g.player.pos)

func grabbed() -> void:
	super()
	tied_to = plate_at(g.player.pos)

func ripe(p: Vector3) -> bool:
	return hold[plate_at(p)] != ON

func tie_point() -> Vector3:
	return plates[his()].global_position

func tie_ahead() -> float:
	return clampf(-(PLATES[his()][1] as Vector3).z, -long, long)

func loosen(i: int, why := "") -> void:
	if hold[i] != ON:
		return
	hold[i] = LOOSE
	g.sfx.play("clang")
	g.shake(0.6)
	g.fx.debris(plates[i].global_position, 16, K.GOLD)
	g.fx.burst(plates[i].global_position, 20, K.ORANGE, 22)
	g.score_up(400, why if why != "" else "PLATE LOOSE!  HOOK IT", K.GOLD)
	take(T.v.boss_strike * 0.2)

func tear(i: int) -> void:
	if hold[i] == GONE:
		return
	hold[i] = GONE
	ripped += 1
	rip = 0.0
	var p = g.player
	var n := plates[i]
	var away: Vector3 = (n.global_transform.basis * Vector3.RIGHT).normalized()
	var x := n.global_transform
	n.visible = false
	var m := Models.put(g, Models.mesh("bosses", PLATES[i][3]), g.look.one("paint"), 8)
	m.global_transform = x
	scrap.append({"node": m, "v": away * 26.0 + vel * 0.8 + Vector3.UP * 16.0, "t": 0.0, "hit": {}})
	p.drop(self)
	g.slow_t = 0.3
	g.shake(1.1)
	g.sfx.play("gate")
	g.fx.explode(x.origin, 1.5)
	g.fx.debris(x.origin, 26, Color("c060a8"))
	g.moment(self, 5, "RIPPED OFF!")
	g.score_up(1500, "%s RIPPED OFF!" % PLATES[i][0], K.TEAL)
	if not g.easy():
		g.world.spill(x.origin, 3)
	take(T.v.boss_strike * 0.45)
	if ripped == 1:
		g.radio("MOTHER", "That was a wedding present!")
		g.radio("COMMAND", "Her furnace is showing! Hit her there, Luke, while it's open!")
	elif ripped == 3:
		g.radio("MOTHER", "I can feel a draught.")

## Too high up and too proud for ordinary blows. What matters is where she's hit.
func struck_by(a) -> void:
	if dead or mode == "dying" or a.dead:
		return
	var i := plate_at(a.pos)
	match hold[i]:
		ON:
			_absorb(a)
			loosen(i)
		LOOSE:
			_absorb(a)
			tear(i)
		_:
			g.fx.explode(plates[i].global_position, 1.8)
			super(a)
			take(T.v.boss_strike * 0.3)

func _absorb(a) -> void:
	g.sfx.play("bonk")
	g.slow_t = 0.16
	g.wreck(a, "STRIKE!")

func _clang() -> void:
	if clang_t > g.time:
		return
	clang_t = g.time + 3.0
	g.say("ARMOURED!  KNOCK A PLATE LOOSE", K.ORANGE, 1.3)
	g.sfx.play("clang")

func add_heat(a: float, _why := "") -> void:
	if hold[his()] == GONE:
		take(a / 80.0 * T.v.boss_burn * 1.6)
		if randf() < 0.05:
			g.fx.burst(tie_point(), 6, K.ORANGE, 16)
	else:
		_clang()

func blast(amount: float, _label: String) -> void:
	var i := plate_at(struck_at)
	var hard := 0.36 if amount < 100.0 else 1.0
	g.fx.explode(plates[i].global_position, 0.8)
	if hold[i] == GONE:
		take(T.v.boss_missile * (1.6 if hard < 1.0 else 5.0), "INTO THE FURNACE!", 300)
	else:
		grip[i] -= hard
		g.score_up(150, "RETURN TO SENDER!", K.TEAL)
		if grip[i] <= 0.0:
			grip[i] = 1.0
			if hold[i] == ON:
				loosen(i)
			else:
				tear(i)

func _held(dt: float, p) -> void:
	if not (p.has_raider() and p.hook == self):
		held_t = 0.0
		rip = maxf(0.0, rip - dt * 0.8)
		steady = 100.0
		return
	held_t += dt
	var i := his()
	steady = 100.0 * (1.0 - rip)
	if hold[i] == ON:
		if held_t > 0.55:
			p.drop(self)
			_clang()
			p.vel += K.flat(p.pos - pos).normalized() * 9.0
	elif held_t > T.v.boss_grip * 1.3:
		p.drop(self)
		g.say("SHOOK YOU OFF!", K.ORANGE)

## All the pulling goes into whatever the scarf is tied to.
func unbalance(amount: float, _side: float) -> void:
	if mode == "dying":
		return
	var i := his()
	if hold[i] == ON:
		return
	rip += amount / maxf(T.v.topple_rate, 1.0) / (0.75 if hold[i] == LOOSE else 1.15)
	if rip >= 1.0:
		rip = 0.0
		if hold[i] == LOOSE:
			tear(i)
		else:
			g.player.drop(self)
			g.fx.explode(plates[i].global_position, 1.5)
			g.fx.debris(plates[i].global_position, 20, K.ORANGE)
			g.shake(0.7)
			g.sfx.play("boom")
			take(T.v.boss_spin * 1.1, "PIPES PULLED OUT!", 700)

func tug_tip() -> String:
	return ["RIP HER PIPES OUT!", "RIP IT OFF!", "IT'S BOLTED ON!"][hold[his()]]

func covered(_from: Vector3) -> bool:
	return false

# ---------------------------------------------------------------- telling the player

func goal() -> String:
	if hold.has(LOOSE):
		return "HOOK THE LOOSE PLATE"
	if hold.has(GONE):
		return "HIT HER WHERE IT GLOWS"
	return "KNOCK A PLATE LOOSE"

func _tips() -> Array:
	if hold.has(LOOSE):
		return ["There's a plate hanging off her! Hook it and pull!"]
	if hold.has(GONE):
		return ["Get on her open side, Luke! Burn that furnace!", "Throw something in where the armour's gone!"]
	return ["Throw one of her crew at the armour. It'll shake a plate loose!", "Whip her missiles back at her!", "Get her to swipe at you next to a tower!"]

func _lose_part() -> void:
	g.part_off(self, at + Vector3.UP * 9.0, "THERE GOES THE GOOD CHINA!")
	if parts == 2:
		for o in ovens:
			o.visible = true
		g.radio("MOTHER", "Right. Oven's on.")
		g.radio("COMMAND", "She's got missiles in there! Q and E, Luke, send them back!")
	elif parts == 1:
		for i in 6:
			loosen(i, "HER ARMOUR'S COMING APART!")
		g.radio("MOTHER", "Now you've made me put my knitting down.")
		g.radio("COMMAND", "Every plate's shaking loose! Rip them off, Luke!")

func _last_words() -> void:
	g.radio("MOTHER", "Well! I've never been so... Bertha, fetch my coat.")

# ---------------------------------------------------------------- driving

func _drive(dt: float, p, d: Vector3, dist: float) -> void:
	var fast: float = T.v.boss_speed * [0.98, 1.04, 1.18][stage() - 1]
	var side := signf(d.dot(K.right(yaw)))
	var across := absf(d.dot(K.right(yaw)))
	var along := d.dot(K.fwd(yaw))
	match mode:
		"chase":
			var s := signf(p.right().dot(pos - p.pos))
			var home: Vector3 = p.pos + p.vel * clampf(dist / 90.0, 0.0, 1.1) + p.right() * (s if s != 0.0 else 1.0) * 19.0
			want = K.flat(home - pos).normalized() * fast * (1.35 if dist > 110.0 else 1.0)
			agile = 27.0
			if p.has_raider() and p.hook == self:
				next_move = maxf(next_move, 1.3) # she can't swing the thing about with him hauling on it
			if across < 25.0 and across > 5.0 and absf(along) < 17.0 and next_move < 1.2 and g.world.same(area, p.area):
				slam = side
				go("lean", [0.95, 0.85, 0.72][stage() - 1])
				g.sfx.play("rev")
				g.say("SHE'S GOING TO SWIPE!", K.ORANGE, 0.9)
			elif next_move <= 0.0:
				_choose(p, d, dist, along)
		"lean":
			# leans away first: that's the warning
			want = vel.normalized() * fast - K.right(yaw) * slam * 9.0
			agile = 40.0
			if mt <= 0.0:
				vel += K.right(yaw) * slam * 44.0
				slam_hit = false
				go("slam", 0.55)
				g.sfx.play("swish")
				g.shake(0.4)
		"slam":
			want = vel
			agile = 10.0
			var gap: Vector3 = g.world.between(self, p) - (nearest(p.pos) - pos)
			if not slam_hit and K.flat(gap).length() < rad + 2.6 and absf(gap.y) < 5.0:
				slam_hit = true
				p.hurt(16.0)
				p.vel += K.right(yaw) * slam * 34.0
				g.shake(1.1)
				g.sfx.play("boom")
				g.say("FLATTENED!", K.PINK)
			if mt <= 0.0:
				go("chase", 0.0)
				next_move = _rest()
		"rev":
			want = K.fwd(aim_yaw) * 10.0
			agile = 60.0
			var lead := K.yaw_of(p.pos + p.vel * clampf(dist / T.v.boss_charge, 0.0, 1.0) * 0.8 - pos)
			aim_yaw = lerp_angle(aim_yaw, lead, 1.0 - exp(-(2.2 if mt > 0.6 else 0.0) * dt))
			if randf() < dt * 40.0:
				g.fx.smoke(at + Vector3.UP, 2)
			if mt <= 0.0:
				vel = K.fwd(aim_yaw) * T.v.boss_charge * 0.86
				go("charge", 2.0)
				g.sfx.play("gate")
				g.shake(0.5)
		"charge":
			want = K.fwd(aim_yaw) * T.v.boss_charge * 0.86
			agile = 90.0
			if g.world.rho(pos + K.fwd(yaw) * 10.0) > 6.0:
				_crashed("INTO THE WALL!")
			elif mt <= 0.0:
				go("chase", 0.0)
				next_move = _rest()
	if scones > 0:
		scone_t -= dt
		if scone_t <= 0.0:
			scone_t = 0.22
			scones -= 1
			var q := K.flat(pos) - K.fwd(yaw) * 17.0 + K.right(yaw) * randf_range(-9.0, 9.0)
			if area == 0 and g.world.rho(q) < -4.0 and g.world.ground(q) < 0.4:
				g.world.add_mine(q)

func _choose(p, d: Vector3, dist: float, along: float) -> void:
	next_move = 0.7
	if not g.world.same(area, p.area):
		return
	var roll_ := randf()
	if along < -14.0 and dist < 120.0 and roll_ < 0.6 and scones <= 0:
		scones = 3 + 2 * stage()
		next_move = _rest()
		g.say("FRESH SCONES!", K.PINK, 1.1)
		g.sfx.play("warn")
	elif stage() >= 2 and dist > 40.0 and dist < 170.0 and p.area == 0 and roll_ < 0.5:
		aim_yaw = K.yaw_of(d)
		go("rev", 1.9)
		g.sfx.play("rev")
		g.say("SHE'S GOING TO CHARGE!", K.PINK, 1.3)
	elif dist > 20.0:
		salvo = [2, 5, 7][stage() - 1]
		next_move = _rest() * 1.15
		g.sfx.play("warn")

## Into something solid. Her own fault, and it does the bolts no good at all.
func _crashed(why: String) -> void:
	if crash_cd > 0.0 or mode == "dying":
		return
	var i := 4 if hold[4] != GONE else -1
	if i < 0:
		super(why)
		return
	crash_cd = 1.0
	g.player.drop(self)
	vel *= -0.15
	go("stunned", 2.4)
	g.shake(1.0)
	g.sfx.play("boom")
	g.fx.explode(at + K.fwd(yaw) * 13.0 + Vector3.UP * 3.0, 1.4)
	if hold[i] == ON:
		loosen(i, why + "  PLATE LOOSE!")
	else:
		tear(i)

func _bump(hit: Dictionary) -> void:
	if mode == "slam" and hit.kind in ["tower", "brick"]:
		g.smash(hit.obj, vel)
		var i: int = plate_at(hit.obj.p)
		if hold[i] == ON:
			loosen(i, "SHE DID IT HERSELF!")
		elif hold[i] == LOOSE:
			tear(i)
		else:
			take(T.v.boss_crash, "RIGHT IN THE FURNACE!", 800)
		vel *= 0.6
		return
	if hit.kind == "drum" and hold[plate_at(hit.obj.p)] != GONE:
		g.boom_drum(hit.obj, false)
		return
	super(hit)

func _move(dt: float) -> void:
	super(dt)
	# the nose and the tail hit things too
	for f in [-10.0, 10.0]:
		var hit: Dictionary = g.world.collide(pos + K.fwd(yaw) * f, 4.0, null, area)
		if hit:
			_bump(hit)

func tick(dt: float) -> void:
	super(dt)
	_fly_scrap(dt)

func _fly_scrap(dt: float) -> void:
	for s in scrap.duplicate():
		s.t += dt
		s.v.y -= 34.0 * dt
		var n: MeshInstance3D = s.node
		n.position += s.v * dt
		n.rotate_object_local(Vector3(0.3, 1, 0.2).normalized(), dt * 9.0)
		if n.position.y < g.world.ground(n.position) + 1.0 and s.v.y < 0.0:
			s.v = Vector3(s.v.x * 0.75, -s.v.y * 0.5, s.v.z * 0.75)
			g.fx.burst(n.position, 8, K.GOLD, 16)
		for r in g.raiders: # it's a heavy bit of iron
			if r.kind != "boss" and not r.dead and not r.loose() and not s.hit.has(r) and s.v.length() > 14.0 and r.spot().distance_to(n.position) < 6.0:
				s.hit[r] = true
				r.by_luke = 3.0
				r.topple(1.0 if randf() < 0.5 else -1.0, 0)
		if s.t > 3.2:
			g.fx.debris(n.position, 8, Color("c060a8"))
			n.queue_free()
			scrap.erase(s)

func _exit_tree() -> void:
	for s in scrap:
		if is_instance_valid(s.node):
			s.node.queue_free()

# ---------------------------------------------------------------- looks

func _pose(dt: float) -> void:
	var face := aim_yaw if mode == "rev" else (K.yaw_of(vel) if vel.length() > 4.0 and mode != "slam" else yaw)
	if mode != "spin":
		yaw = lerp_angle(yaw, face, 1.0 - exp(-(4.0 if mode == "rev" else 2.0) * dt))
	transform = g.world.place(pos, area, yaw + spin)
	at = position
	rolled = fmod(rolled + vel.length() * dt, 6000.0)
	var tilt := 0.0
	if mode == "lean":
		tilt = 0.24 * slam
	elif mode == "slam":
		tilt = -0.20 * slam
	elif mode in ["rev", "dying"]:
		tilt = 0.05 * sin(g.time * 24.0)
	roll = lerpf(roll, tilt, 1.0 - exp(-9.0 * dt))
	body.rotation = Vector3(clampf(atan2(vy, maxf(vel.length(), 20.0)), -0.25, 0.25), 0, roll)
	body.position.y = absf(sin(roll)) * 3.6
	mum.rotation.y = lerp_angle(mum.rotation.y, K.yaw_of(g.player.pos - pos) - yaw - spin, 1.0 - exp(-5.0 * dt))
	_paint_up(g.time)
	var worn := 1.0 - hp / 100.0
	if randf() < dt * (8.0 + 22.0 * worn):
		g.fx.smoke(body.global_transform * Vector3(2.4, 13.6, -2.0), 1)
	for i in 6:
		if hold[i] == GONE and randf() < dt * 7.0:
			g.fx._put(g.fx.FIRE, plates[i].global_position + Vector3(0, randf_range(-1, 1.5), 0), Vector3.UP * 6.0 + vel * 0.7, randf_range(1.0, 1.8), 0.5, Color("ff7a1f"), 1.0, -5.0, 1.0, randf_range(-2, 2))
		elif hold[i] == LOOSE and randf() < dt * 12.0:
			g.fx.burst(plates[i].global_position + Vector3.DOWN * 1.5, 2, K.GOLD, 10)

func _paint_up(t: float) -> void:
	for b in bits:
		b.set_instance_shader_parameter("heat", (1.0 - hp / 100.0) * 0.45)
		b.set_instance_shader_parameter("flash", hit_flash * 0.8)
	bits[0].set_instance_shader_parameter("wheels", Vector4(rolled, axle.x, axle.y, 0))
	for i in 6:
		plates[i].visible = hold[i] != GONE
		var base: float = PLATES[i][2]
		if hold[i] == LOOSE:
			# hanging by one bolt and flapping, further out the harder he pulls
			var pulled: float = rip if g.player.has_raider() and g.player.hook == self and his() == i else 0.0
			plates[i].rotation = Vector3(0.20 * sin(t * 13.0 + i), base + 0.10 * sin(t * 17.0 + i * 2.0), 0.0)
			plates[i].rotate_object_local(Vector3.BACK, 0.38 + 0.12 * sin(t * 11.0 + i) + 0.7 * pulled)
			bits[2 + i].set_instance_shader_parameter("flash", 0.75 if fmod(t, 0.36) < 0.18 else 0.0)
			bits[2 + i].set_instance_shader_parameter("flash_c", Color(1.0, 0.75, 0.2, 1.0))

func wear() -> float:
	var code := 0
	for i in 6:
		code = code * 3 + int(hold[i])
	return hp + code * 1000.0

func as_was(worn: float, dt: float) -> void:
	hp = fmod(worn, 1000.0)
	var code := int(worn / 1000.0)
	for i in range(5, -1, -1):
		hold[i] = code % 3
		code /= 3
	for o in ovens:
		o.visible = hp <= 66.7
	rolled = fmod(rolled + vel.length() * dt, 6000.0)
	mum.rotation.y = K.yaw_of(g.deck.luke.body.global_position - at) - yaw
	_paint_up(g.deck.now)

## A plan of her armour: solid, blinking, or on fire.
func draw_extra(hud, at_: Vector2, across: float) -> void:
	var c := at_ + Vector2(across + 78, 14)
	hud.plate(c + Vector2(-46, -62), 86, 124, K.ORANGE, K.PINK)
	hud.draw_rect(Rect2(c + Vector2(-13, -38), Vector2(26, 76)), Color(0.35, 0.16, 0.36))
	var where := [Rect2(-26, -34, 9, 30), Rect2(17, -34, 9, 30), Rect2(-26, 6, 9, 30), Rect2(17, 6, 9, 30), Rect2(-14, -50, 28, 9), Rect2(-14, 42, 28, 9)]
	for i in 6:
		var r: Rect2 = where[i]
		r.position += c
		var col := Color("c78ad0")
		if hold[i] == LOOSE:
			col = K.GOLD if fmod(g.time, 0.36) < 0.18 else Color.WHITE
			r = r.grow(3)
		elif hold[i] == GONE:
			col = Color("ff5a1f").lerp(Color("5a1010"), 0.5 + 0.5 * sin(g.time * 9.0))
		hud.draw_rect(r, col)

func glow(gl) -> void:
	gl.shade(self, 8.0, 17.0)
	var x := body.global_transform
	for s in [-1.0, 1.0]:
		gl.halo(x * Vector3(2.45 * s, 6.3, -12.2), 5.4, Color(1.0, 0.8, 0.35), 0.9)
		gl.halo(x * Vector3(3.0 * s, 3.2, 13.9), 3.0, Color(1.0, 0.15, 0.10), 0.7)
	gl.halo(x * Vector3(3.1, 12.6, 10.6), 5.0, Color(1.0, 0.85, 0.45), 0.6)
	for i in 6:
		if hold[i] == GONE:
			gl.halo(x * (PLATES[i][1] as Vector3), 7.0, Color(1.0, 0.4, 0.1), 0.75 + 0.2 * randf())
