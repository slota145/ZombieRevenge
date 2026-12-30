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
	_reach.scale = Vector3(1, 0.3, 1) * LordState.RAISE_REACH
	for node: MeshInstance3D in [_trail, _wave, _ring, _reach]:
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


## Draws what the lord does now, and the circle in which he can raise somebody.
func show_lord(lord: LordState, bodies: int) -> void:
	_reach.visible = bodies > 0
	_reach.position = lord.position + Vector3(0, 0.06, 0)
	var on := lord.doing == LordState.Doing.STRIKE and lord.progress > 0.3 and lord.progress < 0.9
	_trail.visible = on
	if on:
		var t := (lord.progress - 0.3) / 0.6
		_trail.position = lord.position + Vector3(0, 1.0, 0)
		_trail.rotation.y = lord.yaw + lord.side * lerpf(-0.7, 0.7, t)
		_trail.scale = Vector3.ONE * lerpf(1.7, 2.2, t)
		(_trail.material_override as StandardMaterial3D).albedo_color.a = 0.75 * (1.0 - t)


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
