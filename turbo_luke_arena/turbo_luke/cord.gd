extends MeshInstance3D
## A crackling cable, a whip or a beam between two points. Whoever owns it calls draw() every step it's in use.

const N := 20
var am := ArrayMesh.new()
var jag := 1.0 # how ragged: 0 is a straight beam
var wide := 0.42
var sag := 0.0
var strands := 2
var seed_t := 0.0
var wild := PackedFloat32Array()

func _init() -> void:
	mesh = am
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	layers = 8
	custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 1000, 10000))
	wild.resize(N * 8)

static var paint: ShaderMaterial

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	if paint == null:
		paint = ShaderMaterial.new()
		paint.shader = load("res://turbo_luke/art/bolt.gdshader")
	material_override = paint
	visible = false

func tint(c: Color) -> void:
	set_instance_shader_parameter("tint", c)

func draw(a: Vector3, b: Vector3, eye: Vector3, now: float, power := 1.0) -> void:
	visible = true
	set_instance_shader_parameter("power", power)
	if now - seed_t > 0.035 or now < seed_t: # jumps about 28 times a second, like real sparks
		seed_t = now
		for i in wild.size():
			wild[i] = randf_range(-1.0, 1.0)
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var index := PackedInt32Array()
	var along := b - a
	var far := along.length()
	if far < 0.05:
		visible = false
		return
	var s := along.cross(Vector3.UP).normalized()
	if s == Vector3.ZERO:
		s = Vector3.RIGHT
	var up := s.cross(along).normalized()
	var big := jag * clampf(far * 0.05, 0.25, 1.5)
	for k in strands:
		var from := v.size()
		for i in N:
			var u := float(i) / (N - 1)
			var hump := sin(u * PI)
			var p := a + along * u - Vector3.UP * sag * hump
			var j := (k * N + i) * 2
			p += (s * wild[j] + up * wild[j + 1]) * big * minf(hump * 2.2, 1.0) * (1.0 + 0.5 * k)
			var side := along.cross(eye - p).normalized() * wide * (1.0 if k == 0 else 0.45)
			v.append(p - side)
			v.append(p + side)
			uv.append(Vector2(0, u))
			uv.append(Vector2(1, u))
			if i:
				var q := from + i * 2
				index.append_array([q - 2, q - 1, q, q - 1, q + 1, q])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = index
	am.clear_surfaces()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
