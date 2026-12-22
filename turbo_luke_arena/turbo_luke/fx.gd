extends Node3D
## Sparks, smoke, explosions and flying bits.
## Each one is noted down once, with where it starts and how fast it goes. The graphics card does the rest
## (see art/sprite.gdshader), so a screen full of wreckage costs two draw calls and no script time.

const T = preload("tuning.gd")
const K = preload("kit.gd")
const SOFT := 1000 # sprites kept at once; the oldest makes way
const HARD := 240 # solid pieces
enum {SMOKE, FIRE, FLASH, SPARK, RING, GROUND, TWINKLE}

var look # look.gd
var world_of # whoever knows how high the ground is
var layer := 8 # live action. The replay's copy uses layer 5
var tape = null # when set, every effect is noted down here so it can be played back
var also = null # the same, for the long replay
var now := 0.0
var clock := 0.0
var silent := false
var eye_cam: Camera3D
var soft: MultiMesh
var hard: MultiMesh
var soft_m: ShaderMaterial
var hard_m: ShaderMaterial
var si := 0
var hi := 0

func _ready() -> void:
	var g := get_parent()
	look = g.look
	world_of = g
	soft_m = look.mat("sprite")
	hard_m = look.mat("chunk")
	soft = _pool(QuadMesh.new(), SOFT, soft_m)
	var b := BoxMesh.new()
	b.size = Vector3.ONE
	hard = _pool(b, HARD, hard_m)

func _pool(mesh: Mesh, n: int, m: Material) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3(-99, 0, 0)), Vector3.ZERO))
		mm.set_instance_custom_data(i, Color(0, 0.001, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.layers = layer
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-3000, -200, -3000), Vector3(6000, 1200, 6000))
	mi.sorting_offset = 4.0
	add_child(mi)
	return mm

func _put(kind: int, p: Vector3, v: Vector3, size: float, life: float, c: Color, grow := 0.0, grav := 0.0, drag := 0.0, spin := 0.0, rise := 50.0) -> void:
	if kind <= FIRE and T.v.smoke < 1.0 and randf() > T.v.smoke:
		return
	soft.set_instance_transform(si, Transform3D(Basis(v, Vector3(size, grow, grav), Vector3(clock, spin, rise)), p))
	soft.set_instance_color(si, c)
	soft.set_instance_custom_data(si, Color(drag, life, randf(), kind))
	si = (si + 1) % SOFT

func _chunk(p: Vector3, v: Vector3, size: float, life: float, c: Color, glass: float, rise: float) -> void:
	hard.set_instance_transform(hi, Transform3D(Basis(v, Vector3(size, 0, 34.0), Vector3(clock, 0, rise)), p))
	hard.set_instance_color(hi, c)
	hard.set_instance_custom_data(hi, Color(0, life, randf(), glass))
	hi = (hi + 1) % HARD

func _note(what: String, args: Array) -> void:
	for list in [tape, also]:
		if list != null:
			list.append({"t": now, "what": what, "args": args})

func _rand() -> Vector3:
	return Vector3(randf_range(-1, 1), randf_range(-0.2, 1), randf_range(-1, 1)).normalized()

## How far p is above the floor, so bits know when to bounce.
func _rise(p: Vector3) -> float:
	var w = world_of.world
	if w == null or w.rho(p) > 0.0:
		return maxf(p.y, 0.1)
	return maxf(p.y - w.ground(p), 0.1)

func burst(p: Vector3, n: int, c: Color, power: float) -> void:
	_note("burst", [p, n, c, power])
	var r := _rise(p)
	for i in n:
		_put(SPARK, p, _rand() * power * randf_range(0.4, 1.1), randf_range(0.03, 0.065), randf_range(0.22, 0.55), c, 0.0, 22.0, 0.0, 0.0, r)

func debris(p: Vector3, n: int, c: Color) -> void:
	_note("debris", [p, n, c])
	var r := _rise(p)
	for i in (n + 1) / 2:
		_chunk(p, _rand() * randf_range(9, 27), randf_range(0.35, 0.95), randf_range(0.8, 1.5), [Color("6d6490"), Color("2b1f44"), c].pick_random(), 0.0, r)
	for i in n / 2:
		_put(SPARK, p, _rand() * randf_range(12, 34), randf_range(0.04, 0.075), randf_range(0.3, 0.7), c, 0.0, 26.0, 0.0, 0.0, r)

