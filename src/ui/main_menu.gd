extends Control
## Main menu over a living graveyard (MenuStage). On the left the title and the buttons, below them music and all sound
## on or off; in the corner the version and the update.
## Updating works only in an exported game (Updater.enabled), the same way as in NewHaven: the menu checks for a new
## build by itself, and the button downloads the game pack (a few MB instead of the whole app).

const MUSIC := preload("res://assets/sounds/menu_music.ogg")
const CLICK := preload("res://assets/sounds/click.ogg")

## The panel over the menu (settings), or null.
var panel: MenuPanel
## Only when a run was left in the middle.
var resume := UiStyle.button("Kontynuuj", 28, Vector2(0, 68))
var play := UiStyle.button("Graj", 30, Vector2(0, 68))
var crypt := UiStyle.button("Krypta", 26)
var settings := UiStyle.button("Ustawienia", 26)
var quit := UiStyle.button("Wyjdź", 26)
var version := UiStyle.label("", 18)
var update_note := UiStyle.label("", 17, UiStyle.FADED)
var update_button := UiStyle.button("", 20, Vector2(0, 52))
var sound_buttons: Dictionary[StringName, Button] = {}

var _front := Control.new()
var _column := VBoxContainer.new()
var _corner := PanelContainer.new()
var _shade := ColorRect.new()
var _music := AudioStreamPlayer.new()
var _click := AudioStreamPlayer.new()


func _ready() -> void:
	get_tree().quit_on_go_back = false
	SoundSettings.prepare()
	theme = UiStyle.theme()
	add_child(MenuStage.new())
	_build()
	_sounds()
	settings.pressed.connect(open_settings)
	Crypt.prepare()
	var saved := SavedRun.summary()
	resume.visible = not saved.is_empty()
	resume.pressed.connect(open_resume)
	if Crypt.start != Field.Place.WOOD:
		play.text = "Graj  ·  " + Field.NAMES[Crypt.start]
	if resume.visible:
		var seconds := int(saved["seconds"])
		resume.text = "Kontynuuj  ·  %s, %d:%02d" % [Field.NAMES[saved["place"]], seconds / 60, seconds % 60]
		play.text = play.text.replace("Graj", "Nowy run")
		play.custom_minimum_size.y = crypt.custom_minimum_size.y
		play.add_theme_font_size_override("font_size", 26)
		UiStyle.shine(play, false)
		UiStyle.shine(resume)
		UiStyle.ask_twice(play, "Porzucić stary run?", open_play)
	else:
		play.pressed.connect(open_play)
	if Crypt.souls > 0:
		crypt.text = "Krypta  ·  " + Crypt.count_souls(Crypt.souls)
	crypt.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/crypt.tscn"))
	quit.pressed.connect(get_tree().quit)
	update_button.pressed.connect(_on_update_pressed)
	version.text = version_label()
	Updater.state_changed.connect(_on_update_state)
	_on_update_state(Updater.state)
	if Updater.enabled and Updater.state == "idle":
		Updater.check()
	resized.connect(_place)
	_place()
	(resume if resume.visible else play).grab_focus.call_deferred()


func _build() -> void:
	# darker on the left, so that the letters are easy to read
	var dusk := GradientTexture2D.new()
	dusk.gradient = Gradient.new()
	dusk.gradient.set_color(0, Color(0.02, 0.03, 0.06, 0.85))
	dusk.gradient.set_color(1, Color(0.02, 0.03, 0.06, 0.0))
	var side := TextureRect.new()
	side.texture = dusk
	side.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(side)
	side.anchor_right = 0.55
	side.anchor_bottom = 1.0
	add_child(_front)
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_column.add_theme_constant_override("separation", 12)
	_front.add_child(_column)
	var title := UiStyle.label("One Corpse Army", 74)
	title.add_theme_font_override("font", UiStyle.TITLE_FONT)
	title.add_theme_color_override("font_shadow_color", Color("#0f3b2b"))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 5)
	_column.add_child(title)
	_column.add_child(UiStyle.label("Każda armia zaczyna się od jednego trupa", 22, UiStyle.SOUL))
	var gap := Control.new()
	gap.custom_minimum_size.y = 18
	_column.add_child(gap)
	for b: Button in [resume, play, crypt, settings, quit]:
		b.custom_minimum_size.x = 340
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_column.add_child(b)
	UiStyle.shine(play)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_column.add_child(row)
	row.add_child(_sound_button(SoundSettings.MUSIC, "Muzyka: włącz albo wyłącz"))
	row.add_child(_sound_button(SoundSettings.ALL, "Wszystkie dźwięki: włącz albo wyłącz"))

	_front.add_child(_corner)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 4)
	_corner.add_child(words)
	for l: Label in [version, update_note]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		words.add_child(l)
	words.add_child(update_button)

	_shade.color = Color(0.01, 0.02, 0.05, 0.55)
	_shade.visible = false
	add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _sounds() -> void:
	var tune: AudioStreamOggVorbis = MUSIC
	tune.loop = true
	_music.stream = tune
	_music.bus = SoundSettings.MUSIC
	_click.stream = CLICK
	_click.bus = SoundSettings.EFFECTS
	for p: AudioStreamPlayer in [_music, _click]:
		add_child(p)
	_music.play()
	for b: Button in [settings, update_button, sound_buttons[SoundSettings.MUSIC], sound_buttons[SoundSettings.ALL]]:
		b.pressed.connect(_click.play)


