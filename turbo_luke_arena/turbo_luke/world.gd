extends Node3D
## The battle zone (a rough ring) plus the tunnel dash that leads out of it.
## Collision is simple maths rather than physics bodies, so driving stays predictable.

const K = preload("kit.gd")
const T = preload("tuning.gd")
const HALF := 18.0 # half the width of the tunnel road
const CELL := 45.0
const Terrain = preload("terrain.gd")
const Models = preload("models.gd")
const Batch = preload("batch.gd")

## Where something is. Everything drives about on a flat map; the area says how to bend it.
## ARENA includes the ramp round the edge. PARK + n is the wall of the nth bowl or half-pipe.
enum {ARENA, TUNNEL, PARK}

var ter # terrain.gd
var look # look.gd
var PATH: Array[Vector3] = [Vector3(0, 0, -150), Vector3(0, 0, -480), Vector3(250, 0, -480),
	Vector3(250, 0, -730), Vector3(30, 0, -730), Vector3(30, 0, -990)]
var GATE := Vector3.ZERO
var start := Vector3.ZERO
var spec := {}
var now := 0.0
var broken: Array[Dictionary] = [] # what has been smashed lately, for the replay camera
var vr := 20.0 # radius of the vert ramp's curve
var ditch_dots: PackedVector3Array = [] # for the radar
var cells := {} # solid things, looked up by where you are

var gate_open := false
var beam_on := true
var rects: Array[Rect2] = []
var posts: Array[Dictionary] = []
var rocks: Array[Dictionary] = []
var bars: Array[Dictionary] = []
var ramps: Array[Dictionary] = []
var gems: Array[Dictionary] = []
var drums: Array[Dictionary] = []
var bricks: Array[Dictionary] = [] # breakable wall sections and scrap towers
var door: Node3D
var beacon: MeshInstance3D
var rng := RandomNumberGenerator.new()
var things: Array = [] # everything that can be smashed or picked up, numbered for the replay
var deck = null # replay.gd, which notes what comes and goes
var mine_n := 100000
var heaps := {} # name -> batch.gd: every copy of each model, drawn together

func arena_r(a: float) -> float:
	return ter.edge(a)

func build(zone: int, terrain, looks) -> void:
	ter = terrain
	look = looks
	spec = ter.spec
	vr = T.v.vert_size
	rng.seed = 4101 + zone * 77
	GATE = Vector3(0, 0, -ter.edge(-PI / 2.0))
	start = Vector3(0, 0, ter.size * 0.8)
	for i in PATH.size():
		PATH[i].z += GATE.z + 170.0
	for i in PATH.size() - 1:
		var a: Vector3 = PATH[i]
		var b: Vector3 = PATH[i + 1]
		var lo := Vector2(minf(a.x, b.x) - HALF, minf(a.z, b.z) - HALF)
		var hi := Vector2(maxf(a.x, b.x) + HALF, maxf(a.z, b.z) + HALF)
		rects.append(Rect2(lo, hi - lo))
	_ground()
	_walls()
	_parks()
	_fill_ring()
	_fill_dash()
	for k in heaps:
		heaps[k].done()
	for list in [bars, drums, gems, bricks]:
		for o in list:
			o["id"] = things.size()
			things.append(o)
	for list in [rocks, posts, drums, bars, ramps, bricks]:
		for o in list:
			var c := _cell(o.p)
			for x in [-1, 0, 1]:
				for y in [-1, 0, 1]:
					var k: Vector2i = c + Vector2i(x, y)
					if not cells.has(k):
						cells[k] = []
					cells[k].append(o)

func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))

## Everything solid within at least 45 metres.
func near(p: Vector3) -> Array:
	return cells.get(_cell(p), [])

# ---------------------------------------------------------------- queries

## Upright walls: the arena's edge, bowls and half-pipes. The map stays flat for all the driving
## maths: distance past the foot of a wall simply counts as distance up it, and lift() bends
## that into a quarter pipe when things are drawn.

# answers from wall()
var over := 0.0 # distance up the wall
var out := Vector3.ZERO # away from the middle, along the flat map
var tall := 20.0 # height of the wall, which is also the radius of its curve
var foot := Vector3.ZERO # where it starts

## Is this spot on a wall? If so, fills in over, out, tall and foot.
func wall(p: Vector3, area: int) -> bool:
	if area == TUNNEL:
		return false
	if area == ARENA:
		var r := sqrt(p.x * p.x + p.z * p.z)
		if r < ter.size * 0.96:
			return false
		var e: float = ter.edge(atan2(p.z, p.x))
		over = r - e
		if over <= 0.0:
			return false
		out = Vector3(p.x / r, 0, p.z / r)
		tall = vr
		foot = out * e
		return true
	ter.probe(ter.parks[area - PARK], p)
	over = ter.over
	if over <= 0.0:
		return false
	out = ter.out
	tall = maxf(ter.tall, 1.0)
	foot = Vector3(p.x, 0, p.z) - out * over
	return true

## How far past the foot of the arena's edge a point is. Negative means inside.
func rho(p: Vector3) -> float:
	return sqrt(p.x * p.x + p.z * p.z) - ter.edge(atan2(p.z, p.x))

## Distance along the edge ramp from its foot to its lip.
func lip() -> float:
	return vr * PI * 0.5

func frame(p: Vector3, area: int) -> Basis:
	if not wall(p, area):
		return Basis.IDENTITY
	return Basis(out.cross(Vector3.UP).normalized(), minf(over / tall, PI * 0.5))

