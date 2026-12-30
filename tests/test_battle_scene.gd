extends "res://tests/test_base.gd"
## The battle with fingers on the screen: the stick, the camera and a button at the same time.
## Runs with -- --touch, as on a phone.

var scene: Node


func run() -> void:
	Crypt.file = "user://test_battle_crypt.cfg"
	DirAccess.remove_absolute(Crypt.file)
	SavedRun.file = "user://test_battle_run.sav"
	SavedRun.forget()
	change_scene_to_file("res://scenes/battle.tscn")
	await _frames(3)
	scene = current_scene
	var size := root.get_visible_rect().size
	var start: Vector3 = scene.battle.lord.position
	# the first finger on the stick, the second turns the camera, the third holds the button
	var on_stick := Vector2(200, size.y - 200)
	_touch(0, on_stick, true)
	_drag(0, on_stick + Vector2(0, -90), Vector2(0, -90))
	await _frames(20)
	var first: Vector3 = scene.battle.lord.position - start
	check(first.z < -0.2 and absf(first.x) < 0.05, "up on the stick: away from the camera")
	var on_view := Vector2(size.x * 0.6, 200)
	_touch(1, on_view, true)
	var quarter := PI * 0.5 / 0.006
	_drag(1, on_view, Vector2(-quarter, 0))
	await _frames(2)
	check(absf(scene.camera.turned - PI * 0.5) < 0.05, "a finger on the right turns the camera")
	start = scene.battle.lord.position
	await _frames(20)
	var second: Vector3 = scene.battle.lord.position - start
	check(second.x < -0.2 and absf(second.z) < 0.05, "and up on the stick is again away from the camera (%s)" % second)
	var button: Control = scene.strike
	_touch(2, button.get_global_rect().get_center(), true)
	await _frames(5)
	check(scene.battle.lord.doing == LordState.Doing.STRIKE, "the third finger strikes")
	var turned: float = scene.camera.turned
	_drag(2, button.get_global_rect().get_center(), Vector2(50, 0))
	await _frames(2)
	check(is_equal_approx(scene.camera.turned, turned), "a finger on a button does not turn the camera")
	for i: int in 3:
		_touch(i, on_view, false)
	await _frames(2)
	check(not scene.strike.held and scene.stick.value == Vector2.ZERO, "all fingers up: nothing held")
	_touch(0, on_view, true)
	_drag(0, on_view, Vector2(100, 0))
	await _frames(2)
	check(scene.camera.turned != turned, "the camera can be taken again")
	_touch(0, on_view, false)
	_touch(0, scene.order.get_global_rect().get_center(), true)
	_touch(0, scene.order.get_global_rect().get_center(), false)
	await _frames(2)
	check(scene.battle.horde.charging and scene.order.text == "DO MNIE!", "the order button")
	# three upgrades: chosen with the second finger while the first one stays on the stick
	_touch(0, on_stick, true)
	scene.battle._owed = 1
	await _frames(4)
	check(scene._upgrades != null and not scene.strike.visible, "three upgrades on the screen, the buttons are gone")
	var card: Button = scene._upgrades.cards[1]
	var id: Upgrades.Id = scene.battle.offer[1]
	_touch(1, card.get_global_rect().get_center(), true)
	_touch(1, card.get_global_rect().get_center(), false)
	await _frames(2)
	check(scene.battle.levels.is_empty(), "a finger that comes too early chooses nothing")
	await create_timer(0.6).timeout
	_touch(1, card.get_global_rect().get_center(), true)
	_touch(1, card.get_global_rect().get_center(), false)
	_touch(0, on_stick, false)
	await _frames(3)
	check(scene.battle.levels == ({id: 1} as Dictionary[Upgrades.Id, int]) and scene._upgrades == null and scene.strike.visible, "the second finger chooses")
	scene.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(2)
	var seconds: float = scene.battle.seconds
	await _frames(5)
	check(scene._pause != null and scene.battle.seconds == seconds, "the back button makes a pause")
	scene.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(5)
	check(scene._pause == null and scene.battle.seconds > seconds, "and ends it")
	# through the gate with somebody from the army
	scene.battle.people.fallen = 30
	scene.battle._choices = Upgrades.STEPS.size()
	scene.battle.horde.raise(scene.battle.lord.position, 0.0, 0.5, Horde.Kind.GUARD)
	scene.battle.people.hurt(scene.battle.boss.me, 1e6, 0.0, 0.0, 0.0)
	await _frames(20)
	check(Crypt.beaten == 1 and scene._upgrades != null, "the Huntsman fallen: the shortcut is there, and one more upgrade")
	scene._upgrades.chosen.emit(scene.battle.offer[0])
	var souls: int = scene.battle.people.souls
	scene.battle.lord.position = Vector3(scene.battle.field.gate.x, 0, scene.battle.field.gate.y + 1.0)
	for i: int in 300:
		await process_frame
		if current_scene and current_scene != scene:
			break
	await _frames(3)
	scene = current_scene
	check(scene.battle.field.place == Field.Place.FARMS and scene.battle.horde.alive_count == 1 and _sum(scene.battle.levels) == 2, "through the gate to the farms with everything")
	check(Crypt.souls == souls and scene.battle.people.souls == souls, "souls are brought once")
	scene.battle.people.souls += 7
	scene.pause()
	check(Crypt.souls == souls + 7, "a break already brings the souls to the crypt")
	scene.pause()
	scene.battle.people.souls += 5
	scene.battle.second_chance = false
	scene.battle.lord.safe = 0.0
	scene.battle.lord.hurt(1000.0)
	scene._end_in = 0.1
	for i: int in 200:
		await process_frame
		if scene.end:
			break
	check(scene.end != null and not scene.strike.visible, "the lord falls: the end panel")
	scene.go_back()
	check(Crypt.souls == souls + 12, "the end brings the rest, once")
	await _frames(3)
	check(current_scene.scene_file_path == "res://scenes/main_menu.tscn", "back to the menu")


func _sum(levels: Dictionary[Upgrades.Id, int]) -> int:
	var out := 0
	for level: int in levels.values():
		out += level
	return out


## At least so many frames and as much time.
func _frames(count: int) -> void:
	for i: int in count:
		await create_timer(1.0 / 60.0).timeout


func _touch(finger: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = root.get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)


func _drag(finger: int, at: Vector2, by: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = finger
	e.position = root.get_final_transform() * at
	e.relative = root.get_final_transform().basis_xform(by)
	Input.parse_input_event(e)
