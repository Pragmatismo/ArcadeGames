extends Node3D
## Luke and his jetbike. All handling lives in tick().
## pos is a flat map position. The world bends it up the vert ramps when drawing.

const T = preload("tuning.gd")
const K = preload("kit.gd")
const Scarf = preload("scarf.gd")
const Models = preload("models.gd")
const NECK := Vector3(0, 2.36, 0.12) # where the scarf is tied
const JETS := [[Vector3(-1.2, 0.72, 2.14), 0.42], [Vector3(1.2, 0.72, 2.14), 0.42], [Vector3(0, 0.96, 2.25), 0.17]] # where each flame starts, and how wide
const RAD := 1.5

var g # main game
var pos := Vector3.ZERO
var area := 0 # which bit of the map he is on: see world.gd
var vel := Vector3.ZERO # along the ground
var vy := 0.0
var yaw := 0.0
var steer := 0.0
var grounded := true
var heat := 0.0
var caught := 0.0
var hurt_t := 0.0 # counts down after a knock; healing waits for it
var cutout := 0.0
var turbo_on := false
var sliding := false
var bank := 0.0
var tilt := Vector3.ZERO # slope under the bike, pointing uphill
var pitch := 0.0
var trail := 0.0

# vert ramps
var vert_air := false
var air_t := 0.0
var spin_dir := 1.0

# scarf state
var hook = null # a post Dictionary or a raider Node3D
var hook_side := 0.0
var hook_t := 0.0
var rope := 0.0
var strain := 0.0 # how hard the scarf is pulling, 0 to 1
var swing := 0.0 # radians swung so far
var taut := false
var waiting := 0.0 # side we are waiting to grab on, while grapple is held
var best := {-1.0: null, 1.0: null} # what each side would grab right now
var in_reach: Array = [] # everything the scarf could grab, any direction
var throw_t := 0.0 # seconds left of a throw that hasn't caught anything yet
var throw_dir := Vector3.ZERO
var hand := 0.0 # which side the last throw came from
var soon := {-1.0: false, 1.0: false} # something is nearly in reach
var defend_t := 0.0
var defend_side := 0.0
var defend_cd := 0.0
var stamp_t := 0.0

var body: Node3D
var scarf: MeshInstance3D
var bits: Array[MeshInstance3D] = [] # the bike, and Luke on it
var jets: Array[MeshInstance3D] = []
var jet_long := 0.0
var fans := 0.0
var glare := 0.0 # how hot the pipes look, 0 to 1

func setup(game) -> void:
	g = game
	body = Node3D.new()
	add_child(body)
	# layer 2 lets the rear mirror look straight through him
	var paint: ShaderMaterial = g.look.one("hero")
	for part in ["bike", "rider"]:
		var m := Models.put(body, Models.mesh("luke", part), paint, 2)
		m.set_instance_shader_parameter("rim", Color(0.55, 1.0, 0.96, 0.75))
		bits.append(m)
	for j in JETS:
		var f := Models.put(body, Models.mesh("luke", "jet"), g.look.one("jet"), 2)
		f.position = j[0]
		f.extra_cull_margin = 12.0
		jets.append(f)
	scarf = Scarf.new()
	add_child(scarf)
	scarf.cloth = g.look.one("scarf")

func place(p: Vector3, y: float, speed: float) -> void:
	pos = p
	area = 0
	yaw = y
	vel = K.fwd(y) * speed
	vy = 0
	grounded = true
	vert_air = false
	hook = null
	waiting = 0
	throw_t = 0.0
	in_reach.clear()
	taut = false
	strain = 0.0
	tilt = Vector3.ZERO
	transform = g.world.place(pos, area, yaw)
	scarf.snap_to(position + Vector3.UP * 2)

func speed() -> float:
	return vel.length()

func fwd() -> Vector3:
	return K.fwd(yaw)

func right() -> Vector3:
	return K.right(yaw)

func hot() -> bool:
	return heat >= T.v.burn_from and cutout <= 0.0

func flaming() -> bool:
	return turbo_on and hot()

