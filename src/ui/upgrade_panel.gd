class_name UpgradePanel
extends CenterContainer
## Three upgrades to choose from; the battle waits. Fingers that were just fighting cannot choose by accident: the cards
## listen only after a moment.

signal chosen(id: Upgrades.Id)

const DEAF := 0.45

var cards: Array[Button] = []
var _offer: Array[Upgrades.Id] = []
var _age := 0.0


func _init(offer: Array[Upgrades.Id]) -> void:
	_offer = offer.duplicate()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 22)
	add_child(column)
	var head := UiStyle.label("Czego się dziś nauczymy?", 42)
	head.add_theme_font_override("font", UiStyle.TITLE_FONT)
	head.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	head.add_theme_constant_override("outline_size", 10)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(head)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	column.add_child(row)
	for id: Upgrades.Id in _offer:
		row.add_child(_card(id))


func _card(id: Upgrades.Id) -> Button:
	var card := UiStyle.button("", 24, Vector2(300, 250))
	UiStyle.shine(card)
	card.disabled = true
	card.add_theme_stylebox_override("disabled", UiStyle.box(Color("#1b2b2b"), UiStyle.EDGE, Vector2(18, 8)))
	card.pressed.connect(chosen.emit.bind(id))
	cards.append(card)
	var inside := VBoxContainer.new()
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 20)
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	inside.add_theme_constant_override("separation", 14)
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(inside)
	for text: Array in [[Upgrades.title(id), 28, UiStyle.SOUL], [Upgrades.about(id), 21, UiStyle.BONE]]:
		var l := UiStyle.label(text[0], text[1], text[2])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inside.add_child(l)
	return card


func _process(delta: float) -> void:
	_age += delta
	if _age >= DEAF and cards[0].disabled:
		for c: Button in cards:
			c.disabled = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo() and _age >= DEAF:
		var n := (event as InputEventKey).physical_keycode - KEY_1
		if n >= 0 and n < _offer.size():
			chosen.emit(_offer[n])


## Godot's buttons hear only the first finger, and that one may still be on the stick.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.is_pressed() and (event as InputEventScreenTouch).index > 0 and _age >= DEAF:
		for i: int in cards.size():
			if cards[i].get_global_rect().has_point((event as InputEventScreenTouch).position):
				get_viewport().set_input_as_handled()
				chosen.emit(_offer[i])
				return
