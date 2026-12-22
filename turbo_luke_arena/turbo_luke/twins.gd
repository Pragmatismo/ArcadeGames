extends "light.gd"
## The Sparkplug Twins, Zip and Zap: two riders, one health bar, and about one full set of marbles.
## Zip is the lead and does the planning for both; Zap follows her and passes on any damage.
##   pair: close together, weaving round each other
##   split: they race ahead, part, and come back with a live wire stretched between them. Jump it or whip it.
##   tied: caught! They hang off either side of Luke, slowing him, pulling him about and shocking him.
##         They're not looking where they're going, so steer one into something. Or someone.
##   regroup: whoever got smashed picks themselves up, and the other goes back for them

const LINES := {
	"split": [["ZIP", "Ready, brother?", "ZAP", "Ready, sister! Skipping rope!"], ["ZAP", "Zip! Zip! Is it on?", "ZIP", "Touch it and see! Aaaah ha ha! It's ON!"], ["ZIP", "One for you...", "ZAP", "...one for me! And the wire for HIM!"]],
	"tied": [["ZAP", "Got him got him got him got him!", "ZIP", "He's TINGLY!"], ["ZIP", "Which way's he going, Zap?", "ZAP", "BOTH ways!"], ["ZAP", "Hold still! We're having a lovely time!"]],
	"smash": [["ZIP", "Zap! You've gone all bendy!", "ZAP", "I can taste purple!"], ["ZAP", "Who put that there?", "ZIP", "Lick it! Lick it!"], ["ZIP", "Do that one again! Do ME next!"]],
	"dodge": [["ZAP", "He hopped! He hopped it!", "ZIP", "Cheat! Hopper!"], ["ZIP", "Higher voltage!", "ZAP", "LOWER WIRE!"]],
}
const HANG := 7.0 # seconds they can hang on

var mate = null
var lead := true
var plan := "pair"
var plan_t := 4.0
var live := 0.0 # how bright the wire between them is
var way := Vector3.FORWARD # the line of the pass
var swap := 1.0 # who goes which side
var wire: Node3D # between them (Zip's), or from this one to Luke
var passed := false
var extra := 0 # passes still to come without a rest
var banter_t := 0.0
var apart_t := 0.0
var drip := 0.0

func setup(game, k: String) -> void:
	g = game
	kind = "boss"
	lead = k != "zap"
	casting = "zip" if lead else "zap"
	title = "THE SPARKPLUG TWINS"
	about = {"scale": 0.92, "tough": 1.0, "weight": 1.1, "fast": 1.2, "agile": 1.6, "hit": 0.6, "reach": 1.0, "gap": 1.0, "score": 0, "hull": "e8ff2e", "lamp": "f4ff9a"}
	size_of = 0.92
	rad = 2.2
	weight = 1.1
	stamina = 1.6
	escorted = false
	tall = 2.4
	axle = Vector2(1.05, 1.25)
	lamp_c = Color("eaff5a") if lead else Color("6ab8ff")
	machine("twin_" + casting, "r_" + casting, Vector4(-3.2, 2.5, 0, 0), Color(lamp_c, 0.9))
	wire = cord(Color("d8ff3d") if lead else Color("7ac8ff"))

func top(): # whoever has the health bar
	return self if lead or mate == null else mate

func _find_mate() -> void:
	mate = g.BOSSES.zap.new()
	g.add_child(mate)
	mate.setup(g, "zap")
	mate.mate = self
	mate.pos = pos + K.right(yaw) * 9.0
	mate.yaw = yaw
	mate.vel = vel
	mate.transform = g.world.place(mate.pos, 0, yaw)
	mate.at = mate.position
	g.raiders.append(mate)

func take(amount: float, why := "", points := 0) -> void:
	if not lead and mate != null:
		hit_flash = 1.0
		mate.take(amount, why, points)
		return
	super(amount, why, points)
	if mode == "dying" and mate != null and mate.mode != "dying":
		g.player.drop(mate)
		mate.go("dying", 9.0)

