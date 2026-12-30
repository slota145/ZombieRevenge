class_name FieldView
extends Node3D
## The picture of the Field: a wood by moonlight, farms at dusk or a city at night, houses with lit windows, bells, the place of the boss, the
## open grave or the gate the lord comes from, and the gate he leaves through.

var _material := ShaderMaterial.new()
var _field: Field
var _parts: Dictionary[Vector2i, MeshBuilder] = {}
var _flames: Dictionary[Vector2, Node3D] = {}
var _chests: Dictionary[Vector2, Node3D] = {}
var _bells: Dictionary[Vector2, Node3D] = {}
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

	if field.place == Field.Place.FARMS:  # the last light of the day
		moon.light_color = Color("#f2c9a0")
		moon.rotation = Vector3(-0.65, -0.8, 0)
		env.background_color = Color("#33202e")
		env.ambient_light_color = Color("#96809c")
		env.fog_light_color = Color("#46293a")

	elif field.place == Field.Place.CITY:  # smoke over the roofs, warm windows
		moon.light_color = Color("#cfd6f2")
		moon.rotation = Vector3(-1.05, 0.5, 0)
		env.background_color = Color("#17172a")
		env.ambient_light_color = Color("#8a86ac")
		env.fog_light_color = Color("#211f38")
		_material.set_shader_parameter("hole", 5.0)

	_field = field
	var build := _town_house if field.place == Field.Place.CITY else _house
	for h: Array in field.houses:
		build.call(_part_at(h[0], h[1]), Vector3(h[0], 0, h[1]), h[2], h[3])
	for t: Array in field.things:
		_thing(_part_at(t[1], t[2]), t[0], Vector3(t[1], 0, t[2]), t[3], t[4])
	_ground()
	for t: Vector2 in field.trees:
		_tree(_part_at(t.x, t.y), Vector3(t.x, 0, t.y))
	# a wood nobody can get through all around, or the walls of the city
	var wide := field.half_wide
	var deep := field.near
	if field.place == Field.Place.CITY:
		_walls(wide, deep)
	for side: float in ([] if field.place == Field.Place.CITY else [-1.0, 1.0]):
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
	if field.place == Field.Place.WOOD:
		_grave(_part_at(field.start.x, field.start.z), field.start + Vector3(0, 0, 1.5))
	else:
		show_gate(Vector2(field.start.x, field.start.z + 5.2))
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
	for at: Vector2 in field.bells:
		var bell := MenuFigures.part(self, Vector3(at.x, 3.35, at.y), [[Vector3(0, -0.18, 0), Vector3(0.36, 0.3, 0.36), Color("#c89a3a")], [Vector3(0, -0.42, 0), Vector3(0.56, 0.2, 0.56), Color("#dcae48")],
			[Vector3(0, -0.58, 0), Vector3(0.14, 0.14, 0.14), Color("#6b5327")]], MenuFigures.solid())
		_bells[at] = bell

	if flames:
		for g: Vector2 in field.graves:
			_flames[g] = MenuFigures.part(self, Vector3(g.x, 0, g.y + 1.0), [[Vector3(0, 0.3, 0), Vector3(0.2, 0.22, 0.2), Color.WHITE], [Vector3(0.02, 0.48, 0), Vector3(0.11, 0.18, 0.11), Color.WHITE],
				[Vector3(-0.02, 0.62, 0), Vector3(0.05, 0.12, 0.05), Color.WHITE]], MenuFigures.glowing(MenuFigures.SOUL, 0.9))


