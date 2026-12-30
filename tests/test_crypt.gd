extends "res://tests/test_base.gd"
## The crypt: souls are saved, everything has its price and its top, and what was bought works in the next run.

const FILE := "user://test_crypt.cfg"


func run() -> void:
	_empty()
	_shop()
	_saved()
	_in_a_run()
	_skeletons()
	_zbyszek()
	await _scene()
	_empty()


func _empty() -> void:
	Crypt.file = FILE
	SavedRun.file = "user://test_crypt_run.sav"
	SavedRun.forget()
	DirAccess.remove_absolute(FILE)
	Crypt.forget()
	Crypt.prepare()


func _shop() -> void:
	check(Crypt.souls == 0 and not Crypt.can_buy_anything() and not Crypt.buy(Crypt.Id.ATTACK), "at first the crypt is empty")
	Crypt.add(16)
	check(Crypt.buy(Crypt.Id.ATTACK) and Crypt.souls == 1 and Crypt.level(Crypt.Id.ATTACK) == 1, "the first level costs 15 souls")
	check(not Crypt.buy(Crypt.Id.DEFENCE) and Crypt.souls == 1, "nothing on credit")
	Crypt.add(10000)
	while Crypt.buy(Crypt.Id.ATTACK):
		pass
	check(Crypt.level(Crypt.Id.ATTACK) == 5 and Crypt.price(Crypt.Id.ATTACK) == 0, "five levels, and no more")
	var good := true
	for id: Crypt.Id in Crypt.TEXTS:
		good = good and Crypt.numbers(id, Crypt.most(id)).length() > 3
	check(good and Crypt.ATTACK.size() == 6 and Crypt.DEFENCE.size() == 6, "every level has its number")
	check([1, 3, 5, 12, 22, 112].map(Crypt.count_souls) == ["1 dusza", "3 dusze", "5 dusz", "12 dusz", "22 dusze", "112 dusz"], "souls in good Polish")


func _saved() -> void:
	var souls := Crypt.souls
	Crypt.forget()
	Crypt.souls = 0
	check(Crypt.level(Crypt.Id.ATTACK) == 5 and Crypt.souls == souls, "all is there after a new start")
	var broken := FileAccess.open(FILE, FileAccess.WRITE)
	broken.store_string("[crypt]\nsouls=\"many\"\nattack=99\ndefence=-3\n")
	broken.close()
	Crypt.forget()
	Crypt.prepare()
	check(Crypt.souls == 0 and Crypt.level(Crypt.Id.ATTACK) == 5 and Crypt.level(Crypt.Id.DEFENCE) == 0, "a spoiled file does no harm")
	_empty()


func _in_a_run() -> void:
	var weak := Battle.new()
	var strong := Battle.new(1, {Crypt.Id.ATTACK: 5, Crypt.Id.DEFENCE: 5} as Dictionary[Crypt.Id, int])
	var a := weak.horde.raise(weak.lord.position, 0.0, 0.5, Horde.Kind.GUARD)
	var c := strong.horde.raise(strong.lord.position, 0.0, 0.5, Horde.Kind.GUARD)
	check(is_equal_approx(strong.horde.health[c], weak.horde.health[a] * 1.4) and is_equal_approx(strong.horde.bite, 1.4), "the horde is harder and bites harder")
	strong.offer.assign([Upgrades.Id.BONES])
	strong.choose(Upgrades.Id.BONES)
	check(is_equal_approx(strong.horde.health[c], weak.horde.health[a] * 1.4 * Upgrades.BONES_HEALTH[0]), "together with the upgrades of the run")
	for i: int in 2:
		weak.people.hurt(i, 1e6, 0.0, 0.0, 0.0)
	check(weak.people.souls >= 2, "the fallen leave souls (%d)" % weak.people.souls)
	weak.close()
	strong.close()


