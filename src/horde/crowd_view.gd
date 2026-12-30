class_name CrowdView
extends MultiMeshInstance3D
## Draws a whole Crowd at once: one mesh, one draw call, one shader (crowd.gdshader).

enum Bone { BODY, HEAD, ARM_L, ARM_R, LEG_L, LEG_R }
## From BONE on: the colours of FIXED. HOOD and BOW are for the Huntsman, MASK, APRON and AXE for the Executioner, PLATE and GOLD for the Paladin, POT is for Zbyszek, RIBS for skeletons, HELMET to STEEL for guards, STRAW for some peasants.
## CAP (and BOW) for hunters. The undead have WOOD and STEEL (a spear), FORK and PRONGS or SICKLE, PAN and BOW only when they remember them.
enum Tint { SKIN = 0, SKIN_DARK = 1, SHIRT = 2, SHIRT_DARK = 3, TROUSERS = 4, BONE = 9, DARK, EYE, SHOE, HAIR, POT, HELMET, TABARD, WOOD, STEEL, STRAW, HOOD, BOW, RIBS, PLATE, GOLD, CAP, FORK, PRONGS, SICKLE, PAN, MASK, APRON, AXE }

const SHADER := preload("res://assets/shaders/crowd.gdshader")
const FIXED: Array[Color] = [MenuFigures.BONE, Color("#21171b"), Color("#f1eed6"), Color("#3a2a20"), Color("#3b2c22"), Color("#6b747d"),
	Color("#8d959e"), Color("#9c3434"), Color("#7a5a3a"), Color("#c3c9cf"), Color("#d8b45c"), Color("#3f6b3a"), Color("#8a6236"), Color("#d9d2b8"), Color("#b9c2cc"), Color("#e0b045"),
	Color("#57803f"), Color("#7a5a3a"), Color("#c3c9cf"), Color("#d5dbe0"), Color("#4b5058"), Color("#7d1f24"), Color("#3b2622"), Color("#cfd6dc")]
const LIVING_SKINS: Array[Color] = [Color("#e8b995"), Color("#d9a27c"), Color("#f0c8a6"), Color("#b98460")]

static var _meshes: Dictionary[bool, ArrayMesh] = {}

var crowd: Crowd
var living := false
var _material := ShaderMaterial.new()


func _init(of_the_living := false) -> void:
	living = of_the_living
	_material.shader = SHADER
	_material.set_shader_parameter("living", living)
	_material.set_shader_parameter("period", Crowd.PERIOD)
	_material.set_shader_parameter("skins", PackedColorArray(LIVING_SKINS if living else MenuFigures.SKINS))
	_material.set_shader_parameter("shirts", PackedColorArray(MenuFigures.SHIRTS))
	_material.set_shader_parameter("trousers", PackedColorArray(MenuFigures.TROUSERS))
	_material.set_shader_parameter("fixed_colors", PackedColorArray(FIXED))
	material_override = _material


## room = how many bodies there can ever be.
func show_crowd(what: Crowd, room := 0) -> void:
	crowd = what
	var a := crowd.arena
	# the shader moves them, so the engine cannot know where they are
	custom_aabb = AABB(Vector3(-a.half_wide - 2.0, -1.0, a.far - 2.0), Vector3(a.half_wide * 2.0 + 4.0, 14.0, a.near - a.far + 4.0))
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.use_custom_data = true
	m.mesh = body(living)
	m.instance_count = maxi(room, crowd.count)
	m.visible_instance_count = crowd.count
	multimesh = m
	_material.set_shader_parameter("memory", 0 if living else (what as Horde).memory)
	for i: int in crowd.count:
		_write(i)
	crowd.fresh.clear()
	_material.set_shader_parameter("slice_start", crowd.slice_start)
	_material.set_shader_parameter("now", crowd.clock)


## After Crowd.advance(): the slices that thought get their new places.
func update(thought: PackedInt32Array) -> void:
	if crowd.count > multimesh.visible_instance_count:
		multimesh.visible_instance_count = mini(crowd.count, multimesh.instance_count)
	for slice: int in thought:
		for i: int in range(slice, crowd.count, Crowd.SLICES):
			_write(i)
	for i: int in crowd.fresh:
		_write(i)
	crowd.fresh.clear()
	if not thought.is_empty():
		_material.set_shader_parameter("slice_start", crowd.slice_start)
	_material.set_shader_parameter("now", crowd.clock)