## An arch of old stones with the light of souls in it.
func show_gate(at: Vector2) -> void:
	var stone := Color("#6d7383")
	var boxes: Array[Array] = [[Vector3(0, 3.1, 0), Vector3(3.0, 0.5, 0.7), stone], [Vector3(0, 3.5, 0), Vector3(1.6, 0.35, 0.6), stone.darkened(0.15)], [Vector3(0, 0.06, 0), Vector3(3.2, 0.12, 1.4), stone.darkened(0.25)]]
	for side: float in [-1.0, 1.0]:
		for k: int in 4:
			boxes.append([Vector3(side * 1.25, 0.4 + k * 0.72, 0), Vector3(0.62 - 0.05 * (k % 2), 0.68, 0.62), stone.darkened(0.08 * (k % 3))])
	MenuFigures.part(self, Vector3(at.x, 0, at.y), boxes, MenuFigures.solid())
	MenuFigures.part(self, Vector3(at.x, 0, at.y), [[Vector3(0, 1.45, 0), Vector3(1.9, 2.8, 0.08), Color.WHITE]], MenuFigures.glowing(MenuFigures.SOUL, 0.7))
	var light := OmniLight3D.new()
	light.light_color = MenuFigures.SOUL
	light.omni_range = 9.0
	light.light_energy = 1.8
	light.position = Vector3(at.x, 2.0, at.y + 1.0)
	add_child(light)


func ring_bell(at: Vector2) -> void:
	if _bells.has(at):
		var t := create_tween()
		for turned: float in [0.6, -0.5, 0.35, -0.2, 0.0]:
			t.tween_property(_bells[at], "rotation:x", turned, 0.22).set_trans(Tween.TRANS_SINE)