func _lose_part() -> void:
	g.part_off(self, at + Vector3.UP * 4.0, "FUSE BLOWN!")
	if parts == 2:
		g.radio("ZIP", "Zap! I can hear colours!")
		g.radio("ZAP", "That's the GOOD setting! Go round again, go round again!")
	elif parts == 1:
		g.radio("ZAP", "We're leaking! We're leaking the good stuff!")
		g.radio("COMMAND", "They're spraying sparks everywhere, Luke. Stay off their trails!")

func _last_words() -> void:
	g.radio("ZIP", "Lights out, Zap...")
	g.radio("ZAP", "Night night, Zip. BZZT.")

func _tips() -> Array:
	if plan == "tied":
		return ["They're not looking where they're going! Steer one into a rock!", "Scrape one off on something, Luke!"]
	return ["Jump the wire as it reaches you!", "Grab one of them, Luke, and throw them at the other!", "Your whip works on that wire. Q or E, just as it gets there!"]

func goal() -> String:
	match top().plan:
		"split":
			return "JUMP THE WIRE!"
		"tied":
			return "SCRAPE ONE OFF!"
		"regroup":
			return "GET THEM WHILE THEY'RE DOWN"
	return "GRAB ONE.  THROW THEM"

## Riding free they duck out of the scarf. Hanging on to him or seeing stars, they can't.
func slippery() -> float:
	return 1.5 if careless() else (1.0 if mode == "dazed" else 0.5)

func _held(dt: float, p) -> void:
	super(dt, p)
	if mode == "chase" and not careless() and held_t > 1.5 and p.has_raider() and p.hook == self:
		p.drop(self)
		held_t = 0.0
		g.say("SLIPPED IT!", K.ORANGE)
		g.sfx.play("whip")

func solid() -> bool:
	return mode != "dying" and mode != "flung"

func careless() -> bool:
	return top().plan == "tied" and mode == "chase"

func chat(about_what: String) -> void:
	if banter_t > 0.0 or not g.radio_q.is_empty():
		return
	banter_t = 6.0
	var l: Array = LINES[about_what].pick_random()
	for i in range(0, l.size(), 2):
		g.radio(l[i], l[i + 1])

func smacked(why: String, amount: float, off := Vector3.ZERO) -> void:
	var was: float = smack_cd
	super(why, amount * (1.25 if careless() else 1.0), off)
	if was <= 0.0:
		_scatter()
		top().chat("smash")

func fling(push: Vector3, side := 0.0, t := 2.3) -> void:
	super(push, side, t)
	_scatter()

## One of them's down, so whatever they were up to is over.
func _scatter() -> void:
	var a = top()
	if a.plan != "regroup":
		if a.plan == "tied":
			g.say("SHAKEN OFF!", K.TEAL, 1.2)
		a.plan = "regroup"
		a.plan_t = 9.0

func fast() -> float:
	var p = g.player
	return maxf(T.v.boss_speed * (1.05 + 0.07 * stage()), minf(p.speed() * 1.12, 105.0))

# ---------------------------------------------------------------- planning (Zip only)

func tick(dt: float) -> void:
	if lead and mate == null:
		_find_mate()
	if mate != null and not is_instance_valid(mate):
		return
	if not lead:
		hp = mate.hp
		parts = mate.parts
		hp_ghost = hp
		tip_t = 9.0 # she does the talking
		if mode == "dying":
			mt = 9.0 # goes when she goes
	elif mode != "dying":
		banter_t -= dt
		_think(dt)
	super(dt)
	if not dead:
		_wires()

