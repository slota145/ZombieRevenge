class_name Effects
extends Node3D
## Short things of a battle: the trail of the staff, the wave, rings on the ground, flying bits. A few nodes of every
## kind are used again and again.

const SOUL := MenuFigures.SOUL

var _bits: Array[CPUParticles3D] = []
var _next_bits := 0
var _trail := MeshInstance3D.new()
var _wave := MeshInstance3D.new()
var _ring := MeshInstance3D.new()
var _snow := CPUParticles3D.new()
var _aim := MeshInstance3D.new()
var _arrows: Array[Node3D] = []
var _traps: Array[Node3D] = []
## Arrows of the hunters: of the living (red) and of the undead (green).
var _flights: Array[MultiMeshInstance3D] = []
## Where a heavy blow will land.
var _spot := MeshInstance3D.new()
var _spot_edge := MeshInstance3D.new()
var _reach := MeshInstance3D.new()


func _ready() -> void:
	for i: int in 14:
		var p := CPUParticles3D.new()
		var cube := BoxMesh.new()
		cube.size = Vector3.ONE * 0.1
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		cube.material = m
		p.mesh = cube
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.95
		p.lifetime = 0.6
		p.direction = Vector3.UP
		p.spread = 70.0
		p.gravity = Vector3(0, -11, 0)
		add_child(p)
		_bits.append(p)
	_trail.mesh = _arc(1.15, 0.22, 11)
	_trail.material_override = _light(Color(0.85, 1.0, 0.92, 0.0))
	_wave.mesh = _arc(0.95, 0.12, 15)
	_wave.material_override = _light(Color(SOUL, 0.0))
	_ring.mesh = _arc(PI, 0.06, 48)
	_ring.material_override = _light(Color(SOUL, 0.0))
	_reach.mesh = _ring.mesh
	_reach.material_override = _light(Color(SOUL, 0.3))
	_reach.scale = Vector3(1, 0.3, 1) * 5.0
	var flake := BoxMesh.new()
	flake.size = Vector3.ONE * 0.07
	flake.material = _light(Color(0.78, 0.92, 1.0, 0.85))
	_snow.mesh = flake
	_snow.amount = 90
	_snow.lifetime = 1.6
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow.direction = Vector3(1, -0.4, 0.3)
	_snow.spread = 30.0
	_snow.gravity = Vector3(0, -0.5, 0)
	_snow.initial_velocity_min = 0.6
	_snow.initial_velocity_max = 1.6
	_snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_snow.emitting = false
	add_child(_snow)
	var line := BoxMesh.new()
	line.size = Vector3(0.22, 0.04, 1.0)
	_aim.mesh = line
	_aim.material_override = _light(Color(1.0, 0.3, 0.2, 0.5))
	var solid := MenuFigures.solid()
	for i: int in 9:
		_arrows.append(MenuFigures.part(self, Vector3.ZERO, [[Vector3.ZERO, Vector3(0.07, 0.07, 1.1), Color("#8a6236")], [Vector3(0, 0, 0.6), Vector3(0.16, 0.1, 0.22), Color("#dfe5ea")],
			[Vector3(0, 0, -0.5), Vector3(0.22, 0.05, 0.22), Color("#c94b3b")]], solid))
	for feathers: Color in [Color("#ff5340"), SOUL]:
		var b := MeshBuilder.new()
		b.box(Vector3(-0.035, -0.035, -0.5), Vector3(0.035, 0.035, 0.45), Color("#8a6236"))
		b.box(Vector3(-0.07, -0.05, 0.45), Vector3(0.07, 0.05, 0.65), Color("#dfe5ea"))
		b.box(Vector3(-0.12, -0.04, -0.62), Vector3(0.12, 0.04, -0.3), feathers)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = MenuFigures.mesh_of(b)
		many.instance_count = 160
		many.visible_instance_count = 0
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = solid
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = AABB(Vector3(-100, 0, -120), Vector3(200, 4, 240))
		add_child(node)
		_flights.append(node)
	for i: int in Huntsman.TRAPS + 6:
		var trap := Node3D.new()
		add_child(trap)
		for side: float in [-1.0, 1.0]:
			var jaw: Array[Array] = [[Vector3(0, 0.05, side * 0.34), Vector3(0.8, 0.08, 0.1), Color("#8b939c")], [Vector3(0.37, 0.05, side * 0.17), Vector3(0.08, 0.08, 0.34), Color("#8b939c")],
				[Vector3(-0.37, 0.05, side * 0.17), Vector3(0.08, 0.08, 0.34), Color("#8b939c")]]
			for k: int in 4:
				jaw.append([Vector3(-0.3 + k * 0.2, 0.15, side * 0.34), Vector3(0.07, 0.16, 0.06), Color("#d5dade")])
			MenuFigures.part(trap, Vector3.ZERO, jaw, solid)
		MenuFigures.part(trap, Vector3.ZERO, [[Vector3(0, 0.05, 0), Vector3(0.22, 0.06, 0.22), Color("#b3402f")]], solid)
		_traps.append(trap)
	var plate := CylinderMesh.new()
	plate.top_radius = 1.0
	plate.bottom_radius = 1.0
	plate.height = 0.02
	_spot.mesh = plate
	_spot.material_override = _light(Color(1.0, 0.25, 0.15, 0.3))
	_spot_edge.mesh = _ring.mesh
	_spot_edge.material_override = _light(Color(1.0, 0.35, 0.2, 0.85))
	for node: MeshInstance3D in [_spot, _spot_edge, _aim, _trail, _wave, _ring, _reach]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visible = false
		add_child(node)


