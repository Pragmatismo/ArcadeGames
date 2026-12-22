extends Node3D
## The battle zone (a rough ring) plus the tunnel dash that leads out of it.
## Collision is simple maths rather than physics bodies, so driving stays predictable.

const K = preload("kit.gd")
const T = preload("tuning.gd")
const HALF := 18.0 # half the width of the tunnel road
const CELL := 45.0
const Terrain = preload("terrain.gd")

## Where something is. Everything drives about on a flat map; the area says how to bend it.
## ARENA includes the ramp round the edge. PARK + n is the wall of the nth bowl or half-pipe.
enum {ARENA, TUNNEL, PARK}

var ter # terrain.gd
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
var _brick := K.mat(Color("8c3b62"), 0.0, 0.8)
var _brick_top := K.glow(Color("c65a86"))
var _brick_line := K.glow(K.ORANGE)
var _wall_mat: ShaderMaterial
var _ridge := K.glow(K.TEAL)
var _skyline := K.mat(Color("2a1140"), 0.35, 1.0)

func arena_r(a: float) -> float:
	return ter.edge(a)

func build(zone: int, terrain) -> void:
	ter = terrain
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
	_paint()
	_ground()
	_walls()
	_parks()
	_fill_ring()
	_fill_dash()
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
	K.put(n, K.cyl(0.9, 1.2, 0.6, 10), K.mat(Color("2a1c2c"), 0.0, 0.4, 0.4), Vector3(0, 0.3, 0))
	K.put(n, K.ball(0.45), K.glow(Color("ff2a2a")), Vector3(0, 0.75, 0))
	for i in 4:
		K.put(n, K.box(0.2, 0.9, 0.2), K.glow(K.ORANGE), Vector3(0.95, 0.5, 0).rotated(Vector3.UP, i * PI / 2.0))
	var o := {"p": p, "r": 1.3, "h": 1.9, "kind": "drum", "node": n, "dead": false, "back": 0.0, "mine": true, "life": 16.0}
	drums.append(o)
	var c := _cell(p)
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			var k: Vector2i = c + Vector2i(x, y)
			if not cells.has(k):
				cells[k] = []
			cells[k].append(o)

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
	for list in [bars, drums, gems, bricks]:
		for o in list:
			if o.dead:
				o.back -= dt
				if o.back <= 0.0:
					o.dead = false
					o.node.visible = true
	for g in gems:
		g.node.rotation.y = t * 2.5
	if beacon:
		beacon.visible = gate_open and beam_on
		beacon.scale.x = 1.0 + 0.25 * sin(t * 6.0)
	if gate_open and door.position.y > -vr - 6.0:
		door.position.y -= dt * 40.0

func open_gate() -> void:
	gate_open = true

# ---------------------------------------------------------------- building

func _paint() -> void:
	_skyline = K.mat(Color(spec.wall[0]), 0.35, 1.0)
	_ridge = K.glow(Color(spec.zig))

func col(k: String, i: int) -> Vector3:
	var c := Color(spec[k][i] if spec[k] is Array else spec[k])
	return Vector3(c.r, c.g, c.b)

