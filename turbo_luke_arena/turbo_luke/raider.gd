extends Node3D
## One heavy bike from The Backfires. kind is "bruiser" (bat or bar) or "rocketeer".
## Raiders ride in packs (see pack.gd) and only fight well together.

const T = preload("tuning.gd")
const K = preload("kit.gd")

## What each kind is like. Everything is compared with an ordinary bruiser, which is 1.
const KINDS := {
	"bruiser": {"scale": 1.0, "tough": 1.0, "weight": 1.0, "fast": 1.0, "agile": 1.0, "hit": 1.0, "reach": 1.0, "gap": 1.0, "score": 500, "hull": "8a2f1c", "lamp": "ff7a1f"},
	"rocketeer": {"scale": 1.0, "tough": 1.0, "weight": 1.3, "fast": 1.0, "agile": 1.0, "hit": 1.0, "reach": 1.0, "gap": 1.0, "score": 700, "hull": "5a3f96", "lamp": "ffc93c"},
	"skimmer": {"scale": 0.72, "tough": 0.55, "weight": 0.5, "fast": 1.22, "agile": 1.7, "hit": 0.55, "reach": 0.95, "gap": 0.65, "score": 400, "hull": "1f8f6a", "lamp": "b6ff3d"},
	"bertha": {"scale": 1.65, "tough": 2.6, "weight": 2.7, "fast": 0.94, "agile": 0.62, "hit": 2.1, "reach": 1.55, "gap": 1.7, "score": 1500, "hull": "7a1f4d", "lamp": "ff3d6e"},
	"hornet": {"scale": 1.0, "tough": 1.0, "weight": 1.2, "fast": 1.02, "agile": 1.1, "hit": 1.0, "reach": 1.0, "gap": 1.0, "score": 900, "hull": "b8860f", "lamp": "fff04d"},
	"miner": {"scale": 0.92, "tough": 0.9, "weight": 1.0, "fast": 1.25, "agile": 1.2, "hit": 1.0, "reach": 1.0, "gap": 1.0, "score": 800, "hull": "3d5a6b", "lamp": "ff2a2a"},
}

var g
var kind := "bruiser"
var about := {} # this kind's line from KINDS
var rad := 2.3
var tough := 1.0
var weight := 1.0
var salvo := 0 # missiles still to come in a stream
var salvo_t := 0.0
var skin: Node3D # scaled up or down by kind
var pack = null
var slot := 0
var pos := Vector3.ZERO # flat map position; the world bends it up the vert ramps
var area := 0 # which bit of the map it is on: see world.gd
var at := Vector3.ZERO # real position in the world
var vel := Vector3.ZERO
var vy := 0.0
var yaw := 0.0
var grounded := true
var heat := 0.0
var damage := 0.0
var balance := 100.0 # runs out when hauled about, and then the bike goes over
var by_luke := 0.0 # seconds left of this being Luke's doing, for scoring and the cameras
var chain := 0 # how many bikes down the line from Luke's victim
var bowled_n := 0 # how many mates this one has taken down
var tum := Basis.IDENTITY
var tum_axis := Vector3.BACK
var tum_age := 0.0
var state := "ride" # ride, windup, swing, held, loose, tumble, burning
var st := 0.0
var cd := 1.0
var spin := 0.0
var skid := 0.0
var dead := false
var shooter_t := 0.0
var lost := 0.0 # seconds left of being separated from the pack
var cause := "" # what finished it off, for the score message
var hit_side := 1.0

var body: Node3D
var bat: Node3D
var hull: StandardMaterial3D
var lamp: StandardMaterial3D
var bat_mat: StandardMaterial3D

