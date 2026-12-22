extends MultiMeshInstance3D
## Any number of copies of one model, drawn in one go. Fill it with add(), then call done().
## A Prop is one thing in the world, made of one or more copies. The rest of the game treats it like a node
## that can be hidden and shown again.

class Prop:
	extends RefCounted
	const GONE := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3(0, -500, 0))
	var bits: Array = [] # [batch, number, transform]
	var visible := true:
		set(v):
			if v != visible:
				visible = v
				for b in bits:
					b[0].multimesh.set_instance_transform(b[1], b[2] if v else GONE)

	func add(batch, x: Transform3D, tint := Color.WHITE, custom := Color(0, 0, 0, 0)) -> Prop:
		bits.append([batch, batch.add(x, tint, custom), x])
		return self

	## Ordinary nodes that look the same, for the replay camera's stage.
	func copies(parent: Node3D, layer: int) -> Array:
		var out := []
		for b in bits:
			if b[0].solid:
				var m := MeshInstance3D.new()
				m.mesh = b[0].multimesh.mesh
				m.material_override = b[0].material_override
				m.transform = b[2]
				m.layers = layer
				parent.add_child(m)
				out.append(m)
		return out

var solid := true # false for glows and shadows
var list: Array = []
var shape: Mesh

func setup(mesh: Mesh, mat: Material, is_solid := true) -> void:
	shape = mesh
	material_override = mat
	solid = is_solid
	cast_shadow = SHADOW_CASTING_SETTING_OFF

func add(x: Transform3D, tint := Color.WHITE, custom := Color(0, 0, 0, 0)) -> int:
	list.append([x, tint, custom])
	return list.size() - 1

func done() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = shape
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i][0])
		mm.set_instance_color(i, list[i][1])
		mm.set_instance_custom_data(i, list[i][2])
	multimesh = mm
	list.clear()