func _think(dt: float) -> void:
	var p = g.player
	plan_t -= dt
	g.cam_room = 0.75 if plan == "tied" else (0.3 if plan == "split" else 0.0)
	var near := K.flat(p.pos - (pos + mate.pos) * 0.5).length()
	var fit: bool = mode == "chase" and mate.mode == "chase"
	match plan:
		"pair":
			live = lerpf(live, 0.35, 1.0 - exp(-4.0 * dt))
			if plan_t <= 0.0:
				plan_t = 0.4
				if fit and near < 130.0 and p.area == 0 and area == 0 and mate.area == 0 and not p.vert_air:
					_part()
		"split":
			var into := 2.6 - plan_t
			live = lerpf(live, 1.0 if into > 1.2 else 0.5, 1.0 - exp(-8.0 * dt))
			if p.vel.length() > 5.0:
				way = way.slerp(p.vel.normalized(), 1.0 - exp(-(3.0 if into < 1.2 else 1.1) * dt)).normalized()
			if into > 0.9 and not passed:
				_check_wire(p)
			if plan == "split" and plan_t <= 0.0:
				if not passed:
					passed = true
				_next_pass()
		"tied":
			live = 0.0
			_tie(dt, p, fit)
		"regroup":
			live = lerpf(live, 0.0, 1.0 - exp(-5.0 * dt))
			if fit and (K.flat(pos - mate.pos).length() < 20.0 or plan_t <= 0.0):
				plan = "pair"
				plan_t = _rest() * 0.7
				g.fx.burst((at + mate.at) * 0.5 + Vector3.UP * 3.0, 24, K.GOLD, 24)
				g.sfx.play("ignite")

func _part() -> void:
	plan = "split"
	plan_t = 2.6
	passed = false
	way = g.player.vel.normalized() if g.player.vel.length() > 5.0 else g.player.fwd()
	# whoever's on the left stays on the left
	swap = 1.0 if (pos - mate.pos).dot(way.cross(Vector3.UP)) >= 0.0 else -1.0
	g.say("JUMP THE WIRE!", lamp_c, 1.6)
	g.sfx.play("warn")
	chat("split")

func _next_pass() -> void:
	if extra > 0:
		extra -= 1
		_part()
		return
	plan = "pair"
	plan_t = _rest()
	extra = 1 if stage() >= 2 and randf() < 0.35 * stage() else 0

## Has the wire reached him, and is he over it?
func _check_wire(p) -> void:
	var a := K.flat(pos)
	var b := K.flat(mate.pos)
	var l := b - a
	if l.length() < 4.0 or l.length() > 60.0 or p.area != area or mate.area != area:
		return
	var here := K.flat(p.pos)
	var u := clampf((here - a).dot(l) / l.length_squared(), 0.0, 1.0)
	if u < 0.04 or u > 0.96 or here.distance_to(a + l * u) > 2.4:
		return
	passed = true
	var high: float = p.pos.y - g.world.ground(p.pos, p.area)
	if high > 1.5 or p.vert_air:
		g.score_up(400, "OVER THE WIRE!", K.TEAL)
		g.sfx.play("gem")
		chat("dodge")
	elif p.defend_t > 0.0:
		g.score_up(600, "WIRE CUT!", K.TEAL)
		g.sfx.play("deflect")
		g.slow_t = 0.15
		g.fx.burst(p.spot() + Vector3.UP * 2.0, 26, lamp_c, 26)
		for t in [self, mate]:
			t.go("dazed", 1.9) # yanked off their line, and easy meat for a moment
			t.steady = 45.0
		plan = "regroup"
		plan_t = 7.0
	else:
		plan = "tied"
		plan_t = HANG
		apart_t = 0.0
		p.let_go(false)
		g.say("TIED UP!  SCRAPE ONE OFF!", K.PINK, 2.2)
		g.sfx.play("ignite")
		g.shake(0.8)
		p.hurt(4.0)
		banter_t = minf(banter_t, 1.0)
		chat("tied")

