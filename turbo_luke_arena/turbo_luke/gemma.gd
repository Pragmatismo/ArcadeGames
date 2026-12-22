extends "light.gd"
## Gasoline Gemma, on a bike that used to be Turbo Command's. She rides like Luke because she wrote the book.
##   chase: shadows him, jinking
##   wind: the whip comes back. Q or E on her side as the ring closes tangles it, and she's yours for a moment
##   reel: she's got him, and she'll sling him at the nearest solid thing. The scarf cuts him loose
##   post: a slingshot round a post, just like his, and then straight at him (dive)
##   burn: across his nose, trailing fire
## With a third of her bar left she sends the crew home and fights alone.

const JETS := [[Vector3(-1.2, 0.72, 2.14), 0.5], [Vector3(1.2, 0.72, 2.14), 0.5], [Vector3(0, 0.96, 2.25), 0.2]]
const LASH := 30.0

var whip: Node3D
var jets: Array[MeshInstance3D] = []
var alone := false
var side := 1.0
var side_t := 0.0
var post = null
var swing_dir := 1.0
var again := 0
var drip := 0.0
var last_move := ""
var whip_to := Vector3.ZERO
var whip_t := 0.0
var home_t := 0.0

func setup(game, _k: String) -> void:
	g = game
	kind = "boss"
	casting = "gemma"
	title = "GASOLINE GEMMA"
	_build()
	stamina = 1.75
	escorted = false
	blows_up = false

func _build() -> void:
	about = {"scale": 1.2, "tough": 1.0, "weight": 1.2, "fast": 1.3, "agile": 1.6, "hit": 1.0, "reach": 1.0, "gap": 1.0, "score": 0, "hull": "e0102a", "lamp": "ffc93c"}
	size_of = 1.22
	rad = 2.3
	weight = 1.2
	tall = 2.6
	axle = Vector2(1, 1)
	lamp_c = Color("ff5a2a")
	machine("gemma_bike", "r_gemma", Vector4.ZERO, Color(1.0, 0.55, 0.25, 0.9))
	for j in JETS:
		var f := Models.put(skin, Models.mesh("luke", "jet"), g.look.one("jet"), 8)
		f.position = j[0]
		f.scale = Vector3(j[1], j[1], 1.0)
		f.extra_cull_margin = 12.0
		f.set_instance_shader_parameter("push", 1.0)
		jets.append(f)
	whip = cord(Color("ff3a5a"))
	whip.jag = 0.35
	whip.wide = 0.3
	whip.sag = 0.8
	whip.strands = 1

func slippery() -> float:
	return 2.4 if mode == "dive" else (1.0 if mode == "dazed" else 0.62)

func _held(dt: float, p) -> void:
	super(dt, p)
	if not mode in ["dazed", "flung", "dive"] and held_t > 1.7 and p.has_raider() and p.hook == self:
		p.drop(self)
		held_t = 0.0
		g.say("SHE CUT IT!", K.ORANGE)
		g.sfx.play("whip")

func crew_gap() -> float:
	return 3.0

func goal() -> String:
	match mode:
		"wind":
			return "WHIP HER BACK!  Q or E"
		"reel":
			return "CUT LOOSE!  Q or E"
		"dazed":
			return "GRAB HER!  THROW HER!"
		"dive":
			return "SWERVE, OR HOOK HER"
	return "JUST YOU AND HER" if alone else "WAIT FOR THE WHIP"

func tug_tip() -> String:
	return "SLING HER INTO SOMETHING!" if mode == "flung" else "PULL HER OVER!"

func _tips() -> Array:
	return ["Whip HER whip, Luke! Q or E, right as the ring closes!", "When she's tangled up, grab her and throw her into something!", "She slings round posts, same as you. Swerve when she comes!"]

