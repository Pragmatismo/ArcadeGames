extends Node3D
const T = preload("tuning.gd")
const K = preload("kit.gd")
const Models = preload("models.gd")

var g
var pos := Vector3.ZERO
var small := false # one of a stream
var vel := Vector3.ZERO
var owner_r = null
var target = null # null means flying loose
var deflected := false
var tumble := 0.0
var life := 6.0
var age := 0.0
var trail := 0.0
var body: Node3D
var shell: MeshInstance3D

func setup(game, from: Node3D, at, tiny := false) -> void:
	g = game
	owner_r = from
	target = at
	small = tiny
	pos = from.spot() + Vector3.UP * 3.0 + K.fwd(from.yaw) * 3.5
	var aim := K.yaw_of(at.spot() - from.spot())
	if small:
		# streams fan out, then curve in
		aim += randf_range(-0.55, 0.55)
		pos.y += 1.0
	vel = K.fwd(aim) * T.v.rocket_speed * (0.88 if small else 1.0)
	body = Node3D.new()
	body.scale = Vector3.ONE * (0.85 if small else 1.15)
	add_child(body)
	shell = Models.put(body, Models.mesh("props", "missile" if small else "rocket"), g.look.one("paint"), 8)
	shell.set_instance_shader_parameter("rim", Color(1.0, 0.5, 0.35, 0.8))
	var f := Models.put(body, Models.mesh("luke", "jet"), g.look.one("jet"), 8)
	f.position.z = 0.8 if small else 1.1
	f.scale = Vector3(0.2, 0.2, 1.0) if small else Vector3(0.28, 0.28, 1.0)
	f.set_instance_shader_parameter("heat", 0.5)
	f.set_instance_shader_parameter("push", 1.0)
	f.set_instance_shader_parameter("reach", 2.0)

func power() -> float:
	return (8.0 if small else 34.0) * float(g.level.get("soft", 1.0))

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
			var to: Vector3 = target.spot() + Vector3.UP * 1.0 - pos
			var turn := deg_to_rad(T.v.rocket_turn * (3.5 if deflected else 1.0) * g.pace()) * dt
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
	var area: int = 1 if g.world.in_tunnel(pos) else 0
	var floor_y: float = g.world.ground(pos, area) if area == 1 or g.world.rho(pos) < 0.0 else 0.0
	var crash := pos.y < floor_y - 2.5 # flew into the side of something
	pos.y = maxf(pos.y, floor_y + 0.8)
	transform = Transform3D(Basis(Vector3.UP, K.yaw_of(vel)), pos)
	if vel.length() > 1.0 and absf(vel.normalized().y) < 0.95:
		look_at_from_position(pos, pos + vel)
	trail -= dt
	if trail <= 0.0:
		trail = 0.05 if small else 0.03
		g.fx.puff(pos - vel.normalized() * 1.5, K.TEAL if deflected else Color("ffb7d2"))
	if not deflected and pos.distance_to(g.player.spot() + Vector3.UP) < (2.3 if small else 2.6):
		g.rocket_hit_luke(self)
		return false
	for r in g.raiders:
		# a pack never hits its own by accident, but a raider on the end of the scarf makes a fine shield
		if r.dead or (not deflected and (r == owner_r or not r.loose())):
			continue
		if pos.distance_to(r.spot() + r.nearest(pos) - r.pos + Vector3.UP * 1.5) < 1.5 + r.rad:
			g.fx.explode(pos, 0.5 if small else 1.0)
			r.by_luke = 2.0
			r.struck_at = pos
			r.blast(60.0 if small else 130.0, "RETURN TO SENDER!" if deflected else "HUMAN SHIELD!")
			return false
	var hit: Dictionary = g.world.collide(pos, 0.5, null, area)
	if life <= 0.0 or crash or (hit and hit.kind != "bar"):
		if hit and hit.kind in ["brick", "tower"]:
			g.smash(hit.obj, vel)
		if hit and hit.kind == "drum":
			g.boom_drum(hit.obj, false)
		g.fx.explode(pos, 0.35 if small else 0.7)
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
	shell.set_instance_shader_parameter("flash_c", Color(0.25, 1.0, 0.92, 1.0))
	shell.set_instance_shader_parameter("flash", 0.8)