## Flat map position to real 3D position.
func lift(p: Vector3, area: int) -> Vector3:
	if not wall(p, area):
		return p
	var t := minf(over / tall, PI * 0.5)
	return (foot + out * tall * sin(t) + Vector3.UP * (tall * (1.0 - cos(t)) + maxf(0.0, over - tall * PI * 0.5))
		+ (Vector3.UP * cos(t) - out * sin(t)) * p.y)

func place(p: Vector3, area: int, yaw: float) -> Transform3D:
	return Transform3D(frame(p, area) * Basis(Vector3.UP, yaw), lift(p, area))

## Gravity along a wall, pulling back down.
func vert_pull(p: Vector3, area: int) -> Vector3:
	if not wall(p, area):
		return Vector3.ZERO
	return -out * T.v.vert_gravity * sin(minf(over / tall, PI * 0.5))

## Is this real position in the tunnel?
func in_tunnel(p: Vector3) -> bool:
	if not gate_open or p.z > GATE.z or rho(p) <= 0.0:
		return false
	for r in rects:
		if _rect_depth(r, p) > -3.0:
			return true
	return false

## Can these two get at each other, or is one in the tunnel?
func same(a: int, b: int) -> bool:
	return (a == TUNNEL) == (b == TUNNEL)

## From one rider to another, flat, with height left in y. Works across walls and floors.
func between(a, b) -> Vector3:
	if a.area == b.area:
		return b.pos - a.pos
	if not same(a.area, b.area):
		return Vector3(9999, 0, 9999)
	return b.spot() - a.spot()

## Moves something from one area to the next as it rides along. Needs pos, vel, vy and grounded.
func update_area(e) -> void:
	if e.area == TUNNEL:
		if e.pos.z > GATE.z and rho(e.pos) < 0.0:
			e.area = ARENA
		return
	if e.area >= PARK:
		if not wall(e.pos, e.area):
			e.area = ARENA # back down on the floor
		elif ter.tall < ter.MIN_WALL:
			leave_wall(e, 0.0, 0.0) # ran off the end
		return
	if gate_open and e.pos.z < 0.0 and absf(e.pos.x) < HALF and e.pos.y < 7.0:
		var past := rho(e.pos)
		if past > 0.0 and past < 12.0:
			e.area = TUNNEL
			return
	if e.pos.y > 2.0:
		return
	for i in ter.parks.size():
		var f: Dictionary = ter.parks[i]
		if absf(e.pos.x - f.c.x) > f.reach or absf(e.pos.z - f.c.z) > f.reach:
			continue
		ter.probe(f, e.pos)
		if ter.over > 0.0 and ter.over < 3.0 and ter.tall >= ter.MIN_WALL and e.vel.dot(ter.out) > 0.0:
			e.area = PARK + i
			e.pos.y = 0.0
			return

## Lands something that has dropped onto the inside of a park wall. Its fall becomes speed.
func catch_wall(e) -> bool:
	if e.area != ARENA:
		return false
	for i in ter.parks.size():
		var f: Dictionary = ter.parks[i]
		if absf(e.pos.x - f.c.x) > f.reach or absf(e.pos.z - f.c.z) > f.reach:
			continue
		ter.probe(f, e.pos)
		if ter.tall < ter.MIN_WALL or ter.over < 0.4 or ter.over > ter.tall:
			continue
		var t := asin(clampf(ter.over / ter.tall, 0.0, 1.0))
		var o: Vector3 = ter.out
		var across: float = e.vel.dot(o)
		e.vel += o * (across * cos(t) + e.vy * sin(t) - across)
		e.pos = K.flat(e.pos) + o * (t * ter.tall - ter.over)
		e.vy = 0.0
		e.grounded = true
		e.area = PARK + i
		return true
	return false

## Puts something back on the open map from a park wall: off the end of it, or out over the top.
func leave_wall(e, outward: float, up: float) -> void:
	if not wall(e.pos, e.area):
		e.area = ARENA
		return
	var t := minf(over / tall, PI * 0.5)
	var climb: float = e.vel.dot(out)
	var real := lift(e.pos, e.area)
	if outward > 0.0:
		real = foot + out * (tall + 2.5) + Vector3.UP * maxf(real.y, tall + 0.5)
	e.vel += out * (climb * cos(t) + outward - climb)
	e.vy = climb * sin(t) if outward <= 0.0 else maxf(climb * 0.5, up)
	e.pos = real
	e.area = ARENA
	e.grounded = false

## Which way to head to get from one place to another, following the tunnel's bends.
func route(from: Vector3, from_area: int, to: Vector3, to_area: int, vel: Vector3) -> Vector3:
	var here := region(from, from_area)
	var there := region(to, to_area)
	var aim := to
	if here != there and gate_open:
		if here == 0:
			var lined: bool = absf(from.x) < HALF - 5.0 and from.z < GATE.z + 110.0
			aim = GATE + (Vector3(clampf(from.x, -10, 10), 0, -40) if lined else Vector3(0, 0, 45))
		else:
			aim = PATH[here] if there > here else PATH[here - 1]
			if there == 0 and here == 1:
				aim = GATE + Vector3(0, 0, 60)
	var d := K.flat(aim - from)
	return d.normalized() if d.length() > 0.5 else (vel.normalized() if vel.length() > 0.1 else Vector3.FORWARD)

func arena_depth(p: Vector3) -> float:
	return -rho(p)

func _rect_depth(r: Rect2, p: Vector3) -> float:
	return minf(minf(p.x - r.position.x, r.end.x - p.x), minf(p.z - r.position.y, r.end.y - p.z))

## Distance to the nearest wall you can hit. Positive means inside. Up a ramp there is only open sky.
func depth(p: Vector3, area := ARENA) -> float:
	if area >= PARK:
		return 999.0
	if area == ARENA:
		return lip() + 200.0 - rho(p)
	var d := -rho(p)
	for r in rects:
		d = maxf(d, _rect_depth(r, p))
	return d

