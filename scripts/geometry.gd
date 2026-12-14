@tool
extends RefCounted

# A batch of flat-shaded primitives. One surface per material, vertex colours in sRGB.
var _tool: SurfaceTool = SurfaceTool.new()
var _count: int = 0


func _init() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)


func tri(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var normal: Vector3 = (c - a).cross(b - a).normalized()
	if normal.length_squared() < 0.1:
		return
	_tool.set_normal(normal)
	_tool.set_color(color)
	_tool.add_vertex(a)
	_tool.add_vertex(b)
	_tool.add_vertex(c)
	_count += 3


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	tri(a, b, c, color)
	tri(a, c, d, color)


func box(p: Vector3, size: Vector3, color: Color, basis: Basis = Basis.IDENTITY) -> void:
	var x: Vector3 = basis.x * size.x * 0.5
	var y: Vector3 = basis.y * size.y * 0.5
	var z: Vector3 = basis.z * size.z * 0.5
	quad(p - x + y - z, p + x + y - z, p + x + y + z, p - x + y + z, color)
	quad(p - x - y + z, p + x - y + z, p + x - y - z, p - x - y - z, color)
	quad(p - x + y + z, p + x + y + z, p + x - y + z, p - x - y + z, color)
	quad(p + x + y - z, p - x + y - z, p - x - y - z, p + x - y - z, color)
	quad(p + x + y + z, p + x + y - z, p + x - y - z, p + x - y + z, color)
	quad(p - x + y - z, p - x + y + z, p - x - y + z, p - x - y - z, color)


func tube(a: Vector3, b: Vector3, r1: float, r2: float, color: Color, sides: int = 10) -> void:
	var axis: Vector3 = (b - a).normalized()
	var ref: Vector3 = Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.UP
	var x: Vector3 = axis.cross(ref).normalized()
	for i: int in range(sides):
		var u: Vector3 = x.rotated(axis, TAU * i / sides)
		var v: Vector3 = x.rotated(axis, TAU * (i + 1) / sides)
		quad(a + u * r1, b + u * r2, b + v * r2, a + v * r1, color)
		tri(a, a + u * r1, a + v * r1, color)
		tri(b, b + v * r2, b + u * r2, color)


func build(
	parent: Node3D,
	node_name: String,
	rough: float = 0.8,
	metal: float = 0.0,
	luminous: float = 0.0,
	unlit: bool = false
) -> MeshInstance3D:
	var item: MeshInstance3D = MeshInstance3D.new()
	item.name = node_name
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = rough
	mat.metallic = metal
	if luminous > 0.0:
		mat.emission_enabled = true
		mat.emission = Color.WHITE
		mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		mat.emission_energy_multiplier = luminous
	if unlit:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _count > 0:
		_tool.set_material(mat)
		item.mesh = _tool.commit()
		_tool.clear()
		# Godot 4.3 dummy renderer needs the mesh detached before freeing its RID.
		if DisplayServer.get_name() == "headless" and not Engine.is_editor_hint():
			item.tree_exiting.connect(item.set_mesh.bind(null))
	parent.add_child(item, false, Node.INTERNAL_MODE_BACK)
	return item
