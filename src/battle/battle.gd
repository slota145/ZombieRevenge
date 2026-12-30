class_name Battle
extends RefCounted
## One place of a run, without a picture, so that tests can play it: the lord gathers an army, chooses upgrades, wakes
## the whole country (the alarm) and has to beat the boss. Then a gate opens; the next Battle takes over everything from
## this one. BattleScene gives it the wishes of the player and draws it.

enum Order { FOLLOW, CHARGE }

const LIMIT := 10
## The alarm goes from 0 to 100; so much every second only because time goes on.
const ALARM_TIME := 0.14
const ALARM_WAVE := 0.3
const ALARM_BOOM := 0.3
## At every step a patrol comes, bigger and bigger; at the full alarm one after another.
const ALARM_STEP := 20.0
const PATROLS: Array[int] = [2, 3, 4, 5, 6]
const PATROL_EVERY := 30.0
## No more people than this in one run.
const MOST_PEOPLE := 230
## The second chance: how long he lies, what he pays and what he gets.
const RISES_IN := 1.8
const RISES_WITH := 60.0

## Who starts in a farther place gets this many choices and this much room for every place he left out: less than he would have gathered on the way.
const SHORTCUT_CHOICES := 2
const SHORTCUT_ROOM := 8
## With one place behind him he gets some breath.
const REST := 40.0
const GUARDS: Array[float] = [1.0, 1.3, 1.5]

## The map is made from it.
var number := 1
var field: Field
var lord := LordState.new()
var horde: Horde
var people: People
var boss: Boss
## The boss, when it is him; else null.
var huntsman: Huntsman
## The gate to the next place is open; the lord has gone through it.
var gate_open := false
var crossed := false
var arrows := Arrows.new()
var alarm := 0.0
var alarm_grows := 1.0
var alarm_level := 0
var more_room := 0
var start_room := 0
## What the player can choose now; the battle waits while it is not empty.
var offer: Array[Upgrades.Id] = []
## The upgrades of this run and their levels, 1 to 5.
var levels: Dictionary[Upgrades.Id, int] = {}
var rising_chance := 0.0
## Chests that nobody has opened yet.
var chests: Array[Vector2] = []
## Graves where somebody still lies, and whether he can call them.
var graves: Array[Vector2] = []
var old_bones := false
var second_chance := true
## How many fell apart so that he could stand up again.
var paid := 0
## Seconds until he stands up again; 0 = he does not lie, or will not stand up.
var rising := 0.0
var raised := 0
var most := 0
var seconds := 0.0
## What happened to the lord: [what, where], next to the events of the crowds.
var events: Array[Array] = []
var thought_horde := PackedInt32Array()
var thought_people := PackedInt32Array()

# wishes of the player
var way := Vector2.ZERO
var strike := false
var _rng := RandomNumberGenerator.new()
var _next_patrol := PATROL_EVERY
var _choices := 0
var _owed := 0
var _will_rise: Dictionary[int, float] = {}
var _wants := LordState.Doing.NOTHING
var _done := false
var _crypt: Dictionary[Crypt.Id, int] = {}