func setup(game, k: String) -> void:
	g = game
	kind = k
	cd = randf_range(0.2, 1.0)
	about = KINDS[kind]
	rad = 2.3 * about.scale
	tough = about.tough
	weight = about.weight
	body = Node3D.new()
	add_child(body)
	skin = Node3D.new()
	skin.scale = Vector3.ONE * about.scale
	body.add_child(skin)
	skin.name = "Skin" # fixed names, so the replay's copies can find their parts
	hull = K.mat(Color(about.hull), 0.0, 0.45, 0.1)
	hull.emission_enabled = true
	hull.emission = Color.BLACK
	lamp = K.glow(Color(about.lamp))
	var tyre := K.mat(Color("2a1c2c"))
	var steel := K.mat(Color("b8a6b4"), 0.0, 0.35, 0.3)
	var leather := K.mat([Color("a33a22"), Color("6b2a35"), Color("b0601f")].pick_random(), 0.0, 0.3)
	var flesh := K.mat([Color("d99a72"), Color("8f5a3c"), Color("f0b995")].pick_random())
	var hair := K.mat([Color("1a0d12"), Color("c2381d"), Color("e8c15a")].pick_random())
	# long, low, wide and heavy
	K.put(skin, K.box(1.9, 1.2, 3.8), hull, Vector3(0, 1.35, 0.1))
	K.put(skin, K.box(1.3, 0.7, 2.2), hull, Vector3(0, 1.5, -2.2), Vector3(-10, 0, 0))
	K.put(skin, K.box(2.7, 0.8, 1.2), steel, Vector3(0, 1.05, 0.0))
	K.put(skin, K.cyl(1.0, 1.0, 0.8, 16), tyre, Vector3(0, 1.0, -3.0), Vector3(0, 0, 90))
	K.put(skin, K.cyl(1.2, 1.2, 1.7, 16), tyre, Vector3(0, 1.2, 2.5), Vector3(0, 0, 90))
	K.put(skin, K.cyl(0.55, 0.55, 1.75, 10), steel, Vector3(0, 1.2, 2.5), Vector3(0, 0, 90))
	K.put(skin, K.box(2.4, 0.9, 0.25), steel, Vector3(0, 1.5, -3.9), Vector3(-15, 0, 0))
	K.put(skin, K.ball(0.42), lamp, Vector3(-0.45, 2.1, -3.0))
	K.put(skin, K.ball(0.42), lamp, Vector3(0.45, 2.1, -3.0))
	for s in [-1.0, 1.0]:
		K.put(skin, K.cyl(0.26, 0.2, 3.4, 10), steel, Vector3(1.25 * s, 1.5, 1.8), Vector3(75, 0, 0))
		K.put(skin, K.cyl(0.27, 0.27, 0.3, 10), lamp, Vector3(1.25 * s, 1.95, 3.4), Vector3(75, 0, 0))
	# hot stripes so the pack reads at a distance
	K.put(skin, K.box(2.0, 0.16, 3.9), lamp, Vector3(0, 1.75, 0.1))
	K.put(skin, K.box(0.5, 0.35, 0.1), K.glow(Color("ff2a2a")), Vector3(0, 2.1, 2.1))
	# rider
	var wide := randf_range(0.55, 0.8)
	K.put(skin, K.cyl(wide, 0.42, 1.4, 10), leather, Vector3(0, 2.7, 0.6), Vector3(-8, 0, 0))
	K.put(skin, K.ball(0.42), flesh, Vector3(0, 3.7, 0.45))
	for s2 in [-1.0, 1.0]:
		K.put(skin, K.ball(0.36), steel, Vector3((wide + 0.1) * s2, 3.2, 0.5))
		K.put(skin, K.cyl(0.24, 0.28, 1.5, 8), leather, Vector3(0.75 * s2, 1.9, 0.3), Vector3(-60, 0, 8 * s2))
	if randf() < 0.5:
		K.put(skin, K.ball(0.46), hair, Vector3(0, 3.85, 0.55))
		K.put(skin, K.cyl(0.22, 0.06, 1.5, 8), hair, Vector3(0, 3.6, 1.35), Vector3(65, 0, 0))
	else:
		K.put(skin, K.box(0.22, 0.5, 1.0), hair, Vector3(0, 4.15, 0.5))
	if kind == "rocketeer":
		for s3 in [-1.0, 1.0]:
			K.put(skin, K.cyl(0.45, 0.45, 3.2, 10), hull, Vector3(1.5 * s3, 2.8, 0.6), Vector3(90, 0, 0))
			K.put(skin, K.cyl(0.48, 0.48, 0.25, 10), K.glow(K.PINK), Vector3(1.5 * s3, 2.8, -1.0), Vector3(90, 0, 0))
	bat = Node3D.new()
	bat.position = Vector3(0, 3.1, 0.3)
	skin.add_child(bat)
	bat.name = "Bat"
	bat_mat = K.mat(Color("b9a0a8"), 0.0, 0.3, 0.6)
	bat_mat.emission_enabled = true
	bat_mat.emission = Color.BLACK
	if kind == "bertha":
		K.put(bat, K.cyl(0.16, 0.16, 3.6, 8), leather, Vector3(0, 0, -2.2), Vector3(90, 0, 0))
		K.put(bat, K.box(1.5, 1.1, 1.1), bat_mat, Vector3(0, 0, -4.4))
	elif fights():
		K.put(bat, K.cyl(0.17, 0.17, 1.1, 8), leather, Vector3(0, 0, -0.9), Vector3(90, 0, 0))
		if randf() < 0.5:
			K.put(bat, K.cyl(0.14, 0.27, 3.0, 10), bat_mat, Vector3(0, 0, -2.8), Vector3(90, 0, 0))
		else:
			K.put(bat, K.cyl(0.13, 0.13, 3.4, 8), bat_mat, Vector3(0, 0, -3.0), Vector3(90, 0, 0))
			K.put(bat, K.box(0.7, 0.45, 0.45), bat_mat, Vector3(0, 0, -4.5))
	_extras(steel)
	# layer 4 is "live action": the replay camera hides it and shows its own recording
	for m in body.find_children("*", "MeshInstance3D", true, false):
		m.layers = 8

