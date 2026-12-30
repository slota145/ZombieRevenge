class_name OrbitCamera
extends Camera3D
## Looks at somebody from above and turns around him: by a finger on the right part of the screen, the right button of the
## mouse, or Q and E. The wheel and two fingers of a touchpad change the distance.

const LOWEST := 0.35
const HIGHEST := 1.25

var turned := 0.0
var tilt := 0.78
var distance := 17.0
## So much farther for now, to show more.
var farther := 0.0
var _farther := 0.0
var _finger := -1
var _at := Vector3.ZERO


## Where "up" on the stick goes in the world: x and z.
func way(stick: Vector2) -> Vector2:
	return stick.rotated(-turned)


func follow(at: Vector3, delta: float) -> void:
	_at = _at.lerp(at, minf(delta * 7.0, 1.0))
	if is_processing_unhandled_input():
		turned += (float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))) * minf(delta, 0.1) * 2.2
	var back := Vector3(sin(turned) * cos(tilt), sin(tilt), cos(turned) * cos(tilt))
	_farther = lerpf(_farther, farther, minf(delta * 2.0, 1.0))
	position = _at + back * (distance + _farther)
	rotation = Vector3(-tilt, turned, 0)


func turn(by: Vector2) -> void:
	turned = wrapf(turned - by.x * 0.006, -PI, PI)
	tilt = clampf(tilt + by.y * 0.004, LOWEST, HIGHEST)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _finger < 0 and TouchStick.on_phone() and touch.position.x >= get_viewport().get_visible_rect().size.x * 0.5:
			_finger = touch.index
	elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == _finger:
		turn((event as InputEventScreenDrag).relative)
	elif event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_RIGHT:
		turn((event as InputEventMouseMotion).relative)
	elif event is InputEventMouseButton and event.is_pressed():
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_WHEEL_UP:
				distance = maxf(distance / 1.1, 8.0)
			MOUSE_BUTTON_WHEEL_DOWN:
				distance = minf(distance * 1.1, 34.0)


## The finger may leave the screen over a button, which keeps the event for itself.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not event.is_pressed() and (event as InputEventScreenTouch).index == _finger:
		_finger = -1
