extends SceneTree
## Screenshots of the first battle at chosen moments: tools/screenshot.sh <folder> <size> battle

var scene: Node
var b: Battle


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	change_scene_to_file("res://scenes/battle.tscn")
	await _frames(4)
	scene = current_scene
	b = scene.battle
	_save(out, "battle_start")
	# next to the first peasant, who runs
	_go(Vector2(b.people.x[0], b.people.z[0] + 2.0))
	_skip(0.5)
	b.strike = true
	b.lord.start(LordState.Doing.STRIKE)
	b.lord.progress = 0.4
	await _look(0.0, 13.0)
	_save(out, "battle_strike")
	b.people.hurt(0, 100.0, 0.0, 40.0, 2.0)
	b.people.hurt(1, 100.0, 0.0, 40.0, 2.0)
	b.people.x[1] = b.people.x[0] + 1.5
	b.people.z[1] = b.people.z[0] + 1.0
	_skip(1.0)
	_go(Vector2(b.people.x[0], b.people.z[0] + 1.8))
	await _look(0.6, 13.0)
	_save(out, "battle_bodies")
	b.ask_raise()
	_skip(0.8)
	await _look(0.6, 11.0)
	_save(out, "battle_rising")
	# behind a tree
	var tree: Vector2 = b.field.trees[3]
	_go(tree + Vector2(0, -2.2))
	await _look(0.0, 17.0)
	_save(out, "battle_tree")
	# an army in the village
	for i: int in range(2, 14):
		b.horde.raise(Vector3(-4 + i % 5, 0, -4 + i / 5), PI, i / 14.0, 1 if i % 4 == 0 else 0)
	_go(Vector2(0, -5))
	_skip(1.5)
	b.order(Battle.Order.CHARGE)
	_skip(3.5)
	await _look(-0.5, 19.0)
	_save(out, "battle_village")
	_skip(1.2)
	b.lord.wave_cool = 0.0
	b.ask_wave()
	await _look(0.3, 14.0)
	await _frames(3)
	_save(out, "battle_wave")
	for i: int in b.people.count:
		b.people.hurt(i, 1000.0, 0.0, 0.0, 0.0)
	scene._end_in = 0.0
	await _frames(4)
	_save(out, "battle_end")
	quit()


func _go(to: Vector2) -> void:
	b.lord.position = Vector3(to.x, 0, to.y)


## Lets the time run without drawing.
func _skip(seconds: float) -> void:
	for i: int in int(seconds * 60.0):
		b.advance(1.0 / 60.0)
		scene._undead.update(b.thought_horde)
		scene._living.update(b.thought_people)


func _look(turned: float, distance: float) -> void:
	scene.camera.turned = turned
	scene.camera.distance = distance
	scene.camera.follow(b.lord.position + Vector3(0, 1.0, 0), 1000.0)
	await _frames(2)


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _save(out: String, what: String) -> void:
	root.get_texture().get_image().save_png("%s/%s.png" % [out, what])
	print("saved ", what)