## A wall or a stack of tellies coming apart.
func rubble(p: Vector3, v: Vector3, n: int, spread: float) -> void:
	_note("rubble", [p, v, n, spread])
	var r := _rise(p)
	var tint := Color(look.level.grid).lerp(Color(look.level.sky[0]), 0.45)
	for i in n:
		var q := p + Vector3(randf_range(-spread, spread), randf_range(-1.5, 1.5), randf_range(-spread, spread))
		_chunk(q, v * randf_range(0.45, 1.15) + _rand() * 10.0, randf_range(0.4, 1.15), randf_range(1.0, 1.9), tint.lerp(Color.WHITE, randf() * 0.6), 1.0, maxf(r - p.y + q.y, 0.1))
	for i in n / 2:
		_put(TWINKLE, p + _rand() * spread, v * 0.5 + _rand() * 9.0, randf_range(0.5, 1.3), randf_range(0.3, 0.8), tint.lerp(Color.WHITE, 0.5), 0.0, 14.0, 1.0)
	for i in 3:
		_put(SMOKE, p + _rand() * spread * 0.7, v * 0.3 + _rand() * 4.0, randf_range(1.6, 2.6), randf_range(0.7, 1.1), Color(tint.darkened(0.45), 0.5), 0.9, -2.0, 2.0, randf_range(-1, 1))

func smoke(p: Vector3, n: int) -> void:
	_note("smoke", [p, n])
	for i in n:
		_put(SMOKE, p + _rand() * 0.6, Vector3.UP * randf_range(2, 6) + _rand() * 2.0, randf_range(0.7, 1.3), randf_range(0.6, 1.1), Color(0.30, 0.22, 0.40, 0.62), 1.3, -2.0, 1.2, randf_range(-1.4, 1.4))

func puff(p: Vector3, c: Color) -> void:
	_put(SMOKE, p, _rand() * 1.5, 0.42, 0.55, Color(c, 0.75), 0.8, 0.0, 1.0, 1.0)
	_put(FLASH, p, Vector3.ZERO, 0.9, 0.16, Color(c, 0.6))

## Something good: a crystal picked up, a parry.
func twinkle(p: Vector3, n: int, c: Color, v := Vector3.ZERO) -> void:
	_note("twinkle", [p, n, c, v])
	_put(FLASH, p, v, 2.6, 0.18, c)
	for i in n:
		_put(TWINKLE, p + _rand() * 0.7, v * randf_range(0.7, 1.0) + _rand() * 7.0, randf_range(0.4, 0.9), randf_range(0.3, 0.7), c, 0.0, 4.0, 1.5)

func explode(p: Vector3, size := 1.0) -> void:
	_note("explode", [p, size])
	var keep := [tape, also]
	tape = null
	also = null
	var r := _rise(p)
	_put(GROUND, p + Vector3.DOWN * (r - 0.2), Vector3.ZERO, 15.0 * size, 0.55, Color(1.0, 0.42, 0.10, 0.85))
	_put(RING, p + Vector3.DOWN * (r - 0.5), Vector3.ZERO, 5.0 * size, 0.34, Color(1.0, 0.80, 0.45, 0.8), 1.6)
	for i in int(5 * size) + 1:
		_put(SMOKE, p + _rand() * size, Vector3.UP * randf_range(5, 10) + _rand() * 4.0 * size, randf_range(1.5, 2.3) * size, randf_range(1.0, 1.7), Color(0.25, 0.15, 0.34, 0.66), 1.1, -2.5, 1.4, randf_range(-1, 1))
	for i in int(7 * size) + 2:
		_put(FIRE, p + _rand() * 0.5 * size, _rand() * randf_range(5, 15) * size + Vector3.UP * 2.0, randf_range(1.2, 2.1) * size, randf_range(0.45, 0.85), Color("ff7a1f"), 1.0, -5.0, 3.2, randf_range(-2.2, 2.2))
	_put(FLASH, p, Vector3.ZERO, 7.5 * size, 0.15, Color(1.0, 0.82, 0.5, 1.0))
	burst(p, int(16 * size), K.GOLD, 36 * size)
	debris(p, int(12 * size), K.ORANGE)
	tape = keep[0]
	also = keep[1]
	if silent:
		return
	get_parent().sfx.play("boom")
	var d: float = p.distance_to(get_parent().player.spot())
	get_parent().shake(clampf(1.3 - d / 60.0, 0.0, 1.0) * size)

func clear() -> void:
	for mm in [soft, hard]:
		for i in mm.instance_count:
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3(-99, 0, 0)), Vector3.ZERO))

func tick(dt: float) -> void:
	clock += dt
	soft_m.set_shader_parameter("clock", clock)
	hard_m.set_shader_parameter("clock", clock)
