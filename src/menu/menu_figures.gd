class_name MenuFigures
extends RefCounted
## The figures behind the main menu, made of boxes and looking to +z: the lord of the undead and the zombies.
## Every moving part is its own node, so this is for a handful of them, not for a horde.

const SOUL := Color("#7dffb4")
const BONE := Color("#d9d0b4")
const SKINS: Array[Color] = [Color("#7f9a68"), Color("#6f8f78"), Color("#93a06a"), Color("#7b8a86")]
const SHIRTS: Array[Color] = [Color("#7a4a3a"), Color("#46587a"), Color("#6d6250"), Color("#5a3d5c"), Color("#7d6a35")]
const TROUSERS: Array[Color] = [Color("#3d3a45"), Color("#4a3b2c"), Color("#2f3d45")]


static func solid() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.metallic_specular = 0.1
	return m


static func glowing(color: Color, strength := 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = strength
	return m


## A node with a mesh of boxes; each box: [centre, size, colour].
static func part(parent: Node3D, at: Vector3, boxes: Array[Array], material: Material) -> MeshInstance3D:
	var b := MeshBuilder.new()
	for box: Array in boxes:
		var centre: Vector3 = box[0]
		var half: Vector3 = (box[1] as Vector3) * 0.5
		b.box(centre - half, centre + half, box[2], true)
	var node := MeshInstance3D.new()
	node.mesh = mesh_of(b)
	node.material_override = material
	node.position = at
	parent.add_child(node)
	return node


static func mesh_of(b: MeshBuilder) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = b.vertices
	arrays[Mesh.ARRAY_NORMAL] = b.normals
	arrays[Mesh.ARRAY_COLOR] = b.colors
	arrays[Mesh.ARRAY_INDEX] = b.indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## About 1.7 m tall.
class Zombie:
	extends Node3D

	var head: Node3D
	var arms: Array[Node3D] = []
	var legs: Array[Node3D] = []
	var body := Node3D.new()
	## Where it shuffles: from x to x.
	var from := -3.0
	var to := 3.0
	var speed := 0.35
	var ground: Callable
	var _way := 1.0
	var _time := 0.0
	var _rest := 0.0
	var _hop := -1.0
	var _next_hop := 4.0
	var _rng := RandomNumberGenerator.new()

	func _init(number: int, with_pot: bool) -> void:
		_rng.seed = number * 77 + 5
		_time = _rng.randf() * 10.0
		_next_hop = _rng.randf_range(3.0, 14.0)
		_way = 1.0 if number % 2 == 0 else -1.0
		var mat := MenuFigures.solid()
		var skin := MenuFigures.SKINS[number % 4]
		var shirt := MenuFigures.SHIRTS[number % 5]
		var legs_color := MenuFigures.TROUSERS[number % 3]
		add_child(body)
		MenuFigures.part(body, Vector3(0, 0.7, 0), [
			[Vector3(0, 0.27, 0), Vector3(0.46, 0.54, 0.26), shirt],
			[Vector3(0.12, 0.2, 0.125), Vector3(0.12, 0.16, 0.03), skin.darkened(0.25)],  # a hole in the shirt
			[Vector3(0.12, 0.23, 0.142), Vector3(0.12, 0.025, 0.02), MenuFigures.BONE],
			[Vector3(0.12, 0.17, 0.142), Vector3(0.12, 0.025, 0.02), MenuFigures.BONE],
			[Vector3(-0.14, -0.03, 0), Vector3(0.14, 0.08, 0.262), shirt.darkened(0.15)],
			[Vector3(0, 0.02, 0), Vector3(0.47, 0.06, 0.27), legs_color.darkened(0.3)]], mat)
		var face: Array[Array] = [
			[Vector3(0, 0.2, 0), Vector3(0.4, 0.4, 0.38), skin],
			[Vector3(0, 0.03, 0.03), Vector3(0.3, 0.08, 0.36), skin.darkened(0.12)],
			[Vector3(0, 0.1, 0.19), Vector3(0.22, 0.07, 0.02), Color("#2a1a1c")],
			[Vector3(-0.05, 0.12, 0.2), Vector3(0.045, 0.04, 0.02), MenuFigures.BONE],
			[Vector3(0.07, 0.085, 0.2), Vector3(0.045, 0.04, 0.02), MenuFigures.BONE],
			# eyes of different sizes: not the brightest
			[Vector3(-0.1, 0.25, 0.19), Vector3(0.13, 0.13, 0.03), Color("#f1eed6")],
			[Vector3(0.1, 0.24, 0.19), Vector3(0.09, 0.09, 0.03), Color("#f1eed6")],
			[Vector3(-0.08, 0.23, 0.207), Vector3(0.045, 0.045, 0.02), Color("#1b1518")],
			[Vector3(0.115, 0.255, 0.207), Vector3(0.035, 0.035, 0.02), Color("#1b1518")]]
		if with_pot:  # Zbyszek
			var iron := Color("#5d656d")
			face.append([Vector3(0, 0.45, 0), Vector3(0.46, 0.24, 0.44), iron])
			face.append([Vector3(0, 0.34, 0), Vector3(0.52, 0.05, 0.5), iron.lightened(0.2)])
			face.append([Vector3(0.31, 0.4, 0), Vector3(0.12, 0.05, 0.16), iron.darkened(0.25)])
			face.append([Vector3(-0.31, 0.4, 0), Vector3(0.12, 0.05, 0.16), iron.darkened(0.25)])
		elif number % 3 != 0:
			face.append([Vector3(-0.03, 0.42, -0.03), Vector3(0.34, 0.07, 0.32), Color("#3b2c22")])
			face.append([Vector3(0.09, 0.47, 0.02), Vector3(0.09, 0.08, 0.1), Color("#3b2c22")])
		head = MenuFigures.part(body, Vector3(0, 1.26, 0.03), face, mat)
		for side: float in [-1.0, 1.0]:
			arms.append(MenuFigures.part(body, Vector3(side * 0.3, 1.15, 0), [
				[Vector3(0, 0, 0.1), Vector3(0.14, 0.16, 0.3), shirt.darkened(0.08)],
				[Vector3(0, 0, 0.37), Vector3(0.11, 0.11, 0.26), skin],
				[Vector3(0, -0.04, 0.53), Vector3(0.13, 0.05, 0.1), skin.darkened(0.1)]], mat))
			legs.append(MenuFigures.part(self, Vector3(side * 0.12, 0.72, 0), [
				[Vector3(0, -0.29, 0), Vector3(0.18, 0.58, 0.2), legs_color],
				[Vector3(0, -0.65, 0.04), Vector3(0.17, 0.14, 0.28), skin.darkened(0.2) if side * _way > 0 else Color("#3a2a20")]], mat))

	func _process(delta: float) -> void:
		_time += delta
		var step := _time * 3.2
		_rest -= delta
		var walking := _rest <= 0.0
		if walking:
			position.x += _way * speed * delta * (0.6 + 0.6 * absf(sin(step)))
			if position.x * _way > (to if _way > 0.0 else -from):
				_way = -_way
				_rest = _rng.randf_range(1.5, 5.0)  # stares into nothing for a while
		if ground.is_valid():
			position.y = lerpf(position.y, ground.call(position.x, position.z), minf(delta * 6.0, 1.0))
		# not quite sideways: a bit of the face is always seen
		rotation.y = lerp_angle(rotation.y, _way * 1.05 if walking else 0.15, minf(delta * 2.0, 1.0))
		var swing := sin(step) if walking else 0.0
		legs[0].rotation.x = swing * 0.45
		legs[1].rotation.x = -swing * 0.3
		body.rotation = Vector3(0.1 + absf(swing) * 0.05, 0, sin(step) * 0.07 if walking else sin(_time) * 0.03)
		arms[0].rotation.x = -0.1 + sin(_time * 2.1) * 0.14
		arms[1].rotation.x = 0.15 + sin(_time * 1.7 + 2.0) * 0.16
		head.rotation = Vector3(sin(_time * 0.9) * 0.1, sin(_time * 0.6) * 0.25, 0.18 + sin(_time * 1.3) * 0.12)
		_hop_head(delta)

	## Now and then the head jumps off, turns around once and lands where it was.
	func _hop_head(delta: float) -> void:
		_next_hop -= delta
		if _next_hop < 0.0:
			_next_hop = _rng.randf_range(8.0, 20.0)
			_hop = 0.0
		if _hop >= 0.0:
			_hop += delta / 0.9
			if _hop >= 1.0:
				_hop = -1.0
			else:
				head.rotation.y += _hop * TAU
		head.position.y = 1.26 + (sin(_hop * PI) * 0.55 if _hop >= 0.0 else 0.0)


## The lord of the undead: a crown of bones, a torn purple cape and a staff with a captured soul. About 2.5 m tall.
class Lord:
	extends Node3D

	var head: Node3D
	var arm: Node3D
	var soul: MeshInstance3D
	var light := OmniLight3D.new()
	## What he does, as in LordState.Doing, and how far he is with it; in the menu nothing.
	var doing := 0
	var progress := 0.0
	var side := 1.0
	var moving := 0.0
	var flash := 0.0
	## 0..1: falls apart.
	var fallen := 0.0
	var _cape: Array[Node3D] = []
	var _chest: Node3D
	var _material := MenuFigures.solid()
	var _time := 0.0

	func _init() -> void:
		var mat := _material
		mat.emission = Color.WHITE
		var glow := MenuFigures.glowing(MenuFigures.SOUL)
		var robe := Color("#2c2638")
		var dark := Color("#1d1926")
		var cape := Color("#57306b")
		var steel := Color("#4d5561")
		var gold := Color("#b08d45")
		var bone := MenuFigures.BONE
		# the robe down to the ground, in rags
		var skirt: Array[Array] = [[Vector3(0, 0.62, 0), Vector3(0.62, 0.86, 0.44), robe], [Vector3(0, 1.04, 0), Vector3(0.66, 0.1, 0.48), gold.darkened(0.35)],
			[Vector3(0, 1.04, 0.25), Vector3(0.16, 0.16, 0.04), bone], [Vector3(0, 0.6, 0.23), Vector3(0.2, 0.8, 0.03), dark]]
		for i: int in 5:
			skirt.append([Vector3(-0.28 + i * 0.14, 0.16 - (i % 2) * 0.05, 0), Vector3(0.12, 0.26 + (i % 2) * 0.1, 0.46), robe.darkened(0.1 * (i % 3))])
		MenuFigures.part(self, Vector3.ZERO, skirt, mat)
		var ribs: Array[Array] = [[Vector3(0, 0.32, 0), Vector3(0.68, 0.68, 0.4), dark], [Vector3(0, 0.34, 0.21), Vector3(0.07, 0.56, 0.05), bone]]
		for i: int in 4:
			ribs.append([Vector3(0, 0.14 + i * 0.13, 0.205), Vector3(0.36 + i * 0.05, 0.055, 0.05), bone.darkened(0.08 * (3 - i))])
		for side: float in [-1.0, 1.0]:
			ribs.append([Vector3(side * 0.42, 0.62, 0), Vector3(0.32, 0.2, 0.46), steel])
			ribs.append([Vector3(side * 0.46, 0.74, 0), Vector3(0.24, 0.08, 0.36), steel.lightened(0.12)])
			ribs.append([Vector3(side * 0.5, 0.86, 0), Vector3(0.08, 0.2, 0.08), bone])
			ribs.append([Vector3(side * 0.53, 1.0, 0), Vector3(0.05, 0.12, 0.05), bone.lightened(0.1)])
		_chest = MenuFigures.part(self, Vector3(0, 1.06, 0), ribs, mat)
		var face: Array[Array] = [
			[Vector3(0, 0.26, 0), Vector3(0.42, 0.36, 0.4), bone],
			[Vector3(0, 0.05, 0.03), Vector3(0.3, 0.1, 0.32), bone.darkened(0.12)],
			[Vector3(0, 0.11, 0.17), Vector3(0.24, 0.035, 0.03), dark],
			[Vector3(-0.1, 0.26, 0.195), Vector3(0.13, 0.12, 0.03), dark],
			[Vector3(0.1, 0.26, 0.195), Vector3(0.13, 0.12, 0.03), dark],
			[Vector3(0, 0.17, 0.2), Vector3(0.05, 0.06, 0.02), dark],
			# a hood behind the skull
			[Vector3(0, 0.24, -0.16), Vector3(0.54, 0.56, 0.2), robe],
			[Vector3(-0.25, 0.22, -0.03), Vector3(0.06, 0.5, 0.3), robe],
			[Vector3(0.25, 0.22, -0.03), Vector3(0.06, 0.5, 0.3), robe],
			[Vector3(0, 0.47, 0), Vector3(0.5, 0.07, 0.46), gold]]
		# the crown: finger bones of different lengths
		var long: Array[float] = [0.2, 0.3, 0.42, 0.26, 0.18]
		for i: int in 5:
			var x := -0.2 + i * 0.1
			face.append([Vector3(x, 0.5 + long[i] * 0.5, 0.17), Vector3(0.055, long[i], 0.055), bone.lightened(0.08)])
			face.append([Vector3(x, 0.5 + long[4 - i] * 0.35, -0.18), Vector3(0.055, long[4 - i] * 0.7, 0.055), bone.darkened(0.15)])
		head = MenuFigures.part(self, Vector3(0, 1.8, 0.04), face, mat)
		MenuFigures.part(head, Vector3.ZERO, [[Vector3(-0.1, 0.25, 0.215), Vector3(0.065, 0.055, 0.02), Color.WHITE],
			[Vector3(0.1, 0.25, 0.215), Vector3(0.065, 0.055, 0.02), Color.WHITE]], glow)
		# the left hand rests, the right one holds the staff
		MenuFigures.part(self, Vector3(-0.46, 1.62, 0), [[Vector3(0, -0.2, 0), Vector3(0.2, 0.44, 0.24), robe], [Vector3(0, -0.52, 0.04), Vector3(0.26, 0.26, 0.28), robe.darkened(0.15)],
			[Vector3(0, -0.7, 0.05), Vector3(0.12, 0.14, 0.14), bone]], mat).rotation.z = -0.12
		arm = MenuFigures.part(self, Vector3(0.46, 1.62, 0), [[Vector3(0.02, -0.16, 0.06), Vector3(0.2, 0.38, 0.24), robe], [Vector3(0.1, -0.32, 0.26), Vector3(0.24, 0.24, 0.36), robe.darkened(0.12)],
			[Vector3(0.14, -0.32, 0.49), Vector3(0.14, 0.14, 0.14), bone]], mat)
		var wood := Color("#4b3626")
		var staff := MenuFigures.part(arm, Vector3(0.14, -0.32, 0.5), [[Vector3(0, -0.1, 0), Vector3(0.07, 2.35, 0.07), wood], [Vector3(0, 0.5, 0), Vector3(0.1, 0.08, 0.1), gold],
			[Vector3(-0.17, 1.12, 0), Vector3(0.28, 0.07, 0.08), bone], [Vector3(0.17, 1.12, 0), Vector3(0.28, 0.07, 0.08), bone],
			[Vector3(-0.29, 1.32, 0), Vector3(0.07, 0.36, 0.08), bone], [Vector3(0.29, 1.32, 0), Vector3(0.07, 0.36, 0.08), bone],
			[Vector3(-0.22, 1.52, 0), Vector3(0.12, 0.07, 0.08), bone.lightened(0.1)], [Vector3(0.22, 1.52, 0), Vector3(0.12, 0.07, 0.08), bone.lightened(0.1)]], mat)
		soul = MenuFigures.part(staff, Vector3(0, 1.36, 0), [[Vector3.ZERO, Vector3(0.2, 0.2, 0.2), Color.WHITE], [Vector3(0.02, 0.15, 0), Vector3(0.11, 0.12, 0.11), Color.WHITE],
			[Vector3(-0.02, 0.25, 0), Vector3(0.05, 0.1, 0.05), Color.WHITE]], glow)
		light.light_color = MenuFigures.SOUL
		light.omni_range = 7.0
		light.omni_attenuation = 1.2
		light.position = Vector3(0, 1.46, 0.45)
		staff.add_child(light)  # not to the soul: that one turns around
		for i: int in 5:
			var long_cape := 1.5 - (i % 2) * 0.16
			_cape.append(MenuFigures.part(self, Vector3(-0.4 + i * 0.2, 1.7, -0.26), [[Vector3(0, -long_cape * 0.5, 0), Vector3(0.2, long_cape, 0.06), cape.darkened(0.12 * (i % 2))]], mat))

	func _process(delta: float) -> void:
		_time += delta
		_chest.scale.y = 1.0 + sin(_time * 1.1) * 0.012
		head.rotation = Vector3(sin(_time * 0.7) * 0.03, sin(_time * 0.33) * 0.22, 0)
		arm.rotation.z = sin(_time * 0.8) * 0.015
		soul.position.y = 1.36 + sin(_time * 2.0) * 0.03
		soul.rotation.y = _time * 1.2
		light.light_energy = 1.3 + sin(_time * 5.0) * 0.12 + sin(_time * 8.3) * 0.1
		for i: int in _cape.size():
			_cape[i].rotation.x = 0.16 + moving * 0.45 + sin(_time * 1.6 + i * 0.7) * 0.07
			_cape[i].rotation.z = (i - 2) * 0.05
		_act()

	## 0 = stands, 1 = lies in pieces.
	func show_fall(how_much: float) -> void:
		if fallen > 0.0 and how_much <= 0.0:
			head.position = Vector3(0, 1.8, 0.04)
			soul.scale = Vector3.ONE
		fallen = how_much

	func _act() -> void:
		_material.emission_enabled = flash > 0.0
		_material.emission_energy_multiplier = flash * 0.8
		arm.rotation.x = 0.0
		arm.rotation.y = 0.0
		arm.position.y = 1.62
		match doing:
			1:  # the staff goes around, from one side to the other
				var back := smoothstep(0.0, 0.3, progress) * (1.0 - smoothstep(0.75, 1.0, progress))
				arm.rotation.x = 1.15 * back
				arm.rotation.y = side * lerpf(-1.5, 1.4, smoothstep(0.25, 0.7, progress)) * back
				rotation.y += arm.rotation.y * 0.35
			2:  # pushes the staff ahead
				arm.rotation.x = 0.7 * smoothstep(0.2, 0.45, progress) * (1.0 - smoothstep(0.7, 1.0, progress)) - 0.4 * smoothstep(0.0, 0.2, progress) * (1.0 - smoothstep(0.2, 0.45, progress))
				light.light_energy += 4.0 * sin(progress * PI)
			3:  # lifts it up
				arm.position.y = 1.62 + 0.45 * sin(progress * PI)
				light.light_energy += 5.0 * sin(progress * PI)
		if fallen > 0.0:
			rotation.x = -1.45 * fallen * fallen
			head.position = Vector3(0.5 * fallen, 1.8, 0.04 + 0.5 * fallen)
			head.rotation.z = fallen * 5.0
			light.light_energy *= 1.0 - fallen
			soul.scale = Vector3.ONE * maxf(1.0 - fallen, 0.01)
		else:
			position.y += absf(sin(_time * 7.0)) * 0.06 * moving
