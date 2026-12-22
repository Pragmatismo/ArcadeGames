extends RefCounted
## Small helpers for building grey-box meshes and materials in code.

const TEAL := Color("35e6d5")
const PINK := Color("ff2f8a")
const GOLD := Color("ffc93c")
const VIOLET := Color("8a4dff")
const ORANGE := Color("ff7a1f")

static func mat(c: Color, emit := 0.0, rough := 0.6, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m

static func glow(c: Color, add := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if add:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m

static func put(parent: Node3D, mesh: Mesh, m: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi

static func box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

static func cyl(top: float, bottom: float, h: float, sides := 14) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return c

static func ball(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 14
	s.rings = 8
	return s

static func fwd(yaw: float) -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))

static func right(yaw: float) -> Vector3:
	return Vector3(cos(yaw), 0, -sin(yaw))

static func yaw_of(d: Vector3) -> float:
	return atan2(-d.x, -d.z)

static func flat(p: Vector3) -> Vector3:
	return Vector3(p.x, 0, p.z)
