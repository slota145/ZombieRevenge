class_name TouchStick
extends Control
## A stick for the left thumb: it appears where the finger touches the left part of the screen.

const REACH := 80.0

## Where it is pushed: x to the right, y down, at most 1 long.
var value := Vector2.ZERO
var _finger := -1
var _middle := Vector2.ZERO


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _finger < 0 and touch.position.x < size.x * 0.5:
			_finger = touch.index
			_middle = touch.position
			queue_redraw()
	elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == _finger:
		value = ((event as InputEventScreenDrag).position - _middle).limit_length(REACH) / REACH
		queue_redraw()


## A finger may leave the screen over a button, which keeps the event for itself.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not event.is_pressed() and (event as InputEventScreenTouch).index == _finger:
		_finger = -1
		value = Vector2.ZERO
		queue_redraw()


func _draw() -> void:
	if _finger < 0:
		draw_arc(Vector2(150, size.y - 150), REACH, 0, TAU, 40, Color(UiStyle.BONE, 0.18), 4.0)
		return
	draw_circle(_middle, REACH, Color(0, 0, 0, 0.25))
	draw_arc(_middle, REACH, 0, TAU, 40, Color(UiStyle.BONE, 0.5), 4.0)
	draw_circle(_middle + value * REACH, 34.0, Color(UiStyle.SOUL, 0.7))
