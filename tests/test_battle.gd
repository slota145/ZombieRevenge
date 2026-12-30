extends "res://tests/test_base.gd"
## A run, played by a simple bot: a careful lord who gathers an army can win, one who goes for the Huntsman alone falls.
## Also the parts: blow, wave, raising, orders, alarm, upgrades, the second chance, the Huntsman, and many maps.

const STEP := 1.0 / 60.0

## Following, charging: how wide the horde was, twice a second.
var _spread: Array[Array] = [[], []]
var _goal := Vector2.ZERO
var _step := Vector2.ZERO
var _bodies := PackedInt32Array()


func run() -> void:
	_parts()
	_run_parts()
	_new_upgrades()
	_draws()
	_the_huntsman()
	_worlds()
	_around_a_house()
	var won := 0
	var most := 0
	for number: int in [1, 2, 3, 4]:
		var b := _play(number, true, true)
		print("      careful on map %d: %s, %s" % [number, "won" if b.cleared() else "lost", _story(b)])
		won += int(b.cleared())
		most = maxi(most, b.most)
		b.close()
	check(won >= 1, "a careful lord can win a run (%d of 4)" % won)
	check(most >= 20, "his army grew to %d" % most)
	var follow := _typical(_spread[0])
	var charge := _typical(_spread[1])
	check(follow < 6.0 and charge < 7.0, "the horde keeps together: mostly within %.1f m following, %.1f m charging" % [follow, charge])
	var alone := _play(1, false, false)
	check(alone.lost(), "alone against the Huntsman he falls (%s)" % _story(alone))
	alone.close()


func _story(b: Battle) -> String:
	return "%.0f s, health %.0f, alarm %.0f, boss %.0f%%, second chance %s, upgrades %d (%s), army %d (most %d), raised %d, the living left %d" % [b.seconds, b.lord.health, b.alarm, b.boss.health() * 100.0, "left" if b.second_chance else "used", _sum(b.levels), _names(b.levels), b.horde.alive_count, b.most, b.raised, b.people.alive_count]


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
	var farthest := 0.0
	for i: int in 16:
		_wait(b, 0.5)
		farthest = maxf(farthest, Vector2(b.horde.x[0] - b.lord.position.x, b.horde.z[0] - b.lord.position.z).length())
	check(farthest > 6.0, "at an order he goes for the living")

	var w := Battle.new()
	w.lord.position = Vector3(w.people.x[0], 0, w.people.z[0] + 4.0)
	w.lord.yaw = PI
	var before := w.people.z[0]
	w.ask_wave()
	_wait(w, 1.0)
	check(w.people.health[0] < People.HEALTH[0] and w.people.z[0] < before - 2.0, "the wave hurts and throws back (%.1f m)" % (before - w.people.z[0]))
	check(w.lord.wave_cool > 5.0, "the wave needs time")
	b.close()
	for i: int in w.people.count:
		w.people.hurt(i, 1e6, 0.0, 0.0, 0.0)
	check(w.cleared() and w.limit() == Battle.LIMIT + w.people.count / 2, "the Huntsman fallen: won, and the limit has grown to %d" % w.limit())
	w.close()


func _wait(b: Battle, seconds: float) -> void:
	for i: int in int(seconds / STEP):
		b.advance(STEP)


