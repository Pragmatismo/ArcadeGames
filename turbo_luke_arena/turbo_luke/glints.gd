extends Node3D
## Soft shadows under everything that moves, light from jets on the ground, and a glow round every lamp.
## Two draw calls in all, refreshed once a frame.

const T = preload("tuning.gd")
const MAX := 110
var g
var pools: MultiMesh
var halos: MultiMesh
var np := 0
var nh := 0

func setup(game) -> void:
	g = game
	var q := PlaneMesh.new()
	q.size = Vector2(2, 2)
	pools = _many(q, g.look.mat("blob"), -2.0)
	var f := QuadMesh.new()
	halos = _many(f, g.look.mat("halo"), 3.0)

func _many(mesh: Mesh, m: Material, order: float) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = MAX
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.layers = 8
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-3000, -200, -3000), Vector3(6000, 1200, 6000))
	mi.sorting_offset = order
	add_child(mi)
	return mm

## light is added, dark (0 to 1) is taken away. x says how the ground lies; size is half across and half along.
func pool(x: Transform3D, size: Vector2, light: Color, dark: float) -> void:
	if np >= MAX:
		return
	pools.set_instance_transform(np, Transform3D(x.basis.scaled_local(Vector3(size.x, 1, size.y)), x.origin + x.basis.y * 0.12))
	pools.set_instance_color(np, Color(light.r, light.g, light.b, dark))
	np += 1

## How a flat patch of this size would rest on the bumps at p: tipped to the average slope and never sunk in.
func lie(p: Vector3, yaw: float, across: float, along: float) -> Transform3D:
	var w = g.world
	var f := Vector3(-sin(yaw), 0, -cos(yaw)) * along
	var s := Vector3(-f.z, 0, f.x) / along * across
	var a: float = w.ground(p + f)
	var b: float = w.ground(p - f)
	var c: float = w.ground(p + s)
	var d: float = w.ground(p - s)
	var mid: float = maxf(w.ground(p), maxf((a + b) * 0.5, (c + d) * 0.5))
	var ahead := (f * 2.0 + Vector3.UP * (a - b)).normalized()
	var up := (s * 2.0 + Vector3.UP * (c - d)).cross(ahead).normalized()
	return Transform3D(Basis(ahead.cross(up), up, -ahead), Vector3(p.x, mid, p.z))

func halo(p: Vector3, size: float, c: Color, strength := 1.0) -> void:
	if nh >= MAX:
		return
	halos.set_instance_transform(nh, Transform3D(Basis.from_scale(Vector3.ONE * size), p))
	halos.set_instance_color(nh, Color(c.r, c.g, c.b, strength))
	nh += 1

## A vehicle's shadow: tight and dark on the ground, wide and faint high above it.
func shade(o, wide: float, along: float) -> void:
	var w = g.world
	var floor_p := Vector3(o.pos.x, w.ground(o.pos, o.area), o.pos.z)
	var up: float = maxf(o.pos.y - floor_p.y, 0.0)
	var k := 1.0 / (1.0 + up * 0.10)
	pool(w.place(floor_p, o.area, o.yaw), Vector2(wide, along) * (1.0 + up * 0.05), Color.BLACK, 0.78 * k)

func draw() -> void:
	np = 0
	nh = 0
	if g.world:
		g.player.glow(self)
		for r in g.raiders:
			if is_instance_valid(r) and not r.dead:
				r.glow(self)
		for r in g.rockets:
			halo(r.pos - r.vel.normalized() * 1.6, 2.2 if r.small else 3.4, Color("35e6d5") if r.deflected else Color("ff5a3c"), 0.9)
	pools.visible_instance_count = np
	halos.visible_instance_count = nh
