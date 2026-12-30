extends "res://tests/test_battle.gd"
## The third place: narrow streets, the Executioner, and a bot that plays it.


func run() -> void:
	_worlds(Field.Place.CITY)
	_streets()
	_together()
	_whirl()
	_bodies_on_the_ground()
	_bare_chest()
	_bot()


func _city(number := 1) -> Battle:
	var b := Battle.new(number, {}, Field.Place.CITY)
	b._owed = 0
	b._choices = Upgrades.STEPS.size()
	return b


## Everybody but the boss.
func _send_away(b: Battle) -> void:
	for i: int in b.people.count:
		if i != b.boss.me:
			b.people.take_away(i)
			b.people.alive[i] = 0


func _streets() -> void:
	var b := _city()
	_send_away(b)
	check(b.people.bells.size() == 2 and b.field.trees.is_empty(), "two bells and no trees")
	var c := Battle.new(1, {}, Field.Place.CITY)
	check(c._owed == Battle.SHORTCUT_CHOICES * 2 and c.limit() == Battle.LIMIT + Battle.SHORTCUT_ROOM * 2, "the shortcut to the city: four choices and more room")
	c.close()
	# nobody sees or hits through a house
	var h: Array = b.field.houses[0]
	var west := Vector2(float(h[0]) - float(h[2]) - 0.8, h[1])
	var east := Vector2(float(h[0]) + float(h[2]) + 0.8, h[1])
	var i := b.people.settle(west, People.Kind.GUARD)
	b.lord.position = Vector3(east.x, 0, east.y)
	check(b.people._danger(i, 50.0) == Vector2.INF, "a guard does not see through a house")
	b.lord.yaw = -PI * 0.5
	b._hit(50.0, -1.0, 10.0, 0.0, 0)
	check(b.people.health[i] == People.HEALTH[People.Kind.GUARD] * b.people.strength, "and the staff does not hit through it")
	b.close()


## The author's wish: the horde stays together, also around corners.
func _together() -> void:
	var b := _city(2)
	_send_away(b)
	b.lord.safe = 1e6
	for i: int in 50:
		b.horde.raise(b.lord.position + Vector3(i % 6 - 3, 0, -i / 6), PI, i / 50.0, Horde.Kind.PEASANT)
	_wait(b, 2.0)
	var goals: Array[Vector2] = [Vector2(-15, 45), Vector2(-15, 15), Vector2(15, 15), Vector2(15, -15), Vector2(0, -45)]
	var far := PackedFloat32Array()
	var arrived := 0
	for goal: Vector2 in goals:
		for k: int in 900:
			var at := Vector2(b.lord.position.x, b.lord.position.z)
			if at.distance_to(goal) < 1.0:
				arrived += 1
				break
			b.way = b.field.way(at, goal) - at
			b.advance(STEP)
			if k % 20 == 0:
				for i: int in b.horde.count:
					far.append(Vector2(b.horde.x[i], b.horde.z[i]).distance_to(at))
	far.sort()
	b.way = Vector2.ZERO
	_wait(b, 5.0)
	var last := 0.0
	for i: int in b.horde.count:
		last = maxf(last, Vector2(b.horde.x[i] - b.lord.position.x, b.horde.z[i] - b.lord.position.z).length())
	check(arrived == goals.size(), "the lord gets everywhere (%d of %d)" % [arrived, goals.size()])
	check(far[int(far.size() * 0.95)] < 14.0, "fifty of them follow him through the streets (most within %.1f m)" % far[int(far.size() * 0.95)])
	check(last < 12.0, "and nobody gets lost behind a house (the farthest %.1f m)" % last)
	b.close()