## careful: goes for the nearest peasants far from guards until he has some army, then for the Huntsman; raises: uses the
## dead. Whoever is not careful goes straight to the Huntsman.
func _play(number: int, careful: bool, raises: bool, enough := 20, from: Battle = null) -> Battle:
	var b := from if from else Battle.new(number)
	_bodies.clear()
	_step = Vector2(b.lord.position.x, b.lord.position.z)
	var tick := 0
	var hunting := false
	while not b.over() and not b.cleared() and b.seconds < 1200.0:
		tick += 1
		if not b.offer.is_empty():
			b.choose(b.offer[tick % b.offer.size()])
		var at := Vector2(b.lord.position.x, b.lord.position.z)
		var many := b.horde.alive_count
		hunting = not careful or many >= enough or (hunting and many >= 8)
		var goal := Vector2(b.people.x[b.boss.me], b.people.z[b.boss.me])
		if not hunting and tick % 10 == 1:
			_goal = _prey(b, at, many < 7)
		if not hunting:
			goal = _goal
		var near := b.people.nearest(at.x, at.y, 60.0)
		var distance := 99.0 if near < 0 else at.distance_to(Vector2(b.people.x[near], b.people.z[near]))
		if raises and many < b.limit() and tick % 5 == 0:
			_bodies = b.people.bodies_near(at.x, at.y, 14.0)
		if raises and many < b.limit() and not _bodies.is_empty() and b.people.state[_bodies[0]] == People.State.DEAD and (distance > 5.0 or _bodies.size() > 2):
			goal = Vector2(b.people.x[_bodies[0]], b.people.z[_bodies[0]])
			if at.distance_to(goal) < b.lord.raise_reach:
				b.ask_raise()
		b.strike = distance < b.lord.strike_reach
		if distance < 6.0 and near >= 0 and b.people.kind[near] != People.Kind.PEASANT:
			b.ask_wave()
		if tick % 10 == 0 or at.distance_to(_step) < 0.4:
			_step = b.field.way(at, goal)
		b.way = _step - at
		var away := b.boss is Executioner and b.boss.wide > 0.0
		if away and careful:
			b.order(Battle.Order.FOLLOW)  # out of the reach of his axe
		if tick % (20 if b.boss is Executioner and b.boss.awake else 60) == 0 and careful:
			b.order(Battle.Order.CHARGE if not away and many >= 5 and distance < 14.0 else Battle.Order.FOLLOW)
		if careful and b.lord.health < 45.0 and distance < 7.0 and many > 3:
			b.way = at - Vector2(b.people.x[near], b.people.z[near])  # behind the horde
		if b.boss.wide > 0.0 and at.distance_to(b.boss.spot) < b.boss.wide + 0.4:
			b.way = at - b.boss.spot + Vector2(0.1, 0.0)  # out of the circle
		b.advance(STEP)
		if tick % 30 == 0 and many >= 8:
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


func _prey(b: Battle, at: Vector2, afraid: bool) -> Vector2:
	var best := 1e9
	var out := at
	for i: int in b.people.count:
		if not b.people.alive[i] or b.people.is_boss(i) or (afraid and b.people.kind[i] == People.Kind.GUARD):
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