func _extras(steel: Material) -> void:
	match kind:
		"skimmer":
			K.put(skin, K.box(0.2, 1.4, 1.6), lamp, Vector3(0, 2.6, 2.6), Vector3(-30, 0, 0))
			K.put(skin, K.box(3.4, 0.14, 0.7), hull, Vector3(0, 1.6, -2.6), Vector3(0, 0, 0))
		"bertha":
			for s in [-1.0, 1.0]:
				K.put(skin, K.cyl(1.25, 1.25, 1.0, 16), K.mat(Color("2a1c2c")), Vector3(1.9 * s, 1.25, 2.5), Vector3(0, 0, 90))
				K.put(skin, K.box(0.5, 1.5, 3.0), steel, Vector3(1.5 * s, 1.7, 0.2))
			K.put(skin, K.box(3.6, 1.6, 0.4), hull, Vector3(0, 1.6, -4.1), Vector3(-20, 0, 0))
			for i in 5:
				K.put(skin, K.cyl(0.0, 0.25, 0.9, 6), lamp, Vector3(-1.4 + i * 0.7, 1.7, -4.6), Vector3(-90, 0, 0))
		"hornet":
			# a six-barrelled box on the back
			K.put(skin, K.box(2.6, 1.7, 2.0), hull, Vector3(0, 3.6, 2.0), Vector3(12, 0, 0))
			for i in 6:
				K.put(skin, K.cyl(0.3, 0.3, 0.3, 10), K.glow(K.PINK), Vector3(-0.8 + (i % 3) * 0.8, 3.45 + (i / 3) * 0.8, 0.95), Vector3(102, 0, 0))
		"miner":
			K.put(skin, K.box(2.2, 1.2, 1.8), steel, Vector3(0, 2.2, 3.0))
			for i in 3:
				K.put(skin, K.ball(0.45), K.glow(Color("ff2a2a")), Vector3(-0.7 + i * 0.7, 3.0, 3.0))

func fights() -> bool:
	return kind in ["bruiser", "skimmer", "bertha"]

func spot() -> Vector3:
	return at

func fwd() -> Vector3:
	return K.fwd(yaw)

func shaky() -> bool:
	return heat >= 60.0 or damage >= 60.0

func loose() -> bool:
	return state in ["held", "loose", "tumble", "burning"]

func set_state(s: String, t := 0.0) -> void:
	state = s
	st = t

func tick(dt: float) -> void:
	var p = g.player
	st -= dt
	cd -= dt
	lost -= dt
	by_luke -= dt
	if state != "held":
		balance = minf(100.0, balance + 18.0 * dt)
	heat = maxf(0.0, heat - 3.0 * dt) if state != "burning" else 100.0
	var d := K.flat(p.pos - pos)
	var dist := d.length()
	match state:
		"burning":
			spin += dt * 9.0
			vel *= exp(-0.5 * dt)
			if randf() < dt * 30.0:
				g.fx.smoke(at + Vector3.UP, 2)
			if st <= 0.0:
				g.wreck(self)
				return
		"tumble":
			_tumble(dt, p)
			if dead:
				return
		"loose":
			# thrown off balance: sliding, no steering
			skid = lerpf(skid, 0.9 * hit_side, 1.0 - exp(-6.0 * dt))
			vel *= exp(-0.12 * dt)
			if st <= 0.0:
				set_state("ride")
		_:
			skid = lerpf(skid, 0.0, 1.0 - exp(-5.0 * dt))
			_ride(dt, p, d, dist)
	if dead:
		return
	_move(dt)
	_pose(dt)