func _lose_part() -> void:
	g.part_off(self, at + Vector3.UP * 3.0, "THAT ONE STUNG!")
	if parts == 2:
		g.radio("GEMMA", "Who taught you that? No, don't tell me. I taught HER that.")
		g.radio("COMMAND", "...She did, Luke. She taught me everything.")
	elif parts == 1:
		alone = true
		home_t = 0.0
		g.radio("GEMMA", "Backfires! Go home, all of you. This one's between me and Turbo Command.")
		for r in g.raiders:
			if r.kind != "boss":
				r.pack = null
		g.packs.clear()

func _last_words() -> void:
	g.radio("GEMMA", "All right! ALL RIGHT. Engine's gone. You win, handsome.")

func tick(dt: float) -> void:
	super(dt)
	if dead:
		return
	whip_t -= dt
	if alone:
		home_t += dt
		for r in g.raiders:
			if r.kind != "boss" and not r.dead and not r.loose() and (home_t > 5.0 and r.at.distance_to(g.player.spot()) > 70.0 or home_t > 14.0):
				r.dead = true
				r.queue_free()

func fast() -> float:
	return clampf(g.player.speed() * 1.15, T.v.boss_speed * (1.05 + 0.08 * stage()), 112.0)

func _back_up() -> void:
	next_move = _rest() * 0.45

func _play(dt: float, p, d: Vector3, dist: float) -> void:
	var f := fast()
	agile = 100.0
	quick = 7.0
	side_t -= dt
	var gap: Vector3 = g.world.between(self, p)
	match mode:
		"chase":
			if side_t <= 0.0:
				side_t = randf_range(2.0, 4.0)
				side = signf(p.right().dot(pos - p.pos)) if randf() < 0.6 else -side
				if side == 0.0:
					side = 1.0
			var home: Vector3 = p.pos + p.vel * clampf(dist / 120.0, 0.0, 0.8) + p.right() * side * (19.0 + 4.0 * sin(g.time * 1.9)) + p.fwd() * (9.0 * sin(g.time * 0.8) + 3.0)
			want = (p.vel + K.flat(home - pos) * 1.9).limit_length(f)
			if next_move <= 0.0:
				_choose(p, dist)
		"wind":
			var out: Vector3 = p.pos + p.right() * side * 14.0 + p.fwd() * 3.0
			want = (p.vel + K.flat(out - pos) * 3.0).limit_length(f * 1.15)
			agile = 150.0
			var s := 1.0 if K.flat(-gap).dot(p.right()) >= 0.0 else -1.0
			g.warn(s, 1.0 - clampf(mt / 0.85, 0.0, 1.0), "WHIP!")
			if mt <= 0.0:
				_lash(p, gap, s)
		"reel":
			# he's on the end of her whip now
			var n := K.flat(-gap).normalized()
			want = (p.vel + K.right(yaw) * side * 20.0).limit_length(f)
			p.vel = p.vel.lerp(vel + n * 6.0, 1.0 - exp(-2.2 * dt))
			p.yaw += side * 1.1 * dt
			whip_to = p.spot() + Vector3.UP * 1.8
			if p.defend_t > 0.0:
				g.score_up(400, "CUT LOOSE!", K.TEAL)
				g.sfx.play("deflect")
				g.fx.burst(p.spot() + Vector3.UP * 2.0, 20, K.TEAL, 20)
				steady = 60.0
				go("dazed", 0.9)
			elif mt <= 0.0:
				_sling(p)
		"post":
			if post == null or mt <= 0.0:
				var to := K.flat(p.pos + p.vel * 0.45 - pos)
				vel = to.normalized() * 108.0
				go("dive", 1.15)
				g.say("HERE SHE COMES!", K.ORANGE, 0.9)
				g.sfx.play("sling")
			else:
				var arm := K.flat(pos - post.p)
				var l := arm.length()
				var tang := arm.cross(Vector3.UP).normalized() * swing_dir
				want = tang * 78.0 + arm.normalized() * (13.0 - l) * 6.0
				agile = 260.0
				quick = 14.0
				whip_to = post.p + Vector3.UP * 7.0
		"dive":
			var lead := K.flat(p.pos + p.vel * clampf(dist / 120.0, 0.0, 0.5) - pos)
			want = vel.normalized().slerp(lead.normalized(), minf(1.0, 1.7 * dt)).normalized() * 108.0
			agile = 300.0
			quick = 14.0
			if K.flat(gap).length() < 4.4 and absf(gap.y) < 3.0:
				p.hurt(15.0)
				p.vel += vel * 0.25
				vel *= 0.6
				g.shake(1.0)
				g.sfx.play("bonk")
				g.say("RIGHT ON THE CHIN!", K.PINK)
				g.fx.burst(p.spot() + Vector3.UP * 1.5, 24, K.GOLD, 24)
				mt = 0.0
			if mt <= 0.0 or d.dot(vel) < 0.0 and dist > 14.0:
				go("chase", 0.0)
				next_move = _rest() * 0.8
		"burn":
			var nose: Vector3 = p.pos + p.vel * 0.25 + p.fwd() * 40.0 + p.right() * sin(mt * 4.2) * 20.0
			want = (p.vel + K.flat(nose - pos) * 3.0).limit_length(f * 1.35)
			agile = 200.0
			_trail(5.0)
			if mt <= 0.0:
				go("chase", 0.0)
				next_move = _rest() * 0.8
	if alone and mode == "chase":
		_trail(11.0)