## Alarm, patrols, upgrades, chests, the second chance.
func _run_parts() -> void:
	var b := Battle.new()
	var before := b.people.count
	b.alarm = 19.99
	_wait(b, 0.5)
	check(b.alarm_level == 1 and b.people.count == before + Battle.PATROLS[0], "the alarm calls the first patrol")
	var far := Vector2(b.people.x[before], b.people.z[before]).distance_to(Vector2(b.lord.position.x, b.lord.position.z))
	_wait(b, 6.0)
	var closer := Vector2(b.people.x[before], b.people.z[before]).distance_to(Vector2(b.lord.position.x, b.lord.position.z))
	check(far > 20.0 and closer < far - 8.0, "from far away it goes for the lord (%.0f m, then %.0f m)" % [far, closer])
	for i: int in range(before, b.people.count):
		b.people.hurt(i, 1000.0, 0.0, 0.0, 0.0)
	b.people.hurt(0, 1000.0, 0.0, 0.0, 0.0)
	b.advance(STEP)
	check(b.offer.size() == 3, "three fallen: three upgrades to choose from")
	var seconds := b.seconds
	_wait(b, 1.0)
	check(b.seconds == seconds, "the battle waits for the choice")
	b.offer[0] = Upgrades.Id.LEASH
	var limit := b.limit()
	b.choose(Upgrades.Id.LEASH)
	check(b.limit() == limit + Upgrades.LEASH_ROOM[0] and b.offer.is_empty(), "the chosen one works")
	b.lord.position = Vector3(b.chests[0].x, 0, b.chests[0].y)
	b.advance(STEP)
	check(b.offer.size() == 3 and b.offer[0] == Upgrades.Id.LEASH, "a chest gives another choice, with the next level of what he has")
	b.choose(b.offer[0])
	check(b.limit() == limit + Upgrades.LEASH_ROOM[1], "the second level is stronger")
	_all_levels(b, [Upgrades.Id.FROST, Upgrades.Id.FEAR, Upgrades.Id.RISING])
	check(b.lord.raise_reach == Upgrades.GESTURE_REACH[4] and is_equal_approx(b.horde.tough, Upgrades.BONES_HEALTH[4]), "all can be taken to the top")
	# somebody without a head goes on, then explodes
	var one := b.horde.raise(b.lord.position + Vector3(1, 0, 0), 0.0, 0.5, Horde.Kind.PEASANT)
	b.lord.safe = 1000.0
	_wait(b, 2.0)
	b.horde.hurt(one, 500.0, 0.0, 0.0, 0.0)
	check(b.horde.alive[one] == 1 and b.horde.headless[one] == 1, "without a head it fights on")
	_wait(b, Upgrades.HEADLESS_TIME[4] + 1.0)
	check(b.horde.alive[one] == 0, "but not for ever")
	b.close()

	var c := Battle.new()
	c.lord.hurt(1000.0)
	c.advance(STEP)
	check(c.lost(), "without an army there is no second chance")
	c.close()
	var d := Battle.new()
	for i: int in 7:
		d.horde.raise(d.lord.position + Vector3(i - 3, 0, -2), 0.0, 0.5, Horde.Kind.PEASANT)
	d.lord.hurt(1000.0)
	d.advance(STEP)
	check(not d.lost() and d.horde.alive_count == 3 and d.paid == 4, "half of the army falls apart for him")
	_wait(d, 2.5)
	check(is_equal_approx(d.lord.health, Battle.RISES_WITH), "and he stands up again")
	d.lord.safe = 0.0
	d.lord.hurt(1000.0)
	d.advance(STEP)
	check(d.lost(), "but only once")
	d.close()


func _sum(levels: Dictionary[Upgrades.Id, int]) -> int:
	var out := 0
	for level: int in levels.values():
		out += level
	return out


func _names(levels: Dictionary[Upgrades.Id, int]) -> String:
	var out: Array[String] = []
	for id: Upgrades.Id in levels:
		out.append("%s %d" % [Upgrades.Id.find_key(id), levels[id]])
	return ", ".join(out)


func _all_levels(b: Battle, without: Array[Upgrades.Id]) -> void:
	for id: Upgrades.Id in Upgrades.TEXTS:
		if not id in without:
			_take(b, id, Upgrades.LEVELS)


func _take(b: Battle, id: Upgrades.Id, level: int) -> void:
	while b.levels.get(id, 0) < level:
		b.offer.assign([id])
		b.choose(id)