func _ride(dt: float, p, d: Vector3, dist: float) -> void:
	var fast: float = T.v.raider_speed * g.pace() * about.fast
	var agile: float = T.v.raider_accel * about.agile
	var want := Vector3.ZERO
	var home: Vector3 = pack.slot_pos(slot) if pack else pos
	var gap := K.flat(home - pos)
	if state == "held":
		# fights the scarf: tries to haul Luke back towards its mates
		want = gap.normalized() * fast
		agile *= 0.35
		if randf() < dt * 20.0:
			g.fx.burst(at, 3, K.GOLD, 10)
	elif pack:
		if gap.length() > 60.0:
			lost = 1.0
			want = g.world.route(pos, area, home, pack.area, vel) * fast * 1.3
		else:
			want = pack.vel + gap * 1.5
			# close enough to hit him: lunge out of line. Skimmers dart in from much further
			var lunge: float = T.v.swing_range * (6.0 if kind == "skimmer" else 2.2)
			if kind == "miner" and g.world.same(area, p.area):
				# races ahead of him to lay mines in his way
				want = p.vel + K.flat(p.pos + p.fwd() * 62.0 + p.right() * sin(g.time * 1.3 + slot) * 16.0 - pos) * 1.6
			elif dist < lunge and fights() and g.world.same(area, p.area):
				want = p.vel + d.normalized() * maxf(0.0, dist - 5.0) * 4.0
			want = want.limit_length(fast * 1.35)
	if state == "ride":
		_shoot(dt, p, dist)
	if fights():
		_fight(p, d, dist)
	# steer round obstacles, unless Luke is doing the steering
	var sp := vel.length()
	if sp > 6.0 and state != "held":
		var f := vel / sp
		var s := Vector3(-f.z, 0, f.x)
		for o in g.world.near(pos):
			if not o.has("r") or o.r <= 0.0 or o.get("dead", false):
				continue
			var od: Vector3 = o.p - pos
			var ahead := od.dot(f)
			if ahead > 0.0 and ahead < sp * 0.8:
				var off := od.dot(s)
				var room: float = o.r + 4.0
				if absf(off) < room:
					want -= s * (signf(off) if off != 0.0 else 1.0) * (room - absf(off)) * 9.0
	for r in g.raiders:
		if r != self:
			var away := K.flat(pos - r.pos)
			var l := away.length()
			if l < 6.5 and l > 0.01:
				want += away / l * (6.5 - l) * 6.0
	if shaky():
		agile *= 0.6
		want += K.right(yaw) * sin(g.time * 11.0 + slot) * 10.0
	vel = vel.move_toward(want, agile * dt)

## Going over: cartwheeling, bouncing and curling away, taking out anyone in the road.
func _tumble(dt: float, p) -> void:
	tum_age += dt
	tum = (tum * Basis(tum_axis, clampf(vel.length() / 5.0, 5.0, 14.0) * dt)).orthonormalized()
	var tied: bool = p.has_raider() and p.hook == self
	if tied:
		by_luke = 4.0
		chain = 0
		st = maxf(st, 0.9) # stays in one piece on the end of the scarf: a wrecking ball
	elif not _seek_boss(dt):
		vel = vel.rotated(Vector3.UP, -hit_side * 0.55 * dt) * exp(-0.2 * dt)
	if randf() < dt * 26.0:
		g.fx.smoke(at + Vector3.UP * 1.5, 1)
	if randf() < dt * 18.0:
		g.fx.debris(at + Vector3.UP * 1.5, 1, K.ORANGE)
	if st <= 0.0:
		cause = cause if cause != "" else "WIPED OUT!"
		g.wreck(self)