func _ground() -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded;
varying vec3 wp;
uniform float ring_r=400.0;
uniform float zigs=34.0;
uniform float ditch=5.0;
uniform float lip=1.6;
uniform vec3 low_c=vec3(0.075,0.035,0.15);
uniform vec3 high_c=vec3(0.24,0.09,0.27);
uniform vec3 grid_c=vec3(0.95,0.18,0.62);
uniform vec3 zig_c=vec3(0.16,0.85,0.8);
float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 p){ vec2 i=floor(p); vec2 f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y); }
float line(float x, float w){ float d=abs(fract(x-0.5)-0.5); float a=fwidth(x);
	return (1.0-smoothstep(w,w+a*1.5,d))*clamp(w*4.0/max(a,0.0001),0.0,1.0); }
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec2 p=wp.xz;
	float n=noise(p*0.035)*0.6+noise(p*0.16)*0.4;
	vec3 c=mix(low_c,high_c,n);
	float speck=step(0.93,hash(floor(p*0.9)));
	c=mix(c,high_c*1.75,speck*0.45);
	float g=max(line(p.x/20.0,0.012),line(p.y/20.0,0.012));
	c=mix(c,grid_c,g*0.55);
	float r=length(p); float a=atan(p.y,p.x);
	float z=abs(fract(a*zigs)-0.5)*14.0;
	float ring=smoothstep(1.5,0.9,abs(r-ring_r-z+3.5));
	c=mix(c,zig_c,ring*0.75);
	// slopes catch the sunset, ditch floors are wet, lips and banks glow at the top
	vec3 nn=normalize(cross(dFdx(wp),dFdy(wp))); nn*=sign(nn.y);
	float tilt=1.0-nn.y;
	float lit=dot(nn,normalize(vec3(0.25,0.35,-0.9)));
	float slope=smoothstep(0.004,0.05,tilt);
	c=mix(c,mix(vec3(0.16,0.07,0.33),vec3(0.98,0.36,0.5),clamp(lit*0.75+0.1,0.0,1.0)),slope*0.6);
	float rib=line((wp.y)/1.6,0.03);
	c=mix(c,vec3(0.5,0.35,0.95),rib*slope*0.55);
	float wet=smoothstep(-ditch*0.8,-ditch*0.97,wp.y);
	float flow=noise(p*vec2(0.22,0.22)+vec2(TIME*0.7,TIME*0.5));
	c=mix(c,mix(vec3(0.03,0.2,0.32),vec3(0.12,0.62,0.68),flow),wet*0.85);
	float crest=smoothstep(lip-0.45,lip-0.2,wp.y)*(1.0-smoothstep(lip+0.05,lip+0.3,wp.y));
	c=mix(c,vec3(1.0,0.78,0.25),crest*0.85);
	ALBEDO=c;
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("ring_r", ter.size * 0.86)
	m.set_shader_parameter("zigs", roundf(ter.size * 0.86 / 12.0))
	m.set_shader_parameter("ditch", maxf(ter.depth, 0.5))
	m.set_shader_parameter("lip", ter.lip)
	m.set_shader_parameter("low_c", col("ground", 0))
	m.set_shader_parameter("high_c", col("ground", 1))
	m.set_shader_parameter("grid_c", col("grid", 0))
	m.set_shader_parameter("zig_c", col("zig", 0))
	if ter.arrays.is_empty():
		ter.make_arrays()
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ter.arrays)
	K.put(self, am, m)
	for r in rects:
		var pm := PlaneMesh.new()
		pm.size = r.size
		var c := r.get_center()
		K.put(self, pm, m, Vector3(c.x, -0.06, c.y))

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, lo: float, hi: float) -> void:
	var u := Vector3.UP
	for p in [a + u * lo, b + u * lo, b + u * hi, a + u * lo, b + u * hi, a + u * hi]:
		st.add_vertex(p)

