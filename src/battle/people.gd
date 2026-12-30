class_name People
extends Crowd
## The living. Peasants run away screaming, to the guards if they can, and get tired. Guards come to where somebody
## screams, fight the nearest of the undead or their lord, and go home when there is nobody left to fight. Patrols come
## later, called by the alarm, and never stop looking for the lord. Hunters keep away and shoot. A boss has a head of his own.

enum State { CALM, FLEE, FIGHT, DEAD, GONE }
## How somebody looks because of the horde; the shader knows the same numbers.
enum Mood { NONE, COLD, FROZEN, SCARED }
enum Kind { PEASANT, GUARD, HUNTSMAN, PALADIN, HUNTER, EXECUTIONER }

const HEALTH: Array[float] = [30.0, 70.0, Huntsman.HEALTH, Paladin.HEALTH, 42.0, Executioner.HEALTH]
const DAMAGE := 13.0
const REACH := 1.7
const STRIKE_EVERY := 1.25
const SOULS: Array[int] = [1, 2, 25, 40, 2, 60]
const PEASANT_SEES := 7.5
const GUARD_SEES := 10.0
## A scream is heard this far.
const HEARS := 15.0
## A hunter shoots from this far, steps back when somebody is this close, and does it this often.
const HUNTER_SEES := 12.0
const HUNTER_AWAY := 4.5
const HUNTER_EVERY := 2.6
const HUNTER_DAMAGE := 24.0
const HUNTER_LORD := 9.0
## A guard does not chase farther from his home than this.
const POST := 22.0

## So close to somebody of the horde it is cold, and so close it is terrible.
const COLD_REACH := 3.0
const FEAR_REACH := 9.0
## Nobody is paralysed twice within this time.
const FEAR_AGAIN := 9.0
## Seconds in the cold until somebody freezes, and how long he stays so.
const FREEZES_AFTER := 2.5
const FROZEN_FOR := 1.5

var horde: Horde
var lord: LordState
var fallen := 0
## What the lord brings to his crypt from this run.
var souls := 0
var boss: Boss
var bells: Array[Bell] = []
var arrows: Arrows
## How strong the guards of this place are.
var strength := 1.0
## What was loud since the battle asked last.
var noise := 0.0
## Who fell since the battle asked last.
var just_fallen := PackedInt32Array()
var mood := PackedByteArray()
# upgrades of this run; 0 = not there
var frost := 0.0
var frost_speed := 1.0
var frost_freezes := false
var fear := 0.0
var fear_guards := false

var _home_x := PackedFloat32Array()
var _home_z := PackedFloat32Array()
var _goal_x := PackedFloat32Array()
var _goal_z := PackedFloat32Array()
## Seconds left of running away or of looking for the enemy.
var _fear := PackedFloat32Array()
var _patrols := PackedByteArray()
## The bell somebody runs to, or -1, and how many times he will still ring it.
var _bell := PackedInt32Array()
var _rings := PackedInt32Array()
## Seconds without moving, seconds in the cold, seconds until he can be scared again.
var _frozen := PackedByteArray()
var _still := PackedFloat32Array()
var _cold := PackedFloat32Array()
var _brave := PackedFloat32Array()
var _breath := PackedFloat32Array()


func settle(at: Vector2, who: Kind, on_patrol := false) -> int:
	var i := add(Vector3(at.x, 0, at.y), _rng.randf_range(-PI, PI), _rng.randf(), who, HEALTH[who])
	for a: PackedFloat32Array in [_home_x, _home_z, _goal_x, _goal_z, _fear, _breath, _still, _cold, _brave]:
		a.resize(count)
	_patrols.resize(count)
	_bell.resize(count)
	_rings.resize(count)
	_bell[i] = -1
	_rings[i] = Bell.RINGS
	if who == Kind.GUARD:
		health[i] *= strength
	mood.resize(count)
	_frozen.resize(count)
	_patrols[i] = int(on_patrol)
	_home_x[i] = at.x
	_home_z[i] = at.y
	_goal_x[i] = at.x
	_goal_z[i] = at.y
	_breath[i] = 1.0
	_speed[i] = _rng.randf_range(3.5, 4.0) if who == Kind.PEASANT else _rng.randf_range(3.0, 3.4)
	return i


