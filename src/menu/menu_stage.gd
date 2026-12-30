class_name MenuStage
extends Node3D
## The living picture behind the main menu: a graveyard at night, the lord with his staff, a few zombies shuffling
## around and, far away under the moon, the capital that is still asleep. Everything is made of boxes, in code.

const SQUARE := 0.5
## Half of the ground, in squares.
const WIDE := 44
const NEAR := 14
const FAR := 40
const SKY := Color("#0d1222")
const HAZE := Color("#26304a")

var camera := Camera3D.new()
var lord := MenuFigures.Lord.new()
var zombies: Array[MenuFigures.Zombie] = []
var _noise := FastNoiseLite.new()
var _mist: Array[MeshInstance3D] = []
var _time := 0.0


func _ready() -> void:
	_noise.seed = 4
	_noise.frequency = 0.09
	_light()
	_sky()
	_ground()
	_graves()
	_capital()
	_mist_and_souls()
	lord.position = Vector3(0, height(0.0, 0.0), 0)
	lord.rotation.y = -0.28
	add_child(lord)
	# [z, from, to]; the second one is Zbyszek
	var places: Array[Array] = [[-2.6, -5.0, -1.6], [1.5, -1.95, -1.3], [-4.6, 1.6, 7.0], [-6.5, -8.0, 3.0], [-1.4, 2.4, 5.5], [-9.0, -2.0, 9.0]]
	for i: int in places.size():
		var z := MenuFigures.Zombie.new(i, i == 1)
		z.from = places[i][1]
		z.to = places[i][2]
		z.speed = 0.25 + 0.06 * (i % 3)
		z.ground = height
		z.position = Vector3(lerpf(z.from, z.to, 0.5), 0, places[i][0])
		z.position.y = height(z.position.x, z.position.z)
		add_child(z)
		zombies.append(z)
	camera.fov = 40.0
	camera.position = Vector3(0, 2.0, 7.6)
	camera.rotation.x = -0.015
	add_child(camera)
	get_viewport().size_changed.connect(_frame)
	_frame()


## Keeps the lord on the right side of the screen, whatever its shape; the buttons are on the left.
func _frame() -> void:
	var size := get_viewport().get_visible_rect().size
	var half := camera.position.z * tan(deg_to_rad(camera.fov * 0.5)) * size.x / size.y
	camera.h_offset = -0.36 * half


## The top of the ground: steps of a quarter of a metre, with a mound under the lord.
func height(x: float, z: float) -> float:
	var cell := Vector2(floorf(x / SQUARE) + 0.5, floorf(z / SQUARE) + 0.5) * SQUARE
	var h := _noise.get_noise_2d(cell.x * 2.0, cell.y * 2.0) * 0.7
	h += 0.75 * smoothstep(2.6, 0.7, cell.length())
	h -= smoothstep(-8.0, -20.0, cell.y) * 1.2
	return snappedf(h, 0.25)


func _light() -> void:
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("#9fb6ef")
	moon.light_energy = 1.5
	moon.rotation = Vector3(-0.62, PI - 0.55, 0)  # from behind, so that everybody has a bright edge
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 30.0
	add_child(moon)
	var front := DirectionalLight3D.new()
	front.light_color = Color("#b9b4d6")
	front.light_energy = 1.0
	front.rotation = Vector3(-0.5, 0.5, 0)
	add_child(front)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#7079a0")
	env.ambient_light_energy = 0.8
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = HAZE
	env.fog_depth_begin = 9.0
	env.fog_depth_end = 95.0
	env.fog_density = 0.9
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)