func reach() -> float:
	return lerpf(T.v.reach_cold, T.v.reach_hot, heat / 100.0) * (1.6 if vert_air else 1.0)

## Safe on anything, including a raider that has just been deleted.
func has_raider() -> bool:
	return typeof(hook) == TYPE_OBJECT and is_instance_valid(hook)

func on_post() -> bool:
	return typeof(hook) == TYPE_DICTIONARY

## inp: {steer, turbo, brake, grab, grab_held, def_l, def_r}
func tick(dt: float, inp: Dictionary) -> void:
	_scan()
	_scarf_input(inp)
	_fly(dt)
	steer = lerpf(steer, inp.steer, 1.0 - exp(-T.v.steer_response * dt))
	_heat(dt, inp)
	if not vert_air:
		_drive(dt, inp)
	_move(dt)
	_trail(dt)
	_pose(dt)

func _heat(dt: float, inp: Dictionary) -> void:
	turbo_on = false
	if cutout > 0.0:
		cutout -= dt
		heat = maxf(0.0, heat - 45.0 * dt)
		if cutout <= 0.0:
			g.sfx.play("relight")
			g.fx.burst(position + Vector3.UP, 14, K.TEAL, 12)
	elif inp.turbo:
		turbo_on = true
		heat += T.v.heat_gain * dt
		if heat >= 100.0:
			heat = 100.0
			cutout = T.v.cutout_time
			turbo_on = false
			g.say("ENGINE OUT!", K.PINK)
			g.sfx.play("cutout")
			g.shake(0.5)
			g.fx.smoke(position + Vector3.UP, 20)
	else:
		heat = maxf(0.0, heat - T.v.heat_cool * dt * (2.5 if vert_air else 1.0))

func cool(amount: float) -> void:
	if cutout <= 0.0:
		heat = maxf(0.0, heat - amount)

func _drive(dt: float, inp: Dictionary) -> void:
	var sp := vel.length()
	var top: float = maxf(T.v.top_speed, 1.0)
	var swinging: bool = taut and on_post()
	sliding = inp.brake and absf(inp.steer) > 0.1 and sp > 14.0 and grounded and not swinging
	if not swinging:
		var rate := lerpf(T.v.turn_slow, T.v.turn_fast, clampf(sp / top, 0, 1))
		rate *= clampf(sp / 8.0, 0.35, 1.0) # no spinning on the spot
		if sliding:
			rate *= T.v.slide_turn
		if not grounded:
			rate *= 0.55
		if on_post():
			rate *= 0.25 # committed to the swing: let the scarf do the turning
		yaw -= steer * deg_to_rad(rate) * dt
	var f := fwd()
	var vf := vel.dot(f)
	var side := vel - f * vf
	# Momentum: the engine only ever adds speed. Air barely slows us, so what we have we keep.
	var want: float = T.v.top_speed if turbo_on else T.v.cruise_speed
	if cutout > 0.0:
		vf = move_toward(vf, 0.0, T.v.cutout_drag * dt)
	elif inp.brake and grounded and absf(inp.steer) <= 0.1 and not swinging:
		vf = move_toward(vf, 0.0, T.v.brake_power * dt)
	elif vf < want:
		var push: float = T.v.turbo_accel if turbo_on else T.v.accel
		vf = minf(want, vf + push * dt * (1.0 - 0.6 * pow(clampf(vf / want, 0, 1), 3.0)))
	else:
		vf = maxf(want, vf - (T.v.over_drag if vf > top else T.v.coast_drag) * dt)
	# grip turns sideways speed back into forward speed
	if not swinging:
		var grip: float = T.v.slide_grip if sliding else T.v.grip
		if not grounded:
			grip *= 0.25
		var before := side.length()
		side *= exp(-grip * dt)
		var total := sqrt(vf * vf + before * before)
		var after := sqrt(vf * vf + side.length_squared())
		if vf > 1.0 and after < total:
			var keep: float = lerpf(after, total, T.v.slide_keep) / after
			vf *= keep
			side *= keep
	vel = f * vf + side