## A patrol comes together somewhere at this distance from a place. Returns where, or INF.
func arrive(from: Vector2, least: float, most: float, many: int) -> Vector2:
	var at := (arena as Field).open_place(from, least, most, _rng)
	if at == Vector2.INF:
		return at
	for n: int in many:
		var place := (arena as Field).open_place(at, 0.0, 2.0, _rng)
		var i := settle(place if place != Vector2.INF else at, Kind.GUARD, true)
		state[i] = State.FIGHT
	return at


func is_boss(i: int) -> bool:
	return kind[i] == Kind.HUNTSMAN or kind[i] == Kind.PALADIN or kind[i] == Kind.EXECUTIONER


## The body has got up as one of the undead.
func take_away(i: int) -> void:
	state[i] = State.GONE


## The dead that can be raised, within a circle, the nearest first.
func bodies_near(px: float, pz: float, within: float) -> PackedInt32Array:
	var found: Array[Vector2] = []
	for i: int in count:
		if state[i] == State.DEAD and not is_boss(i):
			var d := Vector2(x[i] - px, z[i] - pz).length()
			if d <= within:
				found.append(Vector2(d, i))
	found.sort()
	var out := PackedInt32Array()
	for f: Vector2 in found:
		out.append(int(f.y))
	return out


## A boss behind his shield does not feel much, and no blow stops him.
func hurt(i: int, damage: float, from_x: float, from_z: float, push: float, stun := 1) -> void:
	if kind[i] == Kind.PALADIN or kind[i] == Kind.EXECUTIONER:
		if not boss.open():
			events.append([&"clang", Vector3(x[i], 1.6, z[i])])
		super(i, damage * boss.takes(), from_x, from_z, push * boss.moves(), 0)
	else:
		super(i, damage, from_x, from_z, push, stun)


func _think(i: int) -> void:
	_begin(i)
	if state[i] == State.GONE:
		return
	if state[i] != State.DEAD and (frost > 0.0 or fear > 0.0):
		_feel_the_horde(i)
	if _stunned(i) or state[i] == State.DEAD:
		return
	if _still[i] > 0.0:
		_still[i] -= PERIOD
		gait[i] *= 0.4
		if act[i] == Act.PANIC:
			act[i] = Act.NONE
		return
	if is_boss(i):
		boss.think()
	elif kind[i] == Kind.HUNTER:
		_hunter(i)
	elif kind[i] == Kind.PEASANT:
		_peasant(i)
	else:
		_guard(i)


## Cold and fear, both from upgrades.
func _feel_the_horde(i: int) -> void:
	mood[i] = Mood.NONE
	_brave[i] -= PERIOD
	var near := horde.nearest(x[i], z[i], FEAR_REACH if fear > 0.0 else COLD_REACH)
	if near >= 0 and frost > 0.0 and Vector2(horde.x[near] - x[i], horde.z[near] - z[i]).length() < COLD_REACH:
		mood[i] = Mood.COLD
		health[i] -= frost * PERIOD
		if health[i] <= 0.0:
			hurt(i, 1.0, horde.x[near], horde.z[near], 0.5, 0)
			return
		_cold[i] += PERIOD
		if frost_freezes and _cold[i] > FREEZES_AFTER and not is_boss(i):
			_cold[i] = 0.0
			_still[i] = FROZEN_FOR
			_frozen[i] = 1
			_wind[i] = 0
			events.append([&"freeze", Vector3(x[i], 1.0, z[i])])
	else:
		_cold[i] = maxf(_cold[i] - PERIOD, 0.0)
	if near >= 0 and fear > 0.0 and _brave[i] <= 0.0 and _still[i] <= 0.0 and (kind[i] == Kind.PEASANT or kind[i] == Kind.HUNTER or (fear_guards and kind[i] == Kind.GUARD)):
		_brave[i] = FEAR_AGAIN
		_still[i] = fear * 0.5 if kind[i] == Kind.GUARD else fear
		_frozen[i] = 0
		_wind[i] = 0
		yaw[i] = atan2(horde.x[near] - x[i], horde.z[near] - z[i])
		events.append([&"gasp", Vector3(x[i], 1.6, z[i])])
	if _still[i] > 0.0:
		mood[i] = Mood.FROZEN if _frozen[i] else Mood.SCARED


