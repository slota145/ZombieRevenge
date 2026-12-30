class_name FieldView
extends Node3D
## The picture of the Field: a glade by moonlight, a wood, a village with lit windows, and the open grave the lord comes from.

var _material := ShaderMaterial.new()


## Trees and houses in front of him become see-through.
func show_lord(at: Vector3) -> void:
	_material.set_shader_parameter("lord", at + Vector3(0, 1.2, 0))


func show_field(field: Field) -> void:
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("#dfe0ee")
	moon.light_energy = 1.05
	moon.rotation = Vector3(-0.9, 0.7, 0)
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 55.0
	add_child(moon)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#141a2c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#838bab")
	env.ambient_light_energy = 0.65
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color("#1b2338")
	env.fog_depth_begin = 24.0
	env.fog_depth_end = 70.0
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.glow_hdr_threshold = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

	var b := MeshBuilder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	_ground(b, field, rng)
	for h: Array in Field.HOUSES:
		_house(b, Vector3(h[0], 0, h[1]), h[2], h[3], rng)
	for i: int in Field.THINGS.size():
		var t: Array = Field.THINGS[i]
		_thing(b, Vector3(t[0], 0, t[1]), t[2], t[3], i, rng)
	for t: Vector2 in field.trees:
		_tree(b, Vector3(t.x, 0, t.y), rng)
	# a wood nobody can get through all around
	for i: int in 190:
		var a := i / 190.0 * TAU
		var r := field.half_wide + rng.randf_range(1.0, 7.0)
		var side := Vector2(cos(a), sin(a))
		side *= r / maxf(absf(side.x), absf(side.y))
		_tree(b, Vector3(side.x, 0, side.y), rng)
	_grave(b, Field.START + Vector3(0, 0, 1.5))
	var node := MeshInstance3D.new()
	node.mesh = MenuFigures.mesh_of(b)
	_material.shader = preload("res://assets/shaders/field.gdshader")
	node.material_override = _material
	add_child(node)
	_windows()


func _ground(b: MeshBuilder, field: Field, rng: RandomNumberGenerator) -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.07
	var edge := int(field.half_wide) + 10
	for i: int in range(-edge, edge):
		for j: int in range(-edge, edge):
			var n := noise.get_noise_2d(i, j)
			var bend := sin(j * 0.13) * 2.5
			var color := Color("#50664a") if n < 0.25 else Color("#5d7048")
			if absf(i - bend) < 1.6 and j > -18 or Vector2(i, j + 19).length() < 7.0 + n * 4.0:
				color = Color("#7b6c55")  # the path and the square of the village
			elif i > -36 and i < -22 and j > -8 and j < 2:
				color = Color("#8f7a45") if j % 2 else Color("#6d5a3c")  # a field of grain
				if j % 2:
					for k: int in 3:
						var at := Vector3(i + 0.15 + k * 0.3, 0, j + rng.randf_range(0.3, 0.7))
						b.box(at, at + Vector3(0.08, rng.randf_range(0.35, 0.6), 0.08), Color("#c9a94f").darkened(rng.randf() * 0.2))
			b.top(i, 0.0, j, 1.0, color.darkened(rng.randf() * 0.1))
			if color.g > color.r and rng.randf() < 0.3:
				var at := Vector3(i + rng.randf(), 0, j + rng.randf())
				b.box(at, at + Vector3(0.06, rng.randf_range(0.1, 0.32), 0.06), Color("#6c8455").darkened(rng.randf() * 0.2))


func _house(b: MeshBuilder, at: Vector3, half_x: float, half_z: float, rng: RandomNumberGenerator) -> void:
	var plaster := Color("#b8a685").darkened(rng.randf() * 0.12)
	var beam := Color("#4f3826")
	var roof := ([Color("#8a5a35"), Color("#7a4438"), Color("#85703f")] as Array[Color])[rng.randi() % 3]
	b.box(at + Vector3(-half_x, 0, -half_z), at + Vector3(half_x, 0.4, half_z), Color("#7f7f86"))
	b.box(at + Vector3(-half_x + 0.1, 0.4, -half_z + 0.1), at + Vector3(half_x - 0.1, 2.4, half_z - 0.1), plaster)
	for x: float in [-half_x, -half_x * 0.35, half_x * 0.35 - 0.2, half_x - 0.2]:
		for z: float in [-half_z, half_z - 0.2]:
			b.box(at + Vector3(x, 0.4, z), at + Vector3(x + 0.2, 2.4, z + 0.2), beam)
	b.box(at + Vector3(-half_x, 2.3, -half_z), at + Vector3(half_x, 2.5, half_z), beam)
	var steps := 6
	for k: int in steps:  # the roof, with the gable filled in
		var in_z := (half_z + 0.4) * k / steps
		b.box(at + Vector3(-half_x - 0.4, 2.45 + k * 0.38, -half_z - 0.4 + in_z), at + Vector3(half_x + 0.4, 2.86 + k * 0.38, half_z + 0.4 - in_z), roof.darkened(0.05 * (k % 2) + rng.randf() * 0.04))
	b.box(at + Vector3(half_x * 0.4, 3.0, -0.4), at + Vector3(half_x * 0.4 + 0.7, 5.3, 0.3), Color("#77757c"))
	b.box(at + Vector3(-0.45, 0.2, half_z - 0.05), at + Vector3(0.45, 1.9, half_z + 0.06), Color("#5d3f29"))


