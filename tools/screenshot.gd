extends SceneTree
## Screenshots of the menu, its panels, the states of the update and the horde at the wall (to check the look without a phone).
## Needs a window: tools/screenshot.sh (Linux, also in the cloud).

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	Crypt.file = "user://shot_crypt.cfg"
	SavedRun.file = "user://shot_menu_run.sav"
	SavedRun.forget()
	Crypt.prepare()
	for rich: bool in [false, true]:
		Crypt.souls = 64 if rich else 9
		Crypt.levels = {Crypt.Id.OLD_BONES: int(rich), Crypt.Id.ATTACK: 2 * int(rich), Crypt.Id.DEFENCE: 5 * int(rich), Crypt.Id.ZBYSZEK: int(rich), Crypt.Id.MEMORY: 3 * int(rich)} as Dictionary[Crypt.Id, int]
		Crypt.beaten = int(rich)
		Crypt.rank = 3 * int(rich)
		change_scene_to_file("res://scenes/crypt.tscn")
		await _frames(20)
		_save(out, "crypt_rich" if rich else "crypt_poor")
	var updater: Node = root.get_node("Updater")
	change_scene_to_file("res://scenes/main_menu.tscn")
	await _frames(40)
	_save(out, "menu")
	var run := Battle.new(1, {}, Field.Place.FARMS)
	run.seconds = 312.0
	SavedRun.save(run)
	change_scene_to_file("res://scenes/main_menu.tscn")
	await _frames(20)
	_save(out, "menu_saved")
	SavedRun.forget()
	updater.enabled = true
	updater.remote = {"build": 42}
	for state: String in ["available", "ready"]:
		updater._set_state(state)
		await _frames(4)
		_save(out, "update_" + state)
	current_scene.open_settings()
	await _frames(4)
	_save(out, "settings")
	change_scene_to_file("res://scenes/horde_test.tscn")
	await _frames(5)
	var game: Node = current_scene
	for shot: Array in [["horde_palisade", 1, 0, 1, 9.0], ["horde_city", 3, 1, 1, 9.0], ["horde_capital", 7, 3, 2, 12.0], ["horde_near", 4, 2, 0, 8.0]]:
		game.set_count(shot[1])
		game.set_wall(shot[2])
		game.set_view(shot[3])
		game._look(1000.0)
		await _frames(3)
		if shot[0] == "horde_city":
			_save(out, "horde_follows")
		game.give_order()
		# the time runs without drawing everything in between
		for i: int in int(shot[4] * 60.0):
			var thought: PackedInt32Array = game.horde.advance(1.0 / 60.0)
			game._picture.update(thought)
		if shot[0] == "horde_near":
			game._lord.position = Vector3(3.5, 0, 4.5)
			game._look(1000.0)
		await _frames(3)
		_save(out, shot[0])
	game.start_measure()
	while game.measure:  # made-up frame rates, only to see the table
		game._measure_step(1.0 / (60.0 - game.measure.number * 5.0), 1.0)
	await _frames(3)
	_save(out, "horde_results")
	quit()


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _save(out: String, what: String) -> void:
	root.get_texture().get_image().save_png("%s/%s.png" % [out, what])
	print("saved ", what)
