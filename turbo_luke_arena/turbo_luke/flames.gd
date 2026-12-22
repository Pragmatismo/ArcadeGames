extends MultiMeshInstance3D
## The burning trail left by Luke's jets. Each patch is laid down once and burns by itself in the shader.

const T = preload("tuning.gd")
const K = preload("kit.gd")
const MAX := 90
const TONGUES := 5 # a glow on the ground, then four licks of flame
var g
var list: Array[Dictionary] = []
var turn := 0
var at := 0
var clock := 0.0
var fire: ShaderMaterial
var foe := false # laid by the other side: burns Luke, leaves them alone
var last := 2.2 # how long each patch burns

func setup(game) -> void:
	g = game
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = MAX * TONGUES
	multimesh = mm
	for i in mm.instance_count:
		mm.set_instance_color(i, Color((i % TONGUES) / 10.0, 0, 0))
	fire = g.look.mat("flame")
	material_override = fire
	layers = 8
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-3000, -100, -3000), Vector3(6000, 600, 6000))
	clear()

func clear() -> void:
	list.clear()
	for i in multimesh.instance_count:
		multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, Vector3.UP, Vector3(-99, 0.01, 0)), Vector3.ZERO))

func drop(p: Vector3, area: int, yaw: float) -> void:
	if list.size() >= MAX:
		list.pop_front()
	var time: float = last if foe else T.v.flame_time
	list.append({"p": p, "area": area, "t": time})
	if g.flames == self or g.oil == self:
		g.deck.log_it("oil" if foe else "flame", [p, area, yaw])
	var x: Transform3D = g.world.place(p, area, yaw)
	var seed_ := randf()
	for j in TONGUES:
		multimesh.set_instance_transform(at * TONGUES + j, Transform3D(Basis(x.basis.x, x.basis.y, Vector3(clock, time, seed_)), x.origin))
	at = (at + 1) % MAX

func tick(dt: float) -> void:
	clock += dt
	for i in range(list.size() - 1, -1, -1):
		list[i].t -= dt
		if list[i].t <= 0.0:
			list.remove_at(i)
	turn += 1
	if foe:
		_scorch(dt)
		return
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

func _scorch(dt: float) -> void:
	var p = g.player
	if g.state != "play" or p.pos.y > 2.6 + g.world.ground(p.pos, p.area):
		return # jumped it
	for f in list:
		if f.area == p.area and Vector2(p.pos.x - f.p.x, p.pos.z - f.p.z).length() < T.v.flame_width * 0.75:
			p.hurt(T.v.oil_burn * dt)
			if randf() < dt * 20.0:
				g.fx.burst(p.spot() + Vector3.UP, 3, K.PINK, 12)
			break

func draw() -> void:
	fire.set_shader_parameter("clock", clock)
	fire.set_shader_parameter("width", T.v.flame_width)
