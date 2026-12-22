extends MultiMeshInstance3D
## The burning trail left by Luke's jets.

const T = preload("tuning.gd")
const K = preload("kit.gd")
const MAX := 90
const TONGUES := 5
var g
var list: Array[Dictionary] = []
var turn := 0

func setup(game) -> void:
	g = game
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = K.cyl(0.0, 0.7, 2.0, 7)
	mm.instance_count = MAX * TONGUES
	mm.visible_instance_count = 0
	multimesh = mm
	var m := K.glow(Color.WHITE)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	material_override = m
	layers = 8
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-3000, -100, -3000), Vector3(6000, 600, 6000))

func clear() -> void:
	list.clear()

func drop(p: Vector3, area: int, yaw: float) -> void:
	if list.size() >= MAX:
		list.pop_front()
	list.append({"p": p, "area": area, "t": T.v.flame_time, "x": g.world.place(p, area, yaw), "s": randf() * 9.0})

func tick(dt: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		list[i].t -= dt
		if list[i].t <= 0.0:
			list.remove_at(i)
	turn += 1
	var reach: float = T.v.flame_width
	var n := 0
	for r in g.raiders:
		n += 1
		if (turn + n) % 3 != 0 or r.dead or r.state in ["burning", "held"] or r.pos.y > 4.0:
			continue
		for f in list:
			var dx: float = r.pos.x - f.p.x
			var dz: float = r.pos.z - f.p.z
			if dx * dx + dz * dz < reach * reach and r.area == f.area:
				r.add_heat(T.v.flame_burn * dt * 3.0, "ROASTED!")
				break
	if turn % 6 == 0:
		for o in g.world.drums:
			if o.dead:
				continue
			for f in list:
				if f.area < 2 and f.p.distance_squared_to(o.p) < 16.0:
					g.boom_drum(o, false)
					break

func draw() -> void:
	var mm := multimesh
	mm.visible_instance_count = list.size() * TONGUES
	var i := 0
	for f in list:
		var k: float = clampf(f.t / maxf(T.v.flame_time, 0.1), 0.0, 1.0)
		for j in TONGUES:
			var flick := sin(g.time * (17.0 + j * 3.0) + f.s * 3.0 + j * 2.1)
			var h := (0.25 + 1.0 * k) * (0.8 + 0.4 * flick) * (1.25 if j % 2 else 0.8)
			var w = (0.35 + 0.35 * k) * T.v.flame_width / 4.0
			var x = (j - 2) * 0.85 * T.v.flame_width / 4.0
			var at := Transform3D(Basis.from_euler(Vector3(0.25 * flick, 0, 0.12 * (j - 2))).scaled_local(Vector3(w, h, w)), Vector3(x, h * 0.95, 1.3 * sin(f.s * 5.0 + j * 1.9)))
			mm.set_instance_transform(i, f.x * at)
			# young flames are gold, dying ones go deep red
			var c := Color("ff3b1f").lerp(Color("ffb028"), clampf(k * 1.2 - 0.15 * j, 0.0, 1.0))
			c.a = 0.35 + 0.5 * k
			mm.set_instance_color(i, c)
			i += 1