## Cubes on a part of a circle of radius 1, around +z.
func _arc(half_angle: float, thick: float, pieces: int) -> ArrayMesh:
	var b := MeshBuilder.new()
	for i: int in pieces:
		var a := lerpf(-half_angle, half_angle, (i + 0.5) / pieces)
		var at := Vector3(sin(a), 0, cos(a))
		var s := thick * (0.55 + 0.45 * cos(a / half_angle * PI * 0.5)) * 0.5
		b.box(at - Vector3(s, s * 0.6, s), at + Vector3(s, s * 0.6, s), Color.WHITE, true, 1.0)
	return MenuFigures.mesh_of(b)


func _light(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	return m


func bits(at: Vector3, color: Color, amount := 8, speed := 3.5) -> void:
	var p := _bits[_next_bits]
	_next_bits = (_next_bits + 1) % _bits.size()
	p.position = at
	p.color = color
	p.amount = amount
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.restart()


func ring(at: Vector3, big: float) -> void:
	_grow(_ring, at + Vector3(0, 0.12, 0), 0.0, 0.6, big, 0.7, 0.8)


## A lost head jumps away.
func head(at: Vector3) -> void:
	var one := MenuFigures.part(self, at, [[Vector3.ZERO, Vector3(0.4, 0.44, 0.38), Color("#a9c48f")], [Vector3(0, 0.25, -0.03), Vector3(0.36, 0.08, 0.34), Color("#3b2c22")],
		[Vector3(-0.1, 0.05, 0.2), Vector3(0.13, 0.13, 0.03), Color("#f1eed6")], [Vector3(0.1, 0.04, 0.2), Vector3(0.09, 0.09, 0.03), Color("#f1eed6")]], MenuFigures.solid())
	var away := Vector2.from_angle(randf() * TAU) * 2.0
	var t := create_tween().set_parallel()
	t.tween_property(one, "position:x", at.x + away.x, 0.9)
	t.tween_property(one, "position:z", at.z + away.y, 0.9)
	t.tween_property(one, "position:y", 0.2, 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	t.tween_property(one, "rotation", Vector3(9, 4, 7), 0.9)
	t.chain().tween_interval(1.5)
	t.chain().tween_callback(one.queue_free)


## Draws what the lord does now, and the circle in which he can raise somebody.
func show_lord(lord: LordState, bodies: int) -> void:
	_reach.visible = bodies > 0
	_reach.scale = Vector3(1, 0.2, 1) * lord.raise_reach
	_reach.position = lord.position + Vector3(0, 0.06, 0)
	var on := lord.doing == LordState.Doing.STRIKE and lord.progress > 0.3 and lord.progress < 0.9
	_trail.visible = on
	if on:
		var t := (lord.progress - 0.3) / 0.6
		_trail.position = lord.position + Vector3(0, 1.0, 0)
		_trail.rotation.y = lord.yaw + lord.side * lerpf(-0.7, 0.7, t)
		_trail.scale = Vector3.ONE * lord.strike_reach * lerpf(0.7, 0.92, t)
		(_trail.material_override as StandardMaterial3D).albedo_color.a = 0.75 * (1.0 - t)


## Snow over the horde, when it brings the frost.
func show_frost(horde: Horde, frost: float) -> void:
	_snow.emitting = frost > 0.0 and horde.alive_count > 0
	if _snow.emitting:
		var wide := 2.0 + 0.62 * sqrt(horde.alive_count)
		_snow.position = horde.middle() + Vector3(0, 1.6, 0)
		_snow.emission_box_extents = Vector3(wide, 0.9, wide)


func show_boss(boss: Boss) -> void:
	_spot.visible = boss.wide > 0.0
	_spot_edge.visible = _spot.visible
	if _spot.visible:
		_spot.position = Vector3(boss.spot.x, 0.09, boss.spot.y)
		_spot.scale = Vector3(boss.wide, 1.0, boss.wide)
		_spot_edge.position = _spot.position
		_spot_edge.scale = Vector3(boss.wide, 0.3, boss.wide)
	if boss is Huntsman:
		_show_huntsman(boss as Huntsman)
	else:
		for node: Node3D in _arrows + _traps:
			node.visible = false


func show_arrows(a: Arrows) -> void:
	var shown: Array[int] = [0, 0]
	for i: int in a.count:
		var side := 1 if a.for_lord[i] == 0.0 else 0
		var many := _flights[side].multimesh
		if shown[side] < many.instance_count:
			many.set_instance_transform(shown[side], Transform3D(Basis(Vector3.UP, atan2(a.way_x[i], a.way_z[i])), Vector3(a.x[i], 1.2, a.z[i])))
			shown[side] += 1
	for side: int in 2:
		_flights[side].multimesh.visible_instance_count = shown[side]


## Arrows, traps, and the line on the ground where the Huntsman aims.
func _show_huntsman(h: Huntsman) -> void:
	for i: int in _arrows.size():
		_arrows[i].visible = i < h.arrows.size()
		if i < h.arrows.size():
			var a := h.arrows[i]
			_arrows[i].position = Vector3(a.at.x, 1.15, a.at.y)
			_arrows[i].rotation.y = atan2(a.way.x, a.way.y)
	for i: int in _traps.size():
		_traps[i].visible = i < h.traps.size()
		if i < h.traps.size():
			var t := h.traps[i]
			_traps[i].position = Vector3(t.at.x, 0.02, t.at.y)
			var shut := clampf(t.closed * 8.0, 0.0, 1.0) * 1.25
			(_traps[i].get_child(0) as Node3D).rotation.x = shut
			(_traps[i].get_child(1) as Node3D).rotation.x = -shut
	_aim.visible = h.aim != Vector2.ZERO and h.alive()
	if _aim.visible:
		var here := Vector2(h.people.x[h.me], h.people.z[h.me])
		var middle := here + h.aim * 9.0
		_aim.position = Vector3(middle.x, 0.08, middle.y)
		_aim.rotation.y = atan2(h.aim.x, h.aim.y)
		_aim.scale = Vector3(1, 1, 17.0)


func wave(lord: LordState) -> void:
	_grow(_wave, lord.position + Vector3(0, 0.8, 0), lord.yaw, 1.0, LordState.WAVE_REACH, 0.45, 0.9)


func _grow(node: MeshInstance3D, at: Vector3, turned: float, from: float, to: float, time: float, strong: float) -> void:
	node.visible = true
	node.position = at
	node.rotation.y = turned
	node.scale = Vector3.ONE * from
	var m := node.material_override as StandardMaterial3D
	m.albedo_color.a = strong
	var t := create_tween().set_parallel()
	t.tween_property(node, "scale", Vector3.ONE * to, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(m, "albedo_color:a", 0.0, time)
	t.chain().tween_callback(node.hide)