## Turns one kind of sound off and back on; crossed out while off. The pictures are drawn here, no font has them for sure.
func _sound_button(bus: StringName, tip: String) -> Button:
	var b := UiStyle.button("", 20, Vector2(60, 60))
	b.tooltip_text = tip
	b.pressed.connect(func() -> void:
		SoundSettings.toggle(bus)
		b.queue_redraw())
	b.draw.connect(func() -> void:
		var off := SoundSettings.volume(bus) == 0
		var color := UiStyle.FADED.darkened(0.3) if off else UiStyle.BONE
		if bus == SoundSettings.MUSIC:
			for r: Rect2 in [Rect2(18, 36, 9, 7), Rect2(24, 17, 4, 23), Rect2(24, 17, 18, 5), Rect2(38, 17, 4, 20), Rect2(32, 33, 9, 7)]:
				b.draw_rect(r, color)
		else:
			b.draw_colored_polygon(PackedVector2Array([Vector2(16, 24), Vector2(23, 24), Vector2(32, 16), Vector2(32, 43), Vector2(23, 35), Vector2(16, 35)]), color)
			for r: Rect2 in [Rect2(36, 24, 3, 11), Rect2(42, 20, 3, 19)]:
				b.draw_rect(r, color)
		if off:
			b.draw_line(Vector2(14, 14), Vector2(46, 45), Color("#e0533f"), 5.0))
	sound_buttons[bus] = b
	return b


func _place() -> void:
	var margin := UiStyle.side_margin(get_viewport())
	_column.position.x = margin + 24.0
	_column.reset_size()
	_column.position.y = maxf((size.y - _column.size.y) * 0.5, 12.0)
	_settle()


## The corner is as small as what is in it.
func _settle() -> void:
	_corner.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_corner.offset_right = -UiStyle.side_margin(get_viewport())
	_corner.offset_left = _corner.offset_right
	_corner.offset_bottom = -20.0
	_corner.offset_top = -20.0


func open_settings() -> void:
	_cover(SettingsPanel.new())


func open_resume() -> void:
	SavedRun.wanted = true
	_go_to_battle(resume)


func open_play() -> void:
	SavedRun.wanted = false
	_go_to_battle(play)


func _go_to_battle(button: Button) -> void:
	button.text = "Kopię grób..."  # the world takes a moment
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/battle.tscn")


func close_panel() -> void:
	if panel == null:
		return
	panel.queue_free()
	panel = null
	_front.visible = true
	_shade.visible = false
	play.grab_focus.call_deferred()


func _cover(p: MenuPanel) -> void:
	panel = p
	_front.visible = false
	_shade.visible = true
	p.back_pressed.connect(func() -> void:
		_click.play()
		close_panel()
		for b: Button in sound_buttons.values():
			b.queue_redraw())
	add_child(p)


## The back button of the phone; Esc on a computer.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		if panel:
			close_panel()
		else:
			get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and panel:
		close_panel()


func _process(_delta: float) -> void:
	if Updater.state == "downloading":
		update_note.text = "Pobieranie aktualizacji… %d%%" % roundi(Updater.progress() * 100.0)


static func version_label() -> String:
	var number := str(ProjectSettings.get_setting("application/config/version"))
	if Updater.build > 0:
		return "Wersja %s (kompilacja %d)" % [number, Updater.build]
	return "Wersja %s" % number


func _on_update_pressed() -> void:
	match Updater.state:
		"available":
			Updater.download()
		"ready":
			get_tree().quit()  # the new version loads on the next start
		"need_full":
			OS.shell_open(Updater.full_download_url())
		"error", "up_to_date":
			Updater.check()


func _on_update_state(state: String) -> void:
	update_note.visible = Updater.enabled and state != "idle"
	update_button.visible = update_note.visible and state not in ["checking", "downloading"]
	UiStyle.shine(update_button, state in ["available", "ready", "need_full"])
	match state:
		"checking":
			update_note.text = "Sprawdzanie aktualizacji…"
		"up_to_date":
			update_note.text = "Masz najnowszą wersję."
			update_button.text = "Sprawdź ponownie"
		"available":
			update_note.text = "Dostępna nowa wersja (kompilacja %d)." % int(Updater.remote.get("build", 0))
			update_button.text = "Aktualizuj"
		"ready":
			update_note.text = "Aktualizacja pobrana.\nUruchom grę ponownie, aby ją wczytać."
			update_button.text = "Zamknij grę"
		"need_full":
			update_note.text = "Ta wersja wymaga pobrania całej gry."
			update_button.text = "Pobierz pełną wersję"
		"error":
			update_note.text = "Nie udało się sprawdzić aktualizacji."
			update_button.text = "Spróbuj ponownie"
	_settle.call_deferred()