## Hanging off him, one each side.
func _tie(dt: float, p, fit: bool) -> void:
	if not fit:
		return
	apart_t = apart_t + dt if p.vert_air or p.area != area or K.flat(p.pos - pos).length() > 34.0 or K.flat(p.pos - mate.pos).length() > 34.0 else 0.0
	if apart_t > 0.8:
		g.score_up(500, "GAVE THEM THE SLIP!", K.TEAL)
		_loosen()
		return
	var t: float = g.time
	# a weight on each arm: slower, and the nose won't stay still
	var sp: float = p.speed()
	if sp > 40.0:
		p.vel *= exp(-0.42 * T.v.twin_drag * dt)
	var tug := sin(t * 3.7) + 0.6 * sin(t * 6.1 + 1.0)
	p.yaw += tug * 0.34 * T.v.twin_drag * dt
	p.vel += p.right() * -tug * 7.0 * T.v.twin_drag * dt
	p.hurt(3.4 * dt * T.v.twin_drag)
	if randf() < dt * 16.0:
		g.shake(0.10)
		g.fx.burst(p.spot() + Vector3.UP * 1.5, 3, lamp_c, 14)
	if plan_t < 1.3 and fmod(plan_t, 0.26) < dt:
		g.sfx.play("beep")
	if plan_t <= 0.0:
		p.hurt(13.0)
		g.shake(1.3)
		g.slow_t = 0.2
		g.flash = 0.35
		g.sfx.play("boom")
		g.fx.burst(p.spot() + Vector3.UP * 2.0, 40, Color.WHITE, 34)
		g.say("ZZZZAP!", lamp_c, 1.4)
		_loosen()

func _loosen() -> void:
	plan = "pair"
	plan_t = _rest() * 1.3
	for t in [self, mate]:
		t.vel += K.flat(t.pos - g.player.pos).normalized() * 22.0
	live = 0.0

# ---------------------------------------------------------------- riding

func _play(dt: float, p, d: Vector3, dist: float) -> void:
	var a = top()
	var other = mate
	if other == null or not is_instance_valid(other):
		return
	var s: float = a.swap * (1.0 if lead else -1.0)
	var home := pos
	var v: Vector3 = p.vel
	var pull := 2.4
	quick = 6.0
	agile = 95.0
	match a.plan:
		"pair":
			# round and round each other, off to one side and a little ahead
			var turn: float = g.time * 3.4 + (0.0 if lead else PI)
			var mid: Vector3 = p.pos + p.vel * clampf(dist / 120.0, 0.0, 0.9) + p.right() * 21.0 * sin(g.time * 0.45) + p.fwd() * 16.0
			home = mid + p.right() * cos(turn) * 7.5 + p.fwd() * sin(turn) * 5.0
			if dist > 90.0:
				home = p.pos + p.right() * cos(turn) * 7.5
		"split":
			var into: float = 2.6 - a.plan_t
			var ahead: float = lerpf(20.0, 58.0, smoothstep(0.0, 1.0, into)) if into < 1.2 else lerpf(58.0, -22.0, clampf((into - 1.2) / 1.3, 0.0, 1.0))
			var out := lerpf(6.0, 15.0, smoothstep(0.2, 1.2, into))
			home = p.pos + a.way * ahead + a.way.cross(Vector3.UP) * s * out
			pull = 5.0
			agile = 210.0
			if a.stage() >= 3 and into > 0.8 and grounded and area == 0:
				drip -= vel.length() * dt
				if drip <= 0.0:
					drip = 6.0
					g.oil.drop(pos, area, yaw)
		"tied":
			home = p.pos + p.right() * s * (10.5 + 1.5 * sin(g.time * 5.0 + s)) + p.fwd() * (sin(g.time * 2.3 + s * 1.6) * 5.0 + 3.0)
			pull = 7.0
			agile = 240.0
			quick = 11.0
			_bump_crew()
			if g.world.rho(pos) > 6.0 and area == 0:
				smacked("INTO THE WALL!", T.v.boss_crash)
				return
		"regroup":
			# goes back for the other one, and circles until they're up
			var turn2: float = g.time * 2.6
			home = other.pos + Vector3(cos(turn2), 0, sin(turn2)) * (13.0 if other.mode != "chase" else 5.0)
			v = other.vel
	want = v + K.flat(home - pos) * pull
	want = want.limit_length(fast() * (1.55 if a.plan in ["split", "tied"] else 1.25))
	if a.plan in ["pair", "regroup"]:
		var gap := K.flat(pos - other.pos)
		if gap.length() < 6.0 and gap.length() > 0.01:
			want += gap.normalized() * (6.0 - gap.length()) * 7.0