## It falls down and stays there.
func break_bell(at: Vector2) -> void:
	if _bells.has(at):
		var t := create_tween().set_parallel()
		t.tween_property(_bells[at], "position", Vector3(at.x + 0.3, 0.45, at.y + 1.3), 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		t.tween_property(_bells[at], "rotation", Vector3(1.4, 0.5, 0.3), 0.4)
		_bells.erase(at)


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
			if _field.place == Field.Place.CITY and not _field.beds.any(func(r: Rect2) -> bool: return r.has_point(at)):
				_cobbles(b, i, j, n)
				continue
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
			for r: Rect2 in _field.beds:
				if r.has_point(at):
					grass = false
					color = Color("#5b4534") if j % 2 else Color("#4a392c")
					if j % 2:
						var m := Vector3(i + 0.5, 0, j + 0.5)
						if (i / 3) % 2:  # pumpkins
							b.box(m - Vector3(0.24, 0, 0.24), m + Vector3(0.24, 0.34, 0.24), Color("#d07a2c").darkened(_rng.randf() * 0.2))
							b.box(m + Vector3(-0.05, 0.34, -0.05), m + Vector3(0.05, 0.46, 0.05), Color("#53703a"))
						else:
							b.box(m - Vector3(0.28, 0, 0.28), m + Vector3(0.28, 0.16, 0.28), Color("#5d8a4a").darkened(_rng.randf() * 0.2))
							b.box(m + Vector3(-0.17, 0.16, -0.17), m + Vector3(0.17, 0.32, 0.17), Color("#93bd6b"))
			b.top(i, 0.0, j, 1.0, color.darkened(_rng.randf() * 0.1))
			if grass and _rng.randf() < 0.22:
				var stalk := Vector3(i + _rng.randf(), 0, j + _rng.randf())
				b.box(stalk, stalk + Vector3(0.06, _rng.randf_range(0.1, 0.32), 0.06), Color("#6c8455").darkened(_rng.randf() * 0.2))
			elif grass and not farm and _rng.randf() < 0.012:  # a mushroom
				var m := Vector3(i + _rng.randf(), 0, j + _rng.randf())
				b.box(m, m + Vector3(0.08, 0.16, 0.08), Color("#d9cfb4"))
				b.box(m + Vector3(-0.08, 0.16, -0.08), m + Vector3(0.16, 0.25, 0.16), Color("#b0452f"))


func _cobbles(b: MeshBuilder, i: int, j: int, n: float) -> void:
	var at := Vector2(i + 0.5, j + 0.5)
	var color := Color("#6f6d79") if n > 0.15 else Color("#66646f")
	if at.distance_to(_field.lair) < 9.0 + n * 2.0:
		color = Color("#7a6a63")
	elif absf(fposmod(at.x + 15.0, Field.PIECE) - 15.0) < 1.6:  # the gutter of a wide street
		color = Color("#7b7884")
	b.top(i, 0.0, j, 1.0, color.darkened(_rng.randf() * 0.16))
	if _rng.randf() < 0.3:  # a stone that sticks out
		var stone := Vector3(i + _rng.randf_range(0.0, 0.6), 0, j + _rng.randf_range(0.0, 0.6))
		b.box(stone, stone + Vector3(0.4, 0.05, 0.3), color.lightened(0.07))
	elif _rng.randf() < 0.03:
		var straw := Vector3(i + _rng.randf(), 0, j + _rng.randf())
		b.box(straw, straw + Vector3(0.5, 0.06, 0.12), Color("#a8905a"))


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


## Two floors, the upper one a bit wider, and a steep roof across the street or along it.
func _town_house(b: MeshBuilder, at: Vector3, half_x: float, half_z: float) -> void:
	var plaster := ([Color("#b9ab92"), Color("#a58f86"), Color("#8f9a9c"), Color("#b39a6b"), Color("#9a7d72")] as Array[Color])[_rng.randi() % 5].darkened(_rng.randf() * 0.1)
	var beam := Color("#43301f")
	var roof := ([Color("#6a4640"), Color("#4d5568"), Color("#74503a")] as Array[Color])[_rng.randi() % 3]
	b.box(at + Vector3(-half_x + 0.12, 0, -half_z + 0.12), at + Vector3(half_x - 0.12, 0.9, half_z - 0.12), Color("#75757f").darkened(_rng.randf() * 0.1))
	b.box(at + Vector3(-half_x + 0.15, 0.9, -half_z + 0.15), at + Vector3(half_x - 0.15, 2.1, half_z - 0.15), plaster.darkened(0.12))
	b.box(at + Vector3(-half_x, 2.05, -half_z), at + Vector3(half_x, 2.25, half_z), beam)
	b.box(at + Vector3(-half_x + 0.05, 2.25, -half_z + 0.05), at + Vector3(half_x - 0.05, 3.7, half_z - 0.05), plaster)
	b.box(at + Vector3(-half_x, 3.6, -half_z), at + Vector3(half_x, 3.75, half_z), beam)
	for x: float in [-half_x, half_x - 0.18]:
		for z: float in [-half_z, half_z - 0.18]:
			b.box(at + Vector3(x, 2.25, z), at + Vector3(x + 0.18, 3.6, z + 0.18), beam)
	for k: int in [1, 2]:
		var x := lerpf(-half_x, half_x - 0.18, k / 3.0)
		var z := lerpf(-half_z, half_z - 0.18, k / 3.0)
		b.box(at + Vector3(x, 2.25, -half_z), at + Vector3(x + 0.18, 3.6, half_z), beam)
		b.box(at + Vector3(-half_x, 2.25, z), at + Vector3(half_x, 3.6, z + 0.18), beam)
	b.box(at + Vector3(-0.45, 0.0, half_z - 0.15), at + Vector3(0.45, 1.75, half_z - 0.04), Color("#54371f"))
	b.box(at + Vector3(-half_x + 0.04, 0.0, -0.45), at + Vector3(half_x - 0.04, 1.75, 0.45), Color("#54371f"))
	var steps := 5
	for k: int in steps:
		var into := (minf(half_x, half_z) + 0.15) * k / steps
		var low := at + Vector3(-half_x - 0.15, 3.75 + k * 0.4, -half_z - 0.15)
		var up := at + Vector3(half_x + 0.15, 4.17 + k * 0.4, half_z + 0.15)
		if half_x > half_z:
			low.z += into
			up.z -= into
		else:
			low.x += into
			up.x -= into
		b.box(low, up, roof.darkened(0.06 * (k % 2) + _rng.randf() * 0.04))
	b.box(at + Vector3(half_x * 0.3, 4.2, -half_z * 0.5 - 0.3), at + Vector3(half_x * 0.3 + 0.6, 6.3, -half_z * 0.5 + 0.3), Color("#6a5550"))


## The wall of the city with its battlements and towers.
func _walls(wide: float, deep: float) -> void:
	var stone := Color("#6b6e7c")
	for side: float in [-1.0, 1.0]:
		for n: int in int(deep * 2.0 / 3.0):
			var z := -deep + n * 3.0
			var x := side * (wide + 0.9)
			var b := _part_at(x, z)
			b.box(Vector3(x - 0.9, 0, z), Vector3(x + 0.9, 3.6, z + 3.0), stone.darkened(_rng.randf() * 0.12))
			b.box(Vector3(x - 0.9, 3.6, z + 0.3), Vector3(x + 0.9, 4.3, z + 1.7), stone.darkened(0.08))
		for n: int in int(wide * 2.0 / 3.0):
			var x := -wide + n * 3.0
			var z := side * (deep + 0.9)
			var b := _part_at(x, z)
			b.box(Vector3(x, 0, z - 0.9), Vector3(x + 3.0, 3.6, z + 0.9), stone.darkened(_rng.randf() * 0.12))
			b.box(Vector3(x + 0.3, 3.6, z - 0.9), Vector3(x + 1.7, 4.3, z + 0.9), stone.darkened(0.08))
		for z: float in [-deep, -deep * 0.33, deep * 0.33, deep]:
			var at := Vector3(side * (wide + 1.6), 0, z)
			var b := _part_at(at.x, at.z)
			b.box(at + Vector3(-1.5, 0, -1.5), at + Vector3(1.5, 5.6, 1.5), stone.darkened(0.15))
			for k: int in 4:
				b.box(at + Vector3(-1.8 + k * 0.42, 5.6 + k * 0.5, -1.8 + k * 0.42), at + Vector3(1.8 - k * 0.42, 6.1 + k * 0.5, 1.8 - k * 0.42), Color("#4d5568").darkened(0.06 * (k % 2)))


## Lit windows on both floors, some of them dark, and a lantern at every second house.
func _town_windows() -> void:
	var b := MeshBuilder.new()
	for h: Array in _field.houses:
		var hx: float = h[2]
		var hz: float = h[3]
		for y: float in [1.15, 2.65]:
			var out := 0.0 if y > 2.0 else -0.12
			for part: float in [-0.6, 0.0, 0.6]:
				if part == 0.0 and y < 2.0:
					continue
				for side: float in [-1.0, 1.0]:
					if _rng.randf() < 0.55:
						var at := Vector3(h[0] + part * hx, y, h[1] + side * (hz + out))
						b.box(at - Vector3(0.26, 0, 0.03), at + Vector3(0.26, 0.6, 0.03), Color.WHITE)
					if _rng.randf() < 0.55:
						var at := Vector3(h[0] + side * (hx + out), y, h[1] + part * hz)
						b.box(at - Vector3(0.03, 0, 0.26), at + Vector3(0.03, 0.6, 0.26), Color.WHITE)
		if _rng.randf() < 0.5:
			var lamp := Vector3(h[0] + (hx + 0.2) * (1.0 if _rng.randf() < 0.5 else -1.0), 1.85, h[1] + hz + 0.1)
			b.box(lamp - Vector3(0.13, 0.17, 0.13), lamp + Vector3(0.13, 0.17, 0.13), Color.WHITE)
	var node := MeshInstance3D.new()
	node.mesh = MenuFigures.mesh_of(b)
	node.material_override = MenuFigures.glowing(Color("#ffc869"), 0.8)
	add_child(node)


func _windows() -> void:
	if _field.place == Field.Place.CITY:
		_town_windows()
		return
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
	elif what == &"bell":
		var wood := Color("#5a412c")
		b.box(at + Vector3(-0.75, 0, -0.75), at + Vector3(0.75, 0.3, 0.75), Color("#7f7f86"))
		for x: float in [-0.6, 0.44]:
			for z: float in [-0.6, 0.44]:
				b.box(at + Vector3(x, 0.3, z), at + Vector3(x + 0.16, 3.6, z + 0.16), wood)
		b.box(at + Vector3(-0.6, 1.2, -0.58), at + Vector3(0.6, 1.34, -0.46), wood)
		b.box(at + Vector3(-0.6, 1.2, 0.46), at + Vector3(0.6, 1.34, 0.58), wood)
		b.box(at + Vector3(-0.6, 3.4, -0.08), at + Vector3(0.6, 3.56, 0.08), wood)
		for k: int in 4:
			var w := 1.0 - k * 0.25
			b.box(at + Vector3(-w, 3.6 + k * 0.24, -w), at + Vector3(w, 3.86 + k * 0.24, w), Color("#7a4438").darkened(0.06 * (k % 2)))
	elif what == &"mill":
		for k: int in 5:
			var w := half * (1.0 - k * 0.1)
			b.box(at + Vector3(-w, k * 1.1, -w), at + Vector3(w, (k + 1) * 1.1, w), (Color("#77757c") if k == 0 else Color("#b8a685")).darkened(_rng.randf() * 0.1))
		for k: int in 4:
			var w := half * (0.75 - k * 0.17)
			b.box(at + Vector3(-w, 5.5 + k * 0.4, -w), at + Vector3(w, 5.92 + k * 0.4, w), Color("#7a4438").darkened(0.05 * (k % 2)))
		b.box(at + Vector3(-0.45, 0, half - 0.05), at + Vector3(0.45, 1.7, half + 0.06), Color("#5d3f29"))
		_sails(at + Vector3(0, 4.7, half + 0.2))
	elif what == &"chapel":
		var stone := Color("#a9a7ae")
		b.box(at + Vector3(-half, 0, -half), at + Vector3(half, 0.5, half), Color("#77757c"))
		b.box(at + Vector3(-half + 0.2, 0.5, -half + 0.2), at + Vector3(half - 0.2, 3.4, half - 0.2), stone)
		for k: int in 7:
			var w := (half + 0.3) * (1.0 - k / 7.0)
			b.box(at + Vector3(-w, 3.4 + k * 0.4, -half - 0.3), at + Vector3(w, 3.82 + k * 0.4, half + 0.3), Color("#4e5a78").darkened(0.05 * (k % 2)))
		b.box(at + Vector3(-0.9, 0, half - 0.2), at + Vector3(0.9, 6.4, half + 1.2), stone.darkened(0.08))
		for k: int in 5:
			var w := 1.1 - k * 0.22
			b.box(at + Vector3(-w, 6.4 + k * 0.45, half + 0.5 - w), at + Vector3(w, 6.87 + k * 0.45, half + 0.5 + w), Color("#4e5a78").darkened(0.05 * (k % 2)))
		b.box(at + Vector3(-0.5, 0, half + 1.15), at + Vector3(0.5, 1.9, half + 1.26), Color("#5d3f29"))
		var sun: Array[Array] = [[Vector3(0, 4.6, half + 1.26), Vector3(0.7, 0.7, 0.08), Color.WHITE], [Vector3(0, 4.6, half + 1.24), Vector3(1.2, 0.16, 0.06), Color.WHITE], [Vector3(0, 4.6, half + 1.24), Vector3(0.16, 1.2, 0.06), Color.WHITE]]
		for side: float in [-1.0, 1.0]:
			sun.append([Vector3(side * half * 0.62, 1.9, half - 0.18), Vector3(0.5, 1.3, 0.1), Color.WHITE])
		MenuFigures.part(self, at, sun, MenuFigures.glowing(Color("#ffc869"), 0.8))
	elif what == &"apple":
		b.box(at + Vector3(-0.2, 0, -0.2), at + Vector3(0.2, 1.7, 0.2), Color("#5a4433"))
		var green := Color("#5c7a3d").darkened(_rng.randf() * 0.2)
		b.box(at + Vector3(-1.3, 1.5, -1.3), at + Vector3(1.3, 2.7, 1.3), green)
		b.box(at + Vector3(-0.95, 2.7, -0.95), at + Vector3(0.95, 3.4, 0.95), green.lightened(0.05))
		for k: int in 8:
			var side := Vector2.from_angle(k * TAU / 8.0 + 0.2)
			var p := at + Vector3(clampf(side.x * 1.8, -1.3, 1.3), 1.7 + (k * 5 % 8) * 0.12, clampf(side.y * 1.8, -1.3, 1.3))
			b.box(p - Vector3.ONE * 0.12, p + Vector3.ONE * 0.12, Color("#c23b2e"))
	elif what == &"hay" or what == &"kiln":
		for k: int in 4:
			var w := half * (1.05 - k * 0.2)
			b.box(at + Vector3(-w, k * high * 0.32, -w), at + Vector3(w, (k + 1) * high * 0.32, w), (Color("#c4a653") if what == &"hay" else Color("#4a403a")).darkened(_rng.randf() * 0.15))
	elif what == &"logs":
		for k: int in 3:
			b.box(at + Vector3(-half, 0, -0.75 + k * 0.5), at + Vector3(half, 0.4, -0.3 + k * 0.5), Color("#6b4d33").darkened(_rng.randf() * 0.2))
		for k: int in 2:
			b.box(at + Vector3(-half, 0.4, -0.5 + k * 0.5), at + Vector3(half, 0.78, -0.05 + k * 0.5), Color("#7a5a3c").darkened(_rng.randf() * 0.2))
	elif what == &"stand":  # where hunters wait for deer
		for x: float in [-half, half - 0.16]:
			for z: float in [-half, half - 0.16]:
				b.box(at + Vector3(x, 0, z), at + Vector3(x + 0.16, high, z + 0.16), Color("#5a412c"))
		b.box(at + Vector3(-half - 0.1, high * 0.55, -half - 0.1), at + Vector3(half + 0.1, high * 0.6, half + 0.1), Color("#7a5a3c"))
		for z: float in [-half, half - 0.08]:
			b.box(at + Vector3(-half, high * 0.6, z), at + Vector3(half, high * 0.78, z + 0.08), Color("#6b4d33"))
		b.box(at + Vector3(-half - 0.25, high, -half - 0.25), at + Vector3(half + 0.25, high + 0.18, half + 0.25), Color("#37543f"))
		for k: int in 5:
			b.box(at + Vector3(-0.3, 0.3 + k * high * 0.11, half), at + Vector3(0.3, 0.38 + k * high * 0.11, half + 0.1), Color("#7a5a3c"))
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
	elif what == &"stall":
		b.box(at + Vector3(-half, 0, -half * 0.6), at + Vector3(half, 0.95, half * 0.6), Color("#7a5a3c"))
		for k: int in 5:  # what they sell
			var x := -half + 0.2 + k * half * 0.4
			b.box(at + Vector3(x, 0.95, -0.35), at + Vector3(x + 0.28, 1.12, 0.35), ([Color("#b0452f"), Color("#c9a94f"), Color("#5d8a4a")] as Array[Color])[(k + int(at.x)) % 3 if at.x > 0.0 else k % 3])
		for x: float in [-half, half - 0.1]:
			b.box(at + Vector3(x, 0.95, -half * 0.6), at + Vector3(x + 0.1, 2.1, -half * 0.6 + 0.1), Color("#5a412c"))
		var cloth := ([Color("#8f3b3b"), Color("#3f5f86"), Color("#7d6a35")] as Array[Color])[_rng.randi() % 3]
		for k: int in 6:
			var x := -half - 0.15 + k * (half * 2.0 + 0.3) / 6.0
			b.box(at + Vector3(x, 2.05, -half * 0.75), at + Vector3(x + (half * 2.0 + 0.3) / 6.0, 2.2, half * 0.35), cloth if k % 2 else Color("#cfc6ad"))
	elif what == &"scaffold":
		b.box(at + Vector3(-half, 0, -half), at + Vector3(half, high - 0.15, half), Color("#4a3524"))
		for k: int in 6:
			b.box(at + Vector3(-half - 0.1, high - 0.15, -half - 0.1 + k * half * 0.35), at + Vector3(half + 0.1, high, -half + 0.45 + k * half * 0.31), Color("#7a5a3c").darkened(0.08 * (k % 2)))
		for k: int in 4:  # steps
			b.box(at + Vector3(half + k * 0.32, 0, -0.5), at + Vector3(half + (k + 1) * 0.32, high - (k + 1) * 0.3, 0.5), Color("#5a412c"))
		b.box(at + Vector3(-0.45, high, 0.3), at + Vector3(0.45, high + 0.55, 0.9), Color("#6b4d33"))  # the block
		b.box(at + Vector3(-0.2, high + 0.55, 0.3), at + Vector3(0.2, high + 0.57, 0.9), Color("#7d1f24"))
		b.box(at + Vector3(0.7, high, 0.4), at + Vector3(1.2, high + 0.4, 0.9), Color("#8a6a45"))  # a basket
		b.box(at + Vector3(-1.5, high, -1.3), at + Vector3(-1.3, high + 3.2, -1.1), Color("#4a3524"))
		b.box(at + Vector3(-1.5, high + 3.0, -1.3), at + Vector3(0.6, high + 3.2, -1.1), Color("#4a3524"))
		b.box(at + Vector3(0.35, high + 1.9, -1.24), at + Vector3(0.41, high + 3.0, -1.18), Color("#cbb98c"))
		b.box(at + Vector3(0.24, high + 1.6, -1.24), at + Vector3(0.52, high + 1.9, -1.18), Color("#cbb98c"))
	else:  # a cart
		b.box(at + Vector3(-half, 0.5, -half * 0.6), at + Vector3(half, 0.65, half * 0.6), Color("#6d4f34"))
		for z: float in [-half * 0.6, half * 0.6 - 0.1]:
			b.box(at + Vector3(-half, 0.65, z), at + Vector3(half, 1.05, z + 0.1), Color("#7d5c3d"))
			b.box(at + Vector3(-0.4, 0, z - 0.1), at + Vector3(0.4, 0.8, z), Color("#4a3524"))
		b.box(at + Vector3(half, 0.5, -0.05), at + Vector3(half + 1.2, 0.6, 0.05), Color("#6d4f34"))


func _sails(at: Vector3) -> void:
	var boxes: Array[Array] = [[Vector3.ZERO, Vector3(0.4, 0.4, 0.4), Color("#4a3524")]]
	for way: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN]:
		var across := Vector3(-way.y, way.x, 0)
		boxes.append([way * 1.5 + Vector3(0, 0, 0.1), way.abs() * 3.0 + across.abs() * 0.12 + Vector3(0, 0, 0.1), Color("#5a412c")])
		boxes.append([way * 1.8 + across * 0.36 + Vector3(0, 0, 0.1), way.abs() * 2.2 + across.abs() * 0.6 + Vector3(0, 0, 0.05), Color("#d2c7a6")])
	var sails := MenuFigures.part(self, at, boxes, MenuFigures.solid())
	sails.rotation.z = 0.4
	create_tween().set_loops().tween_property(sails, "rotation:z", TAU, 14.0).as_relative()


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