func _walk(i: int, tx: float, tz: float, stop: float, speed: float, stubborn := false) -> bool:
	return super(i, tx, tz, stop, speed * frost_speed if mood[i] == Mood.COLD else speed, stubborn)


func _peasant(i: int) -> void:
	if (_turn + i) % 3 == 0:
		var danger := _danger(i, PEASANT_SEES)
		if danger != Vector2.INF:
			if state[i] != State.FLEE:
				state[i] = State.FLEE
				act[i] = Act.PANIC
				progress[i] = 0.0
				noise += 0.6
				events.append([&"scream", Vector3(x[i], 1.5, z[i])])
				_call_guards(x[i], z[i], danger, HEARS)
			_fear[i] = 2.5
			_choose_way(i, danger)
	if state[i] == State.FLEE:
		if _bell[i] >= 0:
			_go_ringing(i)
			return
		_fear[i] -= PERIOD
		_breath[i] = maxf(_breath[i] - PERIOD / 6.0, 0.0)
		act[i] = Act.PANIC
		if _fear[i] <= 0.0:
			state[i] = State.CALM
			act[i] = Act.NONE
			_goal_x[i] = x[i]
			_goal_z[i] = z[i]
		_walk(i, _goal_x[i], _goal_z[i], 0.3, _speed[i] * (0.5 + 0.5 * _breath[i]))
		return
	_breath[i] = minf(_breath[i] + PERIOD / 8.0, 1.0)
	_stroll(i)


## Away from the danger, a little towards the nearest guard who does not stand behind it.
func _choose_way(i: int, danger: Vector2) -> void:
	var here := Vector2(x[i], z[i])
	_bell[i] = _find_bell(i, here, danger)
	if _bell[i] >= 0:
		return
	var away := (here - danger).normalized()
	var best := 30.0
	var help := Vector2.ZERO
	for g: int in count:
		if kind[g] == Kind.GUARD and alive[g]:
			var to := Vector2(x[g], z[g]) - here
			if to.length() < best and to.normalized().dot(away) > -0.2:
				best = to.length()
				help = to.normalized()
	# not into the corner of the map
	var middle := -here / arena.half_wide
	var way := (away + help * 0.7 + middle * maxf(middle.length() - 0.75, 0.0) * 4.0).normalized()
	_goal_x[i] = here.x + way.x * 8.0
	_goal_z[i] = here.y + way.y * 8.0


## The nearest bell he can still ring; not when the danger stands on the way or at his heels.
func _find_bell(i: int, here: Vector2, danger: Vector2) -> int:
	if _rings[i] <= 0:
		return -1
	var best := -1
	var least := Bell.NEAR
	for b: int in bells.size():
		var to := bells[b].at - here
		var far := to.length()
		if bells[b].health > 0.0 and far < least and danger.distance_to(bells[b].at) > 3.0 and (far < 2.5 or to.dot(danger - here) < 0.3 * far * here.distance_to(danger)):
			least = far
			best = b
	return best


