extends "boss.gd"
## A boss on a bike rather than in a truck. Too good a rider for the crew's bats and shoves to matter,
## but light: Luke can pull them over and throw them into things, and that's what hurts them.
##   flung: cartwheeling, still on the scarf if that's how it happened. Whatever they hit does the damage.
##   dazed: back on their wheels and seeing stars. The best moment to grab them again.

const Cord = preload("cord.gd")

var smack_cd := 0.0
var bowled_was := 0
var mine := 0.0 # seconds left of this being Luke's doing
var lean := 0.0
var quick := 6.0 # how fast they come round to a new heading
var size_of := 1.0

func loose() -> bool:
	return mode == "flung"

func careless() -> bool: # too busy to look where they're going
	return false

func machine(vehicle: String, person: String, axles: Vector4, rim: Color) -> void:
	body = Node3D.new()
	add_child(body)
	skin = Node3D.new()
	skin.scale = Vector3.ONE * size_of
	body.add_child(skin)
	skin.name = "Skin"
	var paint: ShaderMaterial = g.look.one("paint")
	bits = [Models.put(skin, Models.mesh("bosses", vehicle), paint, 8), Models.put(skin, Models.mesh("bosses", person), paint, 8)]
	for b in bits:
		b.set_instance_shader_parameter("rim", rim)
	bits[0].set_instance_shader_parameter("axles", axles)
	bat = Node3D.new()
	skin.add_child(bat)
	bat.name = "Bat"

func cord(c: Color) -> Node3D:
	var n := Cord.new()
	add_child(n)
	n.tint(c)
	return n

## Over they go. push: which way they're thrown.
func fling(push: Vector3, side := 0.0, t := 2.3) -> void:
	if dead or mode == "dying":
		return
	hit_side = side if side != 0.0 else (1.0 if push.dot(K.right(yaw)) >= 0.0 else -1.0)
	vel += push
	go("flung", t)
	state = "tumble" # the scarf and the bowling both look at this
	mine = 4.0
	chain = 0
	bowled_n = 0
	bowled_was = 0
	steady = 100.0
	tum = Basis.IDENTITY
	tum_age = 0.0
	tum_axis = Vector3(randf_range(-0.5, -0.15), randf_range(-0.3, 0.3), -hit_side).normalized()
	vy = T.v.tumble_bounce * 0.9
	grounded = false
	g.sfx.play("skid")
	g.fx.debris(at + Vector3.UP * 2.0, 12, lamp_c)

func _spin_out() -> void:
	g.moment(self, 4, "OFF BALANCE!")
	fling(K.flat(g.player.pos - pos).normalized() * 16.0, g.player.hook_side)
	take(T.v.boss_spin, "PULLED OVER!", 800)

func struck_by(a) -> void:
	if dead or mode == "dying" or a.dead:
		return
	var push: Vector3 = K.flat(a.vel - vel) * 0.35
	super(a)
	fling(push.limit_length(34.0))

## They've hit something solid on Luke's account.
func smacked(why: String, amount: float, off := Vector3.ZERO) -> void:
	if smack_cd > 0.0 or mode == "dying" or dead:
		return
	smack_cd = 0.6
	g.player.drop(self)
	g.shake(0.7)
	g.sfx.play("boom")
	g.fx.explode(at + Vector3.UP * 2.0, 0.9)
	g.fx.debris(at + Vector3.UP * 2.0, 18, lamp_c)
	g.slow_t = 0.16
	g.moment(self, 4, why)
	if mode != "flung":
		fling(off)
	else:
		vel += off
		mt = minf(mt, 1.1)
	take(amount, why, 1000)

func tick(dt: float) -> void:
	smack_cd -= dt
	mine -= dt
	super(dt)
	by_luke = maxf(mine, 0.0)

