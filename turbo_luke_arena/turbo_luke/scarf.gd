extends MeshInstance3D
## The scarf ribbon. Loose cloth most of the time; snaps into shape for each move.

const K = preload("kit.gd")
const N := 16
const FINE := 34 # points along the ribbon when it's drawn
var pts: PackedVector3Array = []
var old: PackedVector3Array = []
var am := ArrayMesh.new()
var cloth: ShaderMaterial
var mode_now := "loose"
var index := PackedInt32Array()
var uvs := PackedVector2Array()

func _ready() -> void:
	mesh = am
	top_level = true
	layers = 8
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 1000, 10000))
	for i in FINE:
		for k in 3:
			uvs.append(Vector2(k * 0.5, float(i) / (FINE - 1)))
	for i in FINE - 1:
		for k in 2:
			var a := i * 3 + k
			index.append_array([a, a + 1, a + 3, a + 1, a + 4, a + 3])

func snap_to(p: Vector3) -> void:
	pts.clear()
	for i in N:
		pts.append(p)
	old = pts.duplicate()

## mode: "loose", "grab" (tip on a target), "swipe" (tip sweeps an arc), "stamp" (whips the ground)
func tick(dt: float, anchor: Vector3, length: float, vel: Vector3, mode: String, tip: Vector3, t: float) -> void:
	mode_now = mode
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

func draw(cam: Vector3, hot: float, t := 0.0) -> void:
	am.clear_surfaces()
	if pts.size() < N or cloth == null:
		return
	cloth.set_shader_parameter("heat", hot)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	v.resize(FINE * 3)
	n.resize(FINE * 3)
	var tight := mode_now != "loose"
	var side := Vector3.RIGHT
	for i in FINE:
		# a smooth curve through the simulated points
		var f := float(i) / (FINE - 1) * (N - 1)
		var a := mini(int(f), N - 2)
		var p := pts[a].cubic_interpolate(pts[a + 1], pts[maxi(a - 1, 0)], pts[mini(a + 2, N - 1)], f - a)
		var d := pts[mini(a + 1, N - 1)] - pts[maxi(a - 1, 0)]
		var to := (cam - p).normalized()
		var s := d.cross(to).normalized()
		if s.is_finite() and s != Vector3.ZERO:
			side = s
		var u := float(i) / (FINE - 1)
		# it twists as it flutters, but never quite edge-on
		var wide := (lerpf(0.16, 0.40, smoothstep(0.0, 0.35, u)) * (0.72 + 0.28 * sin(t * 9.0 - u * 11.0))) if not tight else lerpf(0.17, 0.26, u)
		var face := side.cross(d).normalized()
		var bulge := face * (0.07 * sin(t * 13.0 - u * 16.0) if not tight else 0.03)
		v[i * 3] = p - side * wide
		v[i * 3 + 1] = p + bulge
		v[i * 3 + 2] = p + side * wide
		var lean := 0.55 * sin(t * 9.0 - u * 11.0 + 1.0)
		n[i * 3] = (face - side * (0.5 - lean)).normalized()
		n[i * 3 + 1] = (face + side * lean).normalized()
		n[i * 3 + 2] = (face + side * (0.5 + lean)).normalized()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = index
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	am.surface_set_material(0, cloth)