func _go_ringing(i: int) -> void:
	var bell := bells[_bell[i]]
	var here := Vector2(x[i], z[i])
	act[i] = Act.PANIC
	_fear[i] = 2.5
	if bell.health <= 0.0 or _rings[i] <= 0:
		_bell[i] = -1
	elif here.distance_to(bell.at) > 2.1:
		_breath[i] = maxf(_breath[i] - PERIOD / 9.0, 0.0)
		_walk(i, bell.at.x, bell.at.y, 1.7, _speed[i] * (0.6 + 0.4 * _breath[i]))
	else:
		gait[i] *= 0.4
		yaw[i] = atan2(bell.at.x - here.x, bell.at.y - here.y)
		if bell.cool <= 0.0:
			bell.cool = Bell.EVERY
			_rings[i] -= 1
			noise += Bell.NOISE
			events.append([&"bell", Vector3(bell.at.x, 3.0, bell.at.y)])
			_call_guards(here.x, here.y, here, Bell.HEARD)


func _call_guards(px: float, pz: float, danger: Vector2, within: float) -> void:
	for g: int in count:
		if kind[g] == Kind.GUARD and alive[g] and state[g] == State.CALM and Vector2(x[g] - px, z[g] - pz).length() < within:
			state[g] = State.FIGHT
			_fear[g] = 5.0
			_goal_x[g] = danger.x
			_goal_z[g] = danger.y


## The place of the nearest of the undead within sight, or INF. Also keeps who it is in target.
func _danger(i: int, sees: float) -> Vector2:
	var here := Vector2(x[i], z[i])
	var at_lord := Vector2(lord.position.x, lord.position.z)
	var to_lord := here.distance_to(at_lord) if lord.health > 0.0 else INF
	if arena.narrow and to_lord < sees and not arena.clear(here, at_lord):
		to_lord = INF
	var who := horde.nearest(x[i], z[i], minf(sees, to_lord))
	if who >= 0 and arena.narrow and not arena.clear(here, Vector2(horde.x[who], horde.z[who])):
		who = NOBODY
	if who >= 0:
		target[i] = who
		return Vector2(horde.x[who], horde.z[who])
	if to_lord < sees:
		target[i] = LORD
		return at_lord
	target[i] = NOBODY
	return Vector2.INF


func _guard(i: int) -> void:
	if (_turn + i) % 3 == 0 or (target[i] >= 0 and not horde.alive[target[i]]):
		var from_home := Vector2(x[i] - _home_x[i], z[i] - _home_z[i]).length()
		if (_patrols[i] or from_home < POST) and _danger(i, GUARD_SEES) != Vector2.INF:
			if state[i] == State.CALM:
				noise += 1.5
				events.append([&"alarm", Vector3(x[i], 1.5, z[i])])
				_call_guards(x[i], z[i], Vector2(x[i], z[i]), HEARS)
			state[i] = State.FIGHT
			_fear[i] = 3.0
		elif from_home >= POST and not _patrols[i]:
			target[i] = NOBODY
			state[i] = State.CALM
	if _patrols[i] and target[i] == NOBODY:  # always after the lord
		_walk(i, lord.position.x, lord.position.z, 2.0, 2.7)
		return
	if state[i] != State.FIGHT:
		_stroll(i)
		return
	_fear[i] -= PERIOD
	if target[i] == NOBODY:
		if _fear[i] <= 0.0:
			state[i] = State.CALM
		_walk(i, _goal_x[i], _goal_z[i], 1.0, _speed[i])
		return
	var at := _target_place(i)
	_goal_x[i] = at.x
	_goal_z[i] = at.y
	if at.distance_to(Vector2(x[i], z[i])) < REACH:
		_fight(i, at.x, at.y, STRIKE_EVERY)
		gait[i] *= 0.5
	else:
		_walk(i, at.x, at.y, REACH * 0.8, _speed[i])


