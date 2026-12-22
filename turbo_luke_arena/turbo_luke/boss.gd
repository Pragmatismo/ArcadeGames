extends "raider.gd"
## Carburetor Charlie. Three carburettors, no brakes.
##
## He can't be tipped over. Everything Luke knows adds heat instead: burning him, whipping his
## missiles back, bowling his mates into him, or tricking him into charging something solid.
## When he boils over he slows right down, and the scarf can rip a carburettor off. Three and he's done.

const NAME := "CARBURETOR CHARLIE"

var carbs := 3
var tops: Array[Node3D] = []
var fires: Array[MeshInstance3D] = []
var mode := "chase" # chase, rev, charge, stunned, belch, boil, spin, dying
var mt := 0.0
var next_move := 5.0
var rip := 0.0 # how far off the carburettor is
var held_t := 0.0
var aim_yaw := 0.0
var hit_luke := false
var line: MeshInstance3D
var hint_t := 0.0

func setup(game, _k: String) -> void:
	g = game
	kind = "boss"
	about = {"scale": 1.0, "tough": 1.0, "weight": 7.0, "fast": 1.05, "agile": 0.75, "hit": 2.0, "reach": 1.6, "gap": 1.4, "score": 0, "hull": "c22a12", "lamp": "ffc93c"}
	rad = 5.2
	weight = 7.0
	body = Node3D.new()
	add_child(body)
	skin = Node3D.new()
	body.add_child(skin)
	skin.name = "Skin" # fixed names, so the replay's copies can find their parts
	hull = K.mat(Color("c22a12"), 0.0, 0.25, 0.3)
	hull.emission_enabled = true
	hull.emission = Color.BLACK
	lamp = K.glow(K.GOLD)
	var steel := K.mat(Color("d9ccd6"), 0.0, 0.2, 0.6)
	var tyre := K.mat(Color("241a24"))
	var leather := K.mat(Color("3a1c14"), 0.0, 0.3)
	# a hot rod the size of a bus
	K.put(skin, K.box(4.4, 1.8, 10.5), hull, Vector3(0, 2.6, 0))
	K.put(skin, K.box(3.2, 1.3, 5.0), hull, Vector3(0, 2.5, -7.0), Vector3(-5, 0, 0))
	K.put(skin, K.box(4.0, 2.2, 0.5), steel, Vector3(0, 2.6, -9.6))
	for i in 6:
		K.put(skin, K.box(0.3, 2.0, 0.2), tyre, Vector3(-1.5 + i * 0.6, 2.6, -9.9))
	K.put(skin, K.box(5.0, 0.3, 9.0), lamp, Vector3(0, 3.55, 0.3))
	for s in [-1.0, 1.0]:
		K.put(skin, K.cyl(2.5, 2.5, 2.4, 20), tyre, Vector3(3.6 * s, 2.5, 4.2), Vector3(0, 0, 90))
		K.put(skin, K.cyl(1.2, 1.2, 2.5, 12), steel, Vector3(3.6 * s, 2.5, 4.2), Vector3(0, 0, 90))
		K.put(skin, K.cyl(1.5, 1.5, 1.4, 18), tyre, Vector3(2.9 * s, 1.5, -6.6), Vector3(0, 0, 90))
		K.put(skin, K.ball(0.75), lamp, Vector3(1.7 * s, 3.4, -9.4))
		for i in 4:
			K.put(skin, K.cyl(0.35, 0.25, 3.2, 10), steel, Vector3(2.9 * s, 2.9, -3.6 + i * 1.4), Vector3(0, 0, -62 * s))
		# flames that belch sideways out of the pipes
		var fl := K.put(skin, K.cyl(0.1, 2.4, 9.0, 10), K.glow(Color(1, 0.55, 0.12, 0.85)), Vector3(8.4 * s, 2.8, -1.5), Vector3(0, 0, 90 * s))
		(fl.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fl.visible = false
		fires.append(fl)
	# the carburettors, stacked down the bonnet
	for i in 3:
		var c := Node3D.new()
		c.position = Vector3(0, 3.6, -6.6 + i * 2.6)
		skin.add_child(c)
		K.put(c, K.box(2.2, 1.0, 1.7), steel, Vector3(0, 0.5, 0))
		for s in [-1.0, 1.0]:
			K.put(c, K.cyl(0.75, 0.45, 1.5, 12), K.mat(K.GOLD, 0.35, 0.25, 0.5), Vector3(0.62 * s, 1.7, 0))
		tops.append(c)
	# Charlie himself: big shoulders, bigger quiff
	K.put(skin, K.cyl(1.5, 0.95, 2.8, 12), leather, Vector3(0, 5.0, 2.6), Vector3(-8, 0, 0))
	K.put(skin, K.ball(0.95), K.mat(Color("e0a075")), Vector3(0, 7.1, 2.3))
	K.put(skin, K.ball(1.0), K.mat(Color("1a0d12"), 0.0, 0.2), Vector3(0, 7.6, 2.6))
	K.put(skin, K.cyl(0.55, 0.75, 1.9, 10), K.mat(Color("1a0d12"), 0.0, 0.2), Vector3(0, 8.1, 1.5), Vector3(-70, 0, 0))
	K.put(skin, K.box(1.5, 0.35, 0.3), K.glow(Color("170c2b")), Vector3(0, 7.2, 1.35))
	for s in [-1.0, 1.0]:
		K.put(skin, K.ball(0.8), steel, Vector3(1.6 * s, 6.1, 2.4))
		K.put(skin, K.cyl(0.42, 0.5, 2.6, 8), leather, Vector3(1.6 * s, 4.9, 1.2), Vector3(55, 0, 12 * s))
	bat = Node3D.new() # unused, but the shared code expects one
	skin.add_child(bat)
	bat.name = "Bat"
	bat_mat = K.mat(Color.WHITE)
	# shows where he is about to charge
	line = K.put(self, K.box(6.0, 0.15, 90.0), K.glow(Color(1, 0.15, 0.1, 0.4), true), Vector3(0, 0.3, -50))
	line.visible = false
	for m in body.find_children("*", "MeshInstance3D", true, false):
		m.layers = 8

func fights() -> bool:
	return false

func loose() -> bool:
	return false

func shaky() -> bool:
	return false

## 1, 2 or 3: he gets faster and meaner with every carburettor he loses.
func stage() -> int:
	return 4 - carbs

func go(m: String, t: float) -> void:
	mode = m
	mt = t
	line.visible = m == "rev"
	state = "ride"

func tick(dt: float) -> void:
	var p = g.player
	mt -= dt
	next_move -= dt
	hint_t -= dt
	by_luke = 0.0
	salvo_t -= dt
	if salvo > 0 and salvo_t <= 0.0:
		salvo -= 1
		salvo_t = 0.14
		g.fire_rocket(self, true)
	var d := K.flat(p.pos - pos)
	var dist := d.length()
	var on_map: bool = p.area == 0
	var fast: float = T.v.boss_speed * (1.0 + 0.09 * (stage() - 1))
	var want := vel
	var agile := 34.0
	if mode in ["chase", "belch"]:
		heat = maxf(0.0, heat - 1.2 * dt)
	if not (p.has_raider() and p.hook == self):
		held_t = 0.0
	match mode:
		"chase":
			# hunts him down, coming up alongside rather than sitting on his tail
			var side := signf(p.right().dot(pos - p.pos))
			var home: Vector3 = p.pos + p.vel * clampf(dist / 100.0, 0.0, 1.0) + p.right() * (side if side != 0.0 else 1.0) * 13.0
			want = (K.flat(home - pos)).normalized() * fast * (1.25 if dist > 120.0 else 1.0)
			_shake_off(dt, p)
			if next_move <= 0.0:
				_choose(p, d, dist, on_map)
		"rev":
			# digs in and takes aim: this is the moment to get something solid behind you
			want = K.fwd(aim_yaw) * 12.0
			agile = 70.0
			var lead := K.yaw_of(p.pos + p.vel * clampf(dist / T.v.boss_charge, 0.0, 1.0) * 0.8 - pos)
			aim_yaw = lerp_angle(aim_yaw, lead, 1.0 - exp(-(3.0 if mt > 0.35 else 0.0) * dt))
			if randf() < dt * 40.0:
				g.fx.smoke(at - K.fwd(yaw) * 5.0 + Vector3.UP, 2)
			if mt <= 0.0:
				vel = K.fwd(aim_yaw) * T.v.boss_charge
				hit_luke = false
				go("charge", 2.1)
				g.sfx.play("gate")
				g.shake(0.4)
		"charge":
			want = K.fwd(aim_yaw) * T.v.boss_charge
			agile = 90.0
			if randf() < dt * 50.0:
				g.fx.burst(at + Vector3.UP, 3, K.ORANGE, 16)
			if g.world.rho(pos) > 6.0:
				_stun(p, "INTO THE WALL!")
			elif mt <= 0.0:
				go("chase", 0.0)
				next_move = 1.6
		"belch":
			want = p.vel + K.flat(p.pos - pos).normalized() * 8.0
			var gap: Vector3 = g.world.between(self, p)
			if K.flat(gap).length() < 15.0 and absf(gap.y) < 5.0:
				p.hurt(26.0 * dt)
				if randf() < dt * 10.0:
					g.shake(0.15)
			if mt <= 0.0:
				go("chase", 0.0)
				next_move = 2.4 / g.pace()
		"stunned":
			want = vel * 0.2
			agile = 40.0
			spin = lerpf(spin, 0.0, 1.0 - exp(-2.0 * dt))
			if randf() < dt * 25.0:
				g.fx.smoke(at + Vector3.UP * 4.0, 2)
			if mt <= 0.0:
				go("chase", 0.0)
				next_move = 1.5
		"boil":
			want = K.fwd(yaw) * 34.0
			if randf() < dt * 60.0:
				g.fx.smoke(at + Vector3.UP * 6.0 - K.fwd(yaw) * randf_range(-6, 2), 2)
			heat = 100.0 * clampf(mt / T.v.boss_boil, 0.0, 1.0)
			if hint_t <= 0.0 and not (p.has_raider() and p.hook == self):
				hint_t = 1.6
				g.say("GRAB A CARBURETTOR!", K.TEAL, 1.2)
			if mt <= 0.0:
				heat = 45.0
				rip = 0.0
				p.drop(self)
				g.radio("CHARLIE", "Phew. Cooled down. Where were we?")
				go("chase", 0.0)
				next_move = 1.0
		"spin":
			want = vel * 0.4
			spin += dt * maxf(0.0, mt) * 6.0
			if mt <= 0.0:
				spin = 0.0
				go("chase", 0.0)
				next_move = 1.4
		"dying":
			want = K.fwd(yaw + sin(g.time * 5.0) * 1.2) * 40.0
			spin += dt * 4.0
			if randf() < dt * 9.0:
				g.fx.explode(at + Vector3(randf_range(-4, 4), randf_range(2, 6), randf_range(-4, 4)), 1.2)
			if mt <= 0.0:
				g.boss_beaten(self)
				return
	# round obstacles when he is just driving; straight through them when he isn't
	if mode == "chase":
		var sp := vel.length()
		if sp > 6.0:
			var f := vel / sp
			var s := Vector3(-f.z, 0, f.x)
			for o in g.world.near(pos):
				if not o.has("r") or o.r <= 0.0 or o.get("dead", false):
					continue
				var od: Vector3 = o.p - pos
				var ahead := od.dot(f)
				if ahead > 0.0 and ahead < sp * 0.8:
					var off := od.dot(s)
					var room: float = o.r + rad + 2.0
					if absf(off) < room:
						want -= s * (signf(off) if off != 0.0 else 1.0) * (room - absf(off)) * 9.0
	vel = vel.move_toward(want, agile * dt)
	_move(dt)
	_pose(dt)

func _choose(p, d: Vector3, dist: float, on_map: bool) -> void:
	next_move = 1.0
	if not g.world.same(area, p.area):
		return
	var roll := randf()
	if dist < 20.0 and roll < 0.6:
		go("belch", 1.5)
		g.sfx.play("ignite")
		g.say("GET CLEAR OF HIS PIPES!", K.ORANGE, 1.0)
	elif dist > 28.0 and dist < 170.0 and on_map and roll < 0.62:
		aim_yaw = K.yaw_of(d)
		go("rev", maxf(0.75, 1.35 - 0.2 * stage()))
		g.sfx.play("rev")
		g.say("HE'S GOING TO CHARGE!", K.PINK, 1.2)
	elif dist > 22.0:
		salvo = 5 + 3 * stage()
		next_move = 3.6 / g.pace()
		g.sfx.play("warn")

## Won't be led about on a scarf until he has boiled over.
func _shake_off(dt: float, p) -> void:
	if not (p.has_raider() and p.hook == self):
		return
	held_t += dt
	if held_t > T.v.boss_grip:
		p.drop(self)
		g.say("HE SHOOK YOU OFF!", K.ORANGE)
		p.vel += K.flat(p.pos - pos).normalized() * 14.0
		g.sfx.play("clang")

func warm(a: float, why: String) -> void:
	if mode in ["boil", "spin", "dying"] or dead:
		return
	heat += a * T.v.boss_heat
	if why != "":
		g.score_up(300, why, K.ORANGE)
	if heat >= 100.0:
		heat = 100.0
		rip = 0.0
		go("boil", T.v.boss_boil)
		g.say("HE'S BOILING OVER!", K.TEAL, 1.6)
		g.sfx.play("cutout")
		g.fx.explode(at + Vector3.UP * 6.0, 1.4)
		g.shake(0.5)
		if carbs == 3:
			g.radio("COMMAND", "He's boiling! Hook a carburettor and haul!")

func _stun(p, why: String) -> void:
	spin = 0.9
	vel *= -0.25
	go("stunned", 3.0)
	g.shake(1.0)
	g.sfx.play("boom")
	g.fx.debris(at + Vector3.UP * 3.0, 24, K.GOLD)
	g.fx.explode(at + K.fwd(yaw) * 7.0 + Vector3.UP * 2.0, 1.2)
	warm(36.0, why)

func _tear_off() -> void:
	carbs -= 1
	var c := tops[carbs]
	c.visible = false
	g.player.drop(self)
	g.carb_off(self, c.global_position)
	heat = 0.0
	rip = 0.0
	if carbs <= 0:
		go("dying", 3.2)
		g.radio("CHARLIE", "My carbs! My beautiful carbs! GEMMAAAA!")
	else:
		go("spin", 1.8)
		g.radio("CHARLIE", ["", "One! ONE carb! You've made me angry now, pretty boy.", "That was a birthday present!"][carbs])

func _move(dt: float) -> void:
	pos.x += vel.x * dt
	pos.z += vel.z * dt
	g.world.update_area(self)
	if area >= g.world.PARK:
		g.world.leave_wall(self, 6.0, 4.0)
		vel *= 0.9
	vel += g.world.vert_pull(pos, area) * dt
	var gh: float = g.world.ground(pos, area)
	if grounded:
		var climb := (gh - pos.y) / dt
		if climb < vy - T.v.gravity * dt - 0.5:
			grounded = false
		else:
			vy = minf(climb, 14.0)
			pos.y = gh
	if not grounded:
		vy -= T.v.gravity * 1.3 * dt
		pos.y += vy * dt
		if pos.y <= gh:
			if vy < -10.0:
				g.shake(0.5)
				g.sfx.play("land")
			pos.y = gh
			vy = 0.0
			grounded = true
	var hit: Dictionary = g.world.collide(pos, rad * 0.8, null, area)
	if not hit:
		return
	match hit.kind:
		"bar":
			g.world.break_obj(hit.obj)
			g.fx.debris(at + Vector3.UP, 8, K.ORANGE)
		"drum":
			g.boom_drum(hit.obj, false)
			warm(8.0, "")
		"brick":
			g.smash(hit.obj, vel)
			vel *= 0.97
		"tower":
			g.smash(hit.obj, vel)
			if mode == "charge":
				_stun(g.player, "INTO THE TOWER!")
		_:
			pos += hit.push
			var into: float = -vel.dot(hit.n)
			if into > 0.0:
				vel += hit.n * into * 1.1
				if mode == "charge" and into > 30.0:
					_stun(g.player, "HEAD ON!")

func _pose(dt: float) -> void:
	var face := aim_yaw if mode == "rev" else (K.yaw_of(vel) if vel.length() > 4.0 else yaw)
	yaw = lerp_angle(yaw, face, 1.0 - exp(-(6.0 if mode == "rev" else 3.2) * dt))
	transform = g.world.place(pos, area, yaw + spin)
	at = position
	var hot := heat / 100.0
	hull.emission = Color(1.0, 0.25 + 0.4 * hot, 0.05)
	hull.emission_energy_multiplier = 0.1 + hot * hot * 1.6
	body.rotation.x = lerpf(body.rotation.x, clampf(atan2(vy, maxf(vel.length(), 14.0)), -0.4, 0.4) + (0.1 if mode == "rev" else 0.0), 1.0 - exp(-7.0 * dt))
	body.rotation.z = lerpf(body.rotation.z, 0.12 * sin(g.time * 22.0) if mode in ["rev", "boil", "dying"] else 0.0, 1.0 - exp(-10.0 * dt))
	for fl in fires:
		fl.visible = mode == "belch"
		fl.scale = Vector3(1, 0.85 + 0.3 * randf(), 1)
	for i in carbs:
		var wob := 0.0
		if mode == "boil":
			wob = 0.12 * sin(g.time * 30.0 + i) + (0.5 * rip / 100.0 * sin(g.time * 24.0) if i == carbs - 1 else 0.0)
		tops[i].rotation.z = wob
		tops[i].position.y = 3.6 + (0.9 * rip / 100.0 if i == carbs - 1 and mode == "boil" else 0.0)

# ---------------------------------------------------------------- what the rest of the game does to him

func add_heat(a: float, _why := "") -> void:
	# jets and flame trails: steady, but slow going on something this size
	warm(a * 0.26, "")

func unbalance(amount: float, _side: float) -> void:
	# this is the scarf hauling on him
	if mode != "boil":
		return
	rip += amount * 1.15
	if rip >= 100.0:
		_tear_off()

func topple(_side: float, _link: int) -> void:
	warm(20.0, "")

func bowled(_side: float, _link: int) -> bool:
	warm(22.0, "STRIKE!")
	g.fx.debris(at + Vector3.UP * 3.0, 14, K.GOLD)
	g.shake(0.4)
	return false

func blast(amount: float, _label: String) -> void:
	warm(9.0 if amount < 100.0 else 18.0, "RETURN TO SENDER!")
	g.fx.explode(at + Vector3.UP * 3.0, 0.9)

func shove(v: Vector3, _hard: bool) -> void:
	vel += v / (T.v.raider_weight * weight)

func grabbed() -> void:
	held_t = 0.0

func released(_side: float) -> void:
	g.sfx.play("sling")

func _crash(_amount: float, _label: String) -> void:
	pass
