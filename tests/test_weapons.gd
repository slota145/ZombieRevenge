extends "res://tests/test_battle.gd"
## The hunters of the wood, and the dead who remember their weapons.


func run() -> void:
	_hunter()
	_raised()
	_spears()
	_tools()
	_bows()
	_together()
	_saved()


## An empty wood with only the lord, somewhere in the open.
func _quiet(memory := 0) -> Battle:
	var b := Battle.new(1, {Crypt.Id.MEMORY: memory} as Dictionary[Crypt.Id, int])
	for i: int in b.people.count:
		if not b.people.is_boss(i):
			b.people.alive[i] = 0
			b.people.state[i] = People.State.GONE
	b.lord.position = Vector3(b.field.start.x, 0, b.field.start.z)
	return b


func _foe(b: Battle, kind: People.Kind, away: Vector2) -> int:
	return b.people.settle(Vector2(b.lord.position.x, b.lord.position.z) + away, kind)


func _hunter() -> void:
	var fair := true
	for n: int in range(1, 21):
		var many := Field.new(n).hunters.size()
		fair = fair and many >= 1 and many <= 6
	check(fair and Field.new(1, Field.Place.FARMS).hunters.is_empty(), "a few hunters in every wood, none on the farms")
	var b := _quiet()
	var i := _foe(b, People.Kind.HUNTER, Vector2(0, -8))
	var before := b.lord.health
	_wait(b, 4.0)
	check(is_equal_approx(before - b.lord.health, People.HUNTER_LORD) or is_equal_approx(before - b.lord.health, People.HUNTER_LORD * 2.0), "a hunter hits a lord who stands still (health %.0f)" % b.lord.health)
	b.lord.position = Vector3(b.people.x[i], 0, b.people.z[i] + 2.5)
	b.people._cool[i] = 5.0
	_wait(b, 1.2)
	check(Vector2(b.people.x[i] - b.lord.position.x, b.people.z[i] - b.lord.position.z).length() > 3.2, "and steps back from him")
	b.close()


func _raised() -> void:
	var b := _quiet(3)
	var i := _foe(b, People.Kind.HUNTER, Vector2(0, -2))
	b.people.hurt(i, 1000.0, b.lord.position.x, b.lord.position.z, 0.0)
	_wait(b, 0.6)
	b._raise()
	check(b.horde.count == 1 and b.horde.kind[0] == Horde.Kind.ARCHER and b.horde.has_weapon(0), "he gets up as an archer")
	b.close()


## How much the foe loses to one of the dead, who stands still and is this far away.
func _loss(memory: int, kind: Horde.Kind, far: float, seconds: float) -> float:
	var b := _quiet(memory)
	b.lord.safe = 1e6
	var i := _foe(b, People.Kind.GUARD, Vector2(0, -5))
	b.people.health[i] = 5000.0
	var z := b.horde.raise(b.lord.position + Vector3(0, 0, -5.0 + far), PI, 0.3, kind)
	b.horde.health[z] = 1e6
	b.order(Battle.Order.CHARGE)
	_wait(b, seconds)
	var lost := 5000.0 - b.people.health[i]
	b.close()
	return lost


func _spears() -> void:
	var b := _quiet(1)
	for kind: Horde.Kind in [Horde.Kind.PEASANT, Horde.Kind.GUARD, Horde.Kind.ZBYSZEK, Horde.Kind.SKELETON, Horde.Kind.ARCHER] as Array[Horde.Kind]:
		b.horde.raise(b.lord.position, 0.0, 0.5, kind)
	var h := b.horde
	check(range(5).map(h.has_weapon) == [false, true, true, false, false], "the first level: spears and the pan")
	h.memory = 2
	check(range(5).map(h.has_weapon) == [true, true, true, false, false], "the second one: pitchforks and sickles")
	h.memory = 3
	check(range(5).map(h.has_weapon) == [true, true, true, false, true], "the third one: bows; skeletons remember nothing")
	h.memory = 0
	check(range(5).map(h.has_weapon) == [false, false, false, false, false], "nobody without the crypt")
	h.memory = 1
	check(h._reach(1) > Horde.REACH * 1.8 and h._reach(0) == Horde.REACH, "a spear reaches over a friend")
	b.close()


