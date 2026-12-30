extends "res://tests/test_battle.gd"
## A run saved in the middle goes on exactly as it would have gone; and nothing breaks when the file is old or spoiled.


func run() -> void:
	SavedRun.file = "user://test_run.sav"
	Crypt.file = "user://test_run_crypt.cfg"
	DirAccess.remove_absolute(Crypt.file)
	SavedRun.forget()
	check(not SavedRun.exists() and SavedRun.restore() == null, "no run at first")
	_goes_on(Field.Place.WOOD)
	_goes_on(Field.Place.FARMS)
	_goes_on(Field.Place.CITY)
	_after_an_update()
	_spoiled()
	await _scenes()
	SavedRun.forget()


## A battle in full swing: an army, upgrades, a broken bell, an open chest, an angry boss.
func _busy(place: Field.Place) -> Battle:
	var b := Battle.new(7, {Crypt.Id.ZBYSZEK: 1, Crypt.Id.ATTACK: 2} as Dictionary[Crypt.Id, int], place, 2)
	b._owed = 0
	b._choices = 3
	_take(b, Upgrades.Id.BONES, 2)
	_take(b, Upgrades.Id.FROST, 1)
	b.more_room = 40
	for i: int in 30:
		b.horde.raise(b.lord.position + Vector3(i % 6 - 3, 0, -i / 6), PI, i / 30.0, Horde.Kind.GUARD if i % 3 == 0 else Horde.Kind.PEASANT)
	b.lord.safe = 60.0
	b.chests.remove_at(0)
	if not b.people.bells.is_empty():
		b.people.bells[1].health = 0.0
	b.alarm = 39.0
	_wait(b, 2.0)
	b.lord.position = Vector3(b.field.lair.x, 0, b.field.lair.y + 9.0)
	for i: int in b.horde.count:
		b.horde.x[i] = b.lord.position.x + b.horde._place_x[i]
		b.horde.z[i] = b.lord.position.z + 3.0 + b.horde._place_z[i] * 0.5
	b.order(Battle.Order.CHARGE)
	b.way = Vector2(0.2, -0.4)
	b.strike = true
	_wait(b, 5.0)
	return b


func _goes_on(place: Field.Place) -> void:
	var a := _busy(place)
	if a.huntsman:
		a.huntsman.arrows.clear()
	var t := Time.get_ticks_usec()
	check(SavedRun.save(a, 0.7), "%s: saved" % Field.NAMES[place])
	print("      %.1f ms, %d kB" % [(Time.get_ticks_usec() - t) / 1000.0, FileAccess.get_file_as_bytes(SavedRun.file).size() / 1024])
	var h := SavedRun.summary()
	check(h["place"] == place and h["army"] == a.horde.alive_count, "the menu knows where and how many")
	var extra := {}
	var b := SavedRun.restore(extra)
	check(b != null and is_equal_approx(extra["turned"], 0.7) and _same(a, b), "all is as it was")
	b.way = a.way
	b.strike = a.strike
	for part: int in 3:
		_wait(a, 2.0)
		_wait(b, 2.0)
		for one: Battle in [a, b]:
			if not one.offer.is_empty():
				one.choose(one.offer[0])
	check(_same(a, b), "and goes on the same for the next 6 seconds (army %d, fallen %d, boss %.0f%%)" % [b.horde.alive_count, b.people.fallen, b.boss.health() * 100.0])
	a.close()
	b.close()


func _same(a: Battle, b: Battle) -> bool:
	var one := SavedRun._pack_all(a, 0.0)
	var other := SavedRun._pack_all(b, 0.0)
	var good := true
	for part: String in one:
		if one[part] is Dictionary:
			for name: String in one[part]:
				if one[part][name] != other[part][name]:
					print("      different: %s.%s" % [part, name])
					good = false
		elif one[part] != other[part]:
			print("      different: ", part)
			good = false
	return good


func _after_an_update() -> void:
	var a := _busy(Field.Place.FARMS)
	a.people.souls = 21
	var d := SavedRun._pack_all(a, 0.0)
	d["print"] = 1  # another map now
	(d["battle"] as Dictionary)["levels"][99] = 3  # and an upgrade that is no longer there
	_write([{"place": 1, "seconds": 100.0, "army": 5}, d])
	var b := SavedRun.restore()
	check(b != null and b.field.place == Field.Place.FARMS and b.horde.alive_count == a.horde.alive_count and b.horde.zbyszek() >= 0, "after an update the place starts anew with the same army")
	check(b.levels == a.levels and b.people.souls == 21 and b.people.fallen == a.people.fallen and is_equal_approx(b.horde.bite, a.horde.bite) and is_equal_approx(b.horde.veteran, a.horde.veteran), "upgrades, souls and the crypt too")
	_wait(b, 1.0)
	b.close()
	a.close()


func _write(what: Array) -> void:
	var f := FileAccess.open_compressed(SavedRun.file, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	for one: Variant in what:
		f.store_var(one)
	f.close()


func _spoiled() -> void:
	_write([{"place": 0, "seconds": 1.0, "army": 1}])
	check(SavedRun.restore() == null, "half of a file: no run")
	_write(["what?", 5])
	check(not SavedRun.exists(), "something else: no run")
	_write([{"place": 77, "seconds": 1.0, "army": 1}, {}])
	check(not SavedRun.exists(), "a place that is not there: no run")
	SavedRun.forget()


func _scenes() -> void:
	change_scene_to_file("res://scenes/battle.tscn")
	await wait_frames(4)
	var scene: Node = current_scene
	var b: Battle = scene.battle
	b.people.souls = 9
	b.seconds = 65.0
	b.horde.raise(b.lord.position, 0.0, 0.5, Horde.Kind.GUARD)
	b.lord.position.z -= 6.0
	scene.pause()
	scene.go_back()
	await wait_frames(4)
	var menu: Node = current_scene
	check(menu.resume.visible and menu.resume.text.contains("Las, 1:05"), "the menu offers to go on: " + menu.resume.text)
	menu.play.pressed.emit()
	check(menu.play.text.contains("?") and SavedRun.exists(), "a new run asks first")
	menu.resume.pressed.emit()
	await wait_frames(6)
	scene = current_scene
	check(scene.battle.horde.alive_count == 1 and scene.battle.seconds > 64.9 and scene.battle.lord.position.z < 64.0, "and the run goes on")
	check(Crypt.souls == 9 and scene._banked == 9, "no soul is counted twice")
	scene.battle.second_chance = false
	scene.battle.lord.safe = 0.0
	scene.battle.lord.hurt(1000.0)
	await wait_frames(3)
	check(not SavedRun.exists(), "death is death: the saved run is gone at once")
	scene.go_back()
	await wait_frames(4)
	check(not current_scene.resume.visible and current_scene.play.text == "Graj", "and the menu starts a new one")
