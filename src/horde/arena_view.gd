class_name ArenaView
extends Node3D
## The picture of the Arena: the field by moonlight, the wall and the yard behind it. No people yet.

var moon := DirectionalLight3D.new()
var _wall := MeshInstance3D.new()
var _banner := Node3D.new()


func _ready() -> void:
	moon.light_color = Color("#e6e4ea")
	moon.light_energy = 1.15
	moon.rotation = Vector3(-0.95, 0.6, 0)
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 60.0
	add_child(moon)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#141a2c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8b90a8")
	env.ambient_light_energy = 0.65
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color("#1c2438")
	env.fog_depth_begin = 30.0
	env.fog_depth_end = 75.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	_field()
	_wall.material_override = MenuFigures.solid()
	add_child(_wall)
	MenuFigures.part(_banner, Vector3.ZERO, [[Vector3(0, 1.6, 0), Vector3(0.1, 3.2, 0.1), Color("#4b3626")], [Vector3(0.52, 2.7, 0), Vector3(0.95, 0.75, 0.05), Color("#3fae7a")],
		[Vector3(0.45, 2.75, 0.03), Vector3(0.3, 0.28, 0.04), MenuFigures.BONE], [Vector3(0.45, 2.56, 0.03), Vector3(0.18, 0.12, 0.04), MenuFigures.BONE],
		[Vector3(0.38, 2.77, 0.06), Vector3(0.08, 0.08, 0.02), Color("#21171b")], [Vector3(0.52, 2.77, 0.06), Vector3(0.08, 0.08, 0.02), Color("#21171b")]], MenuFigures.solid())
	_banner.visible = false
	add_child(_banner)


## A banner on the wall where the horde storms it.
func show_banner(at_x: float, wall: float, on: bool) -> void:
	_banner.visible = on
	_banner.position = Vector3(at_x, wall, -Arena.WALL_THICK + 0.1)


func _field() -> void:
	var b := MeshBuilder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var noise := FastNoiseLite.new()
	noise.frequency = 0.08
	for i: int in range(-44, 44):
		for j: int in range(-44, 48):
			var n := noise.get_noise_2d(i, j)
			var color := (Color("#6d6250") if n > 0.28 else Color("#54694a")).darkened(rng.randf() * 0.1)
			if j < 0:
				color = Color("#77705f").darkened(rng.randf() * 0.12)  # the yard is trodden down
			b.top(i, 0.0, j, 1.0, color)
			if j > 0 and n < 0.2 and rng.randf() < 0.35:
				var at := Vector3(i + rng.randf(), 0, j + rng.randf())
				b.box(at, at + Vector3(0.06, rng.randf_range(0.1, 0.3), 0.06), Color("#6f8658").darkened(rng.randf() * 0.2))
	# the edge of the field: trees outside of it
	for i: int in 46:
		var side := -1.0 if i % 2 else 1.0
		var at := Vector3(side * rng.randf_range(30, 38), 0, rng.randf_range(2, 40))
		var tall := rng.randf_range(3.5, 6.0)
		b.box(at + Vector3(-0.25, 0, -0.25), at + Vector3(0.25, tall * 0.4, 0.25), Color("#463629"))
		for k: int in 4:
			var w := 1.7 - k * 0.42
			b.box(at + Vector3(-w, tall * (0.3 + k * 0.18), -w), at + Vector3(w, tall * (0.48 + k * 0.18), w), Color("#33513f").darkened(rng.randf() * 0.15))
	# houses at the end of the yard
	for i: int in 7:
		var at := Vector3(-24 + i * 8 + rng.randf_range(-1, 1), 0, -29)
		b.box(at + Vector3(-2.4, 0, -2), at + Vector3(2.4, 2.6, 2), Color("#a08f75").darkened(rng.randf() * 0.15))
		for k: int in 5:
			b.box(at + Vector3(-2.8, 2.6 + k * 0.45, -2.5 + k * 0.5), at + Vector3(2.8, 3.05 + k * 0.45, 2.5 - k * 0.5), Color("#7a4438").darkened(k * 0.04))
		b.box(at + Vector3(-0.5, 0, 2), at + Vector3(0.5, 1.8, 2.06), Color("#3d2c22"))
		for x: float in [-1.6, 1.6]:
			b.box(at + Vector3(x - 0.35, 1.0, 2), at + Vector3(x + 0.35, 1.7, 2.05), Color("#ffcf73"))
	var node := MeshInstance3D.new()
	node.mesh = MenuFigures.mesh_of(b)
	node.material_override = MenuFigures.solid()
	add_child(node)


## Builds the wall and the bank of earth behind it for the height of the arena.
func show_wall(arena: Arena) -> void:
	var b := MeshBuilder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var wide := arena.half_wide + 14.0
	var wood := arena.wall < 2.5  # the lowest one is a palisade
	var base := Color("#7b5b3d") if wood else Color("#85868c")
	if wood:
		var x := -wide
		while x < wide:
			var h := arena.wall + rng.randf_range(-0.05, 0.12)
			b.box(Vector3(x, 0, -0.35), Vector3(x + 0.38, h, 0.0), base.darkened(rng.randf() * 0.22))
			x += 0.4
		b.box(Vector3(-wide, 0, -Arena.WALL_THICK), Vector3(wide, arena.wall - 0.02, -0.35), base.darkened(0.25))
	else:
		b.box(Vector3(-wide, 0, -Arena.WALL_THICK), Vector3(wide, arena.wall, -0.06), base.darkened(0.12))
		var rows := roundi(arena.wall / 0.5)
		for row: int in rows:
			var x := -wide - (row % 2) * 0.5
			while x < wide:
				var long := rng.randf_range(0.8, 1.3)
				b.box(Vector3(x + 0.03, row * 0.5 + 0.03, -0.1), Vector3(x + long, row * 0.5 + 0.5, rng.randf_range(-0.05, 0.0)), base.darkened(rng.randf() * 0.2))
				x += long
		var m := -wide
		while m < wide:
			b.box(Vector3(m, arena.wall, -0.3), Vector3(m + 0.7, arena.wall + 0.4, 0.0), base.lightened(0.05))
			m += 1.4
	var z := -Arena.WALL_THICK
	while z > arena.far:
		var h := arena.bank(z - 0.01)
		if h <= 0.0:
			break
		var z2 := z
		while z2 > arena.far and is_equal_approx(arena.bank(z2 - 0.01), h):
			z2 -= 0.05
		b.box(Vector3(-wide, 0, z2), Vector3(wide, h, z), Color("#6a6350").darkened(rng.randf() * 0.12))
		z = z2
	_wall.mesh = MenuFigures.mesh_of(b)
