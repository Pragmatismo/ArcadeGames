extends Node3D
const T = preload("tuning.gd")
const K = preload("kit.gd")

var g
var pos := Vector3.ZERO
var tun := false
var vel := Vector3.ZERO
var owner_r = null
var target = null # null means flying loose
var deflected := false
var tumble := 0.0
var life := 6.0
var age := 0.0
var trail := 0.0
var body: Node3D
var tip: StandardMaterial3D

func setup(game, from: Node3D, at) -> void:
	g = game
	owner_r = from
	target = at
	tun = from.tun
	pos = from.pos + Vector3.UP * 2.8 + K.fwd(from.yaw) * 3.5
	vel = K.fwd(K.yaw_of(at.pos - from.pos)) * T.v.rocket_speed
	body = Node3D.new()
	add_child(body)
	tip = K.glow(K.PINK)
	K.put(body, K.cyl(0.26, 0.26, 1.9, 8), K.mat(Color("f4eefc")), Vector3.ZERO, Vector3(90, 0, 0))
	K.put(body, K.cyl(0.0, 0.3, 0.8, 8), tip, Vector3(0, 0, -1.3), Vector3(-90, 0, 0))
	K.put(body, K.box(1.2, 0.08, 0.5), tip, Vector3(0, 0, 0.8))
	K.put(body, K.cyl(0.0, 0.35, 1.8, 8), K.glow(Color(1, 0.6, 0.2, 0.9), true), Vector3(0, 0, 1.9), Vector3(90, 0, 0))

## Returns false when the rocket is finished.
func tick(dt: float) -> bool:
	life -= dt
	age += dt
	if tumble > 0.0:
		tumble -= dt
		body.rotation.x += dt * 26.0
		vel = vel.rotated(Vector3.UP, sin(age * 21.0) * 9.0 * dt)
		if tumble <= 0.0:
			body.rotation = Vector3.ZERO
			target = g.nearest_raider(pos, 130.0) if randf() < T.v.deflect_luck else null
			vel = vel.normalized() * T.v.rocket_speed
	elif target != null:
		if not is_instance_valid(target) or (target != g.player and target.dead):
			target = null
		else:
			var to: Vector3 = target.pos + Vector3.UP * 1.0 - pos
			var turn := deg_to_rad(T.v.rocket_turn * (3.5 if deflected else 1.0)) * dt
			# it can't correct much at the last moment, so a late hard swerve beats it
			if not deflected and to.length() < 26.0:
				turn *= 0.2
			var a := vel.normalized().angle_to(to.normalized())
			if a > 0.001:
				var ax := vel.cross(to).normalized()
				if ax.is_finite() and ax != Vector3.ZERO:
					vel = vel.rotated(ax, minf(turn, a))
			# once it has gone past Luke it gives up
			if not deflected and to.dot(vel) < 0.0 and to.length() > 6.0:
				target = null
	pos += vel * dt
	g.world.update_tun(self)
	pos.y = maxf(pos.y, g.world.ground(pos, tun) + 0.8)
	transform = g.world.place(pos, tun, K.yaw_of(vel))
	trail -= dt
	if trail <= 0.0:
		trail = 0.03
		g.fx.puff(pos - vel.normalized() * 1.5, K.TEAL if deflected else Color("ffb7d2"))
	if not deflected and pos.distance_to(g.player.pos + Vector3.UP) < 2.6:
		g.rocket_hit_luke(self)
		return false
	for r in g.raiders:
		# a pack never hits its own by accident, but a raider on the end of the scarf makes a fine shield
		if r.dead or (not deflected and (r == owner_r or not r.loose())):
			continue
		if pos.distance_to(r.pos + Vector3.UP * 1.5) < 3.8 and r.tun == tun:
			g.fx.explode(pos, 1.0)
			g.wreck(r, "RETURN TO SENDER!" if deflected else "HUMAN SHIELD!")
			return false
	var hit: Dictionary = g.world.collide(pos, 0.5, null, tun)
	if life <= 0.0 or (hit and hit.kind != "bar"):
		if hit and hit.kind in ["brick", "tower"]:
			g.smash(hit.obj, vel)
		if hit and hit.kind == "drum":
			g.boom_drum(hit.obj, false)
		g.fx.explode(pos, 0.7)
		return false
	return true

func deflect(side: float) -> void:
	deflected = true
	target = null
	tumble = 0.45
	life = 4.0
	var out: Vector3 = g.player.right() * side + g.player.fwd() * randf_range(-0.6, 1.1)
	vel = g.player.vel * 0.6 + out.normalized() * T.v.rocket_speed * 0.6
	vel.y = 0
	tip.albedo_color = K.TEAL
