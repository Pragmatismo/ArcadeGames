extends RefCounted
## The shape of the ground inside a level: ditches, curved banks, rollers, box jumps, bowls and
## half-pipes. h() is the one source of truth, used for driving and for the mesh.
## The upright walls of bowls and half-pipes are ridden the same way as the arena's edge: see world.gd.

const FLOOR := 7.0 # half width of the ditch floor
const CREST := 20.0 # distance from the middle to the top of the lip
const SKIRT := 32.0 # where the lip has faded back to flat ground
const MIN_WALL := 5.0 # park walls lower than this are just bumps

var size := 520.0
var zone := 1
var depth := 5.0
var lip := 1.6
var spec := {}
var berms: Array[Dictionary] = []
var bridges: Array[float] = []
var parks: Array[Dictionary] = []
var waves: Array[Dictionary] = []
var boxes: Array[Dictionary] = []
var arrays := []
var turn := 0.0

# answers from probe()
var over := 0.0 # distance past the foot of the wall
var out := Vector3.ZERO # which way the wall faces away from the middle
var tall := 0.0 # height of the wall here

func setup(radius: float, z: int, ditch_depth: float, level: Dictionary) -> void:
	size = radius
	zone = z
	depth = ditch_depth
	spec = level
	turn = (z - 1) * 0.9
	bridges = [0.75 + turn, 2.5 + turn, 3.75 + turn, 5.55 + turn]
	var k := size / 520.0
	for s in level.parks:
		var c := Vector3(s.at[0], 0, s.at[1]) * k
		var d := {"kind": s.kind, "c": c, "r": float(s.r), "v": float(s.v), "skirt": float(s.skirt)}
		if s.kind == "bowl":
			d["mouths"] = s.mouths.map(func(a): return deg_to_rad(a))
			d["reach"] = d.r + d.v + d.skirt
		else:
			d["dir"] = Vector3(0, 0, -1).rotated(Vector3.UP, -deg_to_rad(s.turn))
			d["side"] = d.dir.cross(Vector3.UP)
			d["half"] = float(s.half)
			d["reach"] = Vector2(d.r + d.v + d.skirt, d.half).length()
		parks.append(d)
	for s in level.waves:
		var dir := Vector3(0, 0, -1).rotated(Vector3.UP, -deg_to_rad(s.turn))
		waves.append({"c": Vector3(s.at[0], 0, s.at[1]) * k, "dir": dir, "side": dir.cross(Vector3.UP), "half": float(s.half), "w": float(s.w)})
	for s in level.boxes:
		boxes.append({"c": Vector3(s.at[0], 0, s.at[1]) * k, "top": float(s.top), "side": float(s.side), "h": float(s.h)})
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + z
	for i in int(level.berms):
		_try_berm(TAU * (i + 0.5) / level.berms + rng.randf_range(-0.1, 0.1), size * 0.775, rng)

func edge(a: float) -> float:
	return size * (1.0 + 0.02 * sin(3.0 * a) + 0.006 * sin(5.0 * a + 1.0))

func ditch_r(a: float) -> float:
	return size * (0.52 + 0.035 * sin(2.0 * a + 1.0 + turn) + 0.015 * sin(5.0 * a + turn))

func river_x(z: float) -> float:
	return size * 0.055 * sin(z / size * 7.0 + turn)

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

# ---------------------------------------------------------------- bowls and half-pipes

## Where a point sits relative to a park's wall. Fills in over, out and tall.
func probe(f: Dictionary, p: Vector3) -> void:
	var dx: float = p.x - f.c.x
	var dz: float = p.z - f.c.z
	if f.kind == "bowl":
		var r := sqrt(dx * dx + dz * dz)
		over = r - f.r
		out = Vector3(dx / r, 0, dz / r) if r > 0.01 else Vector3.RIGHT
		tall = f.v
		if over > -30.0:
			var a := atan2(dz, dx)
			for m in f.mouths:
				# the wall sinks away towards each gap
				tall = minf(tall, f.v * smoothstep(13.0, 42.0, absf(angle_difference(a, m)) * f.r))
	else:
		var d := Vector3(dx, 0, dz)
		var s: float = d.dot(f.side)
		over = absf(s) - f.r
		out = f.side * (1.0 if s >= 0.0 else -1.0)
		tall = f.v * (1.0 - smoothstep(f.half - 30.0, f.half, absf(d.dot(f.dir))))

