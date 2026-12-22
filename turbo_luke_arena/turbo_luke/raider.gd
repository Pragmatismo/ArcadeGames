extends Node3D
## One heavy bike from The Backfires. kind is "bruiser" (bat or bar) or "rocketeer".
## Raiders ride in packs (see pack.gd) and only fight well together.

const T = preload("tuning.gd")
const K = preload("kit.gd")
const Models = preload("models.gd")

## Who rides what (models r_name and a_name in art/raiders.glb)
const CREW := {
	"bruiser": ["mohawk", "red", "beard", "blonde"], "rocketeer": ["rocketeer"], "skimmer": ["skimmer"],
	"bertha": ["bertha"], "hornet": ["hornet"], "miner": ["miner"],
	"trooper": ["trooper"],
}
## Axle height and position, front then back, so the wheels can turn
const MACHINES := {
	"bruiser": [Vector2(1.0, -3.0), Vector2(1.2, 2.5)], "skimmer": [Vector2(0.95, -3.15), Vector2(1.1, 2.45)],
	"bertha": [Vector2(0.95, -2.75), Vector2(1.32, 2.35)],
}

## What each kind is like. Everything is compared with an ordinary bruiser, which is 1.
const KINDS := {
	"bruiser": {"scale": 1.0, "tough": 1.0, "weight": 1.0, "fast": 1.0, "agile": 1.0, "hit": 1.0, "reach": 1.0, "gap": 1.0, "score": 500, "hull": "8a2f1c", "lamp": "ff7a1f"},
	"rocketeer": {"scale": 1.0, "tough": 1.0, "weight": 1.3, "fast": 1.0, "agile": 1.0, "hit": 1.0, "reach": 1.0, "gap": 1.0, "score": 700, "hull": "5a3f96", "lamp": "ffc93c"},
	"skimmer": {"scale": 0.72, "tough": 0.55, "weight": 0.5, "fast": 1.22, "agile": 1.7, "hit": 0.55, "reach": 0.95, "gap": 0.65, "score": 400, "hull": "1f8f6a", "lamp": "b6ff3d"},
	"bertha": {"scale": 1.65, "tough": 2.6, "weight": 2.7, "fast": 0.94, "agile": 0.62, "hit": 2.1, "reach": 1.55, "gap": 1.7, "score": 1500, "hull": "7a1f4d", "lamp": "ff3d6e"},
	"hornet": {"scale": 1.0, "tough": 1.0, "weight": 1.2, "fast": 1.02, "agile": 1.1, "hit": 1.0, "reach": 1.0, "gap": 1.0, "score": 900, "hull": "b8860f", "lamp": "fff04d"},
	"miner": {"scale": 0.92, "tough": 0.9, "weight": 1.0, "fast": 1.25, "agile": 1.2, "hit": 1.0, "reach": 1.0, "gap": 1.0, "score": 800, "hull": "3d5a6b", "lamp": "ff2a2a"},
	"trooper": {"scale": 1.0, "tough": 0.9, "weight": 1.0, "fast": 1.08, "agile": 1.2, "hit": 0.9, "reach": 1.0, "gap": 1.0, "score": 700, "hull": "e8ecf8", "lamp": "8af0ff"},
}
const COMMANDS := ["trooper"] # not Backfires: modelled in bosses.glb

var g
var kind := "bruiser"
var about := {} # this kind's line from KINDS
var rad := 2.3
var struck_at := Vector3.ZERO # where the last missile landed
var long := 0.0 # half the length of its spine, for bosses too long to be a circle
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
var nerve := 1.0 # 1 is calm and driving well, 0 is blind panic. Luke's the one who takes it away
var spook_t := 0.0 # wait before the same scare works again
var look_t := 0.0 # calm riders pick a clear line a few times a second
var detour := 0.0 # the detour it has picked, as an angle
var dodging := false
var doing := "" # what's on its mind, for the replay labels