func _move(dt: float) -> void:
	pos.x += vel.x * dt
	pos.z += vel.z * dt
	g.world.update_area(self)
	_scarf_pull(dt)
	_vert(dt)
	if not vert_air:
		_banking(dt)
	# height: ramps launch us, gravity brings us back
	var gh: float = g.world.ground(pos, area)
	if grounded:
		var climb := (gh - pos.y) / dt
		if climb < vy - T.v.gravity * dt - 0.5:
			grounded = false
		elif gh - pos.y > 1.2:
			vy = 5.0
			pos.y = gh
		else:
			vy = minf(climb, T.v.launch_cap)
			pos.y = gh
	if not grounded:
		vy -= T.v.gravity * dt
		pos.y += vy * dt
		if pos.y <= gh and g.world.catch_wall(self):
			# dropped in: the fall turns into speed down the wall
			g.sfx.play("land")
			yaw = K.yaw_of(vel) if vel.length() > 4.0 else yaw
		elif pos.y <= gh:
			if vy < -14.0:
				g.shake(0.25)
				g.sfx.play("land")
			g.fx.burst(position, 6, Color("c98bd8"), 6)
			pos.y = gh
			vy = 0.0
			grounded = true
	# solid things
	var hit: Dictionary = g.world.collide(pos, RAD, hook if on_post() else null, area)
	if hit:
		pos += hit.push
		var into: float = -vel.dot(hit.n)
		if hit.kind == "bar":
			g.world.break_obj(hit.obj)
			vel *= 0.75
			_knock(8.0)
			g.fx.debris(hit.obj.p + Vector3.UP, 10, K.ORANGE)
			g.say("JUMP THE BARRICADES!", K.ORANGE)
		elif hit.kind == "drum":
			g.boom_drum(hit.obj, true)
			vel *= 0.6
			_knock(16.0)
		elif hit.kind == "brick" or (hit.kind == "tower" and vel.length() > 30.0):
			# Luke can punch through too, but it costs him
			g.smash(hit.obj, vel)
			vel *= 0.84
			_knock(5.0)
		elif into > 0.0:
			vel += hit.n * into * (1.25 if into > 18.0 else 1.0)
			# glancing hits scrape along, head-on hits hurt
			vel *= 1.0 - clampf(into / 90.0, 0.0, 0.45)
			if vel.length() > 6.0:
				yaw = lerp_angle(yaw, K.yaw_of(vel), clampf(into / 35.0, 0.02, 0.6))
			if into > 14.0:
				_knock(into * 0.16)
				let_go(false)
				g.fx.debris(position + Vector3.UP - hit.n, 6, K.VIOLET)
			else:
				vel *= 1.0 - 0.5 * dt # grinding along
				if randf() < dt * 25.0:
					g.fx.burst(position + Vector3.UP - hit.n * 1.4, 4, K.GOLD, 14)

## The arena edge is a giant quarter pipe. Speed carries Luke up it, gravity bends his path
## back down, and above the lip he flies free and lands with the speed he left with.
func _vert(dt: float) -> void:
	if not g.world.wall(pos, area):
		vert_air = false
		return
	var over: float = g.world.over
	var out: Vector3 = g.world.out
	var lip: float = g.world.tall * PI * 0.5
	var was := vert_air
	vert_air = over > lip
	var pull: Vector3 = g.world.vert_pull(pos, area)
	if not vert_air:
		if was:
			g.sfx.play("land")
			g.shake(0.2)
			if air_t > 0.7:
				g.score_up(int(air_t * 200.0), "VERT AIR!  %.1fs" % air_t, K.TEAL)
				cool(air_t * 6.0)
		# on the ramp, the nose follows the curve of the path so no speed is scrubbed off
		var across := pull.dot(right())
		vel += pull * dt
		yaw -= across / maxf(speed(), 14.0) * dt
		return
	if not was:
		air_t = 0.0
		if on_post():
			let_go(false) # but a raider on the scarf comes up with him
		g.sfx.play("jump")
	air_t += dt
	var tang := Vector3(-out.z, 0, out.x)
	vel += pull * dt
	# where will we be heading when we come back over the lip?
	var up := vel.dot(out)
	var gv: float = T.v.vert_gravity
	var left := (up + sqrt(maxf(0.0, up * up + 2.0 * gv * (over - lip)))) / gv
	var landing := vel - out * gv * left
	var diff := wrapf(K.yaw_of(landing) - yaw, -PI, PI)
	if not was:
		spin_dir = signf(diff) if absf(diff) < 2.8 or absf(steer) < 0.2 else -signf(steer)
	if absf(diff) > 1.5 and signf(diff) != spin_dir:
		diff += TAU * spin_dir
	yaw += diff * clampf(dt / maxf(left, dt), 0.0, 1.0)
	# lean on the stick to drift along the ramp in the air
	vel += tang * steer * _air_sign(tang) * T.v.vert_steer * dt
	pos.y = move_toward(pos.y, 0.0, 8.0 * dt)
	vy = 0.0
	grounded = true