func _walls() -> void:
	var dark := SurfaceTool.new()
	var neon := SurfaceTool.new()
	dark.begin(Mesh.PRIMITIVE_TRIANGLES)
	neon.begin(Mesh.PRIMITIVE_TRIANGLES)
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
	var k := 0
	for s in segs:
		var top := 9.0 + 3.0 * sin(k * 1.7) + 2.0 * sin(k * 0.6)
		_quad(dark, s[0], s[1], -2.0, top)
		# a neon zigzag along every wall
		var y0 := 2.2 if k % 2 == 0 else 4.0
		var y1 := 4.0 if k % 2 == 0 else 2.2
		var a2: Vector3 = s[0] + s[2]
		var b2: Vector3 = s[1] + s[2]
		var w := Vector3.UP * 0.35
		for p in [a2 + Vector3.UP * y0, b2 + Vector3.UP * y1, b2 + Vector3.UP * y1 + w,
				a2 + Vector3.UP * y0, b2 + Vector3.UP * y1 + w, a2 + Vector3.UP * y0 + w]:
			neon.add_vertex(p)
		k += 1
	var dm := K.glow(Color("2a1140"))
	K.put(self, dark.commit(), dm)
	var nm := K.glow(K.PINK * 1.3)
	K.put(self, neon.commit(), nm)
	_rim()
	beacon = K.put(self, K.cyl(7, 14, 420, 12), K.glow(Color(0.2, 0.9, 0.85, 0.22), true), Vector3(GATE.x, 210, GATE.z - vr - 10))
	beacon.visible = false
	# arches over the dash
	var am := K.glow(K.TEAL)
	var am2 := K.glow(K.PINK)
	for i in PATH.size() - 1:
		var a3: Vector3 = PATH[i]
		var b3: Vector3 = PATH[i + 1]
		var dir := (b3 - a3).normalized()
		var yaw := K.yaw_of(dir)
		var d := 60.0 if i == 0 else 40.0
		while d < a3.distance_to(b3) - 25.0:
			var arch := Node3D.new()
			arch.position = a3 + dir * d
			arch.rotation.y = yaw
			add_child(arch)
			var m2 := am if int(d / 40.0) % 2 == 0 else am2
			K.put(arch, K.box(0.7, 13, 0.7), m2, Vector3(-HALF + 0.6, 6.5, 0))
			K.put(arch, K.box(0.7, 13, 0.7), m2, Vector3(HALF - 0.6, 6.5, 0))
			K.put(arch, K.box(HALF * 2.0, 0.7, 0.7), m2, Vector3(0, 13, 0))
			d += 40.0
		# corner arrows on the outside wall
		if i < PATH.size() - 2:
			var nxt: Vector3 = (PATH[i + 2] - b3).normalized()
			for j in 3:
				var arrow := Node3D.new()
				arrow.position = b3 + dir * (HALF - 0.6) + nxt * (-9.0 + j * 9.0) + Vector3.UP * 6.0
				arrow.rotation.y = yaw
				add_child(arrow)
				var sgn := signf(nxt.dot(K.right(yaw)))
				K.put(arrow, K.box(5.5, 1.1, 0.3), K.glow(K.GOLD), Vector3(0, 1.6, 0), Vector3(0, 0, -40.0 * sgn))
				K.put(arrow, K.box(5.5, 1.1, 0.3), K.glow(K.GOLD), Vector3(0, -1.6, 0), Vector3(0, 0, 40.0 * sgn))
	# finish
	var e2: Vector3 = PATH[PATH.size() - 1]
	K.put(self, K.box(HALF * 2.0, 16, 0.5), K.glow(Color(0.5, 1, 0.95)), e2 + Vector3(0, 8, -HALF + 2.0))

func add_post(p: Vector3, solid := true) -> void:
	p.y = ter.h(p) if arena_depth(p) > 0.0 else 0.0
	var n := Node3D.new()
	n.position = p
	add_child(n)
	K.put(n, K.cyl(0.5, 0.9, 11, 10), K.mat(Color("5b4a78"), 0.0, 0.4, 0.5), Vector3(0, 5.5, 0))
	K.put(n, K.cyl(0.75, 0.75, 0.7, 12), K.glow(K.TEAL), Vector3(0, 3.0, 0))
	K.put(n, K.ball(1.1), K.glow(K.TEAL), Vector3(0, 11.4, 0))
	posts.append({"p": p, "r": 0.9 if solid else -5.0, "h": 11.0, "kind": "post", "node": n})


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
			var b := K.put(self, K.box(rng.randf_range(16, 30), tall + vr, 18), _skyline, o0 * (e0 + vr + 26.0 + 16.0 * absf(sin(i * 2.3))) + Vector3.UP * (tall + vr) * 0.5 * 0.9)
			b.rotation.y = K.yaw_of(o0)
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float lip=31.0;
uniform float is_door=0.0;
uniform vec3 low_c=vec3(0.17,0.06,0.30);
uniform vec3 high_c=vec3(0.62,0.16,0.50);
uniform vec3 grid_c=vec3(0.95,0.2,0.62);
uniform vec3 zig_c=vec3(0.2,0.92,0.85);
uniform float zigzag=1.0;
float line(float x, float w){ float d=abs(fract(x-0.5)-0.5); float a=fwidth(x);
	return (1.0-smoothstep(w,w+a*1.5,d))*clamp(w*4.0/max(a,0.0001),0.0,1.0); }
