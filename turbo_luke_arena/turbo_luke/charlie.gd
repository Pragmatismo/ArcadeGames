extends "boss.gd"
## Carburetor Charlie. Three carburettors, no brakes. The rules for hurting him are in boss.gd;
## this is what he looks like and how he fights.
##   rev and charge: a red line shows where he's going. Get something solid in the way.
##   missiles: a short stream, longer as he gets angrier.
##   belch: fire out of the side pipes if you sit beside him. Not until he has lost a carburettor.

var tops: Array[Node3D] = []
var fires: Array[MeshInstance3D] = []
var aim_yaw := 0.0
var line: MeshInstance3D

func setup(game, _k: String) -> void:
	g = game
	kind = "boss"
	title = "CARBURETOR CHARLIE"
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

func go(m: String, t: float) -> void:
	super(m, t)
	line.visible = m == "rev"

func _tips() -> Array:
	return ["Hook one of his crew and throw them at him, Luke!", "Haul him sideways till he spins out!",
		"When he lines up a charge, get a tower between you!", "Leave him some fire to drive through!"]

func _lose_part() -> void:
	var c := tops[parts]
	c.visible = false
	g.part_off(self, c.global_position, "CARBURETTOR BLOWN!")
	if parts == 2:
		g.radio("CHARLIE", "That was a birthday present!")
	elif parts == 1:
		g.radio("CHARLIE", "ONE carb left! You've made me angry now, pretty boy.")

func _last_words() -> void:
	g.radio("CHARLIE", "My carbs! My beautiful carbs! GEMMAAAA!")

func _drive(dt: float, p, d: Vector3, dist: float) -> void:
	var fast: float = T.v.boss_speed * (1.0 + 0.07 * (stage() - 1))
	match mode:
		"chase":
			# hunts him down, coming up alongside rather than sitting on his tail
			var side := signf(p.right().dot(pos - p.pos))
			var home: Vector3 = p.pos + p.vel * clampf(dist / 100.0, 0.0, 1.0) + p.right() * (side if side != 0.0 else 1.0) * 15.0
			want = (K.flat(home - pos)).normalized() * fast * (1.25 if dist > 120.0 else 1.0)
			if next_move <= 0.0:
				_choose(p, d, dist)
		"rev":
			# digs in and takes aim: this is the moment to get something solid behind you
			want = K.fwd(aim_yaw) * 12.0
			agile = 70.0
			var lead := K.yaw_of(p.pos + p.vel * clampf(dist / T.v.boss_charge, 0.0, 1.0) * 0.8 - pos)
			aim_yaw = lerp_angle(aim_yaw, lead, 1.0 - exp(-(2.6 if mt > 0.55 else 0.0) * dt))
			if randf() < dt * 40.0:
				g.fx.smoke(at - K.fwd(yaw) * 5.0 + Vector3.UP, 2)
			if mt <= 0.0:
				vel = K.fwd(aim_yaw) * T.v.boss_charge
				go("charge", 2.1)
				g.sfx.play("gate")
				g.shake(0.4)
		"charge":
			want = K.fwd(aim_yaw) * T.v.boss_charge
			agile = 90.0
			if randf() < dt * 50.0:
				g.fx.burst(at + Vector3.UP, 3, K.ORANGE, 16)
			if g.world.rho(pos) > 6.0:
				_crashed("INTO THE WALL!")
			elif mt <= 0.0:
				go("chase", 0.0)
				next_move = _rest()
		"belch":
			want = p.vel + d.normalized() * 8.0
			var gap: Vector3 = g.world.between(self, p)
			if K.flat(gap).length() < 15.0 and absf(gap.y) < 5.0:
				p.hurt(15.0 * dt)
				if randf() < dt * 10.0:
					g.shake(0.15)
			if mt <= 0.0:
				go("chase", 0.0)
				next_move = _rest()

func _choose(p, d: Vector3, dist: float) -> void:
	next_move = 0.8
	if not g.world.same(area, p.area):
		return
	var roll := randf()
	if dist < 20.0 and stage() >= 2 and roll < 0.55:
		go("belch", 1.4)
		g.sfx.play("ignite")
		g.say("GET CLEAR OF HIS PIPES!", K.ORANGE, 1.0)
	elif dist > 28.0 and dist < 170.0 and p.area == 0 and roll < 0.6:
		aim_yaw = K.yaw_of(d)
		go("rev", [2.0, 1.7, 1.45][stage() - 1])
		g.sfx.play("rev")
		g.say("HE'S GOING TO CHARGE!", K.PINK, 1.2)
	elif dist > 22.0:
		salvo = 1 + 2 * stage()
		next_move = _rest()
		g.sfx.play("warn")

func _pose(dt: float) -> void:
	var face := aim_yaw if mode == "rev" else (K.yaw_of(vel) if vel.length() > 4.0 else yaw)
	if mode != "spin":
		yaw = lerp_angle(yaw, face, 1.0 - exp(-(6.0 if mode == "rev" else 3.2) * dt))
	transform = g.world.place(pos, area, yaw + spin)
	at = position
	var worn := 1.0 - hp / 100.0
	hull.emission = Color(1.0, 0.25 + 0.4 * worn, 0.05).lerp(Color.WHITE, hit_flash)
	hull.emission_energy_multiplier = 0.1 + worn * 0.5 + hit_flash * 1.2
	var shake := mode in ["rev", "dying"] or steady < 50.0
	body.rotation.x = lerpf(body.rotation.x, clampf(atan2(vy, maxf(vel.length(), 14.0)), -0.4, 0.4) + (0.1 if mode == "rev" else 0.0), 1.0 - exp(-7.0 * dt))
	body.rotation.z = lerpf(body.rotation.z, 0.12 * sin(g.time * 22.0) if shake else 0.0, 1.0 - exp(-10.0 * dt))
	# smokes more the worse he's hurt
	if worn > 0.3 and randf() < dt * 14.0 * worn:
		g.fx.smoke(at + Vector3.UP * 6.0, 1)
	for fl in fires:
		fl.visible = mode == "belch"
		fl.scale = Vector3(1, 0.85 + 0.3 * randf(), 1)
	for i in parts:
		tops[i].rotation.z = 0.1 * sin(g.time * 30.0 + i) * worn
