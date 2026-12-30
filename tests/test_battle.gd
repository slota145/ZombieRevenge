extends "res://tests/test_base.gd"
## The first battle, played by a simple bot: a careful lord who gathers an army wins, one who runs into the village alone
## falls. Also the parts: blow, wave, raising, the limit, orders.

const STEP := 1.0 / 60.0

## Following, charging: how wide the horde was, twice a second.
var _spread: Array[Array] = [[], []]


func run() -> void:
	_parts()
	_around_a_house()
	var careful := _play(true, true)
	check(careful.won(), "a careful lord wins (%s)" % _story(careful))
	check(careful.most >= 15, "his army grew to %d" % careful.most)
	var follow := _typical(_spread[0])
	var charge := _typical(_spread[1])
	check(follow < 5.0 and charge < 6.0, "the horde keeps together: mostly within %.1f m following, %.1f m charging" % [follow, charge])
	var alone := _play(false, false)
	check(alone.lost(), "alone against the village he falls (%s)" % _story(alone))
	for b: Battle in [careful, alone]:
		b.close()


func _story(b: Battle) -> String:
	return "%.0f s, health %.0f, army %d (most %d), raised %d, the living left %d" % [b.seconds, b.lord.health, b.horde.alive_count, b.most, b.raised, b.people.alive_count]


func _parts() -> void:
	var b := Battle.new()
	check(b.horde.alive_count == 0 and b.people.alive_count > 30, "he starts alone against %d" % b.people.alive_count)
	b.ask_raise()
	_wait(b, 1.0)
	check(b.horde.alive_count == 0, "nobody to raise yet")
	# next to the first peasant
	b.lord.position = Vector3(b.people.x[0] + 1.2, 0, b.people.z[0])
	b.strike = true
	_wait(b, 0.3)
	check(b.people.health[0] < People.HEALTH[0], "the staff hits")
	for i: int in 600:
		b.way = Vector2(b.people.x[0] - b.lord.position.x, b.people.z[0] - b.lord.position.z)
		b.advance(STEP)
		if not b.people.alive[0]:
			break
	b.strike = false
	b.way = Vector2.ZERO
	check(b.people.fallen == 1, "the first peasant falls")
	_wait(b, 1.0)
	b.lord.position = Vector3(b.people.x[0], 0, b.people.z[0])
	check(b.bodies_in_reach() == 1, "his body can be raised")
	b.ask_raise()
	_wait(b, 2.5)
	check(b.horde.alive_count == 1 and b.bodies_in_reach() == 0, "and he gets up as the first of the army")
	check(is_equal_approx(b.horde.look[0], b.people.look[0]), "in the clothes he had")
	b.lord.position += Vector3(0, 0, 8)
	_wait(b, 6.0)
	check(Vector2(b.horde.x[0] - b.lord.position.x, b.horde.z[0] - b.lord.position.z).length() < 4.0, "he follows")
	b.order(Battle.Order.CHARGE)
	_wait(b, 8.0)
	check(Vector2(b.horde.x[0] - b.lord.position.x, b.horde.z[0] - b.lord.position.z).length() > 6.0, "at an order he goes for the living")

	var w := Battle.new()
	w.lord.position = Vector3(w.people.x[0], 0, w.people.z[0] + 4.0)
	w.lord.yaw = PI
	var before := w.people.z[0]
	w.ask_wave()
	_wait(w, 1.0)
	check(w.people.health[0] < People.HEALTH[0] and w.people.z[0] < before - 2.0, "the wave hurts and throws back (%.1f m)" % (before - w.people.z[0]))
	check(w.lord.wave_cool > 5.0, "the wave needs time")
	for i: int in w.people.count:
		w.people.hurt(i, 1000.0, 0.0, 0.0, 0.0)
	b.close()
	check(w.won() and w.limit() == Battle.LIMIT + w.people.count / 2, "all fallen: won, and the limit has grown to %d" % w.limit())
	w.close()


func _wait(b: Battle, seconds: float) -> void:
	for i: int in int(seconds / STEP):
		b.advance(STEP)