## The haze over the horizon, stars and a square-edged moon.
func _sky() -> void:
	var haze := MeshBuilder.new()
	haze.quad(Vector3(-160, -14, -118), Vector3(160, -14, -118), Vector3(160, -14, -118), Vector3(-160, -14, -118), Vector3.BACK, HAZE)
	for i: int in 14:  # bands, lighter towards the ground
		var y := -14.0 + i * 5.0
		haze.quad(Vector3(-160, y, -118), Vector3(160, y, -118), Vector3(160, y + 5.0, -118), Vector3(-160, y + 5.0, -118), Vector3.BACK, HAZE.lerp(SKY, clampf(i / 13.0, 0.0, 1.0)))
	_far(haze)
	var stars := MeshBuilder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i: int in 170:
		var p := Vector3(rng.randf_range(-95, 95), rng.randf_range(8, 48), -116)
		var s := rng.randf_range(0.12, 0.32)
		stars.quad(p, p + Vector3(s, 0, 0), p + Vector3(s, s, 0), p + Vector3(0, s, 0), Vector3.BACK, Color("#cfd8ff").darkened(rng.randf() * 0.55))
	_far(stars)
	var moon := MeshBuilder.new()
	var middle := Vector3(12, 24, -112)
	var spots: Array[Vector3] = [Vector3(-3, 2, 2.4), Vector3(3, -3, 1.9), Vector3(2.5, 3.5, 1.3), Vector3(-2.5, -4, 1.2)]
	for x: int in range(-9, 10):
		for y: int in range(-9, 10):
			if Vector2(x, y).length() > 9.3:
				continue
			var color := Color("#f2edd2")
			for spot: Vector3 in spots:
				if Vector2(x - spot.x * 1.3, y - spot.y * 1.3).length() < spot.z * 1.3:
					color = Color("#cfc9b4")
			var p := middle + Vector3(x, y, 0) * 0.85
			moon.quad(p, p + Vector3(0.86, 0, 0), p + Vector3(0.86, 0.86, 0), p + Vector3(0, 0.86, 0), Vector3.BACK, color)
	_far(moon)


## Far things shine by themselves and no fog covers them.
func _far(b: MeshBuilder) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.disable_fog = true
	_add(b, m)


func _add(b: MeshBuilder, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = MenuFigures.mesh_of(b)
	node.material_override = material
	add_child(node)
	return node


func _ground() -> void:
	var b := MeshBuilder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i: int in range(-WIDE, WIDE):
		for j: int in range(-FAR, NEAR):
			var x := i * SQUARE
			var z := j * SQUARE
			var y := height(x + 0.1, z + 0.1)
			var bare := Vector2(x, z).length() < 1.7 or _noise.get_noise_2d(x * 3.0 + 90.0, z * 3.0) > 0.22
			var color := (Color("#574a3e") if bare else Color("#475443")).darkened(rng.randf() * 0.12)
			b.top(x, y, z, SQUARE, color)
			# the steps down to the neighbours
			var side := color.darkened(0.2)
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1)]:
				var low := height(x + 0.1 + d.x * SQUARE, z + 0.1 + d.y * SQUARE)
				if low >= y:
					continue
				var a := Vector3(x + (SQUARE if d.x > 0 else 0.0), low, z + (SQUARE if d.y > 0 else 0.0))
				var along := Vector3(0, 0, SQUARE) if d.x != 0 else Vector3(SQUARE, 0, 0)
				var up := Vector3(0, y - low, 0)
				b.quad(a, a + along, a + along + up, a + up, Vector3(d.x, 0, d.y), side)
			if not bare and rng.randf() < 0.4:  # grass
				var at := Vector3(x + rng.randf() * 0.4, y, z + rng.randf() * 0.4)
				b.box(at, at + Vector3(0.05, rng.randf_range(0.08, 0.24), 0.05), Color("#5b6b4c").darkened(rng.randf() * 0.25))
	_add(b, MenuFigures.solid())


func _graves() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var stone := Color("#7d8494")
	var b := MeshBuilder.new()
	for row: int in 5:
		for i: int in range(-7, 8):
			var x := i * 1.9 + rng.randf_range(-0.35, 0.35) + (row % 2) * 0.8
			var z := -3.4 - row * 2.7 + rng.randf_range(-0.3, 0.3)
			if rng.randf() < 0.25:
				continue
			_grave(b, Vector3(x, height(x, z), z), rng.randi() % 4, stone.darkened(rng.randf() * 0.25), rng)
	for at: Vector2 in [Vector2(-1.9, 0.4), Vector2(2.3, 0.9), Vector2(3.9, -1.9), Vector2(-3.6, -0.9)]:
		_grave(b, Vector3(at.x, height(at.x, at.y), at.y), rng.randi() % 4, stone, rng)
	for at: Vector2 in [Vector2(-7.5, -7.0), Vector2(5.4, -6.0), Vector2(11.0, -11.0), Vector2(-13.0, -12.0), Vector2(1.0, -15.0)]:
		_tree(b, Vector3(at.x, height(at.x, at.y), at.y), rng)
	# an iron fence behind the graves
	for i: int in range(-50, 51):
		var x := i * 0.38
		if i % 17 == 5:
			continue  # somebody has got out here
		var y := height(x, -17.0)
		b.box(Vector3(x, y, -17.0), Vector3(x + 0.07, y + 1.3, -16.93), Color("#2b2f3a"))
		b.box(Vector3(x, y + 1.0, -17.0), Vector3(x + 0.38, y + 1.06, -16.95), Color("#2b2f3a"))
	_add(b, MenuFigures.solid())