func _windows() -> void:
	var b := MeshBuilder.new()
	for h: Array in Field.HOUSES:
		for x: float in [-0.65, 0.65]:
			var at := Vector3(h[0] + x * float(h[2]), 1.3, float(h[1]) + float(h[3]))
			b.box(at + Vector3(-0.32, 0, -0.1), at + Vector3(0.32, 0.65, 0.03), Color.WHITE)
		for z: float in [-0.4, 0.4]:
			for side: float in [-1.0, 1.0]:
				var at := Vector3(h[0] + side * float(h[2]), 1.3, float(h[1]) + z * float(h[3]))
				b.box(at + Vector3(-0.12, 0, -0.28), at + Vector3(0.12, 0.6, 0.28), Color.WHITE)
	var node := MeshInstance3D.new()
	node.mesh = MenuFigures.mesh_of(b)
	node.material_override = MenuFigures.glowing(Color("#ffc869"), 0.8)
	add_child(node)


func _thing(b: MeshBuilder, at: Vector3, half: float, high: float, number: int, rng: RandomNumberGenerator) -> void:
	if number == 0:  # the well
		b.box(at + Vector3(-half, 0, -half), at + Vector3(half, 0.8, half), Color("#83838c"))
		b.box(at + Vector3(-half + 0.25, 0.8, -half + 0.25), at + Vector3(half - 0.25, 0.82, half - 0.25), Color("#1d2a3a"))
		for x: float in [-half + 0.05, half - 0.2]:
			b.box(at + Vector3(x, 0.8, -0.1), at + Vector3(x + 0.15, 2.3, 0.1), Color("#5a412c"))
		for k: int in 3:
			b.box(at + Vector3(-half - 0.2, 2.2 + k * 0.22, -0.8 + k * 0.27), at + Vector3(half + 0.2, 2.44 + k * 0.22, 0.8 - k * 0.27), Color("#7a4438"))
	elif number % 2:  # hay
		for k: int in 4:
			var w := half * (1.05 - k * 0.2)
			b.box(at + Vector3(-w, k * high * 0.32, -w), at + Vector3(w, (k + 1) * high * 0.32, w), Color("#c4a653").darkened(rng.randf() * 0.15))
	else:  # a cart
		b.box(at + Vector3(-half, 0.5, -half * 0.6), at + Vector3(half, 0.65, half * 0.6), Color("#6d4f34"))
		for z: float in [-half * 0.6, half * 0.6 - 0.1]:
			b.box(at + Vector3(-half, 0.65, z), at + Vector3(half, 1.05, z + 0.1), Color("#7d5c3d"))
			b.box(at + Vector3(-0.4, 0, z - 0.1), at + Vector3(0.4, 0.8, z), Color("#4a3524"))
		b.box(at + Vector3(half, 0.5, -0.05), at + Vector3(half + 1.2, 0.6, 0.05), Color("#6d4f34"))


func _tree(b: MeshBuilder, at: Vector3, rng: RandomNumberGenerator) -> void:
	var tall := rng.randf_range(3.6, 6.2)
	b.box(at + Vector3(-0.22, 0, -0.22), at + Vector3(0.22, tall * 0.4, 0.22), Color("#463629"))
	var green := Color("#37543f").darkened(rng.randf() * 0.2)
	for k: int in 4:
		var w := 1.45 - k * 0.35
		b.box(at + Vector3(-w, tall * (0.32 + k * 0.17), -w), at + Vector3(w, tall * (0.47 + k * 0.17), w), green.lightened(k * 0.03))


func _grave(b: MeshBuilder, at: Vector3) -> void:
	b.box(at + Vector3(-0.7, 0, -1.0), at + Vector3(0.7, 0.02, 1.2), Color("#120f14"))
	b.box(at + Vector3(-0.6, 0, 1.4), at + Vector3(0.6, 1.3, 1.65), Color("#7d8494"))
	for i: int in 12:
		var p := at + Vector3((1.0 if i % 2 else -1.0) * (1.0 + (i % 3) * 0.12), 0, -1.0 + i * 0.2)
		b.box(p - Vector3(0.22, 0, 0.18), p + Vector3(0.22, 0.2 + (i % 4) * 0.06, 0.18), Color("#4a3a2e").darkened((i % 3) * 0.06))