void fragment(){
	float v=UV.y/lip;
	vec3 c=mix(low_c,high_c,clamp(v,0.0,1.0));
	c=mix(c,vec3(0.45,0.32,0.95),line(UV.y/6.0,0.025)*0.7);
	c=mix(c,grid_c,line(UV.x/20.0,0.012)*0.6);
	float z=abs(fract(UV.x/26.0)-0.5)*2.0;
	float band=abs(UV.y-lip*0.62-z*5.0);
	c=mix(c,zig_c,(1.0-smoothstep(0.35,0.6,band))*zigzag);
	c=mix(c,vec3(1.0,0.8,0.28),smoothstep(lip-1.3,lip-1.1,UV.y));
	if(is_door>0.5){ float k=step(0.5,fract((UV.x+UV.y)/7.0)); c=mix(vec3(0.16,0.07,0.24),vec3(1.0,0.76,0.2),k*0.85); }
	ALBEDO=c;
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("lip", lip())
	m.set_shader_parameter("low_c", col("wall", 0))
	m.set_shader_parameter("high_c", col("wall", 1))
	m.set_shader_parameter("grid_c", col("grid", 0))
	m.set_shader_parameter("zig_c", col("zig", 0))
	_wall_mat = m
	K.put(self, main_st.commit(), m)
	var dm2 := m.duplicate()
	dm2.set_shader_parameter("is_door", 1.0)
	door = Node3D.new()
	add_child(door)
	K.put(door, door_st.commit(), dm2)
	# frame round the opening
	for s in [-1.0, 1.0]:
		K.put(self, K.box(3.0, vr + 4.0, vr + 6.0), K.glow(Color("2a1140")), GATE + Vector3((HALF + 2.0) * s, vr * 0.5, -vr * 0.5 - 6.0))
		K.put(self, K.box(1.0, vr + 6.0, 1.0), K.glow(K.TEAL), GATE + Vector3((HALF + 0.4) * s, vr * 0.5, -vr))
	K.put(self, K.box(HALF * 2.0 + 6.0, 1.6, 1.6), K.glow(K.TEAL), GATE + Vector3(0, vr + 3.0, -vr))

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
		var m := _wall_mat.duplicate()
		m.set_shader_parameter("lip", f.v * PI * 0.5 + 1.0)
		m.set_shader_parameter("zigzag", 0.0)
		K.put(self, st.commit(), m)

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
		var n := Node3D.new()
		n.position = q
		n.rotation.y = K.yaw_of(along) + PI / 2.0
		add_child(n)
		var h := tall * rng.randf_range(0.75, 1.0)
		K.put(n, K.box(4.3, h, 1.5), _brick, Vector3(0, h * 0.5, 0))
		K.put(n, K.box(4.4, 0.4, 1.6), _brick_top, Vector3(0, h, 0))
		K.put(n, K.box(4.32, 0.35, 1.56), _brick_line, Vector3(0, h * 0.5, 0))
		bricks.append({"p": q, "r": 2.2, "h": h, "kind": "brick", "node": n, "dead": false, "back": 0.0, "size": 5.0})

func _add_tower(p: Vector3) -> void:
	var n := Node3D.new()
	n.position = p
	add_child(n)
	var y := 0.0
	var i := 0
	while y < 13.0:
		var w := 5.2 - i * 0.55
		K.put(n, K.box(w, 2.5, w), _brick if i % 2 else _skyline, Vector3(0, y + 1.25, 0), Vector3(0, i * 17, 0))
		K.put(n, K.box(w + 0.15, 0.25, w + 0.15), _brick_line, Vector3(0, y + 2.4, 0), Vector3(0, i * 17, 0))
		y += 2.6
		i += 1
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
	var n := Node3D.new()
	n.position = p
	n.rotation.y = rng.randf() * TAU
	add_child(n)
	var c := Color("4a2a63").lerp(Color("7a3a5e"), rng.randf())
	K.put(n, K.cyl(r * 0.55, r * 1.05, h, 6), K.mat(c), Vector3(0, h * 0.5, 0), Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6)))
	K.put(n, K.cyl(r * 1.12, r * 1.12, 0.25, 6), K.glow(K.PINK), Vector3(0, 0.12, 0))
	rocks.append({"p": p, "r": r, "h": h, "kind": "rock", "node": n, "size": r})

