extends SceneTree
## Screenshots of the menu, its panels and the states of the update (to check the look without a phone).
## Needs a window: tools/screenshot.sh (Linux, also in the cloud).

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var updater: Node = root.get_node("Updater")
	change_scene_to_file("res://scenes/main_menu.tscn")
	await _frames(40)
	_save(out, "menu")
	updater.enabled = true
	updater.remote = {"build": 42}
	for state: String in ["available", "ready"]:
		updater._set_state(state)
		await _frames(4)
		_save(out, "update_" + state)
	current_scene.open_settings()
	await _frames(4)
	_save(out, "settings")
	current_scene.close_panel()
	current_scene.open_play()
	await _frames(4)
	_save(out, "play")
	quit()


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _save(out: String, what: String) -> void:
	root.get_texture().get_image().save_png("%s/%s.png" % [out, what])
	print("saved ", what)