## crypt = the levels of what was bought in the crypt; rank = the one of Zbyszek; before = the place he comes from.
func _init(map := 1, crypt: Dictionary[Crypt.Id, int] = {}, place := Field.Place.WOOD, rank := 0, before: Battle = null) -> void:
	number = map
	field = Field.new(number, place)
	_crypt = crypt.duplicate()
	_rng.seed = number
	lord.position = field.start
	chests = field.chests.duplicate()
	horde = Horde.new(field, 0, lord.position)
	people = People.new(field)
	people.strength = GUARDS[place]
	for at: Vector2 in field.bells:
		people.bells.append(Bell.new(at))
	horde.foes = people
	horde.arrows = arrows
	people.arrows = arrows
	horde.memory = crypt.get(Crypt.Id.MEMORY, 0)
	horde.bite = Crypt.ATTACK[crypt.get(Crypt.Id.ATTACK, 0)]
	horde.hard = Crypt.DEFENCE[crypt.get(Crypt.Id.DEFENCE, 0)]
	horde.veteran = Crypt.veteran_at(rank)
	old_bones = crypt.get(Crypt.Id.OLD_BONES, 0) > 0
	graves = field.graves.duplicate()
	people.horde = horde
	people.lord = lord
	for g: Array in field.groups:
		for n: int in int(g[0]) + int(g[1]):
			for attempt: int in 40:
				var at := Vector2(g[2], g[3]) + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.0, g[4])
				if field.surface(at.x, at.y) == 0.0:
					people.settle(at, People.Kind.GUARD if n >= int(g[0]) else People.Kind.PEASANT)
					break
	for at: Vector2 in field.hunters:
		people.settle(at, People.Kind.HUNTER)
	if place == Field.Place.WOOD:
		huntsman = Huntsman.new(people, field.lair, number)
		boss = huntsman
	elif place == Field.Place.FARMS:
		boss = Paladin.new(people, field.lair)
	else:
		boss = Executioner.new(people, field.lair)
	if before:
		_take_over(before)
	else:
		if place != Field.Place.WOOD:
			_owed = SHORTCUT_CHOICES * place
			start_room = SHORTCUT_ROOM * place
		if crypt.get(Crypt.Id.ZBYSZEK, 0) > 0:
			horde.raise(lord.position + Vector3(1.6, 0, 0.6), PI, 0.3, Horde.Kind.ZBYSZEK)


## The same run in the next place.
func next(map: int) -> Battle:
	return Battle.new(map, _crypt, (field.place + 1) as Field.Place, 0, self)


func _take_over(before: Battle) -> void:
	levels = before.levels.duplicate()
	for id: Upgrades.Id in levels:
		_apply(id, levels[id] - 1)
	lord.health = minf(maxf(before.lord.health, 0.0) + REST, LordState.HEALTH)
	second_chance = before.second_chance
	seconds = before.seconds
	raised = before.raised
	most = before.most
	start_room = before.start_room
	people.fallen = before.people.fallen
	people.souls = before.people.souls
	_choices = before._choices
	_owed = before._owed
	horde.veteran = before.horde.veteran
	var old := before.horde
	var n := 0
	for i: int in old.count:
		if old.alive[i] and not old.headless[i]:
			var r := 0.62 * sqrt(n + 0.5)
			n += 1
			var at := Vector3(lord.position.x + r * cos(n * 2.4), 0.0, lord.position.z - 1.5 + minf(r * sin(n * 2.4), 5.0))
			var me := horde.raise(at, PI, old.look[i], old.kind[i])
			# they too are half rested
			var full := horde.health[me]
			horde.health[me] = lerpf(minf(old.health[i], full), full, 0.5)


## The two crowds know each other; without this they would stay in the memory for ever.
func close() -> void:
	horde.foes = null
	people.horde = null
	people.boss = null
	boss.people = null


## How many undead he can hold; it grows with every one of the living that falls.
func limit() -> int:
	return LIMIT + start_room + more_room + people.fallen / 2


## The boss of this place has fallen.
func cleared() -> bool:
	return not boss.alive()


func last_place() -> bool:
	return field.place == Field.Place.size() - 1


func won() -> bool:
	return cleared() and last_place()


func lost() -> bool:
	return lord.health <= 0.0 and rising <= 0.0 and not (second_chance and horde.recruits() > 0)


func over() -> bool:
	return won() or lost()


func ask_wave() -> void:
	_wants = LordState.Doing.WAVE


func ask_raise() -> void:
	_wants = LordState.Doing.RAISE


func order(what: Order) -> void:
	if what == Order.CHARGE:
		horde.charge()
	else:
		horde.call_back()


func bodies_in_reach() -> int:
	return graves_in_reach().size() + people.bodies_near(lord.position.x, lord.position.z, lord.raise_reach).size()


## Old bones need somebody who digs them out: without an army they do not get up.
func graves_in_reach() -> Array[Vector2]:
	var out: Array[Vector2] = []
	if old_bones and horde.recruits() > 0:
		for g: Vector2 in graves:
			if near_grave(g):
				out.append(g)
	return out


func near_grave(g: Vector2) -> bool:
	return g.distance_to(Vector2(lord.position.x, lord.position.z)) < lord.raise_reach


