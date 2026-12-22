extends "raider.gd"
## What every boss has in common: one health bar that only ever goes down, and clear ways to hurt it.
##   - Throw one of its own crew at it. This is the big one.
##   - Make it crash: haul on it with the scarf until it spins out, or trick it into charging something solid.
##   - Burn it, with the jets or the flame trail.
##   - Whip its missiles back.
## Each boss is a script that extends this one and adds a model and some moves. See charlie.gd.

var title := "BOSS"
var hp := 100.0
var hp_ghost := 100.0 # trails behind hp, so every hit leaves a bright gap on the bar
var hit_flash := 0.0
var casting := "" # which entry in main.gd's BOSSES this is
var parts := 3 # bits that fall off: one for each third of the bar
var mode := "chase" # the boss's own moves, plus: stunned, spin, dying
var mt := 0.0 # time left in this mode
var next_move := 5.0
var steady := 100.0 # runs out when hauled on hard, and then it spins out
var held_t := 0.0
var strike_cd := 0.0
var crash_cd := 0.0
var tip_t := 9.0 # reminds the player what works if nothing has landed for a while
var spin_way := 1.0
var want := Vector3.ZERO
var agile := 34.0
var stamina := 1.0 # 2 takes twice the punishment
var guarded := false # the crew ride in close and take the hits
var guard_said := 0.0
var blows_up := true
var tall := 6.0 # where the scarf ties on
var escorted := true # the crew ride round it; otherwise they hunt as a pack of their own

func fights() -> bool:
	return false

func loose() -> bool:
	return false

func shaky() -> bool:
	return false

## 1, 2 or 3: faster and meaner with every third of the bar that goes.
func stage() -> int:
	return clampi(4 - parts, 1, 3)

func go(m: String, t: float) -> void:
	mode = m
	mt = t
	state = "ride"

## Can it be hit at all just now?
func solid() -> bool:
	return mode != "dying"

## Seconds before a missing member of the crew is replaced.
func crew_gap() -> float:
	return 5.0 if guarded else 1.4

## Is one of the crew between the boss and whatever is coming from here?
func covered(from: Vector3) -> bool:
	if not guarded:
		return false
	var way := K.flat(from - pos)
	for r in g.raiders:
		if r.kind == "boss" or r.dead or r.loose():
			continue
		var d := K.flat(r.pos - pos)
		if d.length() < rad + 11.0 and d.length() < way.length() + 2.0 and d.angle_to(way) < 0.7:
			return true
	return false

func guards() -> int:
	var n := 0
	for r in g.raiders:
		if r.kind != "boss" and not r.dead and not r.loose() and K.flat(r.pos - pos).length() < rad + 12.0:
			n += 1
	return n

func tie_point() -> Vector3:
	return at + Vector3.UP * tall

## What to say over the gauge while it's on the end of the scarf.
func tug_tip() -> String:
	return "PULL AWAY! SPIN HIM OUT"

## Anything more a boss wants to show by its health bar.
func draw_extra(_hud, _at: Vector2, _long: float) -> void:
	pass

## What to do, in a few words, for the top of the screen.
func goal() -> String:
	return "THROW THE CREW AT THE BOSS"

# ---------------------------------------------------------------- each boss fills these in

## Its own moves. Sets want and agile, and calls go() to change mode.
func _drive(_dt: float, _p, _d: Vector3, _dist: float) -> void:
	pass

## A third of the bar has gone: break something off.
func _lose_part() -> void:
	pass

func _tips() -> Array:
	return ["Hook one of the crew and throw them at him, Luke!"]

func _last_words() -> void:
	pass

# ---------------------------------------------------------------- health

## The only thing that changes hp, and it only takes away.
func take(amount: float, why := "", points := 0) -> void:
	if dead or mode == "dying":
		return
	amount *= T.v.boss_damage / stamina
	hp = maxf(0.0, hp - amount)
	if amount >= 0.6:
		hit_flash = 1.0
		tip_t = 12.0
	if why != "":
		g.score_up(points, why, K.ORANGE)
	while parts > 0 and hp <= 100.0 / 3.0 * (parts - 1) + 0.001:
		parts -= 1
		_lose_part()
	if hp <= 0.0:
		g.player.drop(self)
		go("dying", 3.2)
		_last_words()