## Right on the stick should always drift to the right of the screen.
func _air_sign(tang: Vector3) -> float:
	var across := tang.dot(K.right(g.cam_yaw))
	return signf(across) if absf(across) > 0.05 else 0.0

## Slopes pull Luke downhill and turn his nose with him, so a bank helps him round.
func _banking(dt: float) -> void:
	tilt = tilt.lerp(g.world.slope(pos, area) if grounded else Vector3.ZERO, 1.0 - exp(-14.0 * dt))
	if not grounded or on_post():
		return
	var pull: Vector3 = -tilt * T.v.gravity * T.v.bank_pull
	var across := pull.dot(right())
	vel += right() * across * dt + fwd() * pull.dot(fwd()) * 0.3 * dt
	yaw -= across / maxf(speed(), 18.0) * dt

func _trail(dt: float) -> void:
	if not flaming() or not grounded or vert_air:
		return
	trail -= vel.length() * dt
	if trail <= 0.0:
		trail = 4.0
		g.flames.drop(pos - fwd() * 3.0, area, yaw)

func _knock(damage: float) -> void:
	g.shake(0.6)
	g.sfx.play("clang")
	hurt(damage)

func hurt(d: float) -> void:
	if g.boss != null and is_instance_valid(g.boss) and g.boss.mode == "dying":
		return # he has already won
	if d > 1.0:
		g.deck.log_it("hurt", [d])
	caught = minf(100.0, caught + d)
	hurt_t = T.v.heal_wait

# ---------------------------------------------------------------- scarf

## Work out what the scarf could grab this instant.
func _scan() -> void:
	var r := reach()
	in_reach.clear()
	for s in [-1.0, 1.0]:
		best[s] = null
		soon[s] = false
	var f := fwd()
	var rt := right()
	var me: Vector3 = g.world.lift(pos, area)
	var top := {-1.0: INF, 1.0: INF}
	for list in [g.world.posts, g.raiders, g.pals.filter(func(o): return o.ready_to_throw)]:
		for o in list:
			var is_post: bool = typeof(o) == TYPE_DICTIONARY
			if not is_post and (o.state == "burning" or o.dead or not g.world.same(o.area, area)):
				continue
			var d: Vector3 = K.flat((o.p if is_post else o.nearest(pos)) - pos)
			var l := d.length()
			if not is_post and o.kind == "boss":
				l = maxf(l - o.rad + 2.0, 1.1) # the big ones are closer than their middles
			var odd: bool = vert_air or area >= 2 or (not is_post and o.area >= 2)
			if l > r * (3.0 if odd else 1.7) or l < 1.0:
				continue
			if odd:
				# on a wall or in the air, go by real distance rather than distance along the map
				l = me.distance_to(o.p if is_post else o.spot())
				if area >= 2 and (is_post or o.area == 0):
					g.world.ter.probe(g.world.ter.parks[area - 2], o.p if is_post else o.pos)
					if g.world.ter.over > 0.0:
						continue # outside the bowl, with the wall in the way
			var across := d.dot(rt)
			var s := 1.0 if across >= 0.0 else -1.0
			var ang := rad_to_deg(atan2(absf(across), d.dot(f)))
			if l <= r:
				in_reach.append(o)
				if ang > 130.0 and not vert_air:
					continue
				# a raider close by beats a post further off
				var score := l + absf(ang - 70.0) * 0.12 + (0.0 if is_post else 3.0)
				if score < top[s]:
					top[s] = score
					best[s] = o
			elif is_post and ang < 80.0 and ang > 5.0:
				soon[s] = true