func _tools() -> void:
	var bare := _loss(1, Horde.Kind.PEASANT, 1.5, 12.0)
	var with := _loss(2, Horde.Kind.PEASANT, 1.5, 12.0)
	check(bare > 0.0 and with > bare * 1.15, "a pitchfork hits harder than teeth (%.0f, %.0f)" % [bare, with])
	var pan := _quiet(1)
	pan.lord.safe = 1e6
	var i := _foe(pan, People.Kind.GUARD, Vector2(0, -3))
	pan.people.health[i] = 5000.0
	pan.horde.raise(pan.lord.position + Vector3(0, 0, -2), PI, 0.3, Horde.Kind.ZBYSZEK)
	pan.order(Battle.Order.CHARGE)
	var bonks := 0
	var stunned := false
	for k: int in 300:
		pan.advance(1.0 / 60.0)
		for e: Array in pan.horde.events:
			bonks += int(e[0] == &"bonk")
		pan.horde.events.clear()
		stunned = stunned or pan.people._stun[i] > 0
	check(bonks >= 2 and stunned, "the pan of Zbyszek stuns (%d times)" % bonks)
	pan.close()


func _bows() -> void:
	var b := _quiet(3)
	b.lord.safe = 1e6
	var i := _foe(b, People.Kind.PEASANT, Vector2(0, -7))
	b.people._speed[i] = 0.0
	var z := b.horde.raise(b.lord.position, PI, 0.3, Horde.Kind.ARCHER)
	b.order(Battle.Order.CHARGE)
	var nearest := 100.0
	var shots := 0
	for k: int in 900:
		b.advance(1.0 / 60.0)
		for e: Array in b.horde.events:
			shots += int(e[0] == &"bow")
		b.horde.events.clear()
		if not b.people.alive[i]:
			break
		nearest = minf(nearest, Vector2(b.horde.x[z] - b.people.x[i], b.horde.z[z] - b.people.z[i]).length())
	check(not b.people.alive[i] and shots >= 2 and nearest > 4.0, "an archer wins from afar (%d arrows, never nearer than %.1f m)" % [shots, nearest])
	check(b.lord.health >= LordState.HEALTH, "his arrows do not hurt the lord")
	b.close()


## The author's wish: the horde stays together. Archers must not stay behind when the lord walks on.
func _together() -> void:
	var b := _quiet(3)
	b.lord.safe = 1e6
	b.more_room = 40
	for i: int in 20:
		b.horde.raise(b.lord.position + Vector3(i % 5 - 2, 0, i / 5), PI, i / 20.0, Horde.Kind.ARCHER if i % 2 == 0 else Horde.Kind.PEASANT)
	for i: int in 3:
		var f := _foe(b, People.Kind.GUARD, Vector2(i * 2 - 2, -12))
		b.people.health[f] = 1e6
		b.people._speed[f] = 0.0
	b.way = Vector2(0, 1)
	var worst := 0.0
	for part: int in 8:
		b.way = Vector2(0, -1) if part % 4 < 2 else Vector2(0, 1)
		_wait(b, 1.0)
		for i: int in b.horde.count:
			worst = maxf(worst, Vector2(b.horde.x[i] - b.lord.position.x, b.horde.z[i] - b.lord.position.z).length())
	check(worst < 11.0, "archers keep up with the lord (the farthest one %.1f m)" % worst)
	b.close()


func _saved() -> void:
	SavedRun.file = "user://test_weapons_run.sav"
	var a := _quiet(3)
	a.arrows.shoot(Vector2(0, 0), Vector2(0, 9), 1.0, 2.0)
	SavedRun.save(a)
	var b := SavedRun.restore()
	check(b != null and b.arrows.count == 1 and b.arrows.for_lord[0] == 2.0, "arrows in the air are saved")
	check(b.horde.memory == 3, "and what the dead remember")
	a.close()
	b.close()
	SavedRun.forget()