## Something to aim at: the boss, if he's close and roughly the right way.
func _boss_ahead(way: Vector3, far: float, wide: float) -> Vector3:
	var b = g.boss
	if b == null or not is_instance_valid(b) or b.dead or b == self or b.area != area:
		return Vector3.ZERO
	var to := K.flat(b.pos + b.vel * 0.25 - pos)
	if to.length() > far or to.length() < 0.5 or way.angle_to(to) > deg_to_rad(wide):
		return Vector3.ZERO
	return to

## A raider Luke has thrown curves in towards the boss, so a rough aim is good enough.
func _seek_boss(dt: float) -> bool:
	if by_luke <= 0.0 or chain > 0 or T.v.throw_help <= 0.0 or tum_age > 5.0 or vel.length() < 1.0:
		return false
	var to := _boss_ahead(vel, 95.0, 100.0)
	if to == Vector3.ZERO:
		return false
	var turn: float = vel.signed_angle_to(to, Vector3.UP)
	vel = vel.rotated(Vector3.UP, clampf(turn, -1.0, 1.0) * minf(1.0, 4.5 * T.v.throw_help * dt))
	if vel.length() < 62.0:
		vel += vel.normalized() * 40.0 * T.v.throw_help * dt
	st = maxf(st, 0.4) # stays in one piece long enough to get there
	return true

func unbalance(amount: float, side: float) -> void:
	if state in ["burning", "tumble"] or dead:
		return
	balance -= amount / lerpf(1.0, tough, 0.8)
	if balance <= 0.0:
		topple(side, 0)

## The moment it loses it.
func topple(side: float, link: int) -> void:
	if state in ["burning", "tumble"] or dead:
		return
	balance = 0.0
	chain = link
	bowled_n = 0
	hit_side = side if side != 0.0 else 1.0
	set_state("tumble", T.v.tumble_time * randf_range(0.8, 1.15) * (1.0 if link == 0 else 0.75))
	tum = Basis.IDENTITY
	tum_age = 0.0
	# mostly a barrel roll, with enough end-over-end to make a spiral
	tum_axis = Vector3(randf_range(-0.55, -0.15), randf_range(-0.35, 0.35), -hit_side).normalized()
	vy = T.v.tumble_bounce * 0.9
	grounded = false
	g.sfx.play("skid")
	g.fx.debris(at + Vector3.UP, 8, K.GOLD)
	g.toppled(self)

func _shoot(dt: float, p, dist: float) -> void:
	shooter_t -= dt
	salvo_t -= dt
	if salvo > 0 and salvo_t <= 0.0:
		salvo -= 1
		salvo_t = 0.15
		g.fire_rocket(self, true)
	if shooter_t > 0.0 or dist < 18.0 or not g.world.same(area, p.area):
		return
	match kind:
		"rocketeer":
			if dist < 150.0 and g.rockets.size() < 5:
				shooter_t = T.v.rocket_gap * randf_range(0.8, 1.3)
				g.fire_rocket(self)
		"hornet":
			if dist < 130.0 and g.rockets.size() < 12:
				shooter_t = T.v.rocket_gap * randf_range(1.3, 1.9)
				salvo = int(T.v.stream_size)
				g.sfx.play("warn")
		"miner":
			if dist < 130.0 and (pos - p.pos).dot(p.fwd()) > 25.0 and area == 0 and pos.y < 0.5 and g.world.ground(pos) < 0.4:
				shooter_t = T.v.mine_gap * randf_range(0.8, 1.2)
				g.world.add_mine(K.flat(pos) - vel.normalized() * 4.0)

## Raise the bat, then swing. The raised bat is the warning, and Q or E can parry it.
func _fight(p, d: Vector3, dist: float) -> void:
	var held := state == "held"
	var reach: float = T.v.swing_range * about.reach
	var gap: Vector3 = g.world.between(self, p)
	dist = K.flat(gap).length()
	var level := absf(gap.y) < 4.0
	var side := signf(d.dot(K.right(yaw)))
	if state == "windup" and st <= 0.0:
		set_state("swing", 0.2)
		g.sfx.play("swish")
		if dist < reach and level:
			g.bat_hit(self)
	elif state == "swing" and st <= 0.0:
		set_state("ride")
		cd = T.v.swing_gap * about.gap * randf_range(0.7, 1.3)
	elif state == "ride" and cd <= 0.0 and dist < reach * 1.25 and level:
		hit_side = side if side != 0.0 else 1.0
		set_state("windup", 0.62 if kind == "bertha" else (0.28 if kind == "skimmer" else 0.38))
	elif held and cd <= 0.0 and dist < reach:
		# one-handed swipes while being dragged: weaker and slower
		cd = T.v.swing_gap * about.gap * 1.7
		hit_side = side if side != 0.0 else 1.0
		g.sfx.play("swish")
		g.bat_hit(self, 0.45)