## What a plain throw would grab: the side being steered to, or whichever is nearest.
func pick(side: float):
	if side != 0.0:
		return best[side]
	var out = null
	var near := INF
	for s in best:
		var o = best[s]
		if o != null:
			var l := K.flat((o.p if typeof(o) == TYPE_DICTIONARY else o.pos) - pos).length()
			if l < near:
				near = l
				out = o
	return out

func _scarf_input(inp: Dictionary) -> void:
	# the original style: one button that grabs or jumps
	if inp.grab and hook == null:
		var s := signf(inp.steer) if absf(inp.steer) > 0.25 else 0.0
		if vert_air and area >= 2 and (s == 0.0 or best[s] == null):
			_hop_out()
		elif s != 0.0 and best[s] != null:
			_grab(best[s], s)
		elif s != 0.0 and soon[s]:
			waiting = s # pressed a touch early: hold on and catch it
		else:
			_jump(s)
	# every other style: the scarf always flies, whether or not there's anything to catch
	if inp.get("throw", false) and hook == null:
		_throw(inp.side, inp.aim, inp.target)
	if inp.get("jump", false) and vert_air and area >= 2:
		_hop_out()
	elif inp.get("jump", false):
		_jump(signf(inp.steer) if absf(inp.steer) > 0.25 else 0.0)
	if not inp.grab_held:
		waiting = 0.0
		if hook != null:
			let_go(true)
	elif waiting != 0.0 and hook == null:
		if best[waiting] != null:
			_grab(best[waiting], waiting)
		elif not soon[waiting]:
			waiting = 0.0
	if defend_cd <= 0.0 and defend_t <= 0.0:
		var spin: bool = inp.get("spin", false)
		if inp.def_l or inp.def_r or spin:
			# a spin covers both sides, but takes longer to recover from
			defend_side = 0.0 if spin else (-1.0 if inp.def_l else 1.0)
			defend_t = T.v.defend_time
			defend_cd = T.v.defend_time + T.v.defend_cooldown * (2.5 if spin else 1.0)
			g.sfx.play("whip")

## Out over the top of a bowl or half-pipe instead of dropping back in.
func _hop_out() -> void:
	if on_post():
		let_go(false)
	g.world.leave_wall(self, 24.0, 12.0)
	yaw = K.yaw_of(vel)
	vert_air = false
	g.sfx.play("jump")
	g.score_up(250, "OVER THE TOP!", K.TEAL)
	g.fx.burst(g.world.lift(pos, area), 14, K.TEAL, 14)

func spot() -> Vector3:
	return position

func _throw(side: float, aim: Vector3, target) -> void:
	hand = side
	var o = target if target != null and g.still_there(target) else (null if aim != Vector3.ZERO else pick(side))
	if o != null:
		_grab(o, _side_of(o))
		return
	throw_dir = aim if aim != Vector3.ZERO else (fwd() * (0.55 if side != 0.0 else 1.0) + right() * side).normalized()
	throw_t = T.v.throw_time
	if side != 0.0 and soon[side]:
		waiting = side
	g.sfx.play("whip")

func _side_of(o) -> float:
	return 1.0 if K.flat((o.p if typeof(o) == TYPE_DICTIONARY else o.pos) - pos).dot(right()) >= 0.0 else -1.0

## How far out the scarf's tip is during a throw.
func throw_len() -> float:
	return sin(clampf(1.0 - throw_t / maxf(T.v.throw_time, 0.01), 0.0, 1.0) * PI) * reach()