func advance(delta: float) -> void:
	if not offer.is_empty():
		thought_horde.clear()
		thought_people.clear()
		return
	if not over():
		seconds += delta
		if lord.health > 0.0:
			_lord(delta)
		if lord.health <= 0.0:
			_second_chance(delta)
		if cleared():
			_look_for_gate()
		else:
			_raise_alarm(delta)
		_get_up_alone(delta)
		_look_for_chests()
		_look_for_choice()
	horde.leader = lord.position
	horde.leader_ahead = lord.ahead()
	thought_horde = horde.advance(delta)
	thought_people = people.advance(delta)
	boss.advance(delta, lord, horde)
	arrows.advance(delta, lord, horde, people)
	for b: Bell in people.bells:
		b.cool -= delta
	people.noise += horde.booms * ALARM_BOOM
	horde.booms = 0
	most = maxi(most, horde.alive_count)


## Nobody looks for him any more: time to raise everybody and to go on.
func _look_for_gate() -> void:
	if not gate_open:
		gate_open = true
		_owed += 1
		events.append([&"gate", Vector3(field.gate.x, 0.0, field.gate.y)])
	elif lord.health > 0.0 and field.gate.distance_to(Vector2(lord.position.x, lord.position.z)) < 1.5:
		crossed = true


func _raise_alarm(delta: float) -> void:
	alarm = minf(alarm + (ALARM_TIME * delta + people.noise) * alarm_grows, 100.0)
	people.noise = 0.0
	if alarm_level < PATROLS.size() and alarm >= (alarm_level + 1) * ALARM_STEP:
		_patrol(PATROLS[alarm_level])
		alarm_level += 1
	elif alarm_level == PATROLS.size():
		_next_patrol -= delta
		if _next_patrol <= 0.0:
			_next_patrol = PATROL_EVERY
			_patrol(PATROLS[-1])


func _patrol(many: int) -> void:
	if people.count > MOST_PEOPLE:
		return
	var at := people.arrive(Vector2(lord.position.x, lord.position.z), 26.0, 34.0, many)
	events.append([&"patrol", Vector3(at.x, 1.5, at.y) if at != Vector2.INF else lord.position])


func _look_for_chests() -> void:
	for c: Vector2 in chests:
		if c.distance_to(Vector2(lord.position.x, lord.position.z)) < 1.6:
			chests.erase(c)
			_owed += 1
			events.append([&"chest", Vector3(c.x, 0.6, c.y)])
			return


## Three upgrades to choose from, after enough of the living have fallen or from a chest.
func _look_for_choice() -> void:
	if _choices < Upgrades.STEPS.size() and people.fallen >= Upgrades.STEPS[_choices]:
		_choices += 1
		_owed += 1
	if _owed == 0 or lord.health <= 0.0:
		return
	_owed -= 1
	offer = Upgrades.draw(levels, _rng)


func choose(id: Upgrades.Id) -> void:
	if not id in offer:
		return
	offer.clear()
	levels[id] = mini(levels.get(id, 0) + 1, Upgrades.LEVELS)
	_apply(id, levels[id] - 1)


## n = the level, from 0.
func _apply(id: Upgrades.Id, n: int) -> void:
	match id:
		Upgrades.Id.BOOM:
			horde.boom_damage = Upgrades.BOOM_DAMAGE[n]
			horde.boom_reach = Upgrades.BOOM_REACH[n]
		Upgrades.Id.HEADLESS:
			horde.headless_time = Upgrades.HEADLESS_TIME[n]
		Upgrades.Id.STAFF:
			lord.strike_reach = LordState.STRIKE_REACH * Upgrades.STAFF_REACH[n]
			lord.strike_damage = LordState.STRIKE_DAMAGE * Upgrades.STAFF_DAMAGE[n]
		Upgrades.Id.ECHO:
			lord.wave_every = Upgrades.ECHO_EVERY[n]
			lord.wave_damage = LordState.WAVE_DAMAGE * Upgrades.ECHO_DAMAGE[n]
		Upgrades.Id.GESTURE:
			lord.raise_reach = Upgrades.GESTURE_REACH[n]
			lord.raise_heals = LordState.RAISE_HEALS * Upgrades.GESTURE_HEALS[n]
		Upgrades.Id.COFFEE:
			horde.set_haste(Upgrades.COFFEE_SPEED[n])
		Upgrades.Id.BONES:
			horde.set_tough(Upgrades.BONES_HEALTH[n])
		Upgrades.Id.LEASH:
			more_room = Upgrades.LEASH_ROOM[n]
		Upgrades.Id.SLIPPERS:
			alarm_grows = Upgrades.SLIPPERS_ALARM[n]
		Upgrades.Id.FROST:
			people.frost = Upgrades.FROST_DAMAGE[n]
			people.frost_speed = Upgrades.FROST_SPEED[n]
			people.frost_freezes = n == Upgrades.LEVELS - 1
		Upgrades.Id.FEAR:
			people.fear = Upgrades.FEAR_TIME[n]
			people.fear_guards = n + 1 >= Upgrades.FEAR_GUARDS
		Upgrades.Id.RISING:
			rising_chance = Upgrades.RISING_CHANCE[n]


