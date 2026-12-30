extends SceneTree
## Screenshots of a run at chosen moments: tools/screenshot.sh <folder> <size> battle

var scene: Node
var b: Battle


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	seed(int(OS.get_environment("MAP")) if OS.has_environment("MAP") else 3)
	Crypt.file = "user://shot_crypt.cfg"
	SavedRun.file = "user://shot_run.sav"
	Crypt.prepare()
	Crypt.levels[Crypt.Id.OLD_BONES] = 1
	Crypt.start = Field.Place.WOOD
	if OS.has_environment("CITY"):
		await _city(out)
		quit()
		return
	if OS.has_environment("ARMS"):
		await _arms(out)
		quit()
		return
	if OS.has_environment("FARMS"):
		await _farms(out)
		quit()
		return
	change_scene_to_file("res://scenes/battle.tscn")
	await _frames(4)
	scene = current_scene
	b = scene.battle
	_save(out, "run_start")
	b.lord.safe = 1e6
	b.people.hurt(0, 100.0, 0.0, 80.0, 2.0)
	for i: int in 14:
		b.horde.raise(Vector3(b.lord.position.x - 3 + i % 6, 0, 62 - i / 6), PI, i / 14.0, 1 if i % 4 == 0 else 0)
	# old graves: before and after the call
	if not b.graves.is_empty():
		_go(b.graves[0] + Vector2(1.5, 3.5))
		_skip(3.0)
		await _look(0.0, 10.0)
		_save(out, "run_graves")
		b.more_room = 20
		b._raise()
		scene.set_process(true)
		await create_timer(2.0).timeout
		await _look(0.0, 9.0)
		_save(out, "run_skeletons")
	# a chest
	_go(b.chests[0] + Vector2(1.0, 3.0))
	_skip(5.0)
	await _look(0.4, 15.0)
	_save(out, "run_chest")
	_go(b.chests[0])
	b.advance(1.0 / 60.0)
	await create_timer(0.8).timeout
	_save(out, "run_upgrades")
	scene._upgrades.chosen.emit(b.offer[0])
	# cards of all three colours, some with levels
	b.levels = {Upgrades.Id.BONES: 2, Upgrades.Id.FROST: 4, Upgrades.Id.RISING: 1} as Dictionary[Upgrades.Id, int]
	await _frames(2)
	b.offer.assign([Upgrades.Id.BONES, Upgrades.Id.FROST, Upgrades.Id.HEADLESS])
	await create_timer(0.8).timeout
	_save(out, "run_colours")
	scene._upgrades.chosen.emit(Upgrades.Id.FROST)
	# the farm
	_go(Vector2(0, 2))
	_skip(5.0)
	b.order(Battle.Order.CHARGE)
	_skip(3.0)
	await _look(-0.4, 24.0)
	_save(out, "run_farm")
	# the Huntsman
	b._choices = Upgrades.STEPS.size()
	b.order(Battle.Order.FOLLOW)
	_go(Vector2(b.field.lair.x + 1.0, b.field.lair.y + 7.0))
	_skip(2.0)
	for i: int in 900:
		b.advance(1.0 / 60.0)
		if b.huntsman._aiming > 0.0 and b.huntsman._aiming < 0.4:
			break
	await _look(0.2, 19.0)
	_save(out, "run_huntsman")
	for i: int in 200:
		b.advance(1.0 / 60.0)
		if not b.huntsman.arrows.is_empty() and b.huntsman.arrows[0].left < 22.0:
			break
	await _look(0.0, 13.0)
	_save(out, "run_arrow")
	# frost and fear among the peasants of the farm
	b.people.fear = 3.0
	b.people.fear_guards = true
	for i: int in b.people.count:
		if b.people.alive[i] and i != b.huntsman.me and absf(b.people.z[i]) < 15.0:
			_go(Vector2(b.people.x[i], b.people.z[i] + 5.0))
			break
	_skip(4.0)
	await _look(0.0, 13.0)
	await create_timer(1.0).timeout
	_save(out, "run_frost")
	b.horde.headless_time = 7.0
	for i: int in b.horde.count:
		if i % 2:
			b.horde.hurt(i, 200.0, 0.0, 0.0, 0.0)
	_skip(0.6)
	await _look(0.0, 11.0)
	_save(out, "run_headless")
	scene.pause()
	await _frames(2)
	_save(out, "run_pause")
	scene.pause()
	b.people.hurt(b.huntsman.me, 1e6, 0.0, 0.0, 0.0)
	scene._end_in = 0.0
	await _frames(4)
	_save(out, "run_end")
	quit()


func _go(to: Vector2) -> void:
	b.lord.position = Vector3(to.x, 0, to.y)