## A thrown scarf catches the first thing it brushes past, and snags crystals on the way.
func _fly(dt: float) -> void:
	if throw_t <= 0.0:
		return
	throw_t -= dt
	if hook != null:
		throw_t = 0.0
		return
	var ln := throw_len()
	var wide: float = T.v.throw_width
	for o in in_reach:
		if not g.still_there(o):
			continue
		var d: Vector3 = K.flat((o.p if typeof(o) == TYPE_DICTIONARY else o.pos) - pos)
		var along := clampf(d.dot(throw_dir), 0.0, ln)
		if d.distance_to(throw_dir * along) < wide + (0.0 if typeof(o) == TYPE_DICTIONARY else 1.5):
			throw_t = 0.0
			_grab(o, _side_of(o))
			return
	g.snag(pos, throw_dir, ln, wide)

func _jump(s: float) -> void:
	if not grounded:
		return
	grounded = false
	vy = maxf(vy, 0.0) + T.v.jump_power
	vel += right() * s * T.v.jump_drift
	stamp_t = 0.16
	g.sfx.play("jump")
	g.fx.burst(position, 10, K.TEAL, 9)

func _grab(o, s: float) -> void:
	hook = o
	hook_side = s
	hook_t = 0.0
	waiting = 0.0
	throw_t = 0.0
	swing = 0.0
	taut = false
	strain = 0.0
	rope = K.flat((o.p if on_post() else o.nearest(pos)) - pos).length()
	g.sfx.play("whip")
	if has_raider():
		o.grabbed()

func hook_pos() -> Vector3:
	if on_post():
		return hook.p + Vector3.UP * 3.0
	return hook.tie_point()

## Called when a raider is finished off, so the scarf comes free.
func drop(r) -> void:
	if has_raider() and hook == r:
		hook = null
		taut = false
		strain = 0.0

func _scarf_pull(dt: float) -> void:
	if hook == null:
		strain = 0.0
		return
	if not on_post() and (not is_instance_valid(hook) or hook.dead):
		hook = null
		return
	hook_t += dt
	if on_post() and vert_air:
		# haul himself back down into the arena
		var n := K.flat(hook.p - pos).normalized()
		vel = (vel + n * T.v.zip_pull * dt).limit_length(maxf(vel.length(), T.v.top_speed + 10.0))
		rope = K.flat(hook.p - pos).length()
		taut = false
	elif on_post():
		_swing(dt)
	else:
		_tug(dt)

## A tug of war. The scarf pulls both bikes; the heavy one barely notices at first,
## so Luke has to use his speed and line to drag it where he wants.
func _tug(dt: float) -> void:
	var gap: Vector3 = g.world.between(self, hook)
	if hook.long > 0.0:
		gap += hook.nearest(pos) - hook.pos
	var to: Vector3 = K.flat(gap)
	var dist := to.length()
	var n := to / maxf(dist, 0.01)
	var giant: bool = hook.long > 0.0 # nobody reels in a truck: the scarf is a tow line, and he leans on it
	var reel: float = T.v.tug_reel * (0.25 if giant else 1.0)
	rope = maxf(minf(rope, dist + 1.5) - reel * (1.5 if turbo_on else 1.0) * (2.0 if hook.state == "tumble" else 1.0) * dt, 13.0 if hook.state == "tumble" else (9.0 if giant else 2.3) + hook.rad)
	var apart: float = (hook.vel - vel).dot(n)
	var stretch := maxf(0.0, dist - rope)
	var pull := 0.0
	if stretch > 0.0:
		pull = clampf(stretch * 12.0 + maxf(apart, 0.0) * 2.5, 0.0, T.v.tug_power)
	strain = lerpf(strain, pull / maxf(T.v.tug_power, 1.0), 1.0 - exp(-10.0 * dt))
	taut = stretch > 0.0
	# the scarf can turn Luke or slow him, never speed him up
	vel = (vel + n * pull * T.v.tug_luke * (0.8 if giant else clampf(hook.weight, 0.6, 2.2)) * dt).limit_length(vel.length())
	if giant:
		# carried along beside it, so he can put everything into pulling
		var f: Vector3 = K.fwd(hook.yaw)
		var slip: float = (hook.vel - vel).dot(f) + (hook.pos + hook.tie_ahead() * f - pos).dot(f) * 1.2
		vel += f * clampf(slip, -40.0, 60.0) * (1.0 - exp(-3.0 * dt))
		yaw = lerp_angle(yaw, hook.yaw + hook_side * 0.16, 1.0 - exp(-2.5 * dt))
	hook.vel -= n * pull / (T.v.raider_weight * hook.weight) * dt * (3.0 if hook.state == "tumble" else 1.0)
	# pulling across its path tips it over much faster than pulling along it
	var across := absf(n.dot(K.right(hook.yaw)))
	hook.unbalance(strain * (0.3 + 0.7 * across) * T.v.topple_rate * (1.3 if turbo_on else 1.0) * dt, hook_side)
	if hook == null:
		return
	if dist < 18.0 and hook.state != "tumble" and not giant:
		# close in, it gets dragged up level with him so they wrestle side by side
		var beside: Vector3 = pos + right() * hook_side * (3.1 + hook.rad) + fwd() * 2.0
		var near := 1.0 - clampf((dist - 6.0) / 12.0, 0.0, 1.0)
		var want: Vector3 = vel + K.flat(beside - hook.pos) * 3.0
		hook.vel = hook.vel.lerp(want, 1.0 - exp(-near * 7.0 / (T.v.raider_weight * hook.weight) * dt))
	# the pull drags his nose round a little, so you have to fight it
	if not giant:
		yaw -= n.dot(right()) * pull * T.v.tug_luke / maxf(speed(), 20.0) * 0.45 * dt
	if strain > 0.75 and randf() < dt * 14.0:
		g.shake(0.08)
		g.sfx.play("creak")
	if hook_t > T.v.tug_hold or dist > maxf(reach(), 40.0) * 1.7:
		let_go(true)