func _ready_for_the_axe(b: Battle, many: int) -> Executioner:
	var k := b.boss as Executioner
	_send_away(b)
	b.lord.safe = 1e6
	b.lord.position = Vector3(b.field.lair.x, 0, b.field.lair.y + 9.0)
	for i: int in many:
		b.horde.raise(Vector3(b.people.x[k.me] - 1.5 + i % 4, 0, b.people.z[k.me] + 1.5 + i / 4 * 0.6), PI, 0.5, Horde.Kind.ZBYSZEK if i == 0 else Horde.Kind.PEASANT)
	for i: int in b.horde.count:
		b.horde.health[i] = 1000.0
	return k


func _whirl() -> void:
	var b := _city()
	var k := _ready_for_the_axe(b, 14)
	b.horde.headless_time = 9.0
	b.horde.charge()
	for i: int in 600:
		b.advance(STEP)
		if k.tired > 0.0:
			break
	check(k.heads == Executioner.HEADS and b.horde.alive_count == 14 - k.heads, "his axe takes %d heads, and nobody fights on without one" % k.heads)
	check(b.horde.zbyszek() >= 0, "the pot saves Zbyszek")
	check(k.takes() > 1.0, "then he is out of breath, and everything hurts him more")
	_wait(b, Executioner.TIRED + 0.1)
	check(k.takes() < 1.0, "but not for long")
	b.close()
	# whoever calls the horde back in time saves it
	var c := _city()
	var e := _ready_for_the_axe(c, 14)
	c.horde.charge()
	for i: int in 900:
		c.advance(STEP)
		if e.wide > 0.0 and e._left > 0.0:
			c.order(Battle.Order.FOLLOW)
		if e.tired > 0.0:
			break
	check(e.tired > 0.0 and e.heads <= 3, "called back in time the horde keeps its heads (%d lost)" % e.heads)
	c.people.health[e.me] = Executioner.HEALTH * 0.4
	var people := c.people.alive_count
	c.order(Battle.Order.CHARGE)
	var again := false
	for i: int in 900:
		c.advance(STEP)
		again = again or e._second
	check(again and c.people.count > people + 3, "in the second half he calls for help and whirls twice")
	c.people.hurt(e.me, 1e6, 0.0, 0.0, 0.0)
	c.advance(STEP)
	check(c.won(), "the Executioner fallen: the run is won")
	c.close()


func _bodies_on_the_ground() -> void:
	var b := _city()
	var k := b.boss as Executioner
	_send_away(b)
	b.lord.safe = 1e6
	b.lord.position = Vector3(b.field.lair.x, 0, b.field.lair.y + 9.0)
	var i := b.people.settle(Vector2(b.people.x[k.me] + 3.0, b.people.z[k.me]), People.Kind.GUARD)
	b.people.hurt(i, 1e6, 0.0, 0.0, 0.0)
	_wait(b, 4.0)
	check(k.chopped == 1 and b.people.state[i] == People.State.GONE, "a body near him is raised by nobody")
	b.close()


## Guards and peasants must not get the muscles of the Executioner.
func _bare_chest() -> void:
	var only_his := 0
	for joint: Vector2 in CrowdView.body(true).surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2] as PackedVector2Array:
		only_his += int(joint.y > 0.5)
	check(only_his == 3 * 24, "chest and two bare arms are only his (%d corners)" % only_his)


func _bot() -> void:
	var won := 0
	var tried := 0
	for number: int in [2, 3, 4]:
		if won > 0:
			break
		tried += 1
		var levels := {Crypt.Id.ATTACK: 3, Crypt.Id.DEFENCE: 3, Crypt.Id.MEMORY: 1} as Dictionary[Crypt.Id, int]
		var b := _play(0, true, true, 40, Battle.new(number, levels, Field.Place.CITY))
		won += int(b.won())
		print("      by the shortcut to the city %d: %s, %s" % [number, "won" if b.won() else "lost", _story(b)])
		b.close()
	check(won >= 1, "with some upgrades of the crypt a careful lord can win the city (%d of %d tried)" % [won, tried])
	check(_typical(_spread[0]) < 6.5 and _typical(_spread[1]) < 7.5, "and his horde stays together (%.1f m, %.1f m)" % [_typical(_spread[0]), _typical(_spread[1])])