func _trail(gap: float) -> void:
	if not grounded or area != 0:
		return
	drip -= vel.length() / 80.0
	if drip <= 0.0:
		drip = gap
		g.oil.drop(pos - K.fwd(yaw) * 3.0, area, yaw)

func _choose(p, dist: float) -> void:
	next_move = 0.4
	if not g.world.same(area, p.area) or p.vert_air or dist > 90.0:
		return
	var can := ["whip", "whip", "burn"]
	var q = _near_post(p)
	if q != null and dist > 14.0:
		can.append("post")
		can.append("post")
	var m: String = can.pick_random()
	if m == last_move and m != "whip":
		m = "whip"
	last_move = m
	match m:
		"whip":
			again = 0 if stage() == 1 else (1 if stage() == 2 else 2)
			_wind(0.95)
		"burn":
			go("burn", 2.4)
			g.say("SHE'S BURNING THE ROAD!", K.PINK, 1.0)
			g.sfx.play("ignite")
		"post":
			post = q
			var arm := K.flat(pos - q.p)
			swing_dir = 1.0 if vel.dot(arm.cross(Vector3.UP)) >= 0.0 else -1.0
			go("post", 1.0)
			g.sfx.play("whip")

func _near_post(p):
	var out = null
	var far := 48.0
	for o in g.world.posts:
		var l: float = K.flat(o.p - pos).length()
		if l < far and l > 9.0 and K.flat(o.p - p.pos).length() < 90.0:
			far = l
			out = o
	return out

func _wind(t: float) -> void:
	go("wind", t)
	side = signf(g.player.right().dot(pos - g.player.pos))
	if side == 0.0:
		side = 1.0
	g.sfx.play("warn")

func _lash(p, gap: Vector3, s: float) -> void:
	g.sfx.play("whip")
	whip_to = p.spot() + Vector3.UP * 1.8
	whip_t = 0.22
	var high: float = p.pos.y - g.world.ground(p.pos, p.area)
	if K.flat(gap).length() > LASH or p.vert_air:
		go("chase", 0.0)
		next_move = _rest() * 0.5
	elif p.defend_t > 0.0 and (p.defend_side == 0.0 or p.defend_side == s):
		g.score_up(800, "TANGLED!  GRAB HER!", K.TEAL)
		g.sfx.play("deflect")
		g.slow_t = 0.25
		g.shake(0.5)
		g.fx.burst((at + p.spot()) * 0.5 + Vector3.UP * 2.0, 30, K.TEAL, 26)
		vel += K.flat(-gap).normalized() * -8.0
		steady = 40.0
		again = 0
		go("dazed", 2.3)
	elif high > 1.8:
		g.score_up(300, "OVER THE WHIP!", K.TEAL)
		_after_lash()
	else:
		p.let_go(false)
		p.hurt(5.0)
		g.say("SHE'S GOT YOU!", K.PINK, 1.0)
		g.sfx.play("creak")
		g.shake(0.6)
		go("reel", 1.15)