## Aims for a moment (one can jump aside), shoots, and never lets anybody come close if he can help it.
func _hunter(i: int) -> void:
	if act[i] == Act.AIM:
		gait[i] *= 0.4
		if target[i] == NOBODY or (target[i] >= 0 and not horde.alive[target[i]]):
			act[i] = Act.NONE
			return
		if progress[i] < 0.55:  # from now on he does not turn any more
			var to := _target_place(i)
			_goal_x[i] = to.x
			_goal_z[i] = to.y
		yaw[i] = atan2(_goal_x[i] - x[i], _goal_z[i] - z[i])
		if progress[i] >= 0.8:
			act[i] = Act.NONE
			_cool[i] = HUNTER_EVERY - 1.0
			arrows.shoot(Vector2(x[i], z[i]), Vector2(_goal_x[i], _goal_z[i]), HUNTER_DAMAGE, HUNTER_LORD)
			events.append([&"bow", Vector3(x[i], 1.3, z[i])])
		return
	if (_turn + i) % 2 == 0:
		if _danger(i, HUNTER_SEES) != Vector2.INF:
			if state[i] == State.CALM:
				noise += 1.0
				_cool[i] = 0.4
				events.append([&"hunter", Vector3(x[i], 1.5, z[i])])
			state[i] = State.FIGHT
			_fear[i] = 3.0
	if state[i] != State.FIGHT:
		_stroll(i)
		return
	_fear[i] -= PERIOD
	if _fear[i] <= 0.0 or target[i] == NOBODY or (target[i] >= 0 and not horde.alive[target[i]]):
		if _fear[i] <= 0.0:
			state[i] = State.CALM
			_goal_x[i] = x[i]
			_goal_z[i] = z[i]
		return
	var here := Vector2(x[i], z[i])
	var at := _target_place(i)
	var far := here.distance_to(at)
	if _cool[i] <= 0.0 and far > 1.6 and arena.clear(here, at):
		act[i] = Act.AIM
		progress[i] = 0.0
		return
	if far < HUNTER_AWAY:
		var away := (here - at).normalized() * 5.0
		var middle := -here / arena.half_wide  # not into the corner of the map
		away += middle * maxf(middle.length() - 0.75, 0.0) * 12.0
		_walk(i, here.x + away.x, here.y + away.y, 0.3, _speed[i])
	elif far > HUNTER_SEES * 0.8 or not arena.clear(here, at):
		_walk(i, at.x, at.y, 2.0, _speed[i])
	else:
		yaw[i] = atan2(at.x - x[i], at.y - z[i])
		gait[i] *= 0.4


func _target_place(i: int) -> Vector2:
	if target[i] == LORD:
		return Vector2(lord.position.x, lord.position.z)
	return Vector2(horde.x[target[i]], horde.z[target[i]])


## Calm: stands around at home and now and then takes a few steps.
func _stroll(i: int) -> void:
	if _rng.randf() < 0.02 or Vector2(_goal_x[i] - _home_x[i], _goal_z[i] - _home_z[i]).length() > 4.0 and _rng.randf() < 0.1:
		_goal_x[i] = _home_x[i] + _rng.randf_range(-3, 3)
		_goal_z[i] = _home_z[i] + _rng.randf_range(-3, 3)
	_walk(i, _goal_x[i], _goal_z[i], 0.4, 1.3)


func _land(i: int) -> void:
	if target[i] == NOBODY or (target[i] >= 0 and not horde.alive[target[i]]):
		return
	if _target_place(i).distance_to(Vector2(x[i], z[i])) > REACH + 0.5:
		return
	if target[i] == LORD:
		lord.hurt(DAMAGE * (0.5 + 0.5 * strength))
	else:
		horde.hurt(target[i], DAMAGE * 1.35 * strength, x[i], z[i], 2.0)


func _die(i: int) -> void:
	state[i] = State.DEAD
	fallen += 1
	souls += SOULS[kind[i]]
	mood[i] = Mood.NONE
	just_fallen.append(i)
	events.append([&"fall", Vector3(x[i], 0.5, z[i])])
