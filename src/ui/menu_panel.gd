class_name MenuPanel
extends CenterContainer
## A panel in the middle of the screen over the menu: a title, what comes under it, and "Wróć".

signal back_pressed

var column := VBoxContainer.new()
var back := UiStyle.button("Wróć")


func _init(title: String, wide := 520.0) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.box(Color(UiStyle.STONE, 0.96), UiStyle.EDGE, Vector2(34, 24)))
	add_child(panel)
	column.custom_minimum_size.x = wide
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	var head := UiStyle.label(title, 44)
	head.add_theme_font_override("font", UiStyle.TITLE_FONT)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(head)
	back.pressed.connect(back_pressed.emit)


func _ready() -> void:
	column.add_child(back)  # always the last one
	back.grab_focus.call_deferred()


func add_text(text: String, size := 22, color := UiStyle.BONE) -> Label:
	var l := UiStyle.label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(l)
	return l