func wall_normal(p: Vector3, area := ARENA) -> Vector3:
	var e := 0.4
	var n := Vector3(depth(p + Vector3(e, 0, 0), area) - depth(p - Vector3(e, 0, 0), area), 0,
		depth(p + Vector3(0, 0, e), area) - depth(p - Vector3(0, 0, e), area))
	return n.normalized() if n.length() > 0.001 else (-K.flat(p)).normalized()

## 0 is the ring, 1 to 5 are stretches of the tunnel dash.
func region(p: Vector3, area: int) -> int:
	if area != TUNNEL or rho(p) < 0.0:
		return 0
	for i in rects.size():
		if _rect_depth(rects[i], p) >= -0.5:
			return i + 1
	return 1

func ground(p: Vector3, area := ARENA) -> float:
	if area >= PARK:
		return 0.0
	var h: float = ter.h(p) if area == ARENA and rho(p) < 0.0 else 0.0
	for r in near(p):
		if r.kind == "ramp":
			var d: Vector3 = p - r.p
			var f := absf(d.dot(r.f))
			if f < r.l and absf(d.dot(r.s)) < r.w:
				h = maxf(h, r.h * (1.0 - f / r.l))
	return h

## How steeply the ground tilts here, pointing uphill.
func slope(p: Vector3, area := ARENA) -> Vector3:
	return ter.grad(p) if area == ARENA and rho(p) < -1.0 else Vector3.ZERO

## Pushes a circle out of anything solid. Returns {} or {n, push, kind, obj}.
func collide(p: Vector3, rad: float, skip = null, area := ARENA) -> Dictionary:
	var res := {}
	if area >= PARK:
		return res # nothing in the way up there
	var dep := depth(p, area)
	if dep < rad:
		var n := wall_normal(p, area)
		res = {"n": n, "push": n * (rad - dep), "kind": "wall", "obj": null}
	for o in near(p):
		if o.kind == "ramp" or o.get("dead", false) or p.y > o.p.y + o.h:
			continue
		var d := K.flat(p - o.p)
		if o.kind == "bar":
			if absf(d.dot(o.f)) < rad + 0.4 and absf(d.dot(o.s)) < o.w + rad * 0.5:
				res = {"n": o.f * signf(d.dot(o.f)), "push": Vector3.ZERO, "kind": "bar", "obj": o}
			continue
		var gap: float = rad + o.r
		if gap <= 0.0 or (skip != null and is_same(o, skip)):
			continue
		var l2 := d.length_squared()
		if l2 < gap * gap:
			var l := sqrt(l2)
			var n2 := d / l if l > 0.01 else Vector3.RIGHT
			res = {"n": n2, "push": n2 * (gap - l), "kind": o.kind, "obj": o}
	return res

func break_obj(o: Dictionary) -> void:
	o.dead = true
	if deck and o.has("id"):
		deck.log_it("break", [o.id])
	if is_instance_valid(o.node):
		if o.kind != "gem":
			broken.append({"node": o.node, "t": now})
			if broken.size() > 60:
				broken.pop_front()
		o.node.visible = false
	o.back = 90.0 if o.kind in ["brick", "tower"] else 25.0
	if o.get("mine", false):
		_drop(o)

## Mines come and go during play, so they are added to and taken out of the lookup by hand.
func add_mine(p: Vector3) -> void:
	var n := Node3D.new()
	n.position = p
	add_child(n)
	Models.put(n, Models.mesh("props", "mine"), look.one("many"))
	var o := {"p": p, "r": 1.3, "h": 1.9, "kind": "drum", "node": n, "dead": false, "back": 0.0, "mine": true, "life": 16.0, "id": mine_n}
	mine_n += 1
	if deck:
		deck.log_it("mine", [o.id, p])
	drums.append(o)
	var c := _cell(p)
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			var k: Vector2i = c + Vector2i(x, y)
			if not cells.has(k):
				cells[k] = []
			cells[k].append(o)

## Crystals knocked out of a boss. They lie about for a while, and count like any others.
func spill(p: Vector3, n: int) -> void:
	for i in n:
		var a := TAU * i / n + randf() * 0.5
		var q := K.flat(p) + Vector3(cos(a), 0, sin(a)) * randf_range(9.0, 20.0)
		if rho(q) > -2.0:
			continue
		q.y = ground(q) + 1.5
		var o := {"p": q, "kind": "gem", "node": loose_gem(q, self), "dead": false, "back": 0.0, "loose": 14.0, "id": mine_n}
		mine_n += 1
		gems.append(o)
		if deck:
			deck.log_it("gem", [o.id, q])

func loose_gem(q: Vector3, parent: Node3D) -> Node3D:
	var m := Models.put(parent, Models.mesh("props", "crystal"), look.one("crystal"))
	m.position = q
	return m

func _drop(o: Dictionary) -> void:
	o.dead = true
	o.back = 999999.0
	var c := _cell(o.p)
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			var list: Array = cells.get(c + Vector2i(x, y), [])
			for i in list.size():
				if is_same(list[i], o):
					list.remove_at(i)
					break

