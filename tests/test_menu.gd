extends "res://tests/test_base.gd"
## The main menu: its buttons and panels, what it says in every state of the update, and the sound settings.

const FILE := "user://test_settings.cfg"


func run() -> void:
	DirAccess.remove_absolute(FILE)
	SoundSettings.file = FILE
	change_scene_to_file("res://scenes/main_menu.tscn")
	await wait_frames(3)
	var menu: Node = current_scene
	check(menu.play.text == "Graj" and menu.settings.text == "Ustawienia" and menu.quit.text == "Wyjdź", "three buttons")
	check(menu.version.text.contains(str(ProjectSettings.get_setting("application/config/version"))), "version shown: " + menu.version.text)
	check(not menu.update_button.visible, "no update button in the editor")

	menu.play.pressed.emit()
	await wait_frames(2)
	check(menu.panel != null and not menu.play.is_visible_in_tree(), "Graj opens its panel over the menu")
	menu.panel.back.pressed.emit()
	await wait_frames(2)
	check(menu.panel == null and menu.play.is_visible_in_tree(), "Wróć goes back to the menu")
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
