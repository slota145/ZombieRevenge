class_name CryptStage
extends Node3D
## The picture of the crypt: the lord by a cauldron of souls, coffins, candles, and a skeleton once he can call old bones.
## Somebody already sleeps in the open coffin with a pot on its lid.

var lord := MenuFigures.Lord.new()
var camera := Camera3D.new()
var _souls: MeshInstance3D
var _glow := OmniLight3D.new()
var _skeleton: Node3D
var _zbyszek: MenuFigures.Zombie
## Spears, pitchforks and bows by the wall, as many kinds as the dead remember.
var _weapons: Array[Node3D] = []
var _candles: Array[OmniLight3D] = []
var _wisps: Array[MeshInstance3D] = []
var _time := 0.0
var _jump := 0.0


func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#07080d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#6a7090")
	env.ambient_light_energy = 0.5
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	_room()
	_cauldron()
	lord.position = Vector3(-0.65, 0, -0.9)
	lord.rotation.y = 0.45
	add_child(lord)
	_bones()
	_zbyszek = MenuFigures.Zombie.new(1, true)
	_zbyszek.from = 0.55
	_zbyszek.to = 0.75
	_zbyszek.speed = 0.05
	_zbyszek.ground = func(_x: float, _z: float) -> float: return 0.0
	_zbyszek.position = Vector3(0.65, 0, -1.5)
	add_child(_zbyszek)
	var wood := Color("#7a5a3a")
	var steel := Color("#c3c9cf")
	var kinds: Array[Array] = [
		[[Vector3(0, 0.95, 0), Vector3(0.06, 1.9, 0.06), wood], [Vector3(0, 2.02, 0), Vector3(0.12, 0.3, 0.05), steel]],
		[[Vector3(0, 0.75, 0), Vector3(0.06, 1.5, 0.06), wood], [Vector3(0, 1.5, 0), Vector3(0.38, 0.06, 0.06), steel], [Vector3(-0.16, 1.66, 0), Vector3(0.05, 0.32, 0.05), steel],
			[Vector3(0, 1.66, 0), Vector3(0.05, 0.32, 0.05), steel], [Vector3(0.16, 1.66, 0), Vector3(0.05, 0.32, 0.05), steel]],
		[[Vector3(0, 0.9, 0), Vector3(0.08, 0.7, 0.07), Color("#8a6236")], [Vector3(-0.08, 1.35, 0), Vector3(0.07, 0.3, 0.06), Color("#8a6236")], [Vector3(-0.08, 0.45, 0), Vector3(0.07, 0.3, 0.06), Color("#8a6236")]],
	]
	for k: int in kinds.size():
		var one: Array[Array] = []
		one.assign(kinds[k])
		var node := MenuFigures.part(self, Vector3(1.2 + k * 0.26, 0, -0.55), one, MenuFigures.solid())
		node.rotation.x = -0.12
		_weapons.append(node)
	camera.fov = 40.0
	camera.position = Vector3(0, 2.5, 7.2)
	camera.rotation.x = -0.14
	add_child(camera)
	get_viewport().size_changed.connect(_frame)
	_frame()


## The lord stays in the left third; the shop is on the right.
func _frame() -> void:
	var size := get_viewport().get_visible_rect().size
	camera.h_offset = 0.5 * camera.position.z * tan(deg_to_rad(camera.fov * 0.5)) * size.x / size.y