func _grave(b: MeshBuilder, at: Vector3, kind: int, color: Color, rng: RandomNumberGenerator) -> void:
	var moss := Color("#59704c")
	match kind:
		0:  # a round top
			b.box(at + Vector3(-0.32, -0.3, -0.09), at + Vector3(0.32, 0.62, 0.09), color)
			b.box(at + Vector3(-0.24, 0.62, -0.09), at + Vector3(0.24, 0.74, 0.09), color)
			b.box(at + Vector3(-0.18, 0.4, 0.09), at + Vector3(0.18, 0.45, 0.1), color.darkened(0.4))
			b.box(at + Vector3(-0.12, 0.28, 0.09), at + Vector3(0.12, 0.33, 0.1), color.darkened(0.4))
			b.box(at + Vector3(0.1, 0.0, 0.07), at + Vector3(0.33, 0.2, 0.11), moss)
		1:  # a cross
			b.box(at + Vector3(-0.08, -0.3, -0.07), at + Vector3(0.08, 0.95, 0.07), color)
			b.box(at + Vector3(-0.3, 0.55, -0.07), at + Vector3(0.3, 0.71, 0.07), color)
			b.box(at + Vector3(-0.2, -0.3, -0.16), at + Vector3(0.2, 0.12, 0.16), color.darkened(0.1))
		2:  # broken
			b.box(at + Vector3(-0.34, -0.3, -0.1), at + Vector3(0.1, 0.52, 0.1), color)
			b.box(at + Vector3(0.1, -0.3, -0.1), at + Vector3(0.34, 0.3, 0.1), color)
			b.box(at + Vector3(0.3, -0.1, 0.3), at + Vector3(0.62, 0.14, 0.5), color.darkened(0.1))
		3:  # an open grave: earth thrown up on both sides
			b.box(at + Vector3(-0.3, -0.3, -0.5), at + Vector3(0.3, 0.6, -0.34), color)
			b.box(at + Vector3(-0.36, -0.2, -0.3), at + Vector3(0.36, 0.015, 0.9), Color("#120f14"))
			for i: int in 9:
				var p := at + Vector3((0.5 if i % 2 else -0.5) + rng.randf_range(-0.1, 0.1), 0, -0.2 + i * 0.13)
				var s := rng.randf_range(0.1, 0.2)
				b.box(p + Vector3(-s, -0.3, -s), p + Vector3(s, s, s), Color("#4a3a2e").darkened(rng.randf() * 0.2))


func _tree(b: MeshBuilder, at: Vector3, rng: RandomNumberGenerator) -> void:
	var bark := Color("#2f2a33")
	var top := at + Vector3(rng.randf_range(-0.3, 0.3), 2.6, 0)
	b.beam(at - Vector3(0, 0.3, 0), top, 0.34, bark)
	for i: int in 6:
		var from := at.lerp(top, 0.5 + i * 0.1)
		var side := -1.0 if i % 2 else 1.0
		var elbow := from + Vector3(side * rng.randf_range(0.6, 1.1), rng.randf_range(0.2, 0.6), rng.randf_range(-0.4, 0.4))
		b.beam(from, elbow, 0.15, bark)
		b.beam(elbow, elbow + Vector3(side * rng.randf_range(-0.1, 0.4), rng.randf_range(0.5, 1.0), 0), 0.09, bark)
		b.beam(elbow, elbow + Vector3(side * 0.6, 0.15, 0), 0.07, bark)