func _skeletons() -> void:
	var maps := 0
	for number: int in range(1, 31):
		maps += int(not Field.new(number).graves.is_empty())
	check(maps >= 12, "%d of 30 maps have graves" % maps)
	for bought: bool in [false, true]:
		var b := _with_graves(bought)
		var g := b.graves[0]
		var many := b.graves.size()
		b.lord.position = Vector3(g.x, 0, g.y + 1.5)
		check(b.graves_in_reach().is_empty(), "nobody gets up without an army")
		b.horde.raise(b.lord.position, 0.0, 0.5, Horde.Kind.PEASANT)
		check(b.graves_in_reach().is_empty() != bought, "graves answer only after Stare Kości (%s)" % bought)
		if bought:
			var there := b.graves_in_reach().size()
			b._raise()
			check(b.horde.alive_count == 1 + there and b.graves.size() == many - there, "%d skeletons got up, every grave once" % there)
			check(b.horde.kind[1] == Horde.Kind.SKELETON and b.horde._speed[1] > 0.0, "and they are skeletons")
		b.close()


func _zbyszek() -> void:
	var level := {Crypt.Id.ZBYSZEK: 1, Crypt.Id.OLD_BONES: 1} as Dictionary[Crypt.Id, int]
	var b := Battle.new(1, level, Field.Place.WOOD, 3)
	var z := b.horde.zbyszek()
	check(z >= 0 and is_equal_approx(b.horde.health[z], Horde.HEALTH[Horde.Kind.ZBYSZEK] * Crypt.veteran_at(3)), "Zbyszek comes along, stronger with every rank")
	check(b.horde.recruits() == 0, "but he alone is no army: he digs no graves")
	b.lord.hurt(1e6)
	b.advance(1.0 / 60.0)
	check(b.lost() and b.horde.zbyszek() >= 0, "and gives no second chance")
	b.close()
	check(Crypt.promote() and Crypt.rank == 1 and Crypt.numbers(Crypt.Id.ZBYSZEK, 1).contains(Crypt.RANKS[1]), "he is promoted")
	for i: int in 20:
		Crypt.promote()
	check(Crypt.rank == Crypt.RANKS.size() - 1, "up to a general")
	check(Crypt.farthest_start() == 0, "no shortcut at first")
	Crypt.conquer(Field.Place.WOOD)
	Crypt.start_next()
	Crypt.forget()
	Crypt.prepare()
	check(Crypt.start == Field.Place.FARMS and Crypt.rank == Crypt.RANKS.size() - 1, "start and rank are saved")
	Crypt.start_next()
	check(Crypt.start == Field.Place.WOOD, "and back to the wood")


func _with_graves(bought: bool) -> Battle:
	var number := 1
	while Field.new(number).graves.is_empty():
		number += 1
	return Battle.new(number, {Crypt.Id.OLD_BONES: int(bought)} as Dictionary[Crypt.Id, int])


func _scene() -> void:
	Crypt.add(60)
	change_scene_to_file("res://scenes/crypt.tscn")
	for i: int in 3:
		await process_frame
	var scene := current_scene
	var size := root.get_visible_rect()
	var inside := size.encloses(scene.start.get_global_rect()) and size.encloses(scene.back.get_global_rect())
	for b: Button in scene.buy_buttons.values():
		inside = inside and size.encloses(b.get_global_rect())
	check(inside, "everything fits on the screen")
	check(not scene._stage._skeleton.visible, "no skeleton yet")
	scene.buy_buttons[Crypt.Id.OLD_BONES].pressed.emit()
	await process_frame
	check(Crypt.souls == 10 and scene._stage._skeleton.visible and scene.buy_buttons[Crypt.Id.OLD_BONES].disabled, "bought: he stands in the crypt")
	check(scene.buy_buttons[Crypt.Id.ATTACK].disabled, "too few souls: the button sleeps")
	scene.go_back()
	for i: int in 3:
		await process_frame
	check(current_scene.crypt.text.contains("10 dusz"), "the menu shows how many souls there are")
