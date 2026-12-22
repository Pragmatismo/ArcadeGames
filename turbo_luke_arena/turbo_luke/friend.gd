extends "gemma.gd"
## Gemma again, but on Luke's side. Rides with him in the last fight: pulls troopers over, knocks down rockets,
## and does the other half of the big jobs.

var boss = null
var help_t := 3.0
var talk_t := 14.0
var hold_on = null # a point she's hauling on, or null
var ready_to_throw := false # Luke can hook her now
var thrown := 0.0

func setup(game, _k: String) -> void:
	g = game
	kind = "pal"
	casting = "friend"
	title = "GEMMA"
	_build()
	for b in bits:
		b.set_instance_shader_parameter("rim", Color(0.45, 1.0, 0.95, 0.9))
	whip.tint(Color("ff5a7a"))

func loose() -> bool:
	return false

func struck_by(_a) -> void:
	pass

func take(_n: float, _why := "", _p := 0) -> void:
	pass

func unbalance(_amount: float, _side: float) -> void:
	pass

func tug_tip() -> String:
	return "HOLD TIGHT!"

func grabbed() -> void:
	if ready_to_throw and boss != null:
		boss.throw_luke()

func tick(dt: float) -> void:
	var p = g.player
	mt -= dt
	whip_t -= dt
	help_t -= dt
	talk_t -= dt
	smack_cd -= dt
	want = vel
	agile = 120.0
	quick = 8.0
	var f := clampf(p.speed() * 1.25, 60.0, 125.0)
	if hold_on != null and boss != null and is_instance_valid(boss):
		# digs in on the far side of whatever Luke's pulling
		var away := K.flat(boss.pos - p.pos).normalized()
		var home: Vector3 = boss.pos + away * (boss.rad + 15.0) + K.fwd(boss.yaw) * 4.0
		want = (boss.vel + K.flat(home - pos) * 3.5).limit_length(170.0)
		agile = 420.0
		whip_to = hold_on
		whip_t = 0.1
		if randf() < dt * 20.0:
			g.fx.burst(at, 3, K.GOLD, 12)
	elif ready_to_throw:
		var out: Vector3 = p.pos + p.right() * 15.0 + p.fwd() * 15.0
		want = (p.vel + K.flat(out - pos) * 4.0).limit_length(130.0)
		agile = 260.0
	else:
		side_t -= dt
		if side_t <= 0.0:
			side_t = randf_range(4.0, 7.0)
			side = -side
		var out2: Vector3 = p.pos + p.vel * 0.3 + p.right() * side * 24.0 + p.fwd() * (12.0 + 8.0 * sin(g.time * 0.7))
		want = (p.vel + K.flat(out2 - pos) * 1.7).limit_length(f)
		if help_t <= 0.0:
			_help(p)
	vel = vel.move_toward(want, agile * dt)
	if boss != null and is_instance_valid(boss) and hold_on == null:
		var clear: Vector3 = K.flat(pos - boss.nearest(pos))
		if clear.length() < boss.rad + 6.0 and clear.length() > 0.1:
			vel += clear.normalized() * 160.0 * dt
	_move(dt)
	_pose(dt)

func _bump(hit: Dictionary) -> void:
	if hit.kind in ["bar", "brick", "tower"]:
		g.smash(hit.obj, vel) if hit.kind != "bar" else g.world.break_obj(hit.obj)
	elif hit.kind == "drum":
		g.world.break_obj(hit.obj)
		g.fx.explode(hit.obj.p + Vector3.UP, 1.0)
	else:
		pos += hit.push
		vel += hit.n * maxf(-vel.dot(hit.n), 0.0) * 1.2

func _help(p) -> void:
	help_t = 0.35
	for r in g.rockets:
		if not r.deflected and r.pos.distance_to(p.spot()) < 26.0 and r.pos.distance_to(at) < 45.0 and randf() < 0.5:
			r.deflect(1.0 if randf() < 0.5 else -1.0)
			_crack(r.pos)
			g.sfx.play("deflect")
			help_t = 2.2
			return
	var near = null
	var far := 34.0
	for r in g.raiders:
		if r.kind == "boss" or r.dead or r.loose() or r.area != area:
			continue
		var l: float = r.at.distance_to(at)
		if l < far:
			far = l
			near = r
	if near != null:
		near.by_luke = 3.0
		near.vel += K.flat(pos - near.pos).normalized() * 24.0
		near.topple(1.0 if randf() < 0.5 else -1.0, 0)
		_crack(near.at + Vector3.UP * 2.0)
		g.sfx.play("whip")
		help_t = 6.0
		if talk_t <= 0.0 and g.radio_q.is_empty():
			talk_t = 20.0
			g.radio("GEMMA", ["That one was mine, handsome.", "You take the big one. I'll do the housework.", "Stella! Still got it!", "Is this what being good feels like? It's LOUD."].pick_random())

func _crack(to: Vector3) -> void:
	whip_to = to
	whip_t = 0.4

func wear() -> float:
	return 100.0

func _pose(dt: float) -> void:
	alone = ready_to_throw
	mode = "chase"
	super(dt)

func glow(gl) -> void:
	super(gl)
	if ready_to_throw:
		gl.pool(Transform3D(transform.basis, transform.origin), Vector2(9, 11), K.TEAL * (0.6 + 0.3 * sin(g.time * 10.0)), 0.0)