## One of the crew has come flying in, courtesy of Luke.
func struck_by(a) -> void:
	if dead or mode == "dying" or a.dead:
		return
	var n := K.flat(pos - a.pos).normalized()
	vel += n * 9.0
	steady -= 35.0
	g.shake(0.6)
	g.fx.debris(at + Vector3.UP * 3.0 - n * rad, 22, K.GOLD)
	g.sfx.play("bonk")
	var size: float = {"bertha": 1.5, "skimmer": 0.8}.get(a.kind, 1.0)
	g.wreck(a, "STRIKE!")
	g.slow_t = 0.22
	take(T.v.boss_strike * size)

## Into something solid while out of control or charging.
func _crashed(why: String) -> void:
	if crash_cd > 0.0 or mode == "dying":
		return
	crash_cd = 1.0
	g.player.drop(self)
	vel *= -0.2
	go("stunned", 2.6)
	spin = 0.9 * spin_way
	g.shake(1.0)
	g.sfx.play("boom")
	g.fx.debris(at + Vector3.UP * 3.0, 24, K.GOLD)
	g.fx.explode(at + K.fwd(yaw) * 5.0 + Vector3.UP * 2.0, 1.2)
	take(T.v.boss_crash, why, 1200)

func _spin_out() -> void:
	steady = 100.0
	spin_way = g.player.hook_side if g.player.hook_side != 0.0 else 1.0
	# goes the way it was being pulled
	vel = vel * 0.85 + K.flat(g.player.pos - pos).normalized() * 22.0
	g.player.drop(self)
	go("spin", 2.2)
	g.sfx.play("skid")
	g.fx.smoke(at + Vector3.UP, 14)
	g.shake(0.5)
	take(T.v.boss_spin, "SPUN OUT!", 1000)

# ---------------------------------------------------------------- driving

func tick(dt: float) -> void:
	var p = g.player
	mt -= dt
	next_move -= dt
	strike_cd -= dt
	crash_cd -= dt
	tip_t -= dt
	by_luke = 0.0
	hit_flash = maxf(0.0, hit_flash - dt * 4.0)
	hp_ghost = maxf(hp, move_toward(hp_ghost, hp, dt * (4.0 if hit_flash > 0.0 else 26.0)))
	salvo_t -= dt
	if salvo > 0 and salvo_t <= 0.0:
		salvo -= 1
		salvo_t = 0.17
		g.fire_rocket(self, true)
	if tip_t <= 0.0 and mode != "dying":
		tip_t = 13.0
		g.radio("COMMAND", _tips().pick_random())
	var d := K.flat(p.pos - pos)
	want = vel
	agile = 34.0
	_held(dt, p)
	match mode:
		"stunned":
			want = vel * 0.2
			agile = 40.0
			spin = lerpf(spin, 0.0, 1.0 - exp(-2.0 * dt))
			if randf() < dt * 25.0:
				g.fx.smoke(at + Vector3.UP * 4.0, 2)
			if mt <= 0.0:
				spin = 0.0
				go("chase", 0.0)
				next_move = _rest() * 0.7
		"spin":
			want = vel * 0.6
			agile = 14.0
			spin += dt * maxf(0.25, mt) * 5.5 * spin_way
			if randf() < dt * 40.0:
				g.fx.smoke(at + Vector3.UP * 0.8, 2)
			if g.world.rho(pos) > 6.0:
				_crashed("INTO THE WALL!")
			elif mt <= 0.0:
				spin = 0.0
				go("chase", 0.0)
				next_move = _rest() * 0.7
		"dying":
			want = K.fwd(yaw + sin(g.time * 5.0) * 1.2) * 40.0
			spin += dt * 4.0
			if randf() < dt * 9.0:
				g.fx.explode(at + Vector3(randf_range(-4, 4), randf_range(2, 6), randf_range(-4, 4)), 1.2)
			if mt <= 0.0:
				g.boss_beaten(self)
				return
		_:
			_drive(dt, p, d, d.length())
	if mode == "chase":
		_avoid()
	vel = vel.move_toward(want, agile * dt)
	_move(dt)
	_pose(dt)

## The breather between attacks. Shorter as the bar goes down.
func _rest() -> float:
	return T.v.boss_calm * [3.4, 2.7, 2.1][stage() - 1]

## Too big to be led about for long.
func _held(dt: float, p) -> void:
	if not (p.has_raider() and p.hook == self):
		held_t = 0.0
		steady = minf(100.0, steady + 10.0 * dt)
		return
	held_t += dt
	if held_t > T.v.boss_grip and mode != "spin":
		p.drop(self)
		g.say("SHOOK YOU OFF!", K.ORANGE)
		p.vel += K.flat(p.pos - pos).normalized() * 12.0
		g.sfx.play("clang")