var body: Node3D
var bat: Node3D
var bits: Array[MeshInstance3D] = [] # the bike, the rider, and the arm with the bat
var who := "" # which of the crew
var axle := Vector2.ONE
var rolled := 0.0
var lamp_c := Color.WHITE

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
	if who == "": # the replay asks for somebody in particular
		who = CREW[kind].pick_random()
	var m := MACHINES.get(kind, MACHINES.bruiser) as Array
	var paint: ShaderMaterial = g.look.one("paint")
	# layer 4 is "live action": the replay camera hides it and shows its own recording
	var file := "bosses" if kind in COMMANDS else "raiders"
	bits = [Models.put(skin, Models.mesh(file, kind), paint, 8), Models.put(skin, Models.mesh(file, "r_" + who), paint, 8)]
	bat = Node3D.new()
	bat.name = "Bat"
	skin.add_child(bat)
	if fights():
		bat.position = Models.hinge(file, "a_" + who)
		bits.append(Models.put(bat, Models.mesh(file, "a_" + who), paint, 8))
	for b in bits:
		b.set_instance_shader_parameter("rim", Color(Color(about.lamp).lerp(Color("ff6a1f"), 0.5), 0.85))
	bits[0].set_instance_shader_parameter("axles", Vector4(m[0].y, m[1].y, 0, 0))
	axle = Vector2(m[0].x, m[1].x)
	lamp_c = Color(about.lamp)

func fights() -> bool:
	return kind in ["bruiser", "skimmer", "bertha", "trooper"]

func spot() -> Vector3:
	return at

## Where the scarf ties on.
func tie_point() -> Vector3:
	return at + Vector3.UP * 2.4

## How far up its length the scarf is tied, measured from the middle.
func tie_ahead() -> float:
	return 0.0

## The part of it closest to p.
func nearest(p: Vector3) -> Vector3:
	if long <= 0.0:
		return pos
	var f := K.fwd(yaw)
	return pos + f * clampf(K.flat(p - pos).dot(f), -long, long)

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
	spook_t -= dt
	nerve = minf(1.0, nerve + dt / maxf(T.v.nerve_back, 0.1)) if state != "held" else 0.0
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
	doing = "in formation"
	if state == "held":
		doing = "fighting the scarf"
		# fights the scarf: tries to haul Luke back towards its mates
		want = gap.normalized() * fast
		agile *= 0.35
		if randf() < dt * 20.0:
			g.fx.burst(at, 3, K.GOLD, 10)
	elif pack:
		if gap.length() > 60.0:
			lost = 1.0
			doing = "catching up"
			want = g.world.route(pos, area, home, pack.area, vel) * fast * 1.3
		else:
			want = pack.vel + gap * 1.5
			# close enough to hit him: lunge out of line. Skimmers dart in from much further
			var lunge: float = T.v.swing_range * (6.0 if kind == "skimmer" else 2.2)
			if pack.tight():
				# guarding the boss: stay in the ring unless he comes right up to it
				lunge = T.v.swing_range * 1.1
				want = pack.vel + gap * 3.2
				doing = "guarding the boss"
			if kind == "miner" and g.world.same(area, p.area):
				# races ahead of him to lay mines in his way
				doing = "getting ahead to lay mines"
				want = p.vel + K.flat(p.pos + p.fwd() * 62.0 + p.right() * sin(g.time * 1.3 + slot) * 16.0 - pos) * 1.6
			elif dist < lunge and fights() and g.world.same(area, p.area):
				want = p.vel + d.normalized() * maxf(0.0, dist - 5.0) * 4.0
				doing = "going for Luke"
			want = want.limit_length(fast * 1.35)
	if state == "ride":
		_shoot(dt, p, dist)
	if fights():
		_fight(p, d, dist)
	# steer round obstacles, unless Luke is doing the steering
	var skill: float = T.v.driver_skill * nerve
	dodging = false
	if vel.length() > 6.0 and state != "held":
		if skill > 0.45:
			want = _clear_line(dt, want, skill)
			if dodging:
				agile *= 1.7
		else:
			want = _panic_line(want)
	var room: float = lerpf(0.0, 3.0, skill)
	for r in g.raiders:
		if r != self:
			var away := K.flat(pos - r.pos)
			var l := away.length()
			var near: float = 6.5 + room if not r.loose() else 6.5 # nobody expects a mate to come cartwheeling in
			if l < near and l > 0.01:
				want += away / l * (near - l) * 6.0
	if nerve < 0.45:
		# all over the road
		doing = "PANICKING"
		want += K.right(yaw) * sin(g.time * 7.0 + slot * 2.1) * 26.0 * (0.45 - nerve)
	if shaky():
		agile *= 0.6
		want += K.right(yaw) * sin(g.time * 11.0 + slot) * 10.0
	vel = vel.move_toward(want, agile * dt)