## Frost, fear, and the fallen who get up alone.
func _new_upgrades() -> void:
	for many: int in [1, 9]:
		var b := Battle.new()
		b._choices = Upgrades.STEPS.size()
		_take(b, Upgrades.Id.FROST, 3)
		var at := Vector3(b.people.x[0], 0, b.people.z[0])
		b.people.health[0] = 1000.0
		b.people._speed[0] = 0.0
		for i: int in many:
			var z := b.horde.raise(at + Vector3(1.4 + i * 0.05, 0, i * 0.2 - 0.5), 0.0, 0.5, Horde.Kind.PEASANT)
			b.horde._stun[z] = 1000
			b.horde.state[z] = Horde.State.PILED
		_wait(b, 2.0)
		var lost := 1000.0 - b.people.health[0]
		check(absf(lost - Upgrades.FROST_DAMAGE[2] * 2.0) < 1.5 and b.people.mood[0] == People.Mood.COLD, "frost next to %d zombies: %.1f health in 2 s" % [many, lost])
		if many == 9:
			_take(b, Upgrades.Id.FROST, 5)
			var frozen := false
			for i: int in 60:
				_wait(b, 0.1)
				frozen = frozen or b.people.mood[0] == People.Mood.FROZEN
			check(frozen, "at the top level people freeze")
		b.close()

	var f := Battle.new()
	_take(f, Upgrades.Id.FEAR, 1)
	f.horde.raise(Vector3(f.people.x[0] + 5.0, 0, f.people.z[0]), 0.0, 0.5, Horde.Kind.PEASANT)
	_wait(f, 0.5)
	check(f.people.mood[0] == People.Mood.SCARED and f.people.state[0] == People.State.CALM and f.alarm < 0.5, "who is scared stands still and does not scream")
	_wait(f, 1.5)
	check(f.people.state[0] == People.State.FLEE, "and then runs")
	f.close()

	var r := Battle.new()
	r._choices = Upgrades.STEPS.size()
	r.horde.hurt(r.horde.raise(r.lord.position, 0.0, 0.5, Horde.Kind.PEASANT), 1e6, 0.0, 0.0, 0.0)
	r.more_room = 100
	_take(r, Upgrades.Id.RISING, 5)
	for i: int in r.people.count:
		if i != r.huntsman.me:
			r.people.hurt(i, 1e6, 0.0, 0.0, 0.0)
	_wait(r, 1.5)
	var share := float(r.raised) / (r.people.count - 1)
	check(share > 0.4 and share < 0.8, "%.0f%% of the fallen get up alone" % (share * 100.0))
	r.close()
	var full := Battle.new()
	full._choices = Upgrades.STEPS.size()
	_take(full, Upgrades.Id.RISING, 5)
	for i: int in full.people.count:
		if i != full.huntsman.me:
			full.people.hurt(i, 1e6, 0.0, 0.0, 0.0)
	_wait(full, 3.0)
	check(full.horde.alive_count <= full.limit(), "but never more than the limit (%d of %d)" % [full.horde.alive_count, full.limit()])
	full.close()


## A thousand runs of eleven choices: always different cards, the rare ones come less often, the top can be reached.
func _draws() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var seen: Array[int] = [0, 0, 0]
	var good := true
	var topped := 0
	for run_number: int in 1000:
		var levels: Dictionary[Upgrades.Id, int] = {}
		for n: int in 11:
			var cards := Upgrades.draw(levels, rng)
			good = good and cards.size() == 3 and cards[0] != cards[1] and cards[1] != cards[2] and cards[0] != cards[2]
			good = good and (n == 0 or levels.get(cards[0], 0) > 0 or levels.values().min() == Upgrades.LEVELS)
			for id: Upgrades.Id in cards.slice(0 if n == 0 else 1):
				seen[Upgrades.RARITIES[id]] += 1
			# goes on with the best he has
			var best := cards[0]
			for id: Upgrades.Id in cards:
				if levels.get(id, 0) > levels.get(best, 0):
					best = id
			levels[best] = levels.get(best, 0) + 1
		topped += int(levels.values().max() == Upgrades.LEVELS)
	check(good, "always three different cards, one of them for something he has")
	check(seen[0] > seen[1] and seen[1] > seen[2] * 2, "the rarer, the less often: %s" % [seen])
	check(topped > 900, "who wants it gets something to the top (%d of 1000 runs)" % topped)
	for id: Upgrades.Id in Upgrades.TEXTS:
		for level: int in range(1, Upgrades.LEVELS + 1):
			good = good and Upgrades.numbers(id, level).length() > 4 and (level == 1 or Upgrades.numbers(id, level) != Upgrades.numbers(id, level - 1))
	check(good, "every level says what it gives")


