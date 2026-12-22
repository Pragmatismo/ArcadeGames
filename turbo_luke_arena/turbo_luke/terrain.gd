extends RefCounted
## The shape of the ground inside a zone: drainage ditches and
## curved banks. The vert ramp round the edge is in world.gd. h() is the one source of truth, used for driving and for the mesh.

const FLOOR := 7.0 # half width of the ditch floor
const CREST := 20.0 # distance from the middle to the top of the lip
const SKIRT := 32.0 # where the lip has faded back to flat ground

var size := 520.0
var zone := 1
var depth := 5.0
var lip := 1.6
var berms: Array[Dictionary] = []
var bridges: Array[float] = []
var arrays := []
var turn := 0.0

func setup(radius: float, z: int, ditch_depth: float) -> void:
	size = radius
	zone = z
	depth = ditch_depth
	turn = (z - 1) * 0.9
	bridges = [0.75 + turn, 2.5 + turn, 3.75 + turn, 5.55 + turn]
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + z
	# big curved banks: outer ones first, then inside the ditch ring
	for i in 7:
		_try_berm(TAU * (i + 0.5) / 7.0 + rng.randf_range(-0.1, 0.1), size * 0.765, rng)
	for a in [0.44, -0.44, PI + 0.44, PI - 0.44]:
		_try_berm(a, size * 0.265, rng)

func edge(a: float) -> float:
	return size * (1.0 + 0.02 * sin(3.0 * a) + 0.006 * sin(5.0 * a + 1.0))

func ditch_r(a: float) -> float:
	return size * (0.52 + 0.035 * sin(2.0 * a + 1.0 + turn) + 0.015 * sin(5.0 * a + turn))

func river_x(z: float) -> float:
	return size * 0.06 * sin(z / size * 7.0 + turn)

func _try_berm(a: float, r: float, rng: RandomNumberGenerator) -> void:
	var c := Vector3(cos(a), 0, sin(a)) * r
	if c.distance_to(Vector3(0, 0, size * 0.8)) < 110.0 or (c.z < 0.0 and absf(c.x) < 85.0):
		return # clear of the start line and the tunnel mouth
	for i in 24:
		var q := TAU * i / 24.0
		if absf(_base(c + Vector3(cos(q), 0, sin(q)) * 50.0)) > 0.3:
			return
	# the open side faces along the ring, so you can ride in and be thrown back round
	var tang := a + (PI / 2.0 if rng.randf() < 0.5 else -PI / 2.0)
	berms.append({"c": c, "r": 25.0, "w": 17.0, "h": 7.5, "a": tang, "half": 1.75})

## Height across a ditch, by distance from its middle.
func _profile(s: float) -> float:
	if s < FLOOR:
		return -depth
	if s < CREST:
		var t := (s - FLOOR) / (CREST - FLOOR)
		# mostly a straight slope, with softened ends
		return lerpf(-depth, lip, lerpf(t, smoothstep(0.0, 1.0, t), 0.35))
	if s < SKIRT:
		var u := 1.0 - (s - CREST) / (SKIRT - CREST)
		return lip * u
	return 0.0

func _base(p: Vector3) -> float:
	var r := sqrt(p.x * p.x + p.z * p.z)
	var a := atan2(p.z, p.x)
	var out := 0.0
	var rd := ditch_r(a)
	var s := absf(r - rd)
	var in_ring := s
	if r < rd:
		s = minf(s, absf(p.x - river_x(p.z)) * 0.93)
	if s < SKIRT:
		out = _profile(s)
		if in_ring < SKIRT:
			for b in bridges:
				var off := absf(angle_difference(a, b)) * rd
				if off < 34.0:
					out *= smoothstep(13.0, 34.0, off)
	return out

func h(p: Vector3) -> float:
	var out := _base(p)
	for b in berms:
		var dx: float = p.x - b.c.x
		var dz: float = p.z - b.c.z
		var d2 := dx * dx + dz * dz
		if d2 > 2500.0 or d2 < 625.0:
			continue
		var d := sqrt(d2)
		var end: float = (b.half - absf(angle_difference(atan2(dz, dx), b.a))) / 0.45
		if end <= 0.0:
			continue
		var t: float = (d - b.r) / b.w
		var y := t * t if t < 1.0 else maxf(0.0, 1.0 - (d - b.r - b.w) / 8.0)
		out += b.h * y * smoothstep(0.0, 1.0, end)
	return out

func grad(p: Vector3) -> Vector3:
	var e := 0.8
	return Vector3(h(p + Vector3(e, 0, 0)) - h(p - Vector3(e, 0, 0)), 0, h(p + Vector3(0, 0, e)) - h(p - Vector3(0, 0, e))) / (2.0 * e)

## True when the ground is level all around a spot.
func is_flat(p: Vector3, r: float) -> bool:
	for o in [Vector3.ZERO, Vector3(r, 0, 0), Vector3(-r, 0, 0), Vector3(0, 0, r), Vector3(0, 0, -r)]:
		if absf(h(p + o)) > 0.15:
			return false
	return true

## Heavy part, safe to run on a worker thread during the tunnel dash.
func make_arrays() -> void:
	var cell := 3.2
	var n := int(size * 1.05 * 2.0 / cell)
	var half := n * cell * 0.5
	var v := PackedVector3Array()
	v.resize((n + 1) * (n + 1))
	var keep := PackedByteArray()
	keep.resize(v.size())
	var i := 0
	var p := Vector3.ZERO
	for z in n + 1:
		p.z = z * cell - half
		for x in n + 1:
			p.x = x * cell - half
			var r := sqrt(p.x * p.x + p.z * p.z)
			var on := r < size * 0.93 or r < edge(atan2(p.z, p.x)) + 4.0
			keep[i] = 1 if on else 0
			v[i] = Vector3(p.x, h(p) if on else 0.0, p.z)
			i += 1
	var ix := PackedInt32Array()
	for z in n:
		for x in n:
			var a := z * (n + 1) + x
			if keep[a] and keep[a + 1] and keep[a + n + 1] and keep[a + n + 2]:
				ix.append_array([a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1])
	arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_INDEX] = ix