func _room() -> void:
	var b := MeshBuilder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i: int in range(-9, 13):
		for j: int in range(-5, 7):
			b.box(Vector3(i, -0.3, j), Vector3(i + 0.96, rng.randf() * 0.05, j + 0.96), Color("#494d5c").darkened(rng.randf() * 0.25))
	for row: int in 10:  # the wall at the back
		for i: int in range(-10, 14):
			var x := i + 0.5 * (row % 2)
			b.box(Vector3(x, row * 0.5, -4.6), Vector3(x + 0.95, row * 0.5 + 0.46, -4.1 + rng.randf() * 0.1), Color("#565a6b").darkened(rng.randf() * 0.3))
	for x: float in [-6.0, -2.4, 1.2, 4.8, 8.4]:  # pillars
		b.box(Vector3(x - 0.45, 0, -4.2), Vector3(x + 0.45, 0.4, -3.3), Color("#6b7083"))
		b.box(Vector3(x - 0.3, 0.4, -4.1), Vector3(x + 0.3, 3.9, -3.5), Color("#5f6476"))
		b.box(Vector3(x - 0.45, 3.9, -4.2), Vector3(x + 0.45, 4.3, -3.3), Color("#6b7083"))
	for x: float in [-4.2, 3.0]:  # niches with skulls
		for y: float in [1.2, 2.3]:
			b.box(Vector3(x - 0.9, y, -4.15), Vector3(x + 0.9, y + 0.8, -3.96), Color("#17181f"))
			for k: int in 3:
				var at := Vector3(x - 0.55 + k * 0.55, y, -3.95)
				b.box(at + Vector3(-0.17, 0.08, -0.1), at + Vector3(0.17, 0.42, 0.12), MenuFigures.BONE.darkened(0.1 + rng.randf() * 0.2))
				for side: float in [-0.08, 0.08]:
					b.box(at + Vector3(side - 0.04, 0.2, 0.1), at + Vector3(side + 0.04, 0.29, 0.14), Color("#17181f"))
	_coffin(b, Vector3(-3.4, 0, -2.2), false)
	_coffin(b, Vector3(1.6, 0, -3.0), true)
	var node := MeshInstance3D.new()
	node.mesh = MenuFigures.mesh_of(b)
	node.material_override = MenuFigures.solid()
	add_child(node)
	for at: Vector3 in [Vector3(-2.4, 2.2, -3.3), Vector3(1.2, 2.2, -3.3), Vector3(-3.9, 0.95, -1.7), Vector3(0.6, 0.1, -2.4)]:
		_candle(at)
	var light := DirectionalLight3D.new()
	light.light_color = Color("#aab4dd")
	light.light_energy = 0.45
	light.rotation = Vector3(-0.8, -0.5, 0)
	light.shadow_enabled = true
	add_child(light)


func _coffin(b: MeshBuilder, at: Vector3, with_pot: bool) -> void:
	var wood := Color("#5b3f2b")
	b.box(at + Vector3(-0.55, 0, -1.0), at + Vector3(0.55, 0.65, 1.1), wood)
	b.box(at + Vector3(-0.62, 0.65, -1.07), at + Vector3(0.62, 0.8, 1.17), wood.lightened(0.1))
	b.box(at + Vector3(-0.06, 0.8, -0.6), at + Vector3(0.06, 0.84, 0.7), Color("#b08d45"))
	b.box(at + Vector3(-0.3, 0.8, -0.3), at + Vector3(0.3, 0.84, -0.18), Color("#b08d45"))
	if with_pot:
		var pot := Color("#7b858e")
		b.box(at + Vector3(-0.24, 0.84, 0.35), at + Vector3(0.24, 1.14, 0.8), pot)
		b.box(at + Vector3(-0.42, 1.0, 0.52), at + Vector3(0.42, 1.06, 0.62), pot.darkened(0.2))


func _candle(at: Vector3) -> void:
	MenuFigures.part(self, at, [[Vector3(0, 0.12, 0), Vector3(0.12, 0.24, 0.12), Color("#e8dfc6")], [Vector3(0, -0.03, 0), Vector3(0.28, 0.06, 0.28), Color("#8a6f3c")]], MenuFigures.solid())
	MenuFigures.part(self, at, [[Vector3(0, 0.31, 0), Vector3(0.07, 0.13, 0.07), Color.WHITE]], MenuFigures.glowing(Color("#ffb55a"), 1.6))
	var light := OmniLight3D.new()
	light.light_color = Color("#ffb266")
	light.omni_range = 4.5
	light.position = at + Vector3(0, 0.45, 0.2)
	add_child(light)
	_candles.append(light)


func _cauldron() -> void:
	var at := Vector3(0.75, 0, 0.5)
	var iron := Color("#33363f")
	var boxes: Array[Array] = [[Vector3(0, 0.45, 0), Vector3(1.0, 0.5, 1.0), iron], [Vector3(0, 0.2, 0), Vector3(0.7, 0.2, 0.7), iron.darkened(0.2)]]
	for side: float in [-1.0, 1.0]:
		boxes.append([Vector3(side * 0.52, 0.72, 0), Vector3(0.14, 0.14, 1.18), iron.lightened(0.15)])
		boxes.append([Vector3(0, 0.72, side * 0.52), Vector3(1.18, 0.14, 0.14), iron.lightened(0.15)])
		for other: float in [-1.0, 1.0]:
			boxes.append([Vector3(side * 0.34, 0.08, other * 0.34), Vector3(0.14, 0.16, 0.14), iron])
	MenuFigures.part(self, at, boxes, MenuFigures.solid())
	var soul := MenuFigures.glowing(MenuFigures.SOUL, 1.0)
	_souls = MenuFigures.part(self, at + Vector3(0, 0.71, 0), [[Vector3.ZERO, Vector3(0.9, 0.06, 0.9), Color.WHITE]], soul)
	for i: int in 9:
		_wisps.append(MenuFigures.part(self, at, [[Vector3.ZERO, Vector3(0.13, 0.13, 0.13), Color.WHITE], [Vector3(0.01, 0.11, 0), Vector3(0.07, 0.1, 0.07), Color.WHITE]], soul))
	_glow.light_color = MenuFigures.SOUL
	_glow.omni_range = 5.0
	_glow.position = at + Vector3(0, 1.3, 0)
	add_child(_glow)


