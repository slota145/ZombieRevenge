class_name FieldView
extends Node3D
## The picture of the Field: a wood by moonlight, a farm with lit windows, the glade of the Huntsman, and the open grave the
## lord comes from.

var _material := ShaderMaterial.new()
var _field: Field
var _parts: Dictionary[Vector2i, MeshBuilder] = {}
var _flames: Dictionary[Vector2, Node3D] = {}
var _chests: Dictionary[Vector2, Node3D] = {}
var _rng := RandomNumberGenerator.new()


## Trees and houses in front of him become see-through.
func show_lord(at: Vector3) -> void:
	_material.set_shader_parameter("lord", at + Vector3(0, 1.2, 0))


## flames = small lights on the graves, when the lord can call old bones.
func show_field(field: Field, flames := false) -> void:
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

	_field = field
	for h: Array in field.houses:
		_house(_part_at(h[0], h[1]), Vector3(h[0], 0, h[1]), h[2], h[3])
	for t: Array in field.things:
		_thing(_part_at(t[1], t[2]), t[0], Vector3(t[1], 0, t[2]), t[3], t[4])
	_ground()
	for t: Vector2 in field.trees:
		_tree(_part_at(t.x, t.y), Vector3(t.x, 0, t.y))
	# a wood nobody can get through all around
	var wide := field.half_wide
	var deep := field.near
	for side: float in [-1.0, 1.0]:
		var z := -deep - 6.0
		while z < deep + 7.0:
			for k: int in 2:
				_tree(_part_at(side * wide, z), Vector3(side * (wide + 1.0 + k * 3.0 + _rng.randf() * 1.6), 0, z + _rng.randf()))
			z += 2.6
		var x := -wide
		while x < wide:
			for k: int in 2:
				_tree(_part_at(x, side * deep), Vector3(x + _rng.randf(), 0, side * (deep + 1.0 + k * 3.0 + _rng.randf() * 1.6)))
			x += 2.6
	_grave(_part_at(field.start.x, field.start.z), field.start + Vector3(0, 0, 1.5))
	_campfire(Vector3(field.lair.x + 2.0, 0, field.lair.y - 5.0))
	_material.shader = preload("res://assets/shaders/field.gdshader")
	for b: MeshBuilder in _parts.values():
		var node := MeshInstance3D.new()
		node.mesh = MenuFigures.mesh_of(b)
		node.material_override = _material
		add_child(node)
	_parts.clear()
	_windows()
	for c: Vector2 in field.chests:
		var chest := MenuFigures.part(self, Vector3(c.x, 0, c.y), [[Vector3(0, 0.3, 0), Vector3(0.9, 0.5, 0.6), Color("#6d4a2c")], [Vector3(0, 0.62, 0), Vector3(0.96, 0.18, 0.66), Color("#7f5835")],
			[Vector3(-0.3, 0.38, 0), Vector3(0.1, 0.7, 0.68), Color("#b08d45")], [Vector3(0.3, 0.38, 0), Vector3(0.1, 0.7, 0.68), Color("#b08d45")]], MenuFigures.solid())
		MenuFigures.part(chest, Vector3.ZERO, [[Vector3(0, 0.46, 0.33), Vector3(0.16, 0.2, 0.04), Color.WHITE], [Vector3(0, 1.5, 0), Vector3(0.05, 1.2, 0.05), Color.WHITE]], MenuFigures.glowing(MenuFigures.SOUL, 0.9))
		_chests[c] = chest

	if flames:
		for g: Vector2 in field.graves:
			_flames[g] = MenuFigures.part(self, Vector3(g.x, 0, g.y + 1.0), [[Vector3(0, 0.3, 0), Vector3(0.2, 0.22, 0.2), Color.WHITE], [Vector3(0.02, 0.48, 0), Vector3(0.11, 0.18, 0.11), Color.WHITE],
				[Vector3(-0.02, 0.62, 0), Vector3(0.05, 0.12, 0.05), Color.WHITE]], MenuFigures.glowing(MenuFigures.SOUL, 0.9))


func open_grave(at: Vector2) -> void:
	if _flames.has(at):
		_flames[at].queue_free()
		_flames.erase(at)


## The mesh of the piece of the world this place belongs to; pieces out of sight are not drawn.
func _part_at(x: float, z: float) -> MeshBuilder:
	var key := Vector2i(clampi(floori((x + _field.half_wide) / Field.PIECE), 0, Field.COLUMNS - 1), clampi(floori((z - _field.far) / Field.PIECE), 0, Field.ROWS - 1))
	if not _parts.has(key):
		_parts[key] = MeshBuilder.new()
	return _parts[key]


func open_chest(at: Vector2) -> void:
	if _chests.has(at):
		_chests[at].queue_free()
		_chests.erase(at)