func _park_h(f: Dictionary, p: Vector3) -> float:
	probe(f, p)
	if over <= 0.0 or tall <= 0.05:
		return 0.0
	if over < tall:
		var t := over / tall
		return tall * (1.0 - sqrt(maxf(0.0, 1.0 - t * t)))
	var u: float = 1.0 - (over - tall) / f.skirt
	return tall * lerpf(u, smoothstep(0.0, 1.0, u), 0.45) if u > 0.0 else 0.0

## Is this spot on or in a bowl or half-pipe?
func in_park(p: Vector3, extra := 0.0) -> bool:
	for f in parks:
		var dx: float = p.x - f.c.x
		var dz: float = p.z - f.c.z
		if dx * dx + dz * dz > (f.reach + extra) * (f.reach + extra):
			continue
		if f.kind == "bowl":
			return true
		var d := Vector3(dx, 0, dz)
		if absf(d.dot(f.dir)) < f.half + extra and absf(d.dot(f.side)) < f.r + f.v + f.skirt + extra:
			return true
	return false

# ---------------------------------------------------------------- height

## Height across a ditch, by distance from its middle.
func _profile(s: float) -> float:
	if s < FLOOR:
		return -depth
	if s < CREST:
		var t := (s - FLOOR) / (CREST - FLOOR)
		# mostly a straight slope, with softened ends
		return lerpf(-depth, lip, lerpf(t, smoothstep(0.0, 1.0, t), 0.35))
	if s < SKIRT:
		return lip * (1.0 - (s - CREST) / (SKIRT - CREST))
	return 0.0

func _ditches(p: Vector3) -> float:
	var r := sqrt(p.x * p.x + p.z * p.z)
	var s := 999.0
	var in_ring := 999.0
	var rd := size * 0.52
	var a := 0.0
	if spec.ditch:
		a = atan2(p.z, p.x)
		rd = ditch_r(a)
		in_ring = absf(r - rd)
		s = in_ring
	if spec.river and r < rd + (0.0 if spec.ditch else 60.0):
		s = minf(s, absf(p.x - river_x(p.z)) * 0.93)
	if s >= SKIRT:
		return 0.0
	var h1 := _profile(s)
	if in_ring < SKIRT:
		for b in bridges:
			var off := absf(angle_difference(a, b)) * rd
			if off < 34.0:
				h1 *= smoothstep(13.0, 34.0, off)
	elif not spec.ditch:
		h1 *= 1.0 - smoothstep(rd - 10.0, rd + 50.0, r) # a river with nowhere to go shallows out
	return h1

func _base(p: Vector3) -> float:
	var h1 := _ditches(p) if spec.ditch or spec.river else 0.0
	for f in parks:
		var dx: float = p.x - f.c.x
		var dz: float = p.z - f.c.z
		if dx * dx + dz * dz < f.reach * f.reach:
			h1 += _park_h(f, p)
	for w in waves:
		var d := Vector3(p.x - w.c.x, 0, p.z - w.c.z)
		var al: float = absf(d.dot(w.dir))
		var ac: float = absf(d.dot(w.side))
		if al < w.half and ac < w.w:
			h1 += 3.0 * (0.5 + 0.5 * cos(d.dot(w.dir) / w.half * PI * 5.0)) * smoothstep(w.w, w.w - 9.0, ac)
	for b in boxes:
		var m: float = maxf(absf(p.x - b.c.x), absf(p.z - b.c.z)) - b.top
		if m < b.side:
			h1 += b.h * (1.0 - maxf(m, 0.0) / b.side)
	return h1

func h(p: Vector3) -> float:
	var y := _base(p)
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
		var up := t * t if t < 1.0 else maxf(0.0, 1.0 - (d - b.r - b.w) / 8.0)
		y += b.h * up * smoothstep(0.0, 1.0, end)
	return y

func grad(p: Vector3) -> Vector3:
	var e := 0.8
	return Vector3(h(p + Vector3(e, 0, 0)) - h(p - Vector3(e, 0, 0)), 0, h(p + Vector3(0, 0, e)) - h(p - Vector3(0, 0, e))) / (2.0 * e)

## True when the ground is level all around a spot.
func is_flat(p: Vector3, r: float) -> bool:
	for o in [Vector3.ZERO, Vector3(r, 0, 0), Vector3(-r, 0, 0), Vector3(0, 0, r), Vector3(0, 0, -r)]:
		if absf(h(p + o)) > 0.15:
			return false
	return true