## careful: goes for the nearest peasants far from guards until he has some army; raises: uses the dead.
func _play(careful: bool, raises: bool) -> Battle:
	var b := Battle.new()
	var tick := 0
	while not b.over() and b.seconds < 600.0:
		tick += 1
		var at := Vector2(b.lord.position.x, b.lord.position.z)
		var goal := _prey(b, at, careful and b.horde.alive_count < 7)
		if not careful:
			goal = _nearest_guard(b, at)
		var near := b.people.nearest(at.x, at.y, 60.0)
		var distance := 99.0 if near < 0 else at.distance_to(Vector2(b.people.x[near], b.people.z[near]))
		if raises and b.horde.alive_count < b.limit():
			var bodies := b.people.bodies_near(at.x, at.y, 14.0)
			if not bodies.is_empty() and (distance > 5.0 or b.bodies_in_reach() > 2):
				goal = Vector2(b.people.x[bodies[0]], b.people.z[bodies[0]])
				if b.bodies_in_reach() > 0:
					b.ask_raise()
		b.strike = distance < 2.3
		if distance < 5.0 and near >= 0 and b.people.kind[near] == People.Kind.GUARD:
			b.ask_wave()
		b.way = b.field.way(at, goal) - at
		if tick % 60 == 0 and careful:
			b.order(Battle.Order.CHARGE if b.horde.alive_count >= 7 and distance < 14.0 else Battle.Order.FOLLOW)
		if careful and b.lord.health < 35.0 and distance < 6.0 and b.horde.alive_count > 3:
			b.way = at - Vector2(b.people.x[near], b.people.z[near])  # behind the horde
		b.advance(STEP)
		if tick % 30 == 0 and b.horde.alive_count >= 8:
			_measure(b)
	return b


## How far from the middle of the horde nine tenths of it are.
func _measure(b: Battle) -> void:
	var middle := Vector2.ZERO
	for i: int in b.horde.count:
		if b.horde.alive[i]:
			middle += Vector2(b.horde.x[i], b.horde.z[i]) / b.horde.alive_count
	var far := PackedFloat32Array()
	for i: int in b.horde.count:
		if b.horde.alive[i]:
			far.append(middle.distance_to(Vector2(b.horde.x[i], b.horde.z[i])))
	far.sort()
	_spread[1 if b.horde.charging else 0].append(far[int(far.size() * 0.9)])


func _typical(of: Array) -> float:
	of.sort()
	return of[of.size() * 3 / 4]


func _nearest_guard(b: Battle, at: Vector2) -> Vector2:
	var out := Vector2(1e4, 1e4)
	for g: int in b.people.count:
		var p := Vector2(b.people.x[g], b.people.z[g])
		if b.people.alive[g] and b.people.kind[g] == People.Kind.GUARD and at.distance_to(p) < at.distance_to(out):
			out = p
	return out


func _prey(b: Battle, at: Vector2, afraid: bool) -> Vector2:
	var best := 1e9
	var out := at
	for i: int in b.people.count:
		if not b.people.alive[i]:
			continue
		var p := Vector2(b.people.x[i], b.people.z[i])
		var d := at.distance_to(p)
		if afraid:
			for g: int in b.people.count:
				if b.people.kind[g] == People.Kind.GUARD and b.people.alive[g] and p.distance_to(Vector2(b.people.x[g], b.people.z[g])) < 13.0:
					d += 40.0
		if d < best:
			best = d
			out = p
	return out


## The horde behind a house comes around it to its lord.
func _around_a_house() -> void:
	var b := Battle.new()
	for i: int in 12:
		b.horde.raise(Vector3(-15 + i % 4, 0, -19.0 - i / 4), 0.0, i / 12.0, Horde.Kind.PEASANT)
	for i: int in b.people.count:
		b.people.hurt(i, 1000.0, 0.0, 0.0, 0.0)
	b.lord.position = Vector3(-13, 0, -7)
	_wait(b, 9.0)
	var farthest := 0.0
	for i: int in b.horde.count:
		farthest = maxf(farthest, Vector2(b.horde.x[i] - b.lord.position.x, b.horde.z[i] - b.lord.position.z).length())
	check(farthest < 7.0, "the whole horde comes around a house (the farthest %.1f m)" % farthest)
	b.close()