func _bones() -> void:
	_skeleton = Node3D.new()
	_skeleton.position = Vector3(-1.95, 0, -0.1)
	_skeleton.rotation.y = 0.5
	add_child(_skeleton)
	var bone := MenuFigures.BONE
	var boxes: Array[Array] = [[Vector3(0, 0.98, -0.03), Vector3(0.1, 0.62, 0.1), bone], [Vector3(0, 0.72, 0), Vector3(0.34, 0.12, 0.2), bone], [Vector3(0, 1.46, 0.03), Vector3(0.38, 0.36, 0.36), bone],
		[Vector3(0, 1.25, 0.06), Vector3(0.26, 0.08, 0.26), bone.darkened(0.15)], [Vector3(-0.09, 1.5, 0.21), Vector3(0.11, 0.11, 0.03), Color("#17181f")], [Vector3(0.09, 1.5, 0.21), Vector3(0.11, 0.11, 0.03), Color("#17181f")],
		[Vector3(0.42, 0.8, 0.25), Vector3(0.06, 1.6, 0.06), Color("#6b4d33")], [Vector3(0.42, 0.12, 0.25), Vector3(0.26, 0.34, 0.05), Color("#8b939c")]]
	for i: int in 3:
		boxes.append([Vector3(0, 0.95 + i * 0.12, 0), Vector3(0.34 + i * 0.07, 0.06, 0.24), bone.darkened(0.06 * i)])
	for side: float in [-1.0, 1.0]:
		boxes.append([Vector3(side * 0.12, 0.36, 0), Vector3(0.09, 0.66, 0.1), bone])
		boxes.append([Vector3(side * 0.12, 0.04, 0.05), Vector3(0.1, 0.08, 0.24), bone.darkened(0.1)])
		boxes.append([Vector3(side * 0.31, 0.98, 0.04), Vector3(0.07, 0.4, 0.09), bone])
		boxes.append([Vector3(side * 0.35, 0.8, 0.16), Vector3(0.07, 0.08, 0.3), bone])
	MenuFigures.part(_skeleton, Vector3.ZERO, boxes, MenuFigures.solid())
	MenuFigures.part(_skeleton, Vector3.ZERO, [[Vector3(-0.09, 1.5, 0.23), Vector3(0.05, 0.05, 0.02), Color.WHITE], [Vector3(0.09, 1.5, 0.23), Vector3(0.05, 0.05, 0.02), Color.WHITE]], MenuFigures.glowing(MenuFigures.SOUL, 1.0))


## Shows what there is in the crypt now; bought = something new, so the lord lifts his staff.
func show_crypt(bought := false) -> void:
	_skeleton.visible = Crypt.level(Crypt.Id.OLD_BONES) > 0
	_zbyszek.visible = Crypt.level(Crypt.Id.ZBYSZEK) > 0
	for k: int in _weapons.size():
		_weapons[k].visible = Crypt.level(Crypt.Id.MEMORY) > k
	for i: int in _wisps.size():
		_wisps[i].visible = Crypt.souls > i * 8
	_souls.visible = Crypt.souls > 0
	if bought:
		_jump = 1.0


func _process(delta: float) -> void:
	_time += delta
	_jump = maxf(_jump - delta * 1.2, 0.0)
	lord.doing = LordState.Doing.RAISE if _jump > 0.0 else LordState.Doing.NOTHING
	lord.progress = 1.0 - _jump
	_glow.light_energy = (1.2 + sin(_time * 3.0) * 0.2) * (1.0 if Crypt.souls > 0 else 0.15) + _jump * 3.0
	for i: int in _candles.size():
		_candles[i].light_energy = 1.0 + 0.15 * sin(_time * 9.0 + i * 2.0) + 0.1 * sin(_time * 14.3 + i)
	for i: int in _wisps.size():
		var a := _time * (0.5 + 0.07 * i) + i * 2.4
		var up := fposmod(_time * 0.16 + i * 0.37, 1.0)
		_wisps[i].position = Vector3(0.75 + cos(a) * 0.4 * (1.0 + up), 0.8 + up * 1.5, 0.5 + sin(a) * 0.4 * (1.0 + up))
		_wisps[i].scale = Vector3.ONE * maxf(sin(up * PI), 0.01)
	if _skeleton.visible:
		_skeleton.rotation.y = 0.5 + 0.15 * sin(_time * 0.8)
		_skeleton.position.y = absf(sin(_time * 2.2)) * 0.03