# ---------------------------------------------------------------- mesh

var snapped_p := Vector3.ZERO

## Slides a point of the mesh onto the nearest edge of a ditch, so lips are crisp lines instead of saw teeth.
func _snap(p: Vector3) -> void:
	snapped_p = p
	var r := sqrt(p.x * p.x + p.z * p.z)
	var a := atan2(p.z, p.x)
	var rd := ditch_r(a) if spec.ditch else size * 0.52
	var s := 999.0
	var way := Vector3.ZERO
	if spec.ditch and r > 1.0:
		s = absf(r - rd)
		way = Vector3(p.x / r, 0, p.z / r) * signf(r - rd)
	if spec.river and r < rd + (0.0 if spec.ditch else 60.0):
		var d := p.x - river_x(p.z)
		if absf(d) * 0.93 < s:
			s = absf(d) * 0.93
			way = Vector3(signf(d) / 0.93, 0, 0)
	for c in [CREST, FLOOR]:
		if absf(s - c) < 1.55:
			snapped_p = p + way * (c - s)
			return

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
			var y := 0.0
			var x0 := p.x
			if on:
				if spec.ditch or spec.river:
					_snap(p)
					p = snapped_p
				y = h(p)
				# the parks have their own crisp meshes, so this one ducks underneath them
				for f in parks:
					var dx: float = p.x - f.c.x
					var dz: float = p.z - f.c.z
					if dx * dx + dz * dz < f.reach * f.reach:
						probe(f, p)
						if over > 0.0 and tall > 0.5 and over < tall + f.skirt:
							y = minf(y, -0.7)
			v[i] = Vector3(p.x, y, p.z)
			p.x = x0
			p.z = z * cell - half
			i += 1
	# smooth shading: the slope at each point, from its neighbours
	var w := n + 1
	var nr := PackedVector3Array()
	nr.resize(v.size())
	for z in w:
		for x in w:
			var k := z * w + x
			var e := v[k + (1 if x < n else 0)].y - v[k - (1 if x > 0 else 0)].y
			var s := v[k + (w if z < n else 0)].y - v[k - (w if z > 0 else 0)].y
			nr[k] = Vector3(-e, cell * 2.0, -s).normalized()
	# cut into blocks, so the ones behind the camera cost nothing. Flat blocks are a simple fan
	arrays = []
	var side := 16
	for bz in range(0, n, side):
		for bx in range(0, n, side):
			var ez := mini(bz + side, n)
			var ex := mini(bx + side, n)
			var vs := PackedVector3Array()
			var ns := PackedVector3Array()
			var ix := PackedInt32Array()
			var flat := true
			var whole := true
			for z in range(bz, ez + 1):
				for x in range(bx, ex + 1):
					var k := z * w + x
					flat = flat and absf(v[k].y) < 0.001
					whole = whole and keep[k] == 1
			if flat and whole:
				var ring := PackedInt32Array()
				for x in range(bx, ex):
					ring.append(bz * w + x)
				for z in range(bz, ez):
					ring.append(z * w + ex)
				for x in range(ex, bx, -1):
					ring.append(ez * w + x)
				for z in range(ez, bz, -1):
					ring.append(z * w + bx)
				vs.append((v[bz * w + bx] + v[ez * w + ex]) * 0.5)
				for k in ring:
					vs.append(v[k])
				for j in ring.size():
					ix.append_array([0, 1 + j, 1 + (j + 1) % ring.size()])
				ns.resize(vs.size())
				ns.fill(Vector3.UP)
			else:
				var wide := ex - bx + 1
				for z in range(bz, ez + 1):
					for x in range(bx, ex + 1):
						vs.append(v[z * w + x])
						ns.append(nr[z * w + x])
				for z in ez - bz:
					for x in ex - bx:
						var k := (bz + z) * w + bx + x
						if keep[k] and keep[k + 1] and keep[k + w] and keep[k + w + 1]:
							var q := z * wide + x
							ix.append_array([q, q + 1, q + wide, q + 1, q + wide + 1, q + wide])
			if ix.is_empty():
				continue
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = vs
			a[Mesh.ARRAY_NORMAL] = ns
			a[Mesh.ARRAY_INDEX] = ix
			arrays.append(a)
