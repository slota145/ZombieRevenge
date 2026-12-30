extends Control
## Stage P4: the crypt between the runs. The lord spends souls here; what he buys stays for ever.

const MUSIC := preload("res://assets/sounds/menu_music.ogg")
const BOUGHT := preload("res://assets/sounds/raise.ogg")

var start := UiStyle.button("Wyrusz na run", 28, Vector2(0, 66))
var back := UiStyle.button("Menu", 22, Vector2(150, 66))
## Where the next run starts; hidden until there is something to choose.
var where := UiStyle.button("", 22, Vector2(200, 66))
var souls := UiStyle.label("", 30, UiStyle.SOUL)
var buy_buttons: Dictionary[Crypt.Id, Button] = {}

var _stage := CryptStage.new()
var _list := VBoxContainer.new()
var _bought := AudioStreamPlayer.new()


func _ready() -> void:
	get_tree().quit_on_go_back = false
	SoundSettings.prepare()
	Crypt.prepare()
	theme = UiStyle.theme()
	add_child(_stage)
	var music := AudioStreamPlayer.new()
	var tune: AudioStreamOggVorbis = MUSIC
	tune.loop = true
	music.stream = tune
	music.bus = SoundSettings.MUSIC
	music.pitch_scale = 0.8  # deep under the ground
	add_child(music)
	music.play()
	_bought.stream = BOUGHT
	_bought.bus = SoundSettings.EFFECTS
	add_child(_bought)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(column)
	column.anchor_left = 0.5
	column.anchor_right = 1.0
	column.anchor_bottom = 1.0
	column.offset_left = -40.0
	column.offset_top = 12.0
	column.offset_bottom = -14.0
	column.offset_right = -UiStyle.side_margin(get_viewport())
	var top := HBoxContainer.new()
	column.add_child(top)
	var title := UiStyle.label("Krypta", 50)
	title.add_theme_font_override("font", UiStyle.TITLE_FONT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(souls)
	_list.add_theme_constant_override("separation", 10)
	# the shelves scroll when they do not fit
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	column.add_child(scroll)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	row.add_child(back)
	row.add_child(where)
	where.pressed.connect(_change_start)
	start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiStyle.shine(start)
	row.add_child(start)
	if SavedRun.exists():  # what is bought now works from the next run on
		start.text = "Nowy run"
		UiStyle.ask_twice(start, "Porzucić stary run?", open_run)
	else:
		start.pressed.connect(open_run)
	back.pressed.connect(go_back)
	_show()
	start.grab_focus.call_deferred()


func _show(bought := false) -> void:
	souls.text = Crypt.count_souls(Crypt.souls)
	where.visible = Crypt.farthest_start() > 0
	where.text = "Start: " + Field.NAMES[Crypt.start]
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	buy_buttons.clear()
	for id: Crypt.Id in Crypt.TEXTS:
		_list.add_child(_shelf(id))
	_stage.show_crypt(bought)


func _shelf(id: Crypt.Id) -> PanelContainer:
	var level := Crypt.level(id)
	var most := Crypt.most(id)
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS  # a finger may drag the list by it
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 3)
	row.add_child(words)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	words.add_child(head)
	head.add_child(UiStyle.label(Crypt.title(id), 26))
	head.add_child(UpgradePanel.pips(level, UiStyle.SOUL, level, most))
	var about := UiStyle.label(Crypt.about(id), 20, UiStyle.FADED)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(about)
	if most > 1 or (id == Crypt.Id.ZBYSZEK and level > 0):
		var text := Crypt.numbers(id, level) if level > 0 else ""
		if level < most:
			text += ("  →  " if text != "" else "") + Crypt.numbers(id, level + 1)
		words.add_child(UiStyle.label(text, 21, UiStyle.SOUL))
	var button := UiStyle.button(Crypt.count_souls(Crypt.price(id)) if level < most else "Gotowe", 22, Vector2(140, 60))
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.disabled = not Crypt.can_buy(id)
	button.add_theme_stylebox_override("disabled", UiStyle.box(Color(UiStyle.STONE, 0.6), UiStyle.EDGE.darkened(0.4), Vector2(18, 8)))
	button.add_theme_color_override("font_disabled_color", UiStyle.SOUL.darkened(0.3) if level == most else UiStyle.FADED.darkened(0.3))
	UiStyle.shine(button, Crypt.can_buy(id))
	button.pressed.connect(buy.bind(id))
	row.add_child(button)
	buy_buttons[id] = button
	return panel


func buy(id: Crypt.Id) -> void:
	if Crypt.buy(id):
		_bought.play()
		_show(true)


func _change_start() -> void:
	Crypt.start_next()
	_show()


func open_run() -> void:
	SavedRun.wanted = false
	start.text = "Kopię grób..."
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/battle.tscn")


func go_back() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		go_back()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		go_back()
