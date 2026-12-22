extends RefCounted
## An invisible lead rider that a group of raiders forms up around.
## It flies like a heavy plane: quick, but with a wide turning circle.

const T = preload("tuning.gd")
const K = preload("kit.gd")

var g
var pos := Vector3.ZERO
var vel := Vector3.ZERO
var yaw := 0.0
var area := 0
var vy := 0.0
var grounded := true

func setup(game, at: Vector3, a: int) -> void:
	g = game
	pos = K.flat(at)
	area = a
	yaw = K.yaw_of(g.player.pos - pos)
	vel = K.fwd(yaw) * T.v.raider_speed

## Slot 0 leads, then pairs fan out behind like a flight of geese.
func slot_pos(i: int) -> Vector3:
	var row := (i + 1) / 2
	var side := 0.0 if i == 0 else (1.0 if i % 2 else -1.0)
	var gap: float = T.v.pack_gap
	if row > 2:
		row -= 2
		side *= 0.5
		row += 1
	var across := side * row * gap
	if area == 1:
		across = clampf(across, -12.0, 12.0)
	return pos + K.right(yaw) * across - K.fwd(yaw) * row * gap * 0.75

func tick(dt: float) -> void:
	var p = g.player
	var far := K.flat(p.pos - pos).length()
	# aim ahead of Luke, like leading a target
	var aim: Vector3 = p.pos + p.vel * clampf(far / 110.0, 0.0, 1.3)
	var dir: Vector3 = g.world.route(pos, area, aim, p.area, vel)
	var turn := deg_to_rad(T.v.pack_turn * (2.5 if area == 1 else 1.0)) * dt
	yaw += clampf(wrapf(K.yaw_of(dir) - yaw, -PI, PI), -turn, turn)
	var speed: float = T.v.raider_speed * g.pace()
	if g.phase == "dash" and far > 45.0:
		speed = maxf(speed, p.speed() * 1.06)
	vel = K.fwd(yaw) * speed
	pos += vel * dt
	if g.world.gate_open:
		g.world.update_area(self)
		if area > 1:
			area = 0
	# stay off the ramps
	var over: float = g.world.rho(pos)
	if area == 0 and over > 4.0:
		pos -= pos.normalized() * (over - 4.0)
	elif area == 1:
		var room: float = g.world.depth(pos, 1)
		if room < 4.0:
			pos += g.world.wall_normal(pos, 1) * (4.0 - room)