## With the epic upgrade some of the fallen get up by themselves, a moment after they fell, while there is room.
func _get_up_alone(delta: float) -> void:
	for i: int in people.just_fallen:
		if rising_chance > 0.0 and _rng.randf() < rising_chance:
			_will_rise[i] = 0.9
	people.just_fallen.clear()
	for i: int in _will_rise.keys():
		_will_rise[i] -= delta
		if _will_rise[i] <= 0.0:
			_will_rise.erase(i)
			if people.state[i] == People.State.DEAD and horde.alive_count < limit():
				_raise_one(i)
				events.append([&"alone", Vector3(people.x[i], 0.0, people.z[i])])


## Once in a run half of the army falls apart and he stands up again. Without an army he does not.
func _second_chance(delta: float) -> void:
	if rising <= 0.0:
		if second_chance and horde.recruits() > 0:
			second_chance = false
			rising = RISES_IN
			lord.doing = LordState.Doing.NOTHING
			paid = ceili(horde.recruits() * 0.5)
			horde.give(paid)
			events.append([&"second", lord.position])
		return
	rising -= delta
	if rising <= 0.0:
		rising = 0.0
		lord.health = RISES_WITH
		lord.safe = 2.0
		lord.rooted = 0.0
		for i: int in people.count:
			if people.alive[i] and Vector2(people.x[i] - lord.position.x, people.z[i] - lord.position.z).length() < 6.0:
				_strike_one(i, 10.0, 15.0, 9)
		events.append([&"risen", lord.position])


func _lord(delta: float) -> void:
	lord.safe = maxf(lord.safe - delta, 0.0)
	lord.rooted = maxf(lord.rooted - delta, 0.0)
	lord.flash = maxf(lord.flash - delta * 5.0, 0.0)
	lord.wave_cool = maxf(lord.wave_cool - delta, 0.0)
	if lord.doing == LordState.Doing.NOTHING:
		if _wants == LordState.Doing.WAVE and lord.wave_cool <= 0.0:
			lord.start(LordState.Doing.WAVE)
			lord.wave_cool = lord.wave_every
			_face_nearest(LordState.WAVE_REACH)
		elif _wants == LordState.Doing.RAISE:
			lord.start(LordState.Doing.RAISE)
		elif strike:
			lord.start(LordState.Doing.STRIKE)
			lord.side = -lord.side
			_face_nearest(lord.strike_reach + 1.2)
			events.append([&"swing", lord.position])
		_done = false
		_wants = LordState.Doing.NOTHING
	else:
		lord.progress += delta / lord.time_of(lord.doing)
		if not _done and lord.progress >= LordState.STRIKE_AT:
			_done = true
			match lord.doing:
				LordState.Doing.STRIKE:
					_hit(lord.strike_reach, 0.2, lord.strike_damage, 3.0, 2)
					_hit_bells()
				LordState.Doing.WAVE:
					_hit(LordState.WAVE_REACH, 0.55, lord.wave_damage, 15.0, 9)
					people.noise += ALARM_WAVE
					events.append([&"wave", lord.position])
				LordState.Doing.RAISE:
					_raise()
		if lord.progress >= 1.0:
			lord.doing = LordState.Doing.NOTHING
	_walk(delta)