func tick(dt: float, t: float) -> void:
	now = t
	for i in range(drums.size() - 1, -1, -1):
		var m := drums[i]
		if not m.get("mine", false):
			break # mines are always at the end of the list
		m.life -= dt
		if not m.dead:
			m.node.scale = Vector3.ONE * (1.0 + 0.12 * sin(t * 14.0))
		if m.life <= 0.0:
			if not m.dead:
				_drop(m)
			m.node.queue_free()
			drums.remove_at(i)
	for i in range(gems.size() - 1, -1, -1):
		var c := gems[i]
		if not c.has("loose"):
			break # always at the end
		c.loose -= dt
		if c.loose <= 0.0 or c.dead:
			c.node.queue_free()
			gems.remove_at(i)
	for list in [bars, drums, gems, bricks]:
		for o in list:
			if o.dead:
				o.back -= dt
				if o.back <= 0.0:
					o.dead = false
					o.node.visible = true
					if deck and o.has("id"):
						deck.log_it("back", [o.id])
	if beacon:
		beacon.visible = gate_open and beam_on
		beacon.scale.x = 1.0 + 0.25 * sin(t * 6.0)
	if gate_open and door.position.y > -vr - 6.0:
		door.position.y -= dt * 40.0

func open_gate() -> void:
	if deck:
		deck.log_it("gate", [])
	gate_open = true

# ---------------------------------------------------------------- building

## The pile of copies a model belongs to, started the first time it's asked for.
func heap(kind: String) -> Node3D:
	if not heaps.has(kind):
		var b := Batch.new()
		add_child(b)
		match kind:
			"halo":
				b.setup(QuadMesh.new(), look.one("halo"), false)
				b.sorting_offset = 3.0
			"pool":
				var q := PlaneMesh.new()
				q.size = Vector2(2, 2)
				b.setup(q, look.one("blob"), false)
				b.sorting_offset = -3.0
			"glass":
				var g := BoxMesh.new()
				g.size = Vector3(4.36, 1.0, 1.5)
				b.setup(g, look.one("glass"))
			"crystal":
				b.setup(Models.mesh("props", kind), look.one("crystal"))
			"block_a", "block_b", "block_c":
				b.setup(Models.mesh("props", kind), look.one("city"))
			"board":
				b.setup(Models.mesh("props", kind), look.one("board"))
			_:
				b.setup(Models.mesh("props", kind), look.one("many"))
		heaps[kind] = b
	return heaps[kind]

func _luck() -> Color:
	return Color(randf(), randf(), randf(), 0)

## A soft shadow stretching away from the sun, plus any light the thing gives off.
func _shadow(n, p: Vector3, wide: float, tall: float, dark := 0.72, light := Color.BLACK, spread := 0.0) -> void:
	var long := wide + tall * 0.75
	n.add(heap("pool"), Transform3D(Basis.from_scale(Vector3(wide * 1.45, 1, long * 1.2)), p + Vector3(0, 0.07, long - wide)), Color(0, 0, 0, dark))
	if spread > 0.0:
		n.add(heap("pool"), Transform3D(Basis.from_scale(Vector3(spread, 1, spread)), p + Vector3.UP * 0.09), Color(light.r, light.g, light.b, 0))

func _halo(n, p: Vector3, size: float, c: Color, strength := 0.8) -> void:
	n.add(heap("halo"), Transform3D(Basis.from_scale(Vector3.ONE * size), p), Color(c.r, c.g, c.b, strength))

func col(k: String, i: int) -> Vector3:
	var c := Color(spec[k][i] if spec[k] is Array else spec[k])
	return Vector3(c.r, c.g, c.b)

func _ground() -> void:
	var m: ShaderMaterial = look.mat("ground", {
		"ring_r": ter.size * 0.86, "zigs": roundf(ter.size * 0.86 / 12.0),
		"ditch": maxf(ter.depth, 0.5), "lip": ter.lip,
		"low_c": col("ground", 0), "high_c": col("ground", 1), "water_c": col("grid", 0).lerp(Vector3(0.1, 0.8, 0.85), 0.75),
		"size": ter.size, "turn": ter.turn, "has_ditch": float(spec.ditch), "has_river": float(spec.river)})
	# where to paint gold on banks, boxes and rollers
	var bm := PackedVector4Array()
	for b in ter.berms:
		bm.append(Vector4(b.c.x, b.c.z, b.a, b.h))
	var bx := PackedVector4Array()
	for b in ter.boxes:
		bx.append(Vector4(b.c.x, b.c.z, b.top, b.h))
	var wa := PackedVector4Array()
	var ws := PackedVector4Array()
	for w in ter.waves:
		wa.append(Vector4(w.c.x, w.c.z, w.dir.x, w.dir.z))
		ws.append(Vector4(w.half, w.w, 0, 0))
	for set_ in [["berm_n", bm.size()], ["berms", bm], ["box_n", bx.size()], ["boxes", bx], ["wave_n", wa.size()], ["waves", wa], ["wave_size", ws]]:
		m.set_shader_parameter(set_[0], set_[1])
	if ter.arrays.is_empty():
		ter.make_arrays()
	for a in ter.arrays:
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		K.put(self, am, m)
	for r in rects:
		var pm := PlaneMesh.new()
		pm.size = r.size
		var c := r.get_center()
		K.put(self, pm, m, Vector3(c.x, -0.06, c.y))

