extends MeshInstance3D
## The scarf ribbon. Loose cloth most of the time; snaps into shape for each move.

const K = preload("kit.gd")
const N := 16
var pts: PackedVector3Array = []
var old: PackedVector3Array = []
var im := ImmediateMesh.new()

func _ready() -> void:
	mesh = im
	material_override = K.glow(K.TEAL)
	top_level = true
	layers = 8
	custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 1000, 10000))

func snap_to(p: Vector3) -> void:
	pts.clear()
	for i in N:
		pts.append(p)
	old = pts.duplicate()

## mode: "loose", "grab" (tip on a target), "swipe" (tip sweeps an arc), "stamp" (whips the ground)
func tick(dt: float, anchor: Vector3, length: float, vel: Vector3, mode: String, tip: Vector3, t: float) -> void:
	if pts.is_empty():
		snap_to(anchor)
	var seg := length / (N - 1)
	if mode == "loose":
		for i in range(1, N):
			var p := pts[i]
			var wind := -vel * 0.9 + Vector3.UP * (14.0 + 5.0 * sin(t * 17.0 - i * 0.8)) + vel.cross(Vector3.UP).normalized() * (9.0 + 9.0 * sin(t * 5.0 - i * 0.45))
			pts[i] = p + (p - old[i]) * 0.3 + (wind * 0.35 + Vector3.DOWN * 3.0) * dt
			old[i] = p
		pts[0] = anchor
		for i in range(1, N):
			var d := pts[i] - pts[i - 1]
			var l := d.length()
			if l > seg or l < 0.001:
				pts[i] = pts[i - 1] + (d / l if l > 0.001 else Vector3.BACK) * seg
	else:
		var side := (tip - anchor).cross(Vector3.UP).normalized()
		for i in N:
			var f := float(i) / (N - 1)
			var want := anchor.lerp(tip, f)
			var bow := sin(f * PI)
			if mode == "swipe":
				want += side * bow * 1.4
			else:
				want += (side * sin(t * 40.0 + f * 9.0) + Vector3.UP) * bow * 0.25
			old[i] = pts[i]
			pts[i] = pts[i].lerp(want, 1.0 - exp(-dt * (60.0 if i < N - 3 else 90.0)))
		pts[0] = anchor

func draw(cam: Vector3, hot: float) -> void:
	im.clear_surfaces()
	if pts.size() < N:
		return
	(material_override as StandardMaterial3D).albedo_color = K.TEAL.lerp(Color(0.85, 1, 0.95), hot * 0.6)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in N:
		var d := pts[mini(i + 1, N - 1)] - pts[maxi(i - 1, 0)]
		var s := d.cross(cam - pts[i]).normalized() * lerpf(0.13, 0.24, float(i) / N)
		if not s.is_finite() or s == Vector3.ZERO:
			s = Vector3.UP * 0.2
		im.surface_add_vertex(pts[i] + s)
		im.surface_add_vertex(pts[i] - s)
	im.surface_end()