## The city of people on its hill, with lights in the windows. The goal of the whole game.
func _capital() -> void:
	var b := MeshBuilder.new()
	var windows := MeshBuilder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var middle := Vector3(-9, -3.0, -62)
	var wall := Color("#3c4460")
	var roof := Color("#2f2a4a")
	for i: int in 7:  # the hill
		var r := 30.0 - i * 3.2
		b.box(middle + Vector3(-r, i * 0.9 - 4.0, -r * 0.4), middle + Vector3(r, i * 0.9, r * 0.4), Color("#232c3a"))
	var base := middle + Vector3(0, 5.4, 0)
	b.box(base + Vector3(-11, -1, 3.2), base + Vector3(11, 2.0, 4.0), wall)
	for i: int in 19:
		b.box(base + Vector3(-11 + i * 1.18, 2.0, 3.2), base + Vector3(-10.4 + i * 1.18, 2.5, 4.0), wall)
	# [x, z, half of the width, height]
	for t: Array in [[-11.0, 3.6, 1.1, 4.4], [11.0, 3.6, 1.1, 4.4], [-1.7, 3.8, 0.8, 3.6], [1.7, 3.8, 0.8, 3.6], [0.0, -1.0, 1.7, 11.0], [-3.4, -0.5, 1.3, 7.6], [3.4, -0.5, 1.3, 8.4],
			[-6.6, 0.5, 1.3, 4.2], [6.8, 0.5, 1.4, 4.8], [-8.8, 1.5, 0.9, 3.0], [9.0, 1.5, 0.9, 3.2]]:
		var at := base + Vector3(t[0], 0, t[1])
		var half: float = t[2]
		var high: float = t[3]
		b.box(at + Vector3(-half, -1, -half), at + Vector3(half, high, half), wall)
		for i: int in 5:  # the roof gets thinner upwards
			var w := half * (1.2 - i * 0.25)
			b.box(at + Vector3(-w, high + i * half * 0.5, -w), at + Vector3(w, high + (i + 1) * half * 0.5, w), roof)
		var y := 1.0
		while y < high - 0.6:
			for x: float in [-0.45, 0.45]:
				if rng.randf() < 0.55:
					var p := at + Vector3(x * half - 0.13, y, half + 0.03)
					windows.quad(p, p + Vector3(0.26, 0, 0), p + Vector3(0.26, 0.42, 0), p + Vector3(0, 0.42, 0), Vector3.BACK, Color.WHITE)
			y += 1.1
	_add(b, MenuFigures.solid())
	var lit := MenuFigures.glowing(Color("#ffc565"), 1.0)
	lit.disable_fog = true
	_add(windows, lit)


func _mist_and_souls() -> void:
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	var round_fade := GradientTexture2D.new()
	round_fade.gradient = fade
	round_fade.fill = GradientTexture2D.FILL_RADIAL
	round_fade.fill_from = Vector2(0.5, 0.5)
	round_fade.fill_to = Vector2(1.0, 0.5)
	for i: int in 6:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = round_fade
		m.albedo_color = Color(0.45, 0.56, 0.72, 0.17)
		var quad := QuadMesh.new()
		quad.size = Vector2(15, 2.6)
		var node := MeshInstance3D.new()
		node.mesh = quad
		node.material_override = m
		node.position = Vector3(-10.0 + i * 4.5, 0.35 - i * 0.05, -1.9 - i * 2.4)
		add_child(node)
		_mist.append(node)
	# little souls rising from the graves
	var souls := CPUParticles3D.new()
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * 0.045
	cube.material = MenuFigures.glowing(MenuFigures.SOUL)
	souls.mesh = cube
	souls.amount = 36
	souls.lifetime = 7.0
	souls.preprocess = 7.0
	souls.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	souls.emission_box_extents = Vector3(9, 0.1, 5)
	souls.direction = Vector3.UP
	souls.spread = 20.0
	souls.gravity = Vector3.ZERO
	souls.initial_velocity_min = 0.15
	souls.initial_velocity_max = 0.5
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 0))
	shrink.add_point(Vector2(0.2, 1))
	shrink.add_point(Vector2(1, 0))
	souls.scale_amount_curve = shrink
	souls.position = Vector3(0, 0.1, -3.5)
	add_child(souls)


func _process(delta: float) -> void:
	_time += delta
	camera.position.x = sin(_time * 0.11) * 0.22
	camera.position.y = 2.0 + sin(_time * 0.17) * 0.05
	for i: int in _mist.size():
		_mist[i].position.x = fposmod(-10.0 + i * 4.5 + _time * (0.18 + i * 0.03) + 14.0, 28.0) - 14.0