func _swing(dt: float) -> void:
	var to := K.flat(hook.p - pos)
	var dist := to.length()
	rope = maxf(minf(rope, dist) - T.v.swing_reel * dt, minf(T.v.swing_min, rope))
	var n := to / maxf(dist, 0.01)
	if dist > rope and dist > 0.5:
		var sp := vel.length()
		var outward := -vel.dot(n)
		if outward > 0.0:
			taut = true
			var along := vel + n * outward
			if along.length() < 0.5:
				along = n.cross(Vector3.UP) * -hook_side
			vel = along.normalized() * sp
		var fix := n * minf(dist - rope, 40.0 * dt)
		pos.x += fix.x
		pos.z += fix.z
		if taut:
			var want := K.yaw_of(vel)
			swing += sp * dt / maxf(rope, 1.0)
			yaw = lerp_angle(yaw, want, 1.0 - exp(-22.0 * dt))
	if hook_t > T.v.swing_hold:
		let_go(true)

func let_go(clean: bool) -> void:
	if hook == null:
		return
	if on_post():
		if clean and taut and swing > 0.35:
			vel = vel.normalized() * (vel.length() + T.v.sling_boost)
			yaw = K.yaw_of(vel)
			cool(T.v.sling_cool)
			g.score_up(150 + int(rad_to_deg(swing)), "SLINGSHOT!", K.TEAL)
			g.sfx.play("sling")
			g.fx.burst(position + Vector3.UP, 16, K.TEAL, 18)
	elif is_instance_valid(hook):
		hook.released(hook_side)
	hook = null
	taut = false
	strain = 0.0

# ---------------------------------------------------------------- looks