func _avoid() -> void:
	var sp := vel.length()
	if sp < 6.0:
		return
	var f := vel / sp
	var s := Vector3(-f.z, 0, f.x)
	for o in g.world.near(pos):
		if not o.has("r") or o.r <= 0.0 or o.get("dead", false):
			continue
		var od: Vector3 = o.p - pos
		var ahead := od.dot(f)
		if ahead > 0.0 and ahead < sp * 0.8:
			var off := od.dot(s)
			var room: float = o.r + rad + 2.0
			if absf(off) < room:
				want -= s * (signf(off) if off != 0.0 else 1.0) * (room - absf(off)) * 9.0

func _move(dt: float) -> void:
	pos.x += vel.x * dt
	pos.z += vel.z * dt
	g.world.update_area(self)
	if area >= g.world.PARK:
		g.world.leave_wall(self, 6.0, 4.0)
		vel *= 0.9
	vel += g.world.vert_pull(pos, area) * dt
	var gh: float = g.world.ground(pos, area)
	if grounded:
		var climb := (gh - pos.y) / dt
		if climb < vy - T.v.gravity * dt - 0.5:
			grounded = false
		else:
			vy = minf(climb, 14.0)
			pos.y = gh
	if not grounded:
		vy -= T.v.gravity * 1.3 * dt
		pos.y += vy * dt
		if pos.y <= gh:
			if vy < -10.0:
				g.shake(0.5)
				g.sfx.play("land")
			pos.y = gh
			vy = 0.0
			grounded = true
	var hit: Dictionary = g.world.collide(pos, rad * 0.8, null, area)
	if hit:
		_bump(hit)

## What happens when it runs into something.
func _bump(hit: Dictionary) -> void:
	var wild := mode in ["charge", "spin"]
	match hit.kind:
		"bar":
			g.world.break_obj(hit.obj)
			g.fx.debris(at + Vector3.UP, 8, K.ORANGE)
		"drum":
			g.boom_drum(hit.obj, false)
			take(T.v.boss_crash * 0.4, "BOOM!", 400)
		"brick":
			g.smash(hit.obj, vel)
			vel *= 0.97
			if mode == "spin":
				_crashed("THROUGH THE WALL!")
		"tower":
			g.smash(hit.obj, vel)
			if wild:
				_crashed("INTO THE TOWER!")
		_:
			pos += hit.push
			var into: float = -vel.dot(hit.n)
			if into > 0.0:
				vel += hit.n * into * 1.1
				if wild and into > 20.0:
					_crashed("HEAD ON!")

# ---------------------------------------------------------------- what the rest of the game does to it

## Jets and flame trails: steady rather than spectacular. An ordinary roasting is about 80 a second.
func add_heat(a: float, _why := "") -> void:
	if guarded and covered(g.player.pos):
		if guard_said < g.time:
			guard_said = g.time + 4.0
			g.say("GUARDED!  PULL HIS CREW AWAY", K.ORANGE, 1.2)
		return
	take(a / 80.0 * T.v.boss_burn)

## The scarf, hauling. Being yanked about in the middle of a charge is much worse.
func unbalance(amount: float, _side: float) -> void:
	if mode in ["stunned", "spin", "dying"]:
		return
	var pull := amount / maxf(T.v.topple_rate, 1.0)
	steady -= pull * 100.0 / T.v.boss_steady * (2.4 if mode in ["rev", "charge"] else 1.0)
	if steady <= 0.0:
		_spin_out()

func topple(_side: float, _link: int) -> void:
	pass

func bowled(_side: float, _link: int) -> bool:
	return false

func blast(amount: float, _label: String) -> void:
	if guarded and guards() >= 3:
		g.fx.explode(at + Vector3.UP * 3.0, 0.6)
		return
	take(T.v.boss_missile * (1.0 if amount < 100.0 else 2.5), "RETURN TO SENDER!", 200)
	g.fx.explode(at + Vector3.UP * 3.0, 0.9)

func shove(v: Vector3, _hard: bool) -> void:
	vel += v / (T.v.raider_weight * weight)

func rattle(_amount: float, _from := Vector3.INF) -> void:
	pass # takes more than that

func grabbed() -> void:
	held_t = 0.0

func released(_side: float) -> void:
	g.sfx.play("sling")

func _crash(_amount: float, _label: String) -> void:
	pass