func _move(dt: float) -> void:
	pos.x += vel.x * dt
	pos.z += vel.z * dt
	g.world.update_area(self)
	if area >= g.world.PARK and g.world.wall(pos, area) and g.world.over > g.world.tall * PI * 0.5 and state != "held":
		# raiders don't do tricks: over the top and out
		g.world.leave_wall(self, 14.0, 6.0)
	vel += g.world.vert_pull(pos, area) * dt
	var gh: float = g.world.ground(pos, area)
	if grounded:
		var climb := (gh - pos.y) / dt
		if climb < vy - T.v.gravity * dt - 0.5:
			grounded = false
		else:
			vy = minf(climb, T.v.launch_cap)
			pos.y = gh
	if not grounded:
		vy -= T.v.gravity * dt
		pos.y += vy * dt
		if pos.y <= gh and not g.world.catch_wall(self):
			if vy < -12.0:
				g.fx.burst(at, 6, Color("c98bd8"), 6)
			pos.y = gh
			vy = 0.0
			grounded = true
			if state == "tumble":
				# hits the deck and leaps again
				vy = T.v.tumble_bounce * randf_range(0.5, 1.0) * clampf(vel.length() / 45.0, 0.3, 1.2)
				grounded = vy < 2.0
				g.fx.debris(at + Vector3.UP * 0.5, 4, K.GOLD)
				g.fx.burst(at + Vector3.UP * 0.4, 8, K.ORANGE, 14)
				g.sfx.play("clang")
	var hit: Dictionary = g.world.collide(pos, rad, null, area)
	if hit:
		pos += hit.push
		var into: float = -vel.dot(hit.n)
		if hit.kind == "bar":
			g.world.break_obj(hit.obj)
			g.fx.debris(at + Vector3.UP, 6, K.ORANGE)
			_crash(25.0 if loose() else 6.0, "HURDLED!")
		elif hit.kind == "drum":
			g.boom_drum(hit.obj, false)
		elif hit.kind in ["brick", "tower"]:
			g.smash(hit.obj, vel)
			_crash(into * T.v.crash_damage * (1.7 if hit.kind == "tower" else 1.0), "THROUGH THE WALL!")
			vel *= 0.72
		elif into > 0.0:
			vel += hit.n * into * 1.2
			_crash(into * T.v.crash_damage * 1.3, "WALLOPED!")

## Being thrown or dragged into something hurts far more than clipping it.
func _crash(amount: float, label: String) -> void:
	if dead:
		return
	if not loose() and not shaky():
		amount *= 0.15
	if amount < 3.0:
		return
	damage += amount / tough
	g.sfx.play("clang")
	g.fx.debris(at + Vector3.UP * 1.5, 5, K.GOLD)
	if damage >= 100.0:
		cause = label
		g.wreck(self)
	elif amount > 30.0:
		unbalance(amount * 1.2, hit_side)
		if state != "held" and state != "tumble":
			set_state("loose", 0.8)