func _add_ramp(p: Vector3, f: Vector3, l := 15.0, w := 7.0, h := 3.8) -> void:
	var s := Vector3(-f.z, 0, f.x)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := -f * l
	var b := Vector3.UP * h
	var c := f * l
	for t in [[a - s * w, a + s * w, b + s * w], [a - s * w, b + s * w, b - s * w],
			[b - s * w, b + s * w, c + s * w], [b - s * w, c + s * w, c - s * w],
			[a - s * w, b - s * w, c - s * w], [a + s * w, c + s * w, b + s * w]]:
		for q in t:
			st.add_vertex(q)
	var node := Node3D.new()
	node.position = p
	add_child(node)
	K.put(node, st.commit(), K.glow(Color("5a2a86")))
	var yaw := K.yaw_of(f)
	var tilt := rad_to_deg(atan2(h, l))
	# lit edges, so the sides don't read as one flat blob
	for e2 in [-1.0, 1.0]:
		for g2 in [-1.0, 1.0]:
			var rail := K.put(node, K.box(0.35, 0.35, sqrt(l * l + h * h)), K.glow(K.TEAL), s * e2 * w + f * g2 * l * 0.5 + Vector3.UP * h * 0.5)
			rail.rotation = Vector3(deg_to_rad(-tilt * g2), yaw, 0)
	K.put(node, K.box(w * 2.0, 0.35, 0.35), K.glow(K.TEAL), Vector3.UP * h, Vector3(0, rad_to_deg(yaw), 0))
	for sgn in [-1.0, 1.0]:
		for i in 3:
			var q2: Vector3 = f * sgn * (l * (0.25 + i * 0.25)) + Vector3.UP * (h * (0.75 - i * 0.25) + 0.12)
			for e in [-1.0, 1.0]:
				var mi := K.put(node, K.box(w * 0.75, 0.1, 0.9), K.glow(K.GOLD), q2 + s * e * w * 0.33)
				mi.rotation = Vector3(deg_to_rad(-tilt * sgn), yaw, 0)
				mi.rotate_object_local(Vector3.UP, 0.5 * e * sgn)
	ramps.append({"p": p, "f": f, "s": s, "l": l, "w": w, "h": h, "kind": "ramp", "node": node, "size": l * 0.9})

func _add_bar(p: Vector3, f: Vector3, w: float) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = K.yaw_of(f)
	add_child(n)
	K.put(n, K.box(w * 2.0, 0.9, 0.7), K.mat(Color("2b1a3a")), Vector3(0, 0.5, 0))
	var c := int(w)
	for i in c:
		K.put(n, K.box(0.9, 0.5, 0.75), K.glow(K.ORANGE), Vector3(-w + 1.0 + i * 2.0, 0.65, 0), Vector3(0, 0, 25))
	bars.append({"p": p, "f": f, "s": Vector3(-f.z, 0, f.x), "w": w, "h": 1.15, "kind": "bar", "node": n, "dead": false, "back": 0.0, "size": w})

func _add_drum(p: Vector3) -> void:
	var n := Node3D.new()
	n.position = p
	add_child(n)
	for o in [Vector3(-0.8, 0, 0), Vector3(0.8, 0, 0.2), Vector3(0, 0, 1.2)]:
		K.put(n, K.cyl(0.7, 0.7, 2.0, 10), K.mat(Color("d1263f"), 0.5), o + Vector3.UP)
		K.put(n, K.cyl(0.73, 0.73, 0.35, 10), K.glow(K.GOLD), o + Vector3.UP * 1.2)
	drums.append({"p": p, "r": 1.6, "h": 2.2, "kind": "drum", "node": n, "dead": false, "back": 0.0})

func add_gem(p: Vector3) -> void:
	var n := Node3D.new()
	n.position = p
	add_child(n)
	K.put(n, K.cyl(0.0, 0.7, 1.1, 5), K.glow(Color("8dfff2")), Vector3(0, 0.55, 0))
	K.put(n, K.cyl(0.7, 0.0, 1.1, 5), K.glow(K.TEAL), Vector3(0, -0.55, 0))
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
