extends Node3D
## Particles, explosions and debris. Everything cleans itself up.

const K = preload("kit.gd")
var dot := BoxMesh.new()
var puffs: Array[Dictionary] = []
var bits: Array[Dictionary] = []
var pool: Array[MeshInstance3D] = []
var balls: Array[Dictionary] = []
var ball_mesh: SphereMesh
var mats := {}

func _ready() -> void:
	dot.size = Vector3.ONE
	ball_mesh = K.ball(1.0)

func _mat(c: Color) -> StandardMaterial3D:
	if not mats.has(c):
		mats[c] = K.glow(c)
	return mats[c]

func _bit(p: Vector3, v: Vector3, c: Color, size: float, life: float, grav: float, grow := 0.0) -> void:
	if bits.size() > 420:
		return
	var m: MeshInstance3D
	if pool.is_empty():
		m = MeshInstance3D.new()
		m.mesh = dot
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	else:
		m = pool.pop_back()
	m.visible = true
	m.material_override = _mat(c)
	m.position = p
	m.scale = Vector3.ONE * size
	m.rotation = Vector3(randf(), randf(), randf()) * TAU
	bits.append({"m": m, "v": v, "s": size, "t": life, "l": life, "g": grav, "w": grow})

## Effects are asked for in flat map positions, so bend them up the ramp if needed.
func _at(p: Vector3) -> Vector3:
	var w = get_parent().world
	return w.lift(p, w.in_tunnel(p)) if w else p

func _rand() -> Vector3:
	return Vector3(randf_range(-1, 1), randf_range(-0.2, 1), randf_range(-1, 1)).normalized()

func burst(p: Vector3, n: int, c: Color, power: float) -> void:
	p = _at(p)
	for i in n:
		_bit(p, _rand() * power * randf_range(0.4, 1.0), c, randf_range(0.12, 0.3), randf_range(0.2, 0.5), 20.0)

func debris(p: Vector3, n: int, c: Color) -> void:
	p = _at(p)
	for i in n:
		_bit(p, _rand() * randf_range(8, 26), c if i % 2 else Color("2b1a3a"), randf_range(0.3, 0.9), randf_range(0.6, 1.3), 34.0)

func rubble(p: Vector3, v: Vector3, n: int, spread: float) -> void:
	p = _at(p)
	for i in n:
		_bit(p + Vector3(randf_range(-spread, spread), 0, randf_range(-spread, spread)), v * randf_range(0.5, 1.2) + _rand() * 9.0,
			[Color("8c3b62"), Color("c65a86"), Color("4a2348")].pick_random(), randf_range(0.7, 1.7), randf_range(0.9, 1.7), 36.0)

func smoke(p: Vector3, n: int) -> void:
	p = _at(p)
	for i in n:
		_bit(p + _rand() * 0.6, Vector3.UP * randf_range(2, 6) + _rand() * 2.0, Color("4a3a5c"), randf_range(0.5, 1.0), randf_range(0.5, 1.0), -2.0, 1.6)

func puff(p: Vector3, c: Color) -> void:
	p = _at(p)
	_bit(p, _rand(), c, 0.55, 0.5, 0.0, -0.6)

func explode(p: Vector3, size := 1.0) -> void:
	var at := _at(p)
	for i in 3:
		var m := K.put(self, ball_mesh, K.glow([Color("fff3c4"), K.ORANGE, K.PINK][i]), at)
		var sm := m.material_override as StandardMaterial3D
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		balls.append({"m": m, "t": -0.05 * i, "s": size * (3.2 + i * 1.6), "l": 0.3 + 0.08 * i})
	burst(p, int(22 * size), K.GOLD, 34 * size)
	debris(p, int(14 * size), K.ORANGE)
	smoke(p, int(9 * size))
	get_parent().sfx.play("boom")
	var d: float = p.distance_to(get_parent().player.pos)
	get_parent().shake(clampf(1.3 - d / 60.0, 0.0, 1.0) * size)

func tick(dt: float) -> void:
	var eye: Vector3 = get_parent().cam.position
	for i in range(bits.size() - 1, -1, -1):
		var b := bits[i]
		b.t -= dt
		if b.t <= 0.0:
			b.m.visible = false
			pool.append(b.m)
			bits[i] = bits[-1]
			bits.pop_back()
			continue
		b.v.y -= b.g * dt
		b.m.position += b.v * dt
		if b.m.position.y < 0.1 and b.v.y < 0.0:
			b.m.position.y = 0.1
			b.v *= Vector3(0.6, -0.4, 0.6)
		var f: float = b.t / b.l
		b.m.scale = Vector3.ONE * maxf(0.02, b.s * (f if b.w <= 0.0 else sin(f * PI) * (1.0 + b.w)))
		# nothing may drift right in front of the camera and block the view
		b.m.visible = b.m.position.distance_squared_to(eye) > 20.0
	for i in range(balls.size() - 1, -1, -1):
		var e := balls[i]
		e.t += dt
		var k := clampf(e.t / e.l, 0.0, 1.0)
		e.m.scale = Vector3.ONE * maxf(0.01, e.s * (1.0 - pow(1.0 - k, 3.0)))
		e.m.visible = e.m.position.distance_to(eye) > e.m.scale.x + 1.0
		e.m.material_override.albedo_color.a = 1.0 - k * k
		if k >= 1.0:
			e.m.queue_free()
			balls.remove_at(i)
