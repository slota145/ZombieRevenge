class_name HordeView
extends MultiMeshInstance3D
## Draws a whole Horde at once: one mesh, one draw call, one shader (horde.gdshader).

enum Bone { BODY, HEAD, ARM_L, ARM_R, LEG_L, LEG_R }
enum Tint { SKIN = 0, SKIN_DARK = 1, SHIRT = 2, SHIRT_DARK = 3, TROUSERS = 4, BONE = 9, DARK = 10, EYE = 11, SHOE = 12, HAIR = 13, IRON = 14 }

const SHADER := preload("res://assets/shaders/horde.gdshader")

static var _mesh: ArrayMesh

var horde: Horde
var _material := ShaderMaterial.new()
var _looks := PackedFloat32Array()


func _init() -> void:
	_material.shader = SHADER
	_material.set_shader_parameter("period", Horde.PERIOD)
	_material.set_shader_parameter("skins", PackedColorArray(MenuFigures.SKINS))
	_material.set_shader_parameter("shirts", PackedColorArray(MenuFigures.SHIRTS))
	_material.set_shader_parameter("trousers", PackedColorArray(MenuFigures.TROUSERS))
	_material.set_shader_parameter("fixed_colors", PackedColorArray([MenuFigures.BONE, Color("#21171b"), Color("#f1eed6"), Color("#3a2a20"), Color("#3b2c22"), Color("#6b747d")]))
	material_override = _material
	# the shader moves them, so the engine cannot know where they are
	custom_aabb = AABB(Vector3(-Arena.HALF_WIDE - 2, -1, Arena.FAR - 2), Vector3(Arena.HALF_WIDE * 2 + 4, 14, Arena.NEAR - Arena.FAR + 4))


func show_horde(what: Horde) -> void:
	horde = what
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.use_custom_data = true
	m.mesh = body()
	m.instance_count = horde.count
	multimesh = m
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	_looks.resize(horde.count)
	for i: int in horde.count:
		_looks[i] = rng.randf()
	for slice: int in Horde.SLICES:
		_write(slice)
	_material.set_shader_parameter("slice_start", horde.slice_start)
	_material.set_shader_parameter("now", horde.clock)


## After Horde.advance(): the slices that thought get their new places.
func update(thought: PackedInt32Array) -> void:
	for slice: int in thought:
		_write(slice)
	if not thought.is_empty():
		_material.set_shader_parameter("slice_start", horde.slice_start)
	_material.set_shader_parameter("now", horde.clock)


func _write(slice: int) -> void:
	var m := multimesh
	var h := horde
	for i: int in range(slice, h.count, Horde.SLICES):
		var at := Vector3(h.x[i], h.y[i], h.z[i])
		m.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
		m.set_instance_color(i, Color(_looks[i], h.gait[i], h.pose[i], fposmod(h.yaw[i], TAU) / TAU))
		m.set_instance_custom_data(i, Color(h.old_x[i] - at.x, h.old_y[i] - at.y, h.old_z[i] - at.z, angle_difference(h.yaw[i], h.old_yaw[i])))


## The zombie, about 1.7 m tall, looking to +z; the same figure as in the menu, with fewer boxes.
static func body() -> ArrayMesh:
	if _mesh:
		return _mesh
	var b := MeshBuilder.new()
	var uv := PackedVector2Array()
	var joints := PackedVector2Array()
	# [bone, tint, centre, size]
	for part: Array in [
		[Bone.BODY, Tint.SHIRT, Vector3(0, 0.97, 0), Vector3(0.46, 0.54, 0.26)],
		[Bone.BODY, Tint.BONE, Vector3(0.12, 0.92, 0.13), Vector3(0.13, 0.1, 0.03)],
		[Bone.HEAD, Tint.SKIN, Vector3(0, 1.46, 0.03), Vector3(0.4, 0.44, 0.38)],
		[Bone.HEAD, Tint.DARK, Vector3(0, 1.34, 0.22), Vector3(0.22, 0.08, 0.02)],
		[Bone.HEAD, Tint.EYE, Vector3(-0.1, 1.51, 0.22), Vector3(0.13, 0.13, 0.03)],
		[Bone.HEAD, Tint.EYE, Vector3(0.1, 1.5, 0.22), Vector3(0.09, 0.09, 0.03)],
		[Bone.HEAD, Tint.DARK, Vector3(-0.08, 1.49, 0.24), Vector3(0.045, 0.045, 0.02)],
		[Bone.HEAD, Tint.DARK, Vector3(0.115, 1.515, 0.24), Vector3(0.035, 0.035, 0.02)],
		[Bone.HEAD, Tint.HAIR, Vector3(-0.02, 1.71, 0.0), Vector3(0.36, 0.08, 0.34)],
		[Bone.HEAD, Tint.IRON, Vector3(0, 1.75, 0.03), Vector3(0.46, 0.26, 0.44)],
		[Bone.HEAD, Tint.IRON, Vector3(0, 1.64, 0.03), Vector3(0.7, 0.05, 0.5)],
		[Bone.ARM_L, Tint.SHIRT_DARK, Vector3(-0.3, 1.15, 0.1), Vector3(0.14, 0.16, 0.3)],
		[Bone.ARM_L, Tint.SKIN, Vector3(-0.3, 1.14, 0.41), Vector3(0.11, 0.11, 0.34)],
		[Bone.ARM_R, Tint.SHIRT_DARK, Vector3(0.3, 1.15, 0.1), Vector3(0.14, 0.16, 0.3)],
		[Bone.ARM_R, Tint.SKIN, Vector3(0.3, 1.14, 0.41), Vector3(0.11, 0.11, 0.34)],
		[Bone.LEG_L, Tint.TROUSERS, Vector3(-0.12, 0.42, 0), Vector3(0.18, 0.6, 0.2)],
		[Bone.LEG_L, Tint.SKIN_DARK, Vector3(-0.12, 0.07, 0.04), Vector3(0.17, 0.14, 0.28)],
		[Bone.LEG_R, Tint.TROUSERS, Vector3(0.12, 0.42, 0), Vector3(0.18, 0.6, 0.2)],
		[Bone.LEG_R, Tint.SHOE, Vector3(0.12, 0.07, 0.04), Vector3(0.17, 0.14, 0.28)],
	]:
		var from := b.vertices.size()
		var half: Vector3 = (part[3] as Vector3) * 0.5
		b.box((part[2] as Vector3) - half, (part[2] as Vector3) + half, Color.WHITE, true)
		var joint := Vector2.ZERO
		match int(part[0]):
			Bone.HEAD:
				joint = Vector2(1.24, 0.0)
			Bone.ARM_L, Bone.ARM_R:
				joint = Vector2(1.15, 0.0)
			Bone.LEG_L, Bone.LEG_R:
				joint = Vector2(0.72, 0.0)
		for i: int in b.vertices.size() - from:
			uv.append(Vector2(part[0], part[1]))
			joints.append(joint)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = b.vertices
	arrays[Mesh.ARRAY_NORMAL] = b.normals
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = joints
	arrays[Mesh.ARRAY_INDEX] = b.indices
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _mesh
