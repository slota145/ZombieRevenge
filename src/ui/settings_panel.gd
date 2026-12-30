class_name SettingsPanel
extends MenuPanel
## Settings: how loud everything is, and the test of the horde (stage P1).

const NAMES: Dictionary[StringName, String] = {
	SoundSettings.ALL: "Wszystkie dźwięki",
	SoundSettings.MUSIC: "Muzyka",
	SoundSettings.EFFECTS: "Efekty",
}

var sliders: Dictionary[StringName, HSlider] = {}


func _init() -> void:
	super("Ustawienia")
	for bus: StringName in SoundSettings.BUSES:
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 50
		row.add_theme_constant_override("separation", 16)
		var what := UiStyle.label(NAMES[bus], 22)
		what.custom_minimum_size.x = 180
		row.add_child(what)
		var slider := HSlider.new()
		slider.step = 5
		slider.value = SoundSettings.volume(bus)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_FILL  # the whole height can be touched
		row.add_child(slider)
		var percent := UiStyle.label("%d%%" % roundi(slider.value), 22, UiStyle.FADED)
		percent.custom_minimum_size.x = 60
		percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(percent)
		slider.value_changed.connect(func(value: float) -> void:
			SoundSettings.set_volume(bus, roundi(value))
			percent.text = "%d%%" % roundi(value))
		column.add_child(row)
		sliders[bus] = slider
	var test := UiStyle.button("Test hordy i wydajności", 20, Vector2(0, 50))
	test.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/horde_test.tscn"))
	column.add_child(test)
	tree_exiting.connect(SoundSettings.save)


## On a phone the game may be closed without leaving this panel.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		SoundSettings.save()