## A calm rider: looks well ahead, and if the way is blocked picks the nearest clear line round it.
func _clear_line(dt: float, want: Vector3, skill: float) -> Vector3:
	var sp := vel.length()
	look_t -= dt
	if look_t > 0.0:
		if detour == 0.0:
			return want
	else:
		look_t = 0.07
		var f := (vel * 0.75 + want * 0.25).normalized()
		var far := clampf(sp * lerpf(0.9, 1.35, skill), 22.0, 85.0)
		var ahead := []
		var seen := {}
		for q in [pos, pos + f * 45.0]:
			for o in g.world.near(q):
				if not o.has("r") or o.r <= 0.0 or o.get("dead", false):
					continue
				var od: Vector3 = o.p - pos
				var along := od.dot(f)
				if along < -2.0 or along > far + 8.0 or absf(od.x * f.z - od.z * f.x) > 34.0:
					continue
				var k := Vector2(o.p.x, o.p.z)
				if not seen.has(k):
					seen[k] = true
					ahead.append([K.flat(od), o.r + rad + (2.6 if o.kind == "drum" else 1.3)])
		var was := detour
		detour = 0.0
		if not ahead.is_empty():
			var top := INF
			for a in [0.0, 0.16, -0.16, 0.34, -0.34, 0.58, -0.58, 0.9, -0.9]:
				var way := f.rotated(Vector3.UP, a)
				var cost: float = absf(a) + absf(a - was) * 0.35
				for q in ahead:
					var al: float = q[0].dot(way)
					if al < 0.0:
						continue
					var miss: float = absf(q[0].x * way.z - q[0].z * way.x)
					if miss < q[1]:
						cost += 6.0 * (1.15 - minf(al, far) / far) + (q[1] - miss) * 0.1
				if cost < top:
					top = cost
					detour = a
		if detour == 0.0:
			return want
	dodging = true
	doing = "steering round something"
	var way2 := (vel * 0.75 + want * 0.25).normalized().rotated(Vector3.UP, detour)
	return way2 * maxf(want.length() * 0.92, 18.0)

## A rattled one: spots things late and overdoes it.
func _panic_line(want: Vector3) -> Vector3:
	var sp := vel.length()
	var f := vel / sp
	var s := Vector3(-f.z, 0, f.x)
	for o in g.world.near(pos):
		if not o.has("r") or o.r <= 0.0 or o.get("dead", false):
			continue
		var od: Vector3 = o.p - pos
		var ahead := od.dot(f)
		if ahead > 0.0 and ahead < sp * 0.55:
			var off := od.dot(s)
			var room: float = o.r + 4.0
			if absf(off) < room:
				want -= s * (signf(off) if off != 0.0 else 1.0) * (room - absf(off)) * 9.0
	return want