func _pose(dt: float) -> void:
	if vel.length() > 3.0:
		yaw = lerp_angle(yaw, K.yaw_of(vel), 1.0 - exp(-4.5 * dt)) # slow to turn: heavy
	transform = g.world.place(pos, area, yaw + spin + skid)
	at = position
	if state == "tumble":
		var mid: Vector3 = Vector3(0, 1.7, 0) * about.scale
		body.transform = Transform3D(tum, mid - tum * mid)
		bat.rotation = Vector3(0.5, tum_age * 13.0, 0)
		bat_mat.emission_energy_multiplier = 0.0
		return
	var p = g.player
	var lean := 0.0
	if state == "held":
		lean = 0.32 * signf(K.flat(pos - p.pos).dot(K.right(yaw)))
	elif state == "loose":
		lean = 0.45 * hit_side
	elif shaky():
		lean = 0.2 * sin(g.time * 20.0)
	body.rotation.x = lerpf(body.rotation.x, clampf(atan2(vy, maxf(vel.length(), 12.0)), -0.6, 0.6), 1.0 - exp(-8.0 * dt))
	body.rotation.z = lerpf(body.rotation.z, lean, 1.0 - exp(-7.0 * dt))
	var aim := wrapf(K.yaw_of(p.pos - pos) - yaw, -PI, PI)
	var want := Vector3(1.0, 0.5 * hit_side, 0)
	var quick := 9.0
	if state == "windup":
		want = Vector3(0.45, aim + 1.5 * hit_side, 0)
		quick = 16.0
	elif state == "swing":
		want = Vector3(-0.1, aim - 1.1 * hit_side, 0)
		quick = 26.0
	elif state == "held":
		want = Vector3(0.3 + 0.4 * sin(g.time * 7.0), aim + 0.9 * sin(g.time * 7.0), 0)
	bat.rotation = bat.rotation.lerp(want, 1.0 - exp(-quick * dt))
	bat_mat.emission = Color(1.0, 0.75, 0.3)
	bat_mat.emission_energy_multiplier = 2.2 if state == "windup" else 0.0
	var h := clampf(heat / 100.0, 0.0, 1.0)
	hull.emission = Color(1.0, 0.2 + 0.5 * h * h, 0.05 + 0.3 * h * h)
	hull.emission_energy_multiplier = 0.12 + h * h * 2.6
	lamp.albedo_color = Color.WHITE if state == "windup" or (salvo > 0 and fmod(g.time, 0.1) < 0.05) else Color(about.lamp)
	if shaky() and randf() < dt * 16.0:
		g.fx.smoke(at + Vector3.UP * 2.0, 1)

func add_heat(a: float, why := "BURNED OUT!") -> void:
	if state == "burning" or dead:
		return
	heat += a / tough
	if heat >= 100.0:
		cause = why
		g.player.drop(self)
		set_state("burning", 0.7)
		vel += K.flat(pos - g.player.pos).normalized() * 10.0
		g.fx.burst(at + Vector3.UP, 24, K.ORANGE, 16)
		g.sfx.play("ignite")

func grabbed() -> void:
	by_luke = 4.0
	if not state in ["burning", "tumble"]:
		set_state("held")
		cd = 0.7

## Let go of. If it was already wobbling, that's the end of it.
func released(side: float) -> void:
	if not state in ["held", "tumble"]:
		return
	var out: Vector3 = (g.player.right() * side + g.player.fwd() * 0.3).normalized()
	var to := _boss_ahead(out, 110.0, 120.0)
	if to != Vector3.ZERO:
		out = out.lerp(to.normalized(), T.v.throw_help).normalized()
	hit_side = side
	by_luke = 4.0
	g.sfx.play("sling")
	if state == "tumble":
		st = T.v.tumble_time
		vel += out * T.v.fling_power * 1.6
	else:
		vel += out * T.v.fling_power
		if balance < 75.0:
			topple(side, 0)
		else:
			set_state("loose", 1.4)
			g.moment(self, 1, "WOBBLE!")

func shove(v: Vector3, hard: bool) -> void:
	vel += v / (T.v.raider_weight * weight)
	hit_side = signf(v.dot(K.right(yaw))) if v.length() > 0.1 else 1.0
	if loose():
		return
	if hard or shaky():
		unbalance(30.0, hit_side)
		if state != "tumble":
			set_state("loose", 0.9)
	elif state == "windup":
		set_state("ride")
		cd = T.v.swing_gap

## Hit by something explosive. The small ones go up at once; the big ones take a few.
func blast(amount: float, label: String) -> void:
	if dead:
		return
	damage += amount / tough
	if damage >= 100.0:
		cause = label
		g.wreck(self, label)
	else:
		unbalance(70.0, 1.0 if randf() < 0.5 else -1.0)
		g.fx.explode(at + Vector3.UP * 2.0, 0.8)

## Struck by a cartwheeling bike. Returns true if it goes over.
func bowled(side: float, link: int) -> bool:
	if tough > 1.5:
		unbalance(85.0, side)
	else:
		topple(side, link)
	return state == "tumble"
