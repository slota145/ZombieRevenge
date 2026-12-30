class_name UpgradePanel
extends CenterContainer
## Three upgrades to choose from; the battle waits. Fingers that were just fighting cannot choose by accident: the cards
## listen only after a moment.

signal chosen(id: Upgrades.Id)

const DEAF := 0.45

var cards: Array[Button] = []
var _offer: Array[Upgrades.Id] = []
var _age := 0.0


func _init(offer: Array[Upgrades.Id], levels: Dictionary[Upgrades.Id, int]) -> void:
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
		row.add_child(_card(id, levels.get(id, 0)))


## had = the level he has now; the card is for the next one. The colour tells the rarity.
func _card(id: Upgrades.Id, had: int) -> Button:
	var color := Upgrades.color(id)
	var card := UiStyle.button("", 24, Vector2(320, 330))
	var fill := UiStyle.STONE.lerp(color, 0.13)
	for state: Array in [["normal", fill, color], ["hover", fill.lightened(0.08), color.lightened(0.3)], ["pressed", fill.darkened(0.3), color], ["disabled", fill.darkened(0.25), color.darkened(0.5)]]:
		card.add_theme_stylebox_override(state[0], UiStyle.box(state[1], state[2], Vector2(18, 8), 4))
	card.disabled = true
	card.pressed.connect(chosen.emit.bind(id))
	cards.append(card)
	var inside := VBoxContainer.new()
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 20)
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	inside.add_theme_constant_override("separation", 10)
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(inside)
	inside.add_child(_line(Upgrades.rarity_name(id) + ("" if had > 0 else "  ·  nowe"), 18, color))
	inside.add_child(_line(Upgrades.title(id), 29, color.lightened(0.25)))
	inside.add_child(pips(had + 1, color, had))
	inside.add_child(_line(Upgrades.about(id), 20, UiStyle.BONE))
	inside.add_child(_line(Upgrades.numbers(id, had + 1), 21, UiStyle.SOUL))
	if had > 0:
		inside.add_child(_line("Teraz: " + Upgrades.numbers(id, had), 17, UiStyle.FADED))
	return card


func _line(text: String, size_of: int, color: Color) -> Label:
	var l := UiStyle.label(text, size_of, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## As many squares as there are levels, as many full ones as levels; those above had are brighter: they are new.
static func pips(level: int, color: Color, had: int, most := Upgrades.LEVELS) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 7)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i: int in most:
		var square := ColorRect.new()
		square.custom_minimum_size = Vector2(20, 14)
		square.color = Color(0, 0, 0, 0.5) if i >= level else color if i < had else UiStyle.SOUL
		square.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(square)
	return row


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