func _ground() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.07
	var lair := _field.lair
	for i: int in range(-int(_field.half_wide) - 8, int(_field.half_wide) + 8):
		for j: int in range(int(_field.far) - 8, int(_field.near) + 8):
			var b := _part_at(i, j)
			var at := Vector2(i + 0.5, j + 0.5)
			var n := noise.get_noise_2d(i, j)
			var farm := _field.zone_at(at) == Field.Zone.FARM
			var color := Color("#5d7048") if n > 0.25 else Color("#50664a")
			if farm:
				color = Color("#6f7d4b") if n > 0.1 else Color("#64774c")
			var grass := true
			if absf(at.x - Field.road(at.y)) < 1.7 and at.y > lair.y + 6.0 or at.distance_to(lair) < 7.0 + n * 5.0:
				color = Color("#7b6c55")  # the road and the glade of the Huntsman
				grass = false
			for r: Rect2 in _field.grain:
				if r.has_point(at):
					grass = false
					color = Color("#8f7a45") if j % 2 else Color("#6d5a3c")
					if j % 2:
						for k: int in 3:
							var stalk := Vector3(i + 0.15 + k * 0.3, 0, j + _rng.randf_range(0.3, 0.7))
							b.box(stalk, stalk + Vector3(0.08, _rng.randf_range(0.35, 0.6), 0.08), Color("#c9a94f").darkened(_rng.randf() * 0.2))
			b.top(i, 0.0, j, 1.0, color.darkened(_rng.randf() * 0.1))
			if grass and _rng.randf() < 0.22:
				var stalk := Vector3(i + _rng.randf(), 0, j + _rng.randf())
				b.box(stalk, stalk + Vector3(0.06, _rng.randf_range(0.1, 0.32), 0.06), Color("#6c8455").darkened(_rng.randf() * 0.2))
			elif grass and not farm and _rng.randf() < 0.012:  # a mushroom
				var m := Vector3(i + _rng.randf(), 0, j + _rng.randf())
				b.box(m, m + Vector3(0.08, 0.16, 0.08), Color("#d9cfb4"))
				b.box(m + Vector3(-0.08, 0.16, -0.08), m + Vector3(0.16, 0.25, 0.16), Color("#b0452f"))


func _campfire(at: Vector3) -> void:
	var b := _part_at(at.x, at.z)
	for k: int in 6:
		var p := at + Vector3(cos(k * TAU / 6.0), 0, sin(k * TAU / 6.0)) * 0.7
		b.box(p - Vector3(0.18, 0, 0.18), p + Vector3(0.18, 0.22, 0.18), Color("#77757c"))
	MenuFigures.part(self, at, [[Vector3(0, 0.2, 0), Vector3(0.5, 0.35, 0.5), Color.WHITE], [Vector3(0.05, 0.5, 0), Vector3(0.28, 0.35, 0.28), Color.WHITE]], MenuFigures.glowing(Color("#ff9a3c"), 1.4))
	var light := OmniLight3D.new()
	light.light_color = Color("#ffa24d")
	light.omni_range = 11.0
	light.light_energy = 1.6
	light.position = at + Vector3(0, 1.4, 0)
	add_child(light)


func _house(b: MeshBuilder, at: Vector3, half_x: float, half_z: float) -> void:
	var plaster := Color("#b8a685").darkened(_rng.randf() * 0.12)
	var beam := Color("#4f3826")
	var roof := ([Color("#8a5a35"), Color("#7a4438"), Color("#85703f")] as Array[Color])[_rng.randi() % 3]
	b.box(at + Vector3(-half_x, 0, -half_z), at + Vector3(half_x, 0.4, half_z), Color("#7f7f86"))
	b.box(at + Vector3(-half_x + 0.1, 0.4, -half_z + 0.1), at + Vector3(half_x - 0.1, 2.4, half_z - 0.1), plaster)
	for x: float in [-half_x, -half_x * 0.35, half_x * 0.35 - 0.2, half_x - 0.2]:
		for z: float in [-half_z, half_z - 0.2]:
			b.box(at + Vector3(x, 0.4, z), at + Vector3(x + 0.2, 2.4, z + 0.2), beam)
	b.box(at + Vector3(-half_x, 2.3, -half_z), at + Vector3(half_x, 2.5, half_z), beam)
	var steps := 6
	for k: int in steps:  # the roof, with the gable filled in
		var in_z := (half_z + 0.4) * k / steps
		b.box(at + Vector3(-half_x - 0.4, 2.45 + k * 0.38, -half_z - 0.4 + in_z), at + Vector3(half_x + 0.4, 2.86 + k * 0.38, half_z + 0.4 - in_z), roof.darkened(0.05 * (k % 2) + _rng.randf() * 0.04))
	b.box(at + Vector3(half_x * 0.4, 3.0, -0.4), at + Vector3(half_x * 0.4 + 0.7, 5.3, 0.3), Color("#77757c"))
	b.box(at + Vector3(-0.45, 0.2, half_z - 0.05), at + Vector3(0.45, 1.9, half_z + 0.06), Color("#5d3f29"))


