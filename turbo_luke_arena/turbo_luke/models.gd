extends RefCounted
## Hands out the models in art/*.glb by file and part name.

static var parts := {}

static func _open(file: String) -> Dictionary:
	if not parts.has(file):
		var found := {}
		var s: Node = (load("res://turbo_luke/art/%s.glb" % file) as PackedScene).instantiate()
		for m in s.find_children("*", "MeshInstance3D", true, false):
			found[String(m.name)] = {"mesh": m.mesh, "at": m.position}
		s.free()
		parts[file] = found
	return parts[file]

static func mesh(file: String, part: String) -> Mesh:
	return _open(file)[part].mesh

## Where a part hinges, for the ones that move.
static func hinge(file: String, part: String) -> Vector3:
	return _open(file)[part].at

static func put(parent: Node3D, m: Mesh, mat: Material, layer := 1) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.layers = layer
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