## The farms: tools/screenshot.sh with FARMS=1.
func _farms(out: String) -> void:
	Crypt.start = Field.Place.FARMS
	Crypt.levels[Crypt.Id.ZBYSZEK] = 1
	change_scene_to_file("res://scenes/battle.tscn")
	await _frames(4)
	scene = current_scene
	b = scene.battle
	for i: int in 2:
		await create_timer(0.6).timeout
		scene._upgrades.chosen.emit(b.offer[0])
	b._choices = Upgrades.STEPS.size()
	b.lord.safe = 1e6
	b.more_room = 60
	await _frames(3)
	_save(out, "farm_start")
	for i: int in 25:
		b.horde.raise(Vector3(b.lord.position.x - 3 + i % 6, 0, 66 - i / 6), PI, i / 25.0, 1 if i % 4 == 0 else 0)
	scene.set_process(false)
	for t: Array in b.field.things:
		if t[0] == &"mill" or t[0] == &"bell":
			_go(Vector2(float(t[1]) - 2.0, float(t[2]) + 5.0))
			_skip(2.0)
			await _look(0.3, 14.0)
			_save(out, "farm_%s" % t[0])
	for r: Rect2 in b.field.beds:
		_go(r.get_center() + Vector2(0, 4))
		await _look(0.0, 14.0)
		_save(out, "farm_beds")
	_go(b.field.lair + Vector2(-3.0, 6.0))
	_skip(4.0)
	await _look(0.0, 12.0)
	_save(out, "farm_paladin")
	b.boss.struck(false)
	for i: int in 400:
		b.advance(1.0 / 60.0)
		if (b.boss as Paladin)._slams and b.boss.wide > 0.0 and (b.boss as Paladin)._left < 0.5:
			break
	scene._process(0.001)
	await _look(0.4, 10.0)
	_save(out, "farm_slam")
	b.people.hurt(b.boss.me, 1e6, 0.0, 0.0, 0.0)
	b.people.hurt(b.boss.me, 1e6, 0.0, 0.0, 0.0)
	scene._place.show_gate(b.field.gate)
	_go(b.field.gate + Vector2(0, 7))
	await _look(0.0, 10.0)
	_save(out, "farm_gate")
	scene.set_process(true)
	await create_timer(2.5).timeout
	await _frames(3)
	_save(out, "farm_end")


## Lets the time run without drawing.
func _skip(seconds: float) -> void:
	for i: int in int(seconds * 60.0):
		b.advance(1.0 / 60.0)


func _look(turned: float, distance: float) -> void:
	for i: int in b.horde.count:
		scene._undead._write(i)
	scene._living.update(PackedInt32Array(range(Crowd.SLICES)))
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


## The dead with their weapons, and a hunter: ARMS=1.
func _arms(out: String) -> void:
	Crypt.levels[Crypt.Id.MEMORY] = 3
	Crypt.levels[Crypt.Id.ZBYSZEK] = 1
	change_scene_to_file("res://scenes/battle.tscn")
	await _frames(4)
	scene = current_scene
	b = scene.battle
	b.lord.safe = 1e6
	b.more_room = 40
	for i: int in 24:
		b.horde.raise(b.lord.position + Vector3(-3 + i % 6, 0, -i / 6), PI, i / 24.0, [Horde.Kind.PEASANT, Horde.Kind.GUARD, Horde.Kind.PEASANT, Horde.Kind.ARCHER][i % 4])
	_skip(3.0)
	await _look(PI * 0.9, 8.0)
	_save(out, "arms_army")
	for i: int in b.people.count:
		if b.people.kind[i] == People.Kind.HUNTER:
			_go(Vector2(b.people.x[i], b.people.z[i] + 7.0))
			for k: int in b.horde.count:
				b.horde.x[k] = b.lord.position.x + b.horde._place_x[k]
				b.horde.z[k] = b.lord.position.z + 2.0 + b.horde._place_z[k] * 0.5
			break
	for i: int in 600:
		b.advance(1.0 / 60.0)
		if b.arrows.count > 2:
			break
	await _look(0.5, 13.0)
	_save(out, "arms_hunter")
	b.order(Battle.Order.CHARGE)
	_skip(2.5)
	await _look(0.5, 14.0)
	_save(out, "arms_fight")


## The city: CITY=1.
func _city(out: String) -> void:
	Crypt.start = Field.Place.CITY
	Crypt.levels[Crypt.Id.ZBYSZEK] = 1
	Crypt.levels[Crypt.Id.MEMORY] = 2
	change_scene_to_file("res://scenes/battle.tscn")
	await _frames(4)
	scene = current_scene
	b = scene.battle
	b._choices = Upgrades.STEPS.size()
	for i: int in 4:
		await create_timer(0.6).timeout
		scene._upgrades.chosen.emit(b.offer[0])
	b.lord.safe = 1e6
	b.more_room = 60
	await _frames(3)
	scene.set_process(false)
	for i: int in 40:
		b.horde.raise(b.lord.position + Vector3(i % 6 - 3, 0, -i / 6), PI, i / 40.0, 1 if i % 4 == 0 else 0)
	_skip(1.5)
	scene._process(0.001)
	await _look(0.0, 17.0)
	_save(out, "city_start")
	b.way = Vector2(0, -1)
	_skip(4.0)
	b.way = Vector2.ZERO
	_skip(0.5)
	scene._process(0.001)
	await _look(0.2, 17.0)
	_save(out, "city_street")
	_go(b.people.bells[0].at + Vector2(2, 6))
	for i: int in b.horde.count:
		b.horde.x[i] = b.lord.position.x
		b.horde.z[i] = b.lord.position.z + 1.0
	_skip(2.5)
	scene._process(0.001)
	await _look(-0.3, 20.0)
	_save(out, "city_market")
	_go(b.field.lair + Vector2(0.5, -1.0))
	b.people.yaw[b.boss.me] = 0.2
	b.people.old_yaw[b.boss.me] = 0.2
	scene._process(0.001)
	await _look(0.5, 8.0)
	_save(out, "city_kat")
	_go(b.field.lair + Vector2(0, 9))
	for i: int in b.horde.count:
		b.horde.x[i] = b.lord.position.x
		b.horde.z[i] = b.lord.position.z + 2.0
	b.people.health[b.boss.me] = 5000.0
	for i: int in 900:
		b.advance(1.0 / 60.0)
		if b.boss.wide > 0.0 and (b.boss as Executioner)._left < 0.5:
			break
	scene._process(0.001)
	await _look(0.2, 13.0)
	_save(out, "city_axe")
	_skip(0.75)
	scene._process(0.001)
	await _look(0.2, 13.0)
	_save(out, "city_whirl")