func _pose(dt: float) -> void:
	transform = g.world.place(pos, area, yaw)
	var lean := -steer * (0.7 if sliding else 0.5)
	if taut and on_post():
		lean = -hook_side * 0.85
	elif has_raider():
		lean += hook_side * strain * 0.45 # leaning against the weight
	bank = lerpf(bank, lean, 1.0 - exp(-8.0 * dt))
	var slide_yaw := clampf(vel.dot(right()) / maxf(speed(), 10.0), -0.6, 0.6)
	pitch = lerpf(pitch, clampf(atan2(vy, maxf(speed(), 12.0)), -0.6, 0.6), 1.0 - exp(-11.0 * dt))
	body.rotation = Vector3(pitch, slide_yaw * -0.4, bank + atan(tilt.dot(right())))
	body.position.y = 0.35 + 0.08 * sin(g.time * 9.0) + absf(bank) * 0.35
	var h := heat / 100.0
	var gl := clampf((heat - T.v.burn_from * 0.6) / (100.0 - T.v.burn_from * 0.6), 0, 1)
	glare = gl if cutout <= 0.0 else 0.0
	fans += dt * (14.0 + speed() * 0.45) * (0.25 if cutout > 0.0 else 1.0)
	bits[0].set_instance_shader_parameter("heat", glare)
	bits[0].set_instance_shader_parameter("axles", Vector4(0, 0, fmod(fans, TAU), 0))
	var want := 0.0 if cutout > 0.0 else (lerpf(3.4, 6.8, h) if turbo_on else 1.1)
	jet_long = lerpf(jet_long, want, 1.0 - exp(-14.0 * dt))
	var wide := (1.55 if flaming() else 1.15) if turbo_on else 0.85
	for i in jets.size():
		var small := i == 2
		jets[i].visible = jet_long > 0.06
		jets[i].scale = Vector3(JETS[i][1] * wide, JETS[i][1] * wide, 1.0)
		jets[i].set_instance_shader_parameter("heat", h if not small else h * 0.5)
		jets[i].set_instance_shader_parameter("push", 1.0 if turbo_on else 0.25)
		jets[i].set_instance_shader_parameter("reach", jet_long * (0.34 if small else 1.0) * randf_range(0.88, 1.1))
	# scarf
	defend_t -= dt
	defend_cd -= dt
	stamp_t -= dt
	var neck := body.global_transform * NECK
	var frame: Basis = g.world.frame(pos, area)
	var mode := "loose"
	var tip := neck
	if defend_t > 0.0:
		mode = "swipe"
		var f := 1.0 - defend_t / maxf(T.v.defend_time, 0.01)
		var a := lerpf(-0.2, 3.3, f) if defend_side != 0.0 else lerpf(0.0, TAU, f)
		tip = position + frame * ((fwd() * cos(a) + right() * (defend_side if defend_side != 0.0 else 1.0) * sin(a)) * T.v.defend_radius + Vector3.UP * 1.5)
	elif hook != null:
		mode = "grab"
		tip = hook_pos()
	elif throw_t > 0.0:
		mode = "grab"
		tip = g.world.lift(K.flat(pos) + throw_dir * throw_len() + Vector3.UP * (pos.y + 1.6), area)
	elif stamp_t > 0.0:
		mode = "stamp"
		tip = g.world.lift(Vector3(pos.x, g.world.ground(pos, area), pos.z) + fwd() * 0.5, area)
	scarf.tick(dt, neck, lerpf(2.4, 5.5, h), frame * vel, mode, tip, g.time)

## Shadow, the glow of the jets, and their light on the ground.
func glow(gl) -> void:
	gl.shade(self, 3.0, 4.6)
	if not visible:
		return
	var h := heat / 100.0
	var c := Color(0.15, 0.75, 1.0).lerp(Color(1.0, 0.45, 0.10), smoothstep(0.18, 0.55, h)).lerp(Color(1.0, 0.25, 0.35), smoothstep(0.75, 1.0, h))
	var power := clampf(jet_long / 5.0, 0.0, 1.3)
	for s in [-1.0, 1.0]:
		gl.halo(body.global_transform * Vector3(1.2 * s, 0.72, 2.5), 1.3 + 1.5 * power + 0.8 * glare, c, 0.45 + 0.5 * power)
	var floor_p := Vector3(pos.x, g.world.ground(pos, area), pos.z)
	var near := 1.0 / (1.0 + maxf(pos.y - floor_p.y, 0.0) * 0.14)
	var back := 3.6 + power * 2.0
	var long := 6.5 + power * 3.0
	var x: Transform3D
	if area == 0:
		x = gl.lie(floor_p + Vector3(sin(yaw), 0, cos(yaw)) * back, yaw, 3.0, long * 0.7)
	else:
		x = g.world.place(floor_p, area, yaw).translated_local(Vector3(0, 0, back))
	gl.pool(x, Vector2(5.0, long), c * (0.35 + 0.65 * power) * near, 0.0)
