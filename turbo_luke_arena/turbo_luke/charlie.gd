extends "boss.gd"
## Carburetor Charlie. Three carburettors, no brakes. The rules for hurting him are in boss.gd;
## this is what he looks like and how he fights.
##   With three carburettors he fights as below. With two, his crew ride in close as a shield, and there are
##   gaps only where one has been pulled away. With one, the engine's on fire: he's faster, charges twice, and
##   leaves burning oil, but he's far easier to spin out.
##   rev and charge: a red line shows where he's going. Get something solid in the way.
##   missiles: a short stream, longer as he gets angrier.
##   belch: fire out of the side pipes if you sit beside him. Not until he has lost a carburettor.

var tops: Array[Node3D] = []
var fires: Array[MeshInstance3D] = []
var aim_yaw := 0.0
var line: MeshInstance3D
const CARB_Y := 4.3
var again := 0 # charges still to come in this run-up
var drip := 0.0

func setup(game, _k: String) -> void:
	g = game
	kind = "boss"
	casting = "charlie"
	title = "CARBURETOR CHARLIE"
	about = {"scale": 1.0, "tough": 1.0, "weight": 7.0, "fast": 1.05, "agile": 0.75, "hit": 2.0, "reach": 1.6, "gap": 1.4, "score": 0, "hull": "c22a12", "lamp": "ffc93c"}
	stamina = 1.7
	rad = 5.2
	weight = 7.0
	body = Node3D.new()
	add_child(body)
	skin = Node3D.new()
	body.add_child(skin)
	skin.name = "Skin" # fixed names, so the replay's copies can find their parts
	lamp_c = K.GOLD
	axle = Vector2(1.5, 2.5)
	var paint: ShaderMaterial = g.look.one("paint")
	bits = [Models.put(skin, Models.mesh("charlie", "car"), paint, 8), Models.put(skin, Models.mesh("charlie", "driver"), paint, 8)]
	# the carburettors, stacked down the bonnet
	for i in 3:
		var c := Node3D.new()
		c.position = Vector3(0, CARB_Y, -6.7 + i * 2.25)
		c.scale = Vector3.ONE * 0.92
		skin.add_child(c)
		bits.append(Models.put(c, Models.mesh("charlie", "carb"), paint, 8))
		tops.append(c)
	for b in bits:
		b.set_instance_shader_parameter("rim", Color(1.0, 0.55, 0.2, 0.85))
	bits[0].set_instance_shader_parameter("axles", Vector4(-6.6, 4.2, 0, 0))
	# fire that belches sideways out of the pipes
	for s in [-1.0, 1.0]:
		for i in 4:
			var fl := Models.put(skin, Models.mesh("luke", "jet"), g.look.one("jet"), 8)
			fl.position = Vector3(4.0 * s, 3.75, -4.85 + i * 1.35)
			fl.rotation = Vector3(0, PI * 0.5 * s, 0)
			fl.scale = Vector3(1.0, 1.0, 1.0)
			fl.extra_cull_margin = 14.0
			fl.set_instance_shader_parameter("heat", 0.62)
			fl.set_instance_shader_parameter("push", 0.7)
			fl.visible = false
			fires.append(fl)
	bat = Node3D.new() # unused, but the shared code expects one
	skin.add_child(bat)
	bat.name = "Bat"
	# shows where he is about to charge
	line = K.put(self, K.box(6.0, 0.15, 90.0), K.glow(Color(1, 0.15, 0.1, 0.4), true), Vector3(0, 0.3, -50))
	line.visible = false

func go(m: String, t: float) -> void:
	super(m, t)
	line.visible = m == "rev"

func goal() -> String:
	if parts == 2:
		return "PULL HIS GUARDS AWAY" if guards() > 2 else "NOW!  THROUGH THE GAP"
	return "SPIN HIM OUT!" if parts == 1 else "THROW HIS CREW AT HIM"

func unbalance(amount: float, side: float) -> void:
	super(amount * (1.9 if parts <= 1 else 1.0), side)

func _tips() -> Array:
	if parts == 2:
		return ["Hook a guard and haul him off, Luke! Then hit the gap!", "Throw one guard into another. Skittles!"]
	if parts == 1:
		return ["Grab him while he's charging. He'll go like a top!", "He can hardly steer. Get him near something solid!"]
	return ["Hook one of his crew and throw them at him, Luke!", "Haul him sideways till he spins out!",
		"When he lines up a charge, get a tower between you!", "Leave him some fire to drive through!"]