## Dragged through somebody else.
func _bump_crew() -> void:
	for r in g.raiders:
		if r.kind == "boss" or r.dead or r.loose() or r.area != area:
			continue
		if r.pos.distance_squared_to(pos) < pow(r.rad + rad + 0.6, 2.0):
			var push: Vector3 = K.flat(r.pos - pos).normalized()
			r.by_luke = 3.0
			r.vel += push * 18.0
			r.topple(signf(push.dot(K.right(r.yaw))), 0)
			smacked("INTO THE CREW!", T.v.boss_strike * 0.8, -push * 10.0)
			return

func _drive(dt: float, p, d: Vector3, dist: float) -> void:
	super(dt, p, d, dist)
	# thrown into each other: the best shot of all
	if mode == "flung" and tum_age > 0.12 and mate != null and is_instance_valid(mate) and mate.mode != "dying" and smack_cd <= 0.0 and mate.smack_cd <= 0.0:
		if mate.area == area and mate.mode != "flung" and pos.distance_squared_to(mate.pos) < pow(rad * 2.0 + 2.2, 2.0):
			var push: Vector3 = K.flat(mate.pos - pos).normalized()
			mate.fling(push * 24.0)
			mate.smack_cd = 0.8
			smacked("TWIN COLLISION!", T.v.boss_strike * 1.5, -push * 12.0)

## A thrown twin curves towards the other, as a thrown raider does towards any boss.
func _move(dt: float) -> void:
	if mode == "flung" and mate != null and is_instance_valid(mate) and mate.solid() and not (g.player.has_raider() and g.player.hook == self):
		var to := K.flat(mate.pos + mate.vel * 0.2 - pos)
		if to.length() < 70.0 and to.length() > 1.0 and vel.length() > 5.0 and vel.angle_to(to) < 1.7:
			vel = vel.rotated(Vector3.UP, clampf(vel.signed_angle_to(to, Vector3.UP), -1.0, 1.0) * minf(1.0, 3.2 * T.v.throw_help * dt))
	super(dt)

# ---------------------------------------------------------------- sparks

func horn() -> Vector3:
	return body.global_transform * (Vector3(0, 4.3, 2.4) * size_of)

func _wires() -> void:
	var a = top()
	if a.plan == "tied" and mode == "chase":
		wire.draw(horn(), g.player.spot() + Vector3.UP * 1.7, g.cam.position, g.time, 1.0)
	elif lead and live > 0.04 and mode != "flung" and mate.mode != "flung":
		# low to the ground when it's meant for him, so it's plain that he should jump it
		var low := clampf((live - 0.4) * 2.0, 0.0, 1.0)
		wire.wide = lerpf(0.22, 0.5, low)
		wire.draw(horn().lerp(at + Vector3.UP * 1.3, low), mate.horn().lerp(mate.at + Vector3.UP * 1.3, low), g.cam.position, g.time, live)
	else:
		wire.visible = false

func wear() -> float:
	var a = top()
	return hp + (2000.0 if a.plan == "tied" and mode == "chase" else (1000.0 if lead and live > 0.3 else 0.0))

func as_was(worn: float, dt: float) -> void:
	super(worn, dt)
	wire.visible = false
	if worn >= 2000.0:
		wire.draw(horn(), g.deck.luke.body.global_position + Vector3.UP * 1.7, g.cam.position, g.deck.now, 1.0)
	elif worn >= 1000.0:
		for o in get_parent().get_children():
			if o != self and o.get("casting") == "zap" and o.visible:
				wire.draw(at + Vector3.UP * 1.3, o.at + Vector3.UP * 1.3, g.cam.position, g.deck.now, 1.0)

func glow(gl) -> void:
	gl.shade(self, 2.8, 5.2)
	var x := body.global_transform
	for s in [-1.0, 1.0]:
		gl.halo(x * (Vector3(0.62 * s, 4.35, 2.65) * size_of), 2.6 + randf() * 1.2, lamp_c, 0.8)
		gl.halo(x * (Vector3(0.30 * s, 2.0, -4.0) * size_of), 1.6, lamp_c, 0.7)
	if top().plan in ["split", "tied"]:
		gl.pool(Transform3D(transform.basis, transform.origin), Vector2(8, 8), lamp_c * randf_range(0.5, 0.9), 0.0)
