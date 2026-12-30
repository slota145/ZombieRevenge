extends "res://tests/test_battle.gd"
## The second place: bells, the Paladin, the way there from the wood, and a bot that plays it.


func run() -> void:
	_worlds(Field.Place.FARMS)
	_bells()
	_paladin()
	_from_the_wood()
	# the bot wins about every other time, so it may try a few woods
	var won := 0
	var tried := 0
	for number: int in [1, 4, 5, 6]:
		if won > 0:
			break
		tried += 1
		var a := _play(number, true, true)
		if not a.cleared():
			continue
		var b := _play(0, true, true, 38, a.next(number + 50))
		print("      from the wood %d to the farms: %s, %s" % [number, "won" if b.cleared() else "lost", _story(b)])
		won += int(b.cleared())
		a.close()
		b.close()
	check(won >= 1, "a careful lord can win both places (%d of %d tried)" % [won, tried])


func _farm() -> Battle:
	var b := Battle.new(1, {}, Field.Place.FARMS)
	b._owed = 0
	b._choices = Upgrades.STEPS.size()
	return b


## Everybody but the boss.
func _send_away(b: Battle) -> void:
	for i: int in b.people.count:
		if i != b.boss.me:
			b.people.take_away(i)
			b.people.alive[i] = 0


func _bells() -> void:
	var b := _farm()
	check(b.people.bells.size() == 3, "three bells")
	var bell := b.people.bells[0]
	b.lord.safe = 1000.0
	# everybody else goes away; one peasant with the lord behind him
	_send_away(b)
	var i := b.people.settle(bell.at + Vector2(0, 9), People.Kind.PEASANT)
	b.lord.position = Vector3(bell.at.x, 0, bell.at.y + 14.0)
	var before := b.alarm
	_wait(b, 6.0)
	check(b.alarm > before + Bell.NOISE * 0.9, "a frightened peasant runs to the bell and rings (alarm %.0f)" % b.alarm)
	_wait(b, 12.0)
	check(b.people._rings[i] == 0, "but not for ever")
	b.lord.position = Vector3(bell.at.x + 1.8, 0, bell.at.y)
	b.strike = true
	_wait(b, 3.0)
	b.strike = false
	check(bell.health <= 0.0, "the staff silences a bell")
	var other := b.people.settle(bell.at + Vector2(0, 9), People.Kind.PEASANT)
	b.lord.position = Vector3(bell.at.x, 0, bell.at.y + 14.0)
	_wait(b, 3.0)
	check(b.people._rings[other] == Bell.RINGS, "nobody rings a broken one")
	b.close()


func _paladin() -> void:
	var b := _farm()
	var p := b.boss as Paladin
	_send_away(b)
	b.lord.safe = 1000.0
	b.people.hurt(p.me, 100.0, 0.0, 0.0, 0.0, 0)
	check(is_equal_approx(b.people.health[p.me], Paladin.HEALTH - 100.0 * Paladin.SHIELD), "behind his shield he hardly feels anything")
	for i: int in 12:
		b.horde.raise(Vector3(b.people.x[p.me] - 1.5 + i % 4, 0, b.people.z[p.me] + 1.5 + i / 4), PI, 0.5, Horde.Kind.PEASANT)
	b.horde.charge()
	_wait(b, 6.0)
	check(b.horde.alive_count <= 9, "he smashes several at once (%d of 12 left)" % b.horde.alive_count)
	b.lord.position = Vector3(b.people.x[p.me], 0, b.people.z[p.me] + 1.8)
	b.strike = true
	_wait(b, 0.5)
	b.strike = false
	check(p.duel > 0.0 and p.open(), "hit by the lord he wants a duel")
	b.lord.safe = 0.0
	var health := b.lord.health
	var stuck := false
	for i: int in 400:
		p.duel = 5.0
		var at := Vector2(b.lord.position.x, b.lord.position.z)
		# jumps aside as soon as the circle stands still
		b.way = at - p.home if p.wide > 0.0 and p._left < Paladin.SLAM_FIXED else Vector2.ZERO
		b.advance(STEP)
		if p.stuck > 0.0:
			stuck = true
			break
	check(stuck and b.lord.health == health, "his blow can be dodged (health %.0f), and the hammer sticks" % b.lord.health)
	check(p.takes() > 1.0, "then everything hurts him more")
	b.people.hurt(p.me, 1e6, 0.0, 0.0, 0.0)
	b.advance(STEP)
	check(b.cleared() and not b.won() and b.gate_open, "the Paladin fallen: the gate to the city opens")
	b.close()


func _from_the_wood() -> void:
	var a := Battle.new(3)
	a._choices = Upgrades.STEPS.size()
	_take(a, Upgrades.Id.BONES, 3)
	_take(a, Upgrades.Id.LEASH, 2)
	a.people.fallen = 40
	a.people.souls = 33
	a.second_chance = false
	for i: int in 9:
		a.horde.raise(a.lord.position, 0.0, i / 9.0, Horde.Kind.GUARD if i < 3 else Horde.Kind.SKELETON)
	a.lord.health = 30.0
	a.people.hurt(a.boss.me, 1e6, 0.0, 0.0, 0.0)
	a.advance(STEP)
	check(a.cleared() and not a.over() and a.gate_open and a.offer.size() == 3, "after the Huntsman the gate opens, with one more choice")
	a.choose(a.offer[0])
	var alarm := a.alarm
	_wait(a, 3.0)
	check(a.alarm == alarm, "and nobody looks for him any more")
	a.lord.position = Vector3(a.field.gate.x, 0, a.field.gate.y + 1.0)
	a.advance(STEP)
	check(a.crossed, "he goes through")
	var b := a.next(8)
	check(b.field.place == Field.Place.FARMS and b.horde.alive_count == 9 and b.limit() == a.limit(), "with the army and its limit (%d)" % b.limit())
	check(b.levels == a.levels and is_equal_approx(b.horde.tough, a.horde.tough) and not b.second_chance, "with the upgrades, and the second chance stays used")
	check(is_equal_approx(b.lord.health, 30.0 + Battle.REST) and b.people.souls == a.people.souls and b.alarm == 0.0, "a little rested, with all the souls, and nobody knows of him yet")
	a.close()
	b.close()
	var c := Battle.new(8, {}, Field.Place.FARMS)
	c.advance(STEP)
	check(c.offer.size() == 3 and c.limit() == Battle.LIMIT + Battle.SHORTCUT_ROOM and c.horde.alive_count == 0, "the shortcut: alone, with two choices and a bit more room")
	c.close()