func _lose_part() -> void:
	var c := tops[parts]
	c.visible = false
	g.part_off(self, c.global_position, "CARBURETTOR BLOWN!")
	if parts == 2:
		guarded = true
		g.radio("CHARLIE", "That was a birthday present! Crew! Tuck in round me, nice and tight!")
		g.radio("COMMAND", "They're shielding him! Pull one away to make a gap!")
	elif parts == 1:
		guarded = false
		g.radio("CHARLIE", "I'M ON FIRE! Ha! You think that slows me down?")
		g.radio("COMMAND", "He's leaking burning oil. Jump it! He'll spin easily now!")

func _last_words() -> void:
	g.radio("CHARLIE", "My carbs! My beautiful carbs! GEMMAAAA!")

func _drive(dt: float, p, d: Vector3, dist: float) -> void:
	var fast: float = T.v.boss_speed * (1.0 + [0.0, 0.05, 0.22][stage() - 1])
	if parts == 1 and grounded and area == 0 and mode in ["chase", "charge"]:
		drip -= vel.length() * dt
		if drip <= 0.0:
			drip = 5.0
			g.oil.drop(pos - K.fwd(yaw) * 6.0, area, yaw)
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
			elif mt <= 0.0 and again > 0 and g.world.same(area, p.area):
				again -= 1
				aim_yaw = K.yaw_of(d)
				go("rev", 0.85)
				g.sfx.play("rev")
				g.say("HE'S COMING BACK ROUND!", K.PINK, 1.0)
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
		again = 1 if parts == 1 else 0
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
	rolled = fmod(rolled + vel.length() * dt, 6000.0)
	for b in bits:
		b.set_instance_shader_parameter("heat", worn * 0.55 + (0.45 if mode in ["rev", "belch"] else 0.0))
		b.set_instance_shader_parameter("flash", hit_flash)
	bits[0].set_instance_shader_parameter("wheels", Vector4(rolled * (2.5 if mode == "rev" else 1.0), axle.x, axle.y, 0))
	var shake := mode in ["rev", "dying"] or steady < 50.0
	body.rotation.x = lerpf(body.rotation.x, clampf(atan2(vy, maxf(vel.length(), 14.0)), -0.4, 0.4) + (0.1 if mode == "rev" else 0.0), 1.0 - exp(-7.0 * dt))
	body.rotation.z = lerpf(body.rotation.z, 0.12 * sin(g.time * 22.0) if shake else 0.0, 1.0 - exp(-10.0 * dt))
	# smokes more the worse he's hurt
	if parts == 1 and randf() < dt * 30.0:
		g.fx._put(g.fx.FIRE, body.global_transform * Vector3(randf_range(-1, 1), 4.6, -5.5 + randf() * 3.0), Vector3.UP * 7.0 + vel * 0.7, randf_range(1.0, 1.7), 0.5, Color("ff7a1f"), 1.0, -5.0, 1.0, randf_range(-2, 2))
	if worn > 0.3 and randf() < dt * 14.0 * worn:
		g.fx.smoke(at + Vector3.UP * 6.0, 1)
	for fl in fires:
		fl.visible = mode == "belch" or (mode == "rev" and randf() < 0.5)
		fl.set_instance_shader_parameter("reach", randf_range(8.0, 10.5) if mode == "belch" else randf_range(1.0, 2.4))
	for i in parts:
		tops[i].rotation.z = 0.1 * sin(g.time * 30.0 + i) * worn

func wear() -> float:
	return hp + (1000.0 if mode == "belch" else 0.0)

func as_was(worn: float, dt: float) -> void:
	mode = "belch" if worn >= 1000.0 else "chase"
	hp = fmod(worn, 1000.0)
	rolled = fmod(rolled + vel.length() * dt, 6000.0)
	for b in bits:
		b.set_instance_shader_parameter("heat", (1.0 - hp / 100.0) * 0.55)
	bits[0].set_instance_shader_parameter("wheels", Vector4(rolled, axle.x, axle.y, 0))
	for i in 3:
		tops[i].visible = hp > 100.0 / 3.0 * i + 0.001
	for fl in fires:
		fl.visible = mode == "belch"
		fl.set_instance_shader_parameter("reach", randf_range(8.0, 10.5))

func glow(gl) -> void:
	gl.shade(self, 6.6, 11.5)
	var x := body.global_transform
	for s in [-1.0, 1.0]:
		gl.halo(x * Vector3(2.25 * s, 3.55, -9.1), 4.6, Color(1.0, 0.75, 0.25), 0.85)
		gl.halo(x * Vector3(1.35 * s, 3.1, 7.0), 3.2, Color(1.0, 0.15, 0.10), 0.7)
	if mode == "belch":
		gl.pool(Transform3D(transform.basis, transform.origin), Vector2(17, 12), Color(1.0, 0.40, 0.10) * randf_range(0.7, 0.95), 0.0)
