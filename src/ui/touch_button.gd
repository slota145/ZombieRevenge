class_name TouchButton
extends Control
## A button that works together with other fingers: Godot's own buttons hear only the first finger, and that one is
## usually on the stick. Shows how long it is until it can be used again.

signal pressed

var text := "":
	set(value):
		text = value
		queue_redraw()
## A small word under the text: a key, a number.
var note := "":
	set(value):
		if note != value:
			note = value
			queue_redraw()
## 0..1: this much is still missing.
var waiting := 0.0:
	set(value):
		if waiting != value:
			waiting = value
			queue_redraw()
var golden := false:
	set(value):
		if golden != value:
			golden = value
			queue_redraw()
var held := false
var font_size := 26
var _finger := -1


func _init(what: String, side: Vector2, letters := 26) -> void:
	text = what
	custom_minimum_size = side
	size = side
	font_size = letters
	mouse_filter = Control.MOUSE_FILTER_STOP  # a click on it is not a click into the world
	hidden.connect(_let_go)


func _let_go() -> void:
	_finger = -1
	held = false
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not event is InputEventScreenTouch:
		return
	var touch := event as InputEventScreenTouch
	if touch.pressed and _finger < 0 and is_visible_in_tree() and get_global_rect().has_point(touch.position):
		_finger = touch.index
		held = true
		queue_redraw()
		get_viewport().set_input_as_handled()
		pressed.emit()
	elif not touch.pressed and touch.index == _finger:
		_let_go()


func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size)
	var fill := Color("#12161f") if held else Color("#1d4a3a") if golden else Color(UiStyle.STONE, 0.85)
	draw_style_box(UiStyle.box(fill, UiStyle.SOUL if golden or held else UiStyle.EDGE, Vector2.ZERO), area)
	if waiting > 0.0:
		draw_rect(Rect2(4, 4, size.x - 8, (size.y - 10) * waiting), Color(0, 0, 0, 0.55))
	var color := UiStyle.FADED if waiting > 0.0 else UiStyle.BONE
	var middle := size.y * (0.5 if note == "" else 0.42) + font_size * 0.33
	draw_string(UiStyle.TEXT_FONT, Vector2(0, middle), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, color)
	if note != "":
		draw_string(UiStyle.TEXT_FONT, Vector2(0, middle + font_size * 0.5 + 12), note, HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, UiStyle.FADED)