func _the_huntsman() -> void:
	var b := Battle.new()
	var h := b.huntsman
	b.lord.position = Vector3(h.home.x, 0, h.home.y + 12.0)
	b.lord.safe = 1000.0
	var shots := 0
	var traps := h.traps.size()
	var tired := false
	var out := 0.0
	for i: int in 2400:
		var at := Vector2(b.people.x[h.me], b.people.z[h.me])
		b.way = at - Vector2(b.lord.position.x, b.lord.position.z)
		b.advance(STEP)
		for e: Array in b.people.events:
			shots += int(e[0] == &"shot")
		b.people.events.clear()
		tired = tired or h.tired > 0.0
		out = maxf(out, at.distance_to(h.home))
	check(h.awake and shots > 5, "the Huntsman shoots (%d times)" % shots)
	check(tired, "runs until he has to catch his breath")
	check(out < Huntsman.HOME + 8.0, "and stays in his glade (at most %.0f m from its middle)" % out)
	check(h.traps.size() != traps or b.lord.rooted > 0.0, "leaves traps")
	h.traps.clear()
	h.arrows.clear()
	b.lord.safe = 0.0
	b.way = Vector2.ZERO
	var arrow := Huntsman.Arrow.new()
	arrow.at = Vector2(b.lord.position.x - 2.0, b.lord.position.z)
	arrow.way = Vector2.RIGHT
	h.arrows.append(arrow)
	var health := b.lord.health
	h.advance(0.05, b.lord, b.horde)
	h.advance(0.05, b.lord, b.horde)
	check(b.lord.health == health - Huntsman.ARROW_LORD and h.arrows.is_empty(), "an arrow hurts")
	h._put_trap(Vector2(b.lord.position.x, b.lord.position.z))
	h.advance(STEP, b.lord, b.horde)
	check(b.lord.rooted > 0.0, "a trap holds")
	b.close()


## Many worlds: everywhere there is a way to everybody, and enough of them.
func _worlds(place := Field.Place.WOOD) -> void:
	var fewest := 1000
	var blocked := 0
	var chests := 10
	var slowest := 0
	for number: int in range(1, 31):
		var t := Time.get_ticks_msec()
		var f := Field.new(number, place)
		slowest = maxi(slowest, Time.get_ticks_msec() - t)
		var many := 0
		for g: Array in f.groups:
			many += int(g[0]) + int(g[1])
			if f.paths.get_id_path(f._open_square(Vector2(f.start.x, f.start.z)), f._open_square(Vector2(g[2], g[3]))).is_empty():
				blocked += 1
		for c: Vector2 in f.chests + ([f.gate] as Array[Vector2]):
			if f.paths.get_id_path(f._open_square(Vector2(f.start.x, f.start.z)), Vector2i(c.floor())).is_empty():
				blocked += 1
		fewest = mini(fewest, many)
		chests = mini(chests, f.chests.size())
	check(blocked == 0, "30 maps (%s): everybody, every chest and the gate can be reached" % Field.NAMES[place])
	check(fewest >= 35 and chests >= 2, "at least %d people and %d chests" % [fewest, chests])
	print("      a map takes at most %d ms" % slowest)


## The horde behind a house comes around it to its lord.
func _around_a_house() -> void:
	var b := Battle.new()
	var house: Array = b.field.houses[0]
	for i: int in 12:
		b.horde.raise(Vector3(float(house[0]) - 1.5 + i % 4, 0, float(house[1]) - float(house[3]) - 1.0 - i / 4), 0.0, i / 12.0, Horde.Kind.PEASANT)
	for i: int in b.people.count:
		if i != b.huntsman.me:
			b.people.hurt(i, 1000.0, 0.0, 0.0, 0.0)
	b._choices = Upgrades.STEPS.size()
	b.lord.position = Vector3(house[0], 0, float(house[1]) + float(house[3]) + 5.0)
	_wait(b, 9.0)
	var farthest := 0.0
	for i: int in b.horde.count:
		farthest = maxf(farthest, Vector2(b.horde.x[i] - b.lord.position.x, b.horde.z[i] - b.lord.position.z).length())
	check(farthest < 7.0, "the whole horde comes around a house (the farthest %.1f m)" % farthest)
	b.close()