## The dead within this circle shine; reach 0 = nobody.
func show_reach(at: Vector3, reach: float) -> void:
	_material.set_shader_parameter("raise_at", Vector4(at.x, at.y, at.z, reach))


func _write(i: int) -> void:
	var m := multimesh
	var c := crowd
	var at := Vector3(c.x[i], c.y[i], c.z[i])
	var gone := living and c.state[i] == People.State.GONE or not living and c.state[i] == Horde.State.GONE
	m.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO) if gone else Basis.IDENTITY, at))
	var act := c.act[i]
	m.set_instance_color(i, Color(c.kind[i] + minf(c.look[i], 0.999), c.gait[i] + (2.0 if c.flash[i] else 0.0),
		act + minf(c.pose[i] if act == Crowd.Act.NONE else c.progress[i], 0.999), minf(fposmod(c.yaw[i], TAU) / TAU, 0.999) + 2.0 * ((c as People).mood[i] if living else c.headless[i])))
	m.set_instance_custom_data(i, Color(c.old_x[i] - at.x, c.old_y[i] - at.y, c.old_z[i] - at.z, angle_difference(c.yaw[i], c.old_yaw[i])))


## The figure, about 1.7 m tall, looking to +z; the zombie is the same as in the menu, with fewer boxes.
static func body(of_the_living := false) -> ArrayMesh:
	if _meshes.has(of_the_living):
		return _meshes[of_the_living]
	# [bone, tint, centre, size]
	var parts: Array[Array] = [
		[Bone.BODY, Tint.SHIRT, Vector3(0, 0.97, 0), Vector3(0.46, 0.54, 0.26)],
		[Bone.HEAD, Tint.SKIN, Vector3(0, 1.46, 0.03), Vector3(0.4, 0.44, 0.38)],
		[Bone.HEAD, Tint.HAIR, Vector3(-0.02, 1.71, 0.0), Vector3(0.36, 0.08, 0.34)],
		[Bone.HEAD, Tint.HELMET, Vector3(0, 1.69, 0.02), Vector3(0.46, 0.2, 0.44)],
		[Bone.HEAD, Tint.HELMET, Vector3(0, 1.6, 0.03), Vector3(0.56, 0.05, 0.56)],
		[Bone.BODY, Tint.TABARD, Vector3(0, 0.9, 0), Vector3(0.34, 0.6, 0.3)],
		[Bone.LEG_L, Tint.TROUSERS, Vector3(-0.12, 0.42, 0), Vector3(0.18, 0.6, 0.2)],
		[Bone.LEG_R, Tint.TROUSERS, Vector3(0.12, 0.42, 0), Vector3(0.18, 0.6, 0.2)],
		[Bone.LEG_R, Tint.SHOE, Vector3(0.12, 0.07, 0.04), Vector3(0.17, 0.14, 0.28)],
	]
	parts.append_array([
		[Bone.HEAD, Tint.CAP, Vector3(0, 1.72, 0), Vector3(0.44, 0.14, 0.44)],
		[Bone.HEAD, Tint.CAP, Vector3(0, 1.66, 0.12), Vector3(0.5, 0.05, 0.62)],
		[Bone.HEAD, Tint.TABARD, Vector3(0.2, 1.88, -0.08), Vector3(0.05, 0.32, 0.1)],
	])
	if of_the_living:
		parts.append_array([
			[Bone.HEAD, Tint.EYE, Vector3(-0.09, 1.5, 0.22), Vector3(0.09, 0.1, 0.03)],
			[Bone.HEAD, Tint.EYE, Vector3(0.09, 1.5, 0.22), Vector3(0.09, 0.1, 0.03)],
			[Bone.HEAD, Tint.DARK, Vector3(-0.08, 1.5, 0.24), Vector3(0.045, 0.06, 0.02)],
			[Bone.HEAD, Tint.DARK, Vector3(0.08, 1.5, 0.24), Vector3(0.045, 0.06, 0.02)],
			[Bone.HEAD, Tint.SKIN_DARK, Vector3(0, 1.41, 0.23), Vector3(0.08, 0.08, 0.05)],
			[Bone.HEAD, Tint.STRAW, Vector3(0, 1.68, 0.02), Vector3(0.7, 0.05, 0.68)],
			[Bone.HEAD, Tint.STRAW, Vector3(0, 1.75, 0.02), Vector3(0.4, 0.13, 0.38)],
			[Bone.LEG_L, Tint.SHOE, Vector3(-0.12, 0.07, 0.04), Vector3(0.17, 0.14, 0.28)],
			[Bone.ARM_L, Tint.SHIRT_DARK, Vector3(-0.3, 1.05, 0), Vector3(0.14, 0.3, 0.17)],
			[Bone.ARM_L, Tint.SKIN, Vector3(-0.3, 0.78, 0), Vector3(0.12, 0.26, 0.13)],
			[Bone.ARM_R, Tint.SHIRT_DARK, Vector3(0.3, 1.05, 0), Vector3(0.14, 0.3, 0.17)],
			[Bone.ARM_R, Tint.SKIN, Vector3(0.3, 0.78, 0), Vector3(0.12, 0.26, 0.13)],
			[Bone.ARM_R, Tint.WOOD, Vector3(0.3, 0.74, 0.35), Vector3(0.06, 0.06, 1.7)],
			[Bone.HEAD, Tint.HOOD, Vector3(0, 1.7, -0.02), Vector3(0.5, 0.16, 0.48)],
			[Bone.HEAD, Tint.HOOD, Vector3(0, 1.5, -0.2), Vector3(0.5, 0.5, 0.12)],
			[Bone.HEAD, Tint.HOOD, Vector3(-0.23, 1.5, -0.02), Vector3(0.06, 0.46, 0.36)],
			[Bone.HEAD, Tint.HOOD, Vector3(0.23, 1.5, -0.02), Vector3(0.06, 0.46, 0.36)],
			[Bone.HEAD, Tint.HOOD, Vector3(0.18, 1.86, -0.05), Vector3(0.05, 0.3, 0.12)],
			[Bone.HEAD, Tint.BOW, Vector3(0, 1.3, 0.2), Vector3(0.26, 0.22, 0.1)],
			[Bone.BODY, Tint.HOOD, Vector3(0, 0.95, -0.17), Vector3(0.62, 0.95, 0.08)],
			[Bone.BODY, Tint.BOW, Vector3(0, 0.76, 0), Vector3(0.5, 0.09, 0.3)],
			[Bone.ARM_L, Tint.BOW, Vector3(-0.3, 0.62, 0), Vector3(0.07, 0.08, 0.7)],
			[Bone.ARM_L, Tint.BOW, Vector3(-0.3, 0.68, 0.45), Vector3(0.06, 0.07, 0.3)],
			[Bone.ARM_L, Tint.BOW, Vector3(-0.3, 0.68, -0.45), Vector3(0.06, 0.07, 0.3)],
			[Bone.ARM_L, Tint.BOW, Vector3(-0.3, 0.76, 0.66), Vector3(0.05, 0.12, 0.16)],
			[Bone.ARM_L, Tint.BOW, Vector3(-0.3, 0.76, -0.66), Vector3(0.05, 0.12, 0.16)],
			[Bone.HEAD, Tint.PLATE, Vector3(0, 1.51, 0.02), Vector3(0.5, 0.54, 0.52)],
			[Bone.HEAD, Tint.GOLD, Vector3(0, 1.8, -0.02), Vector3(0.1, 0.14, 0.5)],
			[Bone.HEAD, Tint.GOLD, Vector3(0, 1.5, 0.29), Vector3(0.07, 0.4, 0.03)],
			[Bone.HEAD, Tint.GOLD, Vector3(0, 1.56, 0.29), Vector3(0.4, 0.07, 0.03)],
			[Bone.BODY, Tint.PLATE, Vector3(0, 1.02, 0), Vector3(0.62, 0.5, 0.4)],
			[Bone.BODY, Tint.GOLD, Vector3(0, 0.74, 0), Vector3(0.6, 0.09, 0.4)],
			[Bone.BODY, Tint.GOLD, Vector3(0, 1.05, 0.21), Vector3(0.09, 0.34, 0.03)],
			[Bone.BODY, Tint.GOLD, Vector3(0, 1.1, 0.21), Vector3(0.28, 0.09, 0.03)],
			[Bone.BODY, Tint.PLATE, Vector3(0, 0.55, 0), Vector3(0.5, 0.3, 0.32)],
			[Bone.ARM_L, Tint.PLATE, Vector3(-0.38, 1.17, 0), Vector3(0.28, 0.22, 0.32)],
			[Bone.ARM_L, Tint.PLATE, Vector3(-0.36, 0.72, 0.2), Vector3(0.56, 0.8, 0.09)],
			[Bone.ARM_L, Tint.GOLD, Vector3(-0.36, 0.72, 0.255), Vector3(0.1, 0.6, 0.03)],
			[Bone.ARM_L, Tint.GOLD, Vector3(-0.36, 0.82, 0.255), Vector3(0.42, 0.1, 0.03)],
			[Bone.ARM_R, Tint.PLATE, Vector3(0.38, 1.17, 0), Vector3(0.28, 0.22, 0.32)],
			[Bone.ARM_R, Tint.GOLD, Vector3(0.32, 0.68, 0.45), Vector3(0.07, 0.07, 1.2)],
			[Bone.ARM_R, Tint.PLATE, Vector3(0.32, 0.68, 1.05), Vector3(0.34, 0.6, 0.34)],
			[Bone.ARM_R, Tint.STEEL, Vector3(0.3, 0.74, 1.32), Vector3(0.1, 0.05, 0.28)],
			[Bone.HEAD, Tint.MASK, Vector3(0, 1.6, 0.0), Vector3(0.48, 0.2, 0.5)],
			[Bone.HEAD, Tint.MASK, Vector3(0, 1.36, 0.0), Vector3(0.48, 0.16, 0.5)],
			[Bone.HEAD, Tint.MASK, Vector3(0, 1.48, -0.08), Vector3(0.48, 0.3, 0.34)],
			[Bone.HEAD, Tint.MASK, Vector3(0, 1.77, -0.03), Vector3(0.34, 0.16, 0.36)],
			[Bone.HEAD, Tint.MASK, Vector3(0, 1.9, -0.08), Vector3(0.18, 0.14, 0.2)],
			[Bone.BODY, Tint.SKIN, Vector3(0, 1.08, 0), Vector3(0.64, 0.4, 0.4)],
			[Bone.BODY, Tint.APRON, Vector3(0, 0.82, 0.04), Vector3(0.6, 0.62, 0.44)],
			[Bone.BODY, Tint.APRON, Vector3(0, 0.45, 0.1), Vector3(0.5, 0.3, 0.26)],
			[Bone.BODY, Tint.MASK, Vector3(0.1, 0.7, 0.27), Vector3(0.16, 0.12, 0.02)],
			[Bone.BODY, Tint.AXE, Vector3(0, 0.76, 0.27), Vector3(0.12, 0.1, 0.03)],
			[Bone.ARM_L, Tint.SKIN, Vector3(-0.37, 1.0, 0), Vector3(0.22, 0.42, 0.26)],
			[Bone.ARM_R, Tint.SKIN, Vector3(0.37, 1.0, 0), Vector3(0.22, 0.42, 0.26)],
			[Bone.ARM_R, Tint.APRON, Vector3(0.34, 0.68, 0.5), Vector3(0.08, 0.08, 1.5)],
			[Bone.ARM_R, Tint.AXE, Vector3(0.34, 0.68, 1.02), Vector3(0.09, 0.5, 0.3)],
			[Bone.ARM_R, Tint.AXE, Vector3(0.34, 0.92, 1.02), Vector3(0.07, 0.2, 0.54)],
			[Bone.ARM_R, Tint.AXE, Vector3(0.34, 0.44, 1.02), Vector3(0.07, 0.2, 0.54)],
		])
	else:
		parts.append_array([
			[Bone.BODY, Tint.RIBS, Vector3(0, 0.96, -0.03), Vector3(0.1, 0.62, 0.1)],
			[Bone.BODY, Tint.RIBS, Vector3(0, 1.17, 0), Vector3(0.48, 0.07, 0.24)],
			[Bone.BODY, Tint.RIBS, Vector3(0, 1.05, 0), Vector3(0.42, 0.06, 0.24)],
			[Bone.BODY, Tint.RIBS, Vector3(0, 0.94, 0), Vector3(0.34, 0.06, 0.22)],
			[Bone.BODY, Tint.RIBS, Vector3(0, 0.72, 0), Vector3(0.34, 0.12, 0.2)],
			[Bone.BODY, Tint.BONE, Vector3(0.12, 0.92, 0.155), Vector3(0.13, 0.1, 0.03)],
			[Bone.HEAD, Tint.DARK, Vector3(0, 1.34, 0.22), Vector3(0.22, 0.08, 0.02)],
			[Bone.HEAD, Tint.EYE, Vector3(-0.1, 1.51, 0.22), Vector3(0.13, 0.13, 0.03)],
			[Bone.HEAD, Tint.EYE, Vector3(0.1, 1.5, 0.22), Vector3(0.09, 0.09, 0.03)],
			[Bone.HEAD, Tint.DARK, Vector3(-0.08, 1.49, 0.24), Vector3(0.045, 0.045, 0.02)],
			[Bone.HEAD, Tint.DARK, Vector3(0.115, 1.515, 0.24), Vector3(0.035, 0.035, 0.02)],
			[Bone.HEAD, Tint.POT, Vector3(0, 1.75, 0.03), Vector3(0.46, 0.26, 0.44)],
			[Bone.HEAD, Tint.POT, Vector3(0, 1.64, 0.03), Vector3(0.7, 0.05, 0.5)],
			[Bone.LEG_L, Tint.SKIN_DARK, Vector3(-0.12, 0.07, 0.04), Vector3(0.17, 0.14, 0.28)],
			[Bone.ARM_L, Tint.SHIRT_DARK, Vector3(-0.3, 1.15, 0.1), Vector3(0.14, 0.16, 0.3)],
			[Bone.ARM_L, Tint.SKIN, Vector3(-0.3, 1.14, 0.41), Vector3(0.11, 0.11, 0.34)],
			[Bone.ARM_R, Tint.SHIRT_DARK, Vector3(0.3, 1.15, 0.1), Vector3(0.14, 0.16, 0.3)],
			[Bone.ARM_R, Tint.SKIN, Vector3(0.3, 1.14, 0.41), Vector3(0.11, 0.11, 0.34)],
			[Bone.ARM_R, Tint.WOOD, Vector3(0.3, 1.14, 0.85), Vector3(0.06, 0.06, 1.8)],
			[Bone.ARM_R, Tint.STEEL, Vector3(0.3, 1.14, 1.86), Vector3(0.11, 0.05, 0.3)],
			[Bone.ARM_R, Tint.FORK, Vector3(0.3, 1.14, 0.65), Vector3(0.06, 0.06, 1.2)],
			[Bone.ARM_R, Tint.PRONGS, Vector3(0.3, 1.14, 1.25), Vector3(0.36, 0.05, 0.06)],
			[Bone.ARM_R, Tint.PRONGS, Vector3(0.14, 1.14, 1.42), Vector3(0.05, 0.05, 0.32)],
			[Bone.ARM_R, Tint.PRONGS, Vector3(0.3, 1.14, 1.42), Vector3(0.05, 0.05, 0.32)],
			[Bone.ARM_R, Tint.PRONGS, Vector3(0.46, 1.14, 1.42), Vector3(0.05, 0.05, 0.32)],
			[Bone.ARM_R, Tint.SICKLE, Vector3(0.3, 1.32, 0.56), Vector3(0.05, 0.42, 0.07)],
			[Bone.ARM_R, Tint.SICKLE, Vector3(0.3, 1.52, 0.7), Vector3(0.05, 0.08, 0.3)],
			[Bone.ARM_R, Tint.SICKLE, Vector3(0.3, 1.44, 0.86), Vector3(0.05, 0.2, 0.07)],
			[Bone.ARM_R, Tint.PAN, Vector3(0.3, 1.16, 0.75), Vector3(0.07, 0.06, 0.4)],
			[Bone.ARM_R, Tint.PAN, Vector3(0.3, 1.16, 1.14), Vector3(0.5, 0.09, 0.42)],
			[Bone.ARM_R, Tint.PAN, Vector3(0.3, 1.16, 1.14), Vector3(0.38, 0.09, 0.54)],
			[Bone.ARM_L, Tint.BOW, Vector3(-0.3, 1.14, 0.62), Vector3(0.07, 0.7, 0.08)],
			[Bone.ARM_L, Tint.BOW, Vector3(-0.3, 1.58, 0.54), Vector3(0.06, 0.3, 0.07)],
			[Bone.ARM_L, Tint.BOW, Vector3(-0.3, 0.7, 0.54), Vector3(0.06, 0.3, 0.07)],
		])
	var b := MeshBuilder.new()
	var uv := PackedVector2Array()
	var joints := PackedVector2Array()
	for part: Array in parts:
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
		if part[1] == Tint.SKIN and (is_equal_approx((part[3] as Vector3).x, 0.64) or is_equal_approx((part[3] as Vector3).x, 0.22)):
			joint.y = 1.0  # bare arms and chest: only for the Executioner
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
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_meshes[of_the_living] = mesh
	return mesh
