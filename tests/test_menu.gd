extends "res://tests/test_base.gd"
## The main menu: its buttons and panels, what it says in every state of the update, and the sound settings.

const FILE := "user://test_settings.cfg"


func run() -> void:
	DirAccess.remove_absolute(FILE)
	SoundSettings.file = FILE
	Crypt.file = "user://test_menu_crypt.cfg"
	SavedRun.file = "user://test_menu_run.sav"
	SavedRun.forget()
	change_scene_to_file("res://scenes/main_menu.tscn")
	await wait_frames(3)
	var menu: Node = current_scene
	check(menu.play.text == "Graj" and menu.settings.text == "Ustawienia" and menu.quit.text == "Wyjdź", "three buttons")
	check(menu.version.text.contains(str(ProjectSettings.get_setting("application/config/version"))), "version shown: " + menu.version.text)
	check(not menu.update_button.visible, "no update button in the editor")

	menu.settings.pressed.emit()
	await wait_frames(2)
	var panel: SettingsPanel = menu.panel
	panel.sliders[SoundSettings.MUSIC].value = 35
	menu.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait_frames(2)
	check(menu.panel == null, "the back button of the phone closes the settings")
	SoundSettings.volumes.clear()  # as after a new start
	check(SoundSettings.volume(SoundSettings.MUSIC) == 35, "volume remembered")
	menu.sound_buttons[SoundSettings.MUSIC].pressed.emit()
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index(SoundSettings.MUSIC)), "music turned off")
	menu.sound_buttons[SoundSettings.MUSIC].pressed.emit()
	check(SoundSettings.volume(SoundSettings.MUSIC) == 35, "music back as loud as before")

	updater.enabled = true
	updater.remote = {"build": 42}
	# [state, a piece of the note, text of the button or "" when there is none]
	for row: Array in [["checking", "Sprawdzanie", ""], ["up_to_date", "najnowszą", "Sprawdź ponownie"], ["available", "42", "Aktualizuj"],
			["downloading", "Pobieranie", ""], ["ready", "ponownie", "Zamknij grę"], ["need_full", "całej gry", "Pobierz pełną wersję"], ["error", "Nie udało", "Spróbuj ponownie"]]:
		updater._set_state(row[0])
		await wait_frames(2)
		check(menu.update_note.text.contains(row[1]) and menu.update_button.visible == (row[2] != "")
			and (row[2] == "" or menu.update_button.text == row[2]), "update: " + str(row[0]))
	DirAccess.remove_absolute(FILE)

	menu.play.pressed.emit()
	await wait_frames(8)
	check(current_scene.name == "Battle", "Graj starts the battle")
	current_scene.go_back()
	await wait_frames(4)
	check(current_scene.name == "MainMenu", "and back to the menu")
	current_scene.settings.pressed.emit()
	await wait_frames(2)
	for b: Node in current_scene.panel.column.get_children():
		if b is Button and (b as Button).text.begins_with("Test hordy"):
			(b as Button).pressed.emit()
	await wait_frames(4)
	check(current_scene.name == "HordeTest", "the test of the horde is in the settings")
	var game: Node = current_scene
	game.set_count(1)
	game.set_wall(0)
	check(game.horde.count == 50 and is_equal_approx(game.arena.wall, 2.0), "size of the horde and the wall chosen")
	game.order.pressed.emit()
	await wait_frames(3)
	check(game.horde.state.count(Horde.State.STORM) == 50 and game.order.text == "DO MNIE!", "the order sends them to the wall")
	game.order.pressed.emit()
	check(game.horde.state.count(Horde.State.FOLLOW) == 50, "and calls them back")
	game.start_measure()
	for i: int in 3000:
		if game.measure == null:
			break
		game._measure_step(0.02 if game.horde.count < 500 else 0.1, 1.0)
		if i % 20 == 0:
			await process_frame
	check(game.results != null and game.horde.count == 50, "the measurement ends with its results and the horde from before")
	check(not game.order.is_visible_in_tree() and not game._numbers.is_visible_in_tree(), "nothing else on the screen with the results")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.results == null and game.order.is_visible_in_tree() and game._numbers.is_visible_in_tree(), "the back button closes the results")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait_frames(4)
	check(current_scene.name == "MainMenu", "and then goes to the menu")