func _drive(dt: float, p, d: Vector3, dist: float) -> void:
	match mode:
		"flung":
			tum_age += dt
			tum = (tum * Basis(tum_axis, clampf(vel.length() / 5.0, 5.0, 13.0) * dt)).orthonormalized()
			want = vel * exp(-0.5 * dt)
			agile = 60.0
			if p.has_raider() and p.hook == self:
				mine = 4.0
				mt = maxf(mt, 0.7) # a wrecking ball for as long as he can hold on
			if randf() < dt * 26.0:
				g.fx.smoke(at + Vector3.UP * 1.5, 1)
			if bowled_n > bowled_was:
				bowled_was = bowled_n
				take(T.v.boss_strike * 0.35, "INTO THE CREW!", 400)
			if g.world.rho(pos) > 6.0:
				smacked("INTO THE WALL!", T.v.boss_crash * 0.8)
			if mt <= 0.0:
				p.drop(self)
				tum = Basis.IDENTITY
				body.transform = Transform3D.IDENTITY
				go("dazed", 1.5)
		"dazed":
			want = K.fwd(yaw + sin(g.time * 6.0) * 0.8) * 24.0
			agile = 45.0
			if randf() < dt * 12.0:
				g.fx.twinkle(at + Vector3.UP * 5.0, 2, K.GOLD, vel)
			if mt <= 0.0:
				go("chase", 0.0)
				_back_up()
		_:
			_play(dt, p, d, dist)

## Their own moves.
func _play(_dt: float, _p, _d: Vector3, _dist: float) -> void:
	pass

## Back in the saddle after a fall.
func _back_up() -> void:
	next_move = _rest() * 0.6

func _bump(hit: Dictionary) -> void:
	var thrown := mode == "flung" or careless()
	var hurts: float = T.v.boss_crash * (1.0 if thrown else 0.0)
	var into: float = -vel.dot(hit.n) if hit.has("n") else vel.length()
	match hit.kind:
		"bar":
			g.world.break_obj(hit.obj)
			g.fx.debris(at + Vector3.UP, 8, K.ORANGE)
		"drum":
			g.boom_drum(hit.obj, false, self)
			if thrown:
				smacked("BOOM!", hurts * 1.1)
		"brick", "tower":
			g.smash(hit.obj, vel)
			vel *= 0.8
			if thrown:
				smacked("INTO THE TOWER!" if hit.kind == "tower" else "THROUGH THE WALL!", hurts * (1.0 if hit.kind == "tower" else 0.8))
		_:
			pos += hit.push
			if into > 0.0:
				vel += hit.n * into * 1.3
				if thrown and into > 7.0:
					smacked("WALLOPED!", hurts, hit.n * 8.0)

func unbalance(amount: float, side: float) -> void:
	if mode in ["flung", "dying"]:
		return
	hit_side = side
	steady -= amount / maxf(T.v.topple_rate, 1.0) * 100.0 / (T.v.boss_steady * 0.55) * (1.5 if mode == "dazed" else 1.0) * slippery()
	if steady <= 0.0:
		_spin_out()

## Below 1 is harder to pull over than usual.
func slippery() -> float:
	return 1.0

func tug_tip() -> String:
	return "SWING 'EM INTO SOMETHING!" if mode == "flung" else "PULL THEM OVER!"

func _pose(dt: float) -> void:
	if vel.length() > 4.0 and mode != "spin":
		yaw = lerp_angle(yaw, K.yaw_of(vel), 1.0 - exp(-quick * dt))
	transform = g.world.place(pos, area, yaw + (spin if mode in ["dying", "stunned"] else 0.0))
	at = position
	rolled = fmod(rolled + vel.length() * dt, 6000.0)
	_paint_up()
	if mode == "flung":
		var mid := Vector3(0, 1.7, 0) * size_of
		body.transform = Transform3D(tum, mid - tum * mid)
		return
	lean = lerpf(lean, clampf(vel.dot(K.right(yaw)) * -0.03, -0.5, 0.5) + (0.35 * sin(g.time * 15.0) if mode == "dazed" else 0.0), 1.0 - exp(-8.0 * dt))
	body.rotation = Vector3(clampf(atan2(vy, maxf(vel.length(), 14.0)), -0.5, 0.5), 0, lean)
	body.position = Vector3.ZERO

func _paint_up() -> void:
	for b in bits:
		b.set_instance_shader_parameter("heat", (1.0 - hp / 100.0) * 0.4)
		b.set_instance_shader_parameter("flash", hit_flash)
	bits[0].set_instance_shader_parameter("wheels", Vector4(rolled / size_of, axle.x, axle.y, 0))

func as_was(worn: float, dt: float) -> void:
	hp = fmod(worn, 1000.0)
	rolled = fmod(rolled + vel.length() * dt, 6000.0)
	_paint_up()