## Something Luke did has shaken it. amount: 0 to 1. from: what it's flinching away from.
func rattle(amount: float, from := Vector3.INF) -> void:
	if dead or state in ["burning", "tumble"]:
		return
	amount *= T.v.nerve_hit / lerpf(1.0, tough, 0.4)
	nerve = maxf(0.0, nerve - amount)
	if nerve < 0.6:
		by_luke = maxf(by_luke, 3.0) # whatever it hits next is his doing
	if from.is_finite() and state != "held":
		var away := K.flat(pos - from)
		var side := K.right(yaw) * (1.0 if away.dot(K.right(yaw)) >= 0.0 else -1.0)
		vel += side * 15.0 * minf(amount, 1.0) / sqrt(weight)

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
	var out := Vector3.ZERO
	for b in g.chiefs():
		if b == self or b.area != area or not b.solid():
			continue
		var to := K.flat(b.pos + b.vel * 0.25 - pos)
		if to.length() > far or to.length() < 0.5 or way.angle_to(to) > deg_to_rad(wide):
			continue
		if out == Vector3.ZERO or to.length() < out.length():
			out = to
	return out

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
			g.boom_drum(hit.obj, false, self)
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
		amount *= lerpf(0.6, 0.15, nerve) # calm riders ride it out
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
		_shine(dt)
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
	_shine(dt)
	if shaky() and randf() < dt * 16.0:
		g.fx.smoke(at + Vector3.UP * 2.0, 1)

## For the replay: a number that says how battered it looks, and putting that back on a copy.
func wear() -> float:
	return 0.0

func as_was(_worn: float, dt: float) -> void:
	_shine(dt)

## Heat glow, warning flashes and turning wheels.
func _shine(dt: float) -> void:
	rolled = fmod(rolled + vel.length() * dt / about.scale * (0.35 if state in ["tumble", "burning"] else 1.0), 6000.0)
	var h := clampf(heat / 100.0, 0.0, 1.0)
	var warn := 1.0 if state == "windup" or (salvo > 0 and fmod(g.time, 0.1) < 0.05) else 0.0
	for b in bits:
		b.set_instance_shader_parameter("heat", h)
	if bits.size() > 2:
		bits[2].set_instance_shader_parameter("flash", warn)
		bits[2].set_instance_shader_parameter("flash_c", Color(1.0, 0.92, 0.55, 1.0))
	else:
		bits[1].set_instance_shader_parameter("flash", warn * 0.6)
	bits[0].set_instance_shader_parameter("wheels", Vector4(rolled, axle.x, axle.y, 0))
	if kind == "miner":
		bits[0].set_instance_shader_parameter("axles", Vector4(-3.0, 2.5, fmod(g.time * 14.0, TAU), 0))

## Shadow and headlamps.
func glow(gl) -> void:
	var s: float = about.scale
	gl.shade(self, 3.0 * s, 5.4 * s)
	if state in ["tumble", "burning"]:
		gl.halo(at + Vector3.UP * 1.6 * s, 4.5 * s, Color(1.0, 0.45, 0.12), 0.55)
		return
	var x := body.global_transform * skin.transform
	var warm: float = 0.55 + 0.45 * clampf(heat / 60.0, 0.0, 1.0)
	gl.halo(x * Vector3(0, 2.1, -3.0), 2.6 * s, lamp_c, 0.62)
	gl.halo(x * Vector3(0, 2.0, 3.8), 2.4 * s, Color(1.0, 0.16, 0.12), 0.55 * warm)

func add_heat(a: float, why := "BURNED OUT!") -> void:
	if state == "burning" or dead:
		return
	heat += a / tough
	rattle(a / 90.0)
	if heat >= 100.0:
		cause = why
		g.player.drop(self)
		set_state("burning", 0.7)
		vel += K.flat(pos - g.player.pos).normalized() * 10.0
		g.fx.burst(at + Vector3.UP, 24, K.ORANGE, 16)
		g.sfx.play("ignite")

func grabbed() -> void:
	by_luke = 4.0
	nerve = 0.0
	g.scare(pos, 24.0, 0.45, self)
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
	rattle(0.25)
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