func _walls() -> void:
	const TOP := 13.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: Array = []
	for ri in rects.size():
		var r := rects[ri]
		var c := [Vector3(r.position.x, 0, r.position.y), Vector3(r.end.x, 0, r.position.y),
			Vector3(r.end.x, 0, r.end.y), Vector3(r.position.x, 0, r.end.y)]
		for e in 4:
			var a: Vector3 = c[e]
			var b: Vector3 = c[(e + 1) % 4]
			var n := int(a.distance_to(b) / 6.0)
			var out := (b - a).normalized().cross(Vector3.UP) * -1.0
			out = out if _rect_depth(r, (a + b) * 0.5 + out) < 0.0 else -out
			for j in n:
				var q0 := a.lerp(b, float(j) / n)
				var q1 := a.lerp(b, float(j + 1) / n)
				var mid := (q0 + q1) * 0.5 + out * 0.6
				var covered := arena_depth(mid) > 0.0
				for o in rects.size():
					if o != ri and _rect_depth(rects[o], mid) > 0.0:
						covered = true
				if not covered:
					segs.append([q0, q1, -out * 0.2])
	var u := 0.0
	for s in segs:
		var u2: float = u + (s[1] - s[0]).length()
		var nrm := Vector3(s[2].x, 0, s[2].z).normalized()
		for q in [[s[0], u, -1.0], [s[1], u2, -1.0], [s[1], u2, TOP], [s[0], u, -1.0], [s[1], u2, TOP], [s[0], u, TOP]]:
			st.set_normal(nrm)
			st.set_uv(Vector2(q[1], q[2]))
			st.add_vertex(q[0] + Vector3.UP * q[2])
		u = u2
	K.put(self, st.commit(), look.mat("wall", {"lip": TOP, "zig_at": 0.22, "zig_high": 2.6, "zig_long": 12.0, "low_c": col("wall", 0), "high_c": col("wall", 1), "zig_c": Vector3(1.0, 0.24, 0.60)}, ["zig_c"]))
	_rim()
	beacon = K.put(self, K.cyl(7, 14, 420, 12), K.glow(Color(0.2, 0.9, 0.85, 0.22), true), Vector3(GATE.x, 210, GATE.z - vr - 10))
	beacon.visible = false
	# hoops of light over the dash
	for i in PATH.size() - 1:
		var a3: Vector3 = PATH[i]
		var b3: Vector3 = PATH[i + 1]
		var dir := (b3 - a3).normalized()
		var yaw := K.yaw_of(dir)
		var turned := Basis(Vector3.UP, yaw)
		var d := 60.0 if i == 0 else 40.0
		while d < a3.distance_to(b3) - 25.0:
			var tint := K.TEAL if int(d / 40.0) % 2 == 0 else K.PINK
			var at := a3 + dir * d
			heap("arch").add(Transform3D(turned, at), tint)
			for s in [-1.0, 1.0]:
				heap("pool").add(Transform3D(turned.scaled_local(Vector3(14, 1, 9)), at + K.right(yaw) * 15.0 * s + Vector3.UP * 0.05), Color(tint.r * 0.42, tint.g * 0.42, tint.b * 0.42, 0))
			d += 40.0
		# corner arrows on the outside wall
		if i < PATH.size() - 2:
			var nxt: Vector3 = (PATH[i + 2] - b3).normalized()
			var sgn := signf(nxt.dot(K.right(yaw)))
			for j in 3:
				var at := b3 + dir * (HALF - 0.6) + nxt * (-9.0 + j * 9.0) + Vector3.UP * 6.0
				heap("arrow").add(Transform3D(turned.scaled_local(Vector3(sgn, 1, 1)), at))
	# finish
	var e2: Vector3 = PATH[PATH.size() - 1]
	K.put(self, K.box(HALF * 2.0, 16, 0.5), K.glow(Color(0.5, 1, 0.95)), e2 + Vector3(0, 8, -HALF + 2.0))

func add_post(p: Vector3, solid := true) -> void:
	p.y = ter.h(p) if arena_depth(p) > 0.0 else 0.0
	var n := Batch.Prop.new()
	n.add(heap("post"), Transform3D(Basis(Vector3.UP, posts.size() * 1.3), p))
	_shadow(n, p, 2.0, 9.0, 0.6, Color(0.05, 0.42, 0.40), 7.0)
	_halo(n, p + Vector3.UP * 11.3, 5.0, K.TEAL)
	posts.append({"p": p, "r": 0.9 if solid else -5.0, "h": 11.0, "kind": "post", "node": n})

## Finishes a mesh with rounded shading.
func _smooth(st: SurfaceTool) -> ArrayMesh:
	st.index()
	st.generate_normals()
	return st.commit()