func _after_lash() -> void:
	if again > 0:
		again -= 1
		_wind(0.75)
	else:
		go("chase", 0.0)
		next_move = _rest()

## Off he goes, towards whatever's hardest.
func _sling(p) -> void:
	var out: Vector3 = p.fwd().rotated(Vector3.UP, side * 0.9)
	var top := INF
	for q in [p.pos, p.pos + p.fwd() * 40.0, p.pos + out * 45.0]:
		for o in g.world.near(q):
			if not o.has("r") or o.r <= 0.0 or o.get("dead", false) or not o.kind in ["tower", "rock", "brick", "post"]:
				continue
			var to := K.flat(o.p - p.pos)
			var l: float = to.length() + absf(to.angle_to(p.fwd())) * 30.0
			if to.length() > 12.0 and l < top and to.angle_to(p.fwd()) < 1.7:
				top = l
				out = to.normalized()
	p.vel = out * 74.0
	p.yaw = K.yaw_of(p.vel)
	p.hurt(7.0)
	g.shake(0.9)
	g.sfx.play("sling")
	g.say("SLUNG!  STEER OUT OF IT!", K.PINK, 1.1)
	whip_t = 0.0
	_after_lash()

# ---------------------------------------------------------------- looks

func _pose(dt: float) -> void:
	super(dt)
	var hard := mode in ["dive", "burn", "post"] or alone
	for i in jets.size():
		jets[i].visible = not mode in ["dying", "dazed"]
		jets[i].set_instance_shader_parameter("heat", 1.0 if alone else (0.72 if hard else 0.45))
		jets[i].set_instance_shader_parameter("reach", (6.5 if hard else 3.4) * (0.35 if i == 2 else 1.0) * randf_range(0.88, 1.1))
	if mode == "dying":
		vel *= exp(-1.2 * dt)
		if randf() < dt * 20.0:
			g.fx.smoke(at + Vector3.UP * 1.5, 1)
	_draw_whip()

func hand() -> Vector3:
	return body.global_transform * (Vector3(0.55, 1.9, -0.4) * size_of)

func _draw_whip() -> void:
	if mode == "wind":
		# circling overhead, faster and brighter as it comes
		var u := 1.0 - clampf(mt / 0.85, 0.0, 1.0)
		var a: float = g.time * lerpf(9.0, 17.0, u)
		whip.sag = 0.0
		whip.draw(hand(), at + Vector3(cos(a) * 5.0, 5.5, sin(a) * 5.0), g.cam.position, g.time, 0.6 + 0.4 * u)
	elif mode in ["reel", "post"] or whip_t > 0.0:
		whip.sag = 0.5
		whip.draw(hand(), whip_to, g.cam.position, g.time, 1.0)
	else:
		whip.visible = false

func wear() -> float:
	return hp + (1000.0 if mode == "reel" or (whip_t > 0.0 and mode != "post") else 0.0)

func as_was(worn: float, dt: float) -> void:
	super(worn, dt)
	for i in jets.size():
		jets[i].set_instance_shader_parameter("heat", 0.6)
		jets[i].set_instance_shader_parameter("reach", 4.5 * (0.35 if i == 2 else 1.0) * randf_range(0.88, 1.1))
	if worn >= 1000.0:
		whip.draw(hand(), g.deck.luke.body.global_position + Vector3.UP * 1.8, g.cam.position, g.deck.now, 1.0)
	else:
		whip.visible = false

func glow(gl) -> void:
	gl.shade(self, 3.4, 5.4)
	for s in [-1.0, 1.0]:
		gl.halo(body.global_transform * (Vector3(1.2 * s, 0.72, 2.6) * size_of), 3.0, lamp_c, 0.9)