func _windows() -> void:
	var b := MeshBuilder.new()
	for h: Array in _field.houses:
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


func _thing(b: MeshBuilder, what: StringName, at: Vector3, half: float, high: float) -> void:
	if what == &"well":
		b.box(at + Vector3(-half, 0, -half), at + Vector3(half, 0.8, half), Color("#83838c"))
		b.box(at + Vector3(-half + 0.25, 0.8, -half + 0.25), at + Vector3(half - 0.25, 0.82, half - 0.25), Color("#1d2a3a"))
		for x: float in [-half + 0.05, half - 0.2]:
			b.box(at + Vector3(x, 0.8, -0.1), at + Vector3(x + 0.15, 2.3, 0.1), Color("#5a412c"))
		for k: int in 3:
			b.box(at + Vector3(-half - 0.2, 2.2 + k * 0.22, -0.8 + k * 0.27), at + Vector3(half + 0.2, 2.44 + k * 0.22, 0.8 - k * 0.27), Color("#7a4438"))
	elif what == &"hay" or what == &"kiln":
		for k: int in 4:
			var w := half * (1.05 - k * 0.2)
			b.box(at + Vector3(-w, k * high * 0.32, -w), at + Vector3(w, (k + 1) * high * 0.32, w), (Color("#c4a653") if what == &"hay" else Color("#4a403a")).darkened(_rng.randf() * 0.15))
	elif what == &"logs":
		for k: int in 3:
			b.box(at + Vector3(-half, 0, -0.75 + k * 0.5), at + Vector3(half, 0.4, -0.3 + k * 0.5), Color("#6b4d33").darkened(_rng.randf() * 0.2))
		for k: int in 2:
			b.box(at + Vector3(-half, 0.4, -0.5 + k * 0.5), at + Vector3(half, 0.78, -0.05 + k * 0.5), Color("#7a5a3c").darkened(_rng.randf() * 0.2))
	elif what == &"tent":
		for k: int in 6:
			var w := half * (1.0 - k / 6.0)
			b.box(at + Vector3(-w, k * high / 6.0, -half), at + Vector3(w, (k + 1) * high / 6.0, half), Color("#8c8265").darkened(0.06 * (k % 2)))
		b.box(at + Vector3(-0.25, 0, half - 0.02), at + Vector3(0.25, high * 0.6, half + 0.03), Color("#2a2520"))
	elif what == &"grave":
		var stone := Color("#7d8494").darkened(_rng.randf() * 0.2)
		b.box(at + Vector3(-half, 0, -0.14), at + Vector3(half, high * 0.8, 0.14), stone)
		b.box(at + Vector3(-half * 0.7, high * 0.8, -0.14), at + Vector3(half * 0.7, high, 0.14), stone)
		b.box(at + Vector3(-half, 0, 0.3), at + Vector3(half, 0.14, 1.8), Color("#4a3a2e"))
	else:  # a cart
		b.box(at + Vector3(-half, 0.5, -half * 0.6), at + Vector3(half, 0.65, half * 0.6), Color("#6d4f34"))
		for z: float in [-half * 0.6, half * 0.6 - 0.1]:
			b.box(at + Vector3(-half, 0.65, z), at + Vector3(half, 1.05, z + 0.1), Color("#7d5c3d"))
			b.box(at + Vector3(-0.4, 0, z - 0.1), at + Vector3(0.4, 0.8, z), Color("#4a3524"))
		b.box(at + Vector3(half, 0.5, -0.05), at + Vector3(half + 1.2, 0.6, 0.05), Color("#6d4f34"))


func _tree(b: MeshBuilder, at: Vector3) -> void:
	var tall := _rng.randf_range(3.6, 6.2)
	b.box(at + Vector3(-0.22, 0, -0.22), at + Vector3(0.22, tall * 0.4, 0.22), Color("#463629"))
	var green := Color("#37543f").darkened(_rng.randf() * 0.2)
	for k: int in 4:
		var w := 1.45 - k * 0.35
		b.box(at + Vector3(-w, tall * (0.32 + k * 0.17), -w), at + Vector3(w, tall * (0.47 + k * 0.17), w), green.lightened(k * 0.03))


func _grave(b: MeshBuilder, at: Vector3) -> void:
	b.box(at + Vector3(-0.7, 0, -1.0), at + Vector3(0.7, 0.02, 1.2), Color("#120f14"))
	b.box(at + Vector3(-0.6, 0, 1.4), at + Vector3(0.6, 1.3, 1.65), Color("#7d8494"))
	for i: int in 12:
		var p := at + Vector3((1.0 if i % 2 else -1.0) * (1.0 + (i % 3) * 0.12), 0, -1.0 + i * 0.2)
		b.box(p - Vector3(0.22, 0, 0.18), p + Vector3(0.22, 0.2 + (i % 4) * 0.06, 0.18), Color("#4a3a2e").darkened((i % 3) * 0.06))