## The quarter pipe all the way round, with a drop-down door over the tunnel mouth.
func _rim() -> void:
	var main_st := SurfaceTool.new()
	var door_st := SurfaceTool.new()
	main_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	door_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := int(ter.size * 1.2)
	var cuts := 10
	for i in steps:
		var a0 := TAU * i / steps - PI / 2.0
		var a1 := TAU * (i + 1) / steps - PI / 2.0
		var o0 := Vector3(cos(a0), 0, sin(a0))
		var o1 := Vector3(cos(a1), 0, sin(a1))
		var e0: float = ter.edge(a0)
		var e1: float = ter.edge(a1)
		var is_door := o0.z < 0.0 and absf(o0.x * e0 + o1.x * e1) * 0.5 < HALF
		var st := door_st if is_door else main_st
		for j in cuts:
			var v0 := lip() * j / cuts
			var v1 := lip() * (j + 1) / cuts
			for q in [[o0, e0, v0, i], [o1, e1, v0, i + 1], [o1, e1, v1, i + 1], [o0, e0, v0, i], [o1, e1, v1, i + 1], [o0, e0, v1, i]]:
				st.set_uv(Vector2(q[3] * TAU * ter.size / steps, q[2]))
				st.add_vertex(lift(q[0] * (q[1] + q[2] + 0.001), ARENA))
		if i % 7 == 0 and not (o0.z < 0.0 and absf(o0.x) * e0 < 70.0):
			# skyline behind the ramp
			var tall := 14.0 + 26.0 * absf(sin(i * 1.7)) * absf(sin(i * 0.31))
			var wide := rng.randf_range(16, 30)
			var at := o0 * (e0 + vr + 26.0 + 16.0 * absf(sin(i * 2.3)))
			tall *= 1.35
			heap(["block_a", "block_b", "block_c", "block_b"][i % 4]).add(Transform3D(Basis(Vector3.UP, K.yaw_of(o0)).scaled_local(Vector3(wide, tall + vr, 18)), at), Color.WHITE, Color(fmod(i * 0.377, 1.0), 0, 0, 0))
			if i % 49 == 0:
				# a hoarding stands on the rim, facing in
				var foot := o0 * (e0 + vr + 5.0) + Vector3.UP * (vr - 3.0)
				heap("board").add(Transform3D(Basis(Vector3.UP, K.yaw_of(o0) + PI), foot), Color.WHITE, Color((i / 49 * 3 % 8 + 0.5) / 8.0, 0, 0, 0))
	var m: ShaderMaterial = look.mat("wall", {"lip": lip(), "low_c": col("wall", 0), "high_c": col("wall", 1)})
	K.put(self, _smooth(main_st), m)
	var dm2: ShaderMaterial = look.mat("wall", {"lip": lip(), "low_c": col("wall", 0), "high_c": col("wall", 1), "is_door": 1.0})
	door = Node3D.new()
	add_child(door)
	K.put(door, _smooth(door_st), dm2)
	# frame round the opening
	for s in [-1.0, 1.0]:
		K.put(self, K.box(3.0, vr + 4.0, vr + 6.0), K.glow(Color(spec.wall[0]).darkened(0.35)), GATE + Vector3((HALF + 2.0) * s, vr * 0.5, -vr * 0.5 - 6.0))
		heap("gate").add(Transform3D(Basis.from_scale(Vector3(s, (vr + 12.0) / 32.0, 1)), GATE + Vector3((HALF + 3.6) * s, -0.5, -vr)))
	heap("gatebeam").add(Transform3D(Basis(), GATE + Vector3(0, vr + 4.0, -vr)))

## Crisp meshes for the bowls and half-pipes: upright inside, lit lip, long slope outside.
func _parks() -> void:
	for i in ter.parks.size():
		var f: Dictionary = ter.parks[i]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var bowl: bool = f.kind == "bowl"
		var strips := []
		if bowl:
			var line: Array[Vector3] = []
			var n := int(f.r * 0.9) + 24
			for j in n + 1:
				var a := TAU * j / n
				line.append(f.c + Vector3(cos(a), 0, sin(a)) * f.r)
			strips.append(line)
		else:
			for sgn in [-1.0, 1.0]:
				var line2: Array[Vector3] = []
				for j in 57:
					line2.append(f.c + f.side * sgn * f.r + f.dir * lerpf(-f.half, f.half, j / 56.0))
				strips.append(line2)
		for line in strips:
			var u := 0.0
			for j in line.size() - 1:
				var a: Vector3 = line[j]
				var b: Vector3 = line[j + 1]
				var u2: float = u + a.distance_to(b)
				var pa := _park_cut(f, a)
				var pb := _park_cut(f, b)
				if maxf(pa[8].y, pb[8].y) < 0.6:
					u = u2
					continue # flat here: leave it to the ground
				for q in pa.size() - 1:
					for w in [[pa[q], u], [pb[q], u2], [pb[q + 1], u2], [pa[q], u], [pb[q + 1], u2], [pa[q + 1], u]]:
						st.set_uv(Vector2(w[1], w[0].w + 1.0))
						st.add_vertex(Vector3(w[0].x, w[0].y, w[0].z))
				u = u2
		var m: ShaderMaterial = look.mat("wall", {"lip": f.v * PI * 0.5 + 1.0, "zigzag": 0.0, "low_c": col("wall", 0), "high_c": col("wall", 1)})
		K.put(self, _smooth(st), m)

## One slice through a park wall, from the foot over the lip to the ground outside.
func _park_cut(f: Dictionary, at: Vector3) -> Array[Vector4]:
	ter.probe(f, at + (at - f.c).normalized() * 0.01)
	var o: Vector3 = ter.out
	var h: float = ter.tall
	var full: float = f.v * PI * 0.5
	var res: Array[Vector4] = []
	for j in 9:
		var t := PI * 0.5 * j / 8.0
		var p := at + o * h * sin(t) + Vector3.UP * (h * (1.0 - cos(t)) + 0.02)
		res.append(Vector4(p.x, p.y, p.z, full * j / 8.0 * (h / f.v)))
	for j in range(1, 7):
		var q = at + o * (h + f.skirt * j / 6.0)
		q.y = maxf(ter.h(q), 0.0) + 0.02
		res.append(Vector4(q.x, q.y, q.z, full * (h / f.v) * (1.0 - j / 6.0) * 0.9))
	return res

func _add_wall(p: Vector3, along: Vector3, count: int) -> void:
	var tall := rng.randf_range(4.5, 7.0)
	for i in count:
		var q := p + along * (i - (count - 1) * 0.5) * 4.4
		var h := tall * rng.randf_range(0.75, 1.0)
		var n := Batch.Prop.new()
		var turned := Basis(Vector3.UP, K.yaw_of(along) + PI / 2.0)
		n.add(heap("glass"), Transform3D(turned.scaled_local(Vector3(1, h, 1)), q + Vector3.UP * h * 0.5))
		n.add(heap("pool"), Transform3D(turned.scaled_local(Vector3(4.6, 1, 6.5)), q + Vector3.UP * 0.08), Color(0.42, 0.10, 0.20, 0.35))
		bricks.append({"p": q, "r": 2.2, "h": h, "kind": "brick", "node": n, "dead": false, "back": 0.0, "size": 5.0})