func _walk(delta: float) -> void:
	var go := way.limit_length(1.0)
	lord.moving = go.length()
	if go == Vector2.ZERO or lord.rooted > 0.0:
		lord.moving = 0.0
		return
	var busy := lord.doing != LordState.Doing.NOTHING
	var pace := LordState.SPEED * delta * (0.45 if busy else 1.0)
	var p := lord.position
	var to := Vector2(clampf(p.x + go.x * pace, -field.half_wide + 0.6, field.half_wide - 0.6), clampf(p.z + go.y * pace, field.far + 0.6, field.near - 0.6))
	for t: Vector2 in [to, Vector2(to.x, p.z), Vector2(p.x, to.y)]:
		if field.surface(t.x, t.y) <= p.y + Arena.CLIMB:
			lord.position = Vector3(t.x, field.surface(t.x, t.y), t.y)
			break
	if not busy:
		lord.yaw = lerp_angle(lord.yaw, atan2(go.x, go.y), minf(delta * 11.0, 1.0))


## Fingers are not exact, so he turns to the nearest enemy by himself.
func _face_nearest(within: float) -> void:
	var who := people.nearest(lord.position.x, lord.position.z, within)
	if who >= 0:
		lord.yaw = atan2(people.x[who] - lord.position.x, people.z[who] - lord.position.z)
		return
	for b: Bell in people.bells:
		if b.health > 0.0 and b.at.distance_to(Vector2(lord.position.x, lord.position.z)) < within:
			lord.yaw = atan2(b.at.x - lord.position.x, b.at.y - lord.position.z)


func _hit_bells() -> void:
	for b: Bell in people.bells:
		var to := b.at - Vector2(lord.position.x, lord.position.z)
		if b.health > 0.0 and to.length() < lord.strike_reach + 0.6 and to.normalized().dot(lord.ahead()) > 0.2:
			b.health -= lord.strike_damage
			events.append([&"clang" if b.health > 0.0 else &"broken", Vector3(b.at.x, 2.2, b.at.y)])


## Everybody in front of him; wide = the least cosine of the angle.
func _hit(reach: float, wide: float, damage: float, push: float, stun: int) -> void:
	var ahead := lord.ahead()
	for i: int in people.count:
		if people.alive[i]:
			var to := Vector2(people.x[i] - lord.position.x, people.z[i] - lord.position.z)
			if to.length() < reach and (to.length() < 0.7 or to.normalized().dot(ahead) > wide) and (not field.narrow or field.clear(Vector2(lord.position.x, lord.position.z), Vector2(people.x[i], people.z[i]))):
				_strike_one(i, damage, push, stun)


func _strike_one(i: int, damage: float, push: float, stun: int) -> void:
	if i == boss.me:
		boss.struck(stun >= 5)
		push *= boss.moves()
		stun = 3 if stun >= 5 else 0
	elif people.kind[i] == People.Kind.GUARD and stun < 5:  # only the wave stops a guard who is about to strike
		push *= 0.4
		stun = 0
	people.hurt(i, damage, lord.position.x, lord.position.z, push, stun)


func _raise() -> void:
	var up := 0
	var bodies := people.bodies_near(lord.position.x, lord.position.z, lord.raise_reach)
	for i: int in bodies:
		if horde.alive_count >= limit():
			events.append([&"full", lord.position])
			break
		_raise_one(i)
		lord.health = minf(lord.health + lord.raise_heals, LordState.HEALTH)
		up += 1
	for g: Vector2 in graves_in_reach():
		if horde.alive_count >= limit():
			events.append([&"full", lord.position])
			break
		graves.erase(g)
		horde.raise(Vector3(g.x, 0, g.y + 1.0), 0.0, _rng.randf(), Horde.Kind.SKELETON)
		events.append([&"grave", Vector3(g.x, 0, g.y)])
		raised += 1
		up += 1
	events.append([&"raise" if up > 0 else &"nothing", lord.position])


func _raise_one(i: int) -> void:
	horde.raise(Vector3(people.x[i], people.y[i], people.z[i]), people.yaw[i], people.look[i], people.kind[i])
	people.take_away(i)
	raised += 1