func _add_tower(p: Vector3) -> void:
	var n := Batch.Prop.new()
	n.add(heap("tower"), Transform3D(Basis(Vector3.UP, bricks.size() * 2.1), p), Color.WHITE, _luck())
	_shadow(n, p, 4.6, 12.0, 0.75, Color(0.30, 0.20, 0.34), 10.0)
	bricks.append({"p": p, "r": 2.9, "h": 13.0, "kind": "tower", "node": n, "dead": false, "back": 0.0, "size": 5.0})

func _free(p: Vector3, gap: float) -> bool:
	if p.distance_to(start) < 40.0 or p.distance_to(start + Vector3(75, 0, 0)) < 50.0 or p.distance_to(start + Vector3(150, 0, 0)) < 35.0:
		return false # keep the starting spot clear
	if absf(p.x) < 26.0 and p.z < GATE.z + 90.0:
		return false # and the tunnel mouth
	if ter.in_park(p, gap * 0.8) or not ter.is_flat(p, gap * 0.95):
		return false
	for list in [posts, rocks, bars, ramps, drums, bricks]:
		for o in list:
			if K.flat(o.p - p).length() < gap + o.get("size", 3.0):
				return false
	return true

func _spot(r0: float, r1: float, gap: float) -> Vector3:
	for i in 60:
		var a := rng.randf() * TAU
		# square root spreads things evenly over the area instead of bunching in the middle
		var p := Vector3(cos(a), 0, sin(a)) * sqrt(lerpf(r0 * r0, r1 * r1, rng.randf()))
		if _free(p, gap):
			return p
	return Vector3.INF

func _add_rock(p: Vector3, r: float) -> void:
	var h := r * rng.randf_range(1.2, 2.0)
	var turned := Basis(Vector3.UP, rng.randf() * TAU)
	rng.randf()
	var tip := Basis.from_euler(Vector3(deg_to_rad(rng.randf_range(-6, 6)), 0, deg_to_rad(rng.randf_range(-6, 6))) * 0.5)
	var n := Batch.Prop.new()
	n.add(heap(["rock_a", "rock_b", "rock_c"][rocks.size() % 3]), Transform3D((tip * turned).scaled_local(Vector3(r * 1.02, h, r * 1.02)), p + Vector3.DOWN * 0.1))
	_shadow(n, p, r * 1.25, h, 0.85)
	rocks.append({"p": p, "r": r, "h": h, "kind": "rock", "node": n, "size": r})

func _add_ramp(p: Vector3, f: Vector3, l := 15.0, w := 7.0, h := 3.8) -> void:
	var s := Vector3(-f.z, 0, f.x)
	var node := Batch.Prop.new()
	var turned := Basis(Vector3.UP, K.yaw_of(f))
	node.add(heap("ramp_l" if l > 20.0 else "ramp_s"), Transform3D(turned, p))
	node.add(heap("pool"), Transform3D(turned.scaled_local(Vector3(w * 1.7, 1, l * 1.35)), p + Vector3.UP * 0.05), Color(0, 0, 0, 0.7))
	node.add(heap("pool"), Transform3D(turned.scaled_local(Vector3(w * 2.6, 1, l * 1.7)), p + Vector3.UP * 0.07), Color(0.04, 0.24, 0.26, 0))
	ramps.append({"p": p, "f": f, "s": s, "l": l, "w": w, "h": h, "kind": "ramp", "node": node, "size": l * 0.9})

func _add_bar(p: Vector3, f: Vector3, w: float) -> void:
	var n := Batch.Prop.new()
	var turned := Basis(Vector3.UP, K.yaw_of(f))
	var c := maxi(int(w), 1)
	for i in c:
		n.add(heap("hurdle"), Transform3D(turned.scaled_local(Vector3(w / c, 1, 1)), p + turned.x * ((i + 0.5) * 2.0 * w / c - w)))
	n.add(heap("pool"), Transform3D(turned.scaled_local(Vector3(w * 1.25, 1, 2.6)), p + Vector3(0, 0.07, 0.8)), Color(0.10, 0.04, 0.0, 0.65))
	bars.append({"p": p, "f": f, "s": Vector3(-f.z, 0, f.x), "w": w, "h": 1.15, "kind": "bar", "node": n, "dead": false, "back": 0.0, "size": w})

func _add_drum(p: Vector3) -> void:
	var n := Batch.Prop.new()
	n.add(heap("drums"), Transform3D(Basis(Vector3.UP, drums.size() * 2.4), p + Vector3(0, 0, -0.4)))
	_shadow(n, p, 2.4, 2.0, 0.75, Color(0.34, 0.07, 0.03), 5.5)
	drums.append({"p": p, "r": 1.6, "h": 2.2, "kind": "drum", "node": n, "dead": false, "back": 0.0})

func add_gem(p: Vector3) -> void:
	var n := Batch.Prop.new()
	n.add(heap("crystal"), Transform3D(Basis(), p), Color.WHITE, _luck())
	_halo(n, p, 2.0, Color(0.25, 0.95, 0.88), 0.55)
	gems.append({"p": p, "kind": "gem", "node": n, "dead": false, "back": 0.0})

func _fill_ring() -> void:
	var sz: float = ter.size
	var many := pow(sz / 520.0, 2.0) # keeps the same spacing at any arena size
	# big jumps first, they need the most room
	for i in int(spec.stuff.ramps * many):
		var big := i % 4 == 0
		var p := _spot(sz * 0.1, sz * 0.9, 34 if big else 22)
		if p.is_finite():
			var tang := Vector3(-p.z, 0, p.x).normalized().rotated(Vector3.UP, rng.randf_range(-0.4, 0.4))
			var l := 27.0 if big else 15.0
			var h := 7.5 if big else 3.8
			_add_ramp(p, tang, l, 10.0 if big else 7.0, h)
			for j in 5 if big else 3:
				var k := j - (2 if big else 1)
				add_gem(p + tang * k * 11.0 + Vector3.UP * (h + 4.0 - absf(k) * 1.3))
	# posts: open ground, then along the ditch lips so you can swing in and out
	for i in int(spec.stuff.posts * many):
		var p := _spot(sz * 0.1, sz * 0.88, 20)
		if p.is_finite():
			add_post(p)
	# a post in the middle of every bowl, and crystals to chase round it
	for f in ter.parks:
		add_post(f.c)
		if f.kind == "bowl":
			for i in 12:
				add_gem(f.c + Vector3(cos(i * TAU / 12.0), 0, sin(i * TAU / 12.0)) * f.r * 0.72 + Vector3.UP * 1.5)
		else:
			add_post(f.c + f.dir * f.half * 0.9)
			add_post(f.c - f.dir * f.half * 0.9)
			for i in 9:
				add_gem(f.c + f.dir * (i - 4) * 14.0 + Vector3.UP * 1.5)
	for w in ter.waves:
		for i in 5:
			var q0: Vector3 = w.c + w.dir * w.half * 0.4 * (i - 2)
			add_gem(q0 + Vector3.UP * (ter.h(q0) + 4.5))
	for b in ter.boxes:
		for i in 4:
			add_gem(b.c + Vector3(4.0 * cos(i * PI / 2), b.h + 5.0, 4.0 * sin(i * PI / 2)))
	for i in 14 if spec.ditch else 0:
		var a := TAU * i / 14.0 + 0.2
		var side := 25.0 if i % 2 else -25.0
		var q: Vector3 = Vector3(cos(a), 0, sin(a)) * (ter.ditch_r(a) + side)
		if (not spec.river or absf(q.x - ter.river_x(q.z)) > 40.0) and not ter.in_park(q):
			add_post(q)
	for i in int(spec.stuff.rocks * many):
		var p2 := _spot(20, sz * 0.92, 15)
		# leave a wide clear racing line round the outside: nothing there you can't smash or jump
		if p2.is_finite() and absf(K.flat(p2).length() - sz * 0.83) > 26.0:
			_add_rock(p2, rng.randf_range(3.0, 7.0))
	# breakable walls and scrap towers: places to drag a raider into
	for i in int(spec.stuff.walls * many):
		var p6 := _spot(sz * 0.1, sz * 0.93, 24)
		if p6.is_finite():
			_add_wall(p6, Vector3(1, 0, 0).rotated(Vector3.UP, rng.randf() * TAU), rng.randi_range(3, 7))
	for i in int(spec.stuff.towers * many):
		var p7 := _spot(sz * 0.1, sz * 0.93, 16)
		if p7.is_finite():
			_add_tower(p7)
	for i in int(spec.stuff.bars * many):
		var p3 := _spot(sz * 0.1, sz * 0.9, 15)
		if p3.is_finite():
			_add_bar(p3, Vector3(-p3.z, 0, p3.x).normalized(), rng.randf_range(6, 11))
	for i in int(spec.stuff.drums * many):
		var p4 := _spot(25, sz * 0.9, 12)
		if p4.is_finite():
			_add_drum(p4)
	for i in int(40 * many):
		var p5 := _spot(20, sz * 0.9, 4)
		if p5.is_finite():
			add_gem(p5 + Vector3.UP * 1.5)
	for i in 150 if spec.ditch else 0:
		var a3 := TAU * i / 150.0
		var q4: Vector3 = Vector3(cos(a3), 0, sin(a3)) * ter.ditch_r(a3)
		if ter.h(q4) < -1.0:
			ditch_dots.append(q4)
	for i in 44 if spec.river else 0:
		var z2 := lerpf(-0.48, 0.48, i / 43.0) * sz
		ditch_dots.append(Vector3(ter.river_x(z2), 0, z2))
	# crystal trails along the ditch floors
	for i in 90 if spec.ditch else 0:
		if i % 9 < 5:
			var a2 := TAU * i / 90.0
			var q2: Vector3 = Vector3(cos(a2), 0, sin(a2)) * ter.ditch_r(a2)
			add_gem(q2 + Vector3.UP * (ter.h(q2) + 1.5))
	for i in 14 if spec.river else 0:
		var z := lerpf(-0.42, 0.42, i / 13.0) * sz
		var q3 := Vector3(ter.river_x(z), 0, z)
		add_gem(q3 + Vector3.UP * (ter.h(q3) + 1.5))

func _fill_dash() -> void:
	for i in PATH.size() - 1:
		var a: Vector3 = PATH[i]
		var b: Vector3 = PATH[i + 1]
		var dir := (b - a).normalized()
		var s := Vector3(-dir.z, 0, dir.x)
		var ln := a.distance_to(b)
		if i > 0:
			var prev := (a - (PATH[i - 1] as Vector3)).normalized()
			# the post sits right on the inside corner, so a swing carries you round the bend
			add_post(a + dir * HALF - prev * HALF, false)
		var d := 110.0 if i == 0 else 62.0
		var k := 0
		while d < ln - 48.0:
			var lane := rng.randf_range(-9, 9)
			match (k + i) % 3:
				0: _add_bar(a + dir * d + s * lane, dir, 8.0)
				1: _add_drum(a + dir * d + s * lane)
				2: _add_bar(a + dir * d, dir, HALF - 1.0)
			for j in 3:
				add_gem(a + dir * (d + 14.0 + j * 7.0) - s * lane * 0.6 + Vector3.UP * 1.5)
			d += 52.0
			k += 1
