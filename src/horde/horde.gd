class_name Horde
extends Crowd
## The undead: they follow their leader, throw themselves at the living, and pile up at walls.
##
## The pile has no shape given from above. Whoever storms the wall walks to one place of it and climbs what is not
## higher than Arena.CLIMB. Who cannot get higher lies down where he stands and becomes a step for the others.
## So the pile grows into a ramp by itself, and a higher wall needs many more bodies.

enum State { FOLLOW, STORM, PILED, OVER, CHARGE, RISING, DEAD, GONE }
## What they were in life; ZBYSZEK wears his pot, a SKELETON comes from an old grave: quick and fragile. An ARCHER was a hunter.
## The numbers of the living with the same trade are the same (People.Kind).
enum Kind { PEASANT, GUARD, ZBYSZEK, SKELETON, ARCHER }

## Half of the width of the place where they go over the wall.
const BREACH := 0.9
const HEALTH: Array[float] = [40.0, 75.0, 60.0, 32.0, 45.0]
const DAMAGE: Array[float] = [9.0, 14.0, 12.0, 11.0, 9.0]
const REACH := 1.15
const STRIKE_EVERY := 1.1
## What they remember of their weapons: spears reach over a friend, tools hit harder, the pan of Zbyszek stuns, bows shoot.
const SPEAR_REACH := 2.3
const TOOL_REACH := 1.4
const TOOL_HITS := 1.35
const PAN_STUNS := 3
const BOW_REACH := 10.0
const BOW_EVERY := 1.5
const BOW_DAMAGE := 13.0
## Those who follow attack only who comes this close, and only this close to the leader.
const NOTICE := 4.5
const LEASH := 7.5
## In a charge the pack hunts one of the living together; on the way everybody attacks only who is this close to him, and
## not farther from the middle of the pack than PACK and the size of the crowd.
const PACK_NOTICE := 5.0
const PACK := 3.5
## The pack hunts only this far from the leader; when nobody is there, it stays with him.
const HUNT := 24.0
## Speed of a straggler; the lord makes 4.8.
const HURRY := 5.4
## A fallen one lies this long before the earth takes him.
const FALLEN := 3.0

var piled := 0
var over := 0
## Whom they follow.
var leader := Vector3.ZERO
var leader_ahead := Vector2(0, -1)
var storm_x := 0.0
var charging := false
## Whom the pack hunts.
var prey := NOBODY
## The living, when there are any.
var foes: Crowd
# upgrades of this run
var haste := 1.0
var tough := 1.0
# upgrades of the crypt
var bite := 1.0
var hard := 1.0
## 1 = guards have their spears (and Zbyszek a pan), 2 = peasants pitchforks and sickles, 3 = hunters their bows.
var memory := 0
var arrows: Arrows
## How much better than at first Zbyszek is by now.
var veteran := 1.0
## 0 = they do not explode, or do not go on without a head.
var boom_damage := 0.0
var boom_reach := 0.0
var headless_time := 0.0
## Explosions since the battle asked last.
var booms := 0

## The middle of those who follow: the leader pulls it behind him as if on a rope, so it does not run around him when he turns.
var _camp := Vector2.ZERO
## The middle of those who charge.
var _pack := Vector2.ZERO
var _place_x := PackedFloat32Array()
var _place_z := PackedFloat32Array()
## Height of the place in the pile.
var _lies_at := PackedFloat32Array()
var _rest := PackedFloat32Array()
## In narrow streets: where he can really stand, instead of his place in the crowd; and when to look for prey again.
var _spot_x := PackedFloat32Array()
var _spot_z := PackedFloat32Array()
var _prey_in := 0.0
var _free := PackedInt32Array()


func _init(where: Arena, how_many: int, start: Vector3) -> void:
	super(where)
	leader = start
	for i: int in how_many:
		add(Vector3.ZERO, PI + _rng.randf_range(-0.5, 0.5), _rng.randf(), Kind.ZBYSZEK if i == 0 else Kind.PEASANT, HEALTH[0])
	_camp = Vector2(leader.x, leader.z) - leader_ahead * _behind()
	for i: int in how_many:  # now that everybody knows how many they are
		var at := _place_in_crowd(i)
		x[i] = at.x
		z[i] = at.y
		y[i] = arena.surface(x[i], z[i])
		_stay(i)
		_enter_square(i)


func add(at: Vector3, turned: float, its_look: float, its_kind: int, its_health: float) -> int:
	var i := super(at, turned, its_look, its_kind, its_health)
	for a: PackedFloat32Array in [_place_x, _place_z, _lies_at, _rest, _spot_x, _spot_z]:
		a.resize(count)
	# places around the middle of the crowd, like seeds in a sunflower
	var r := 0.62 * sqrt(i + 0.5)
	_place_x[i] = r * cos(i * 2.39996)
	_place_z[i] = r * sin(i * 2.39996)
	_spot_x[i] = at.x
	_spot_z[i] = at.z
	_speed[i] = _rng.randf_range(2.5, 3.7) * haste
	state[i] = State.FOLLOW
	return i


## Somebody dead gets up at this place and joins the horde.
func raise(at: Vector3, turned: float, its_look: float, its_kind: int) -> int:
	var i := -1
	if _free.is_empty():
		i = add(at, turned, its_look, its_kind, HEALTH[its_kind])
	else:
		i = _free[_free.size() - 1]
		_free.resize(_free.size() - 1)
		_settle(i, at, turned, its_look, its_kind, HEALTH[its_kind])
		_spot_x[i] = at.x
		_spot_z[i] = at.z
	health[i] *= tough * hard * (veteran if its_kind == Kind.ZBYSZEK else 1.0)
	_speed[i] = _rng.randf_range(2.5, 3.7) * haste * (1.2 if its_kind == Kind.SKELETON else 1.0)
	state[i] = State.RISING
	act[i] = Act.RISE
	return i


func set_haste(to: float) -> void:
	var times := to / haste
	haste = to
	for i: int in count:
		_speed[i] *= times


func set_tough(to: float) -> void:
	var times := to / tough
	tough = to
	for i: int in count:
		health[i] *= times


## Zbyszek, while he still stands, or NOBODY.
func zbyszek() -> int:
	for i: int in count:
		if alive[i] and kind[i] == Kind.ZBYSZEK:
			return i
	return NOBODY


## Everybody but Zbyszek: he alone is not an army yet.
func recruits() -> int:
	return alive_count - int(zbyszek() != NOBODY)


## So many fall apart for their lord, the ones without a head first; nothing explodes. Zbyszek does not feel like it.
func give(many: int) -> void:
	for headless_ones: int in [1, 0]:
		for i: int in count:
			if many > 0 and alive[i] and kind[i] != Kind.ZBYSZEK and headless[i] == headless_ones:
				many -= 1
				_fall_apart(i)


## The axe of the Executioner: no fighting on without a head, no explosion.
func behead(i: int) -> void:
	_fall_apart(i)
	events.append([&"pop", Vector3(x[i], y[i] + 1.6, z[i])])


func _fall_apart(i: int) -> void:
	alive[i] = 0
	alive_count -= 1
	_leave_square(i)
	act[i] = Act.DEAD
	progress[i] = 0.0
	state[i] = State.DEAD
	_rest[i] = FALLEN
	events.append([&"bones", Vector3(x[i], y[i] + 0.6, z[i])])


func hurt(i: int, damage: float, from_x: float, from_z: float, push: float, stun := 1) -> void:
	if headless_time > 0.0 and alive[i] and not headless[i] and health[i] <= damage and state[i] != State.RISING:
		headless[i] = 1
		_rest[i] = headless_time
		health[i] = HEALTH[kind[i]] * tough * hard + damage
		events.append([&"pop", Vector3(x[i], y[i] + 1.6, z[i])])
	super(i, damage, from_x, from_z, push, stun)


## Everybody to the wall, at the place across from at_x.
func storm(at_x: float) -> void:
	storm_x = clampf(at_x, -arena.half_wide + 4.0, arena.half_wide - 4.0)
	over = 0
	for i: int in count:
		if state[i] == State.FOLLOW:
			state[i] = State.OVER if z[i] < -Arena.WALL_THICK else State.STORM
		over += 1 if state[i] == State.OVER else 0


## Everybody at the living, wherever they are.
func charge() -> void:
	if charging:
		return
	charging = true
	# the first prey is the one the leader looks at
	prey = foes.nearest(leader.x + leader_ahead.x * 6.0, leader.z + leader_ahead.y * 6.0, 500.0) if foes else NOBODY
	for i: int in count:
		if state[i] == State.FOLLOW:
			state[i] = State.CHARGE
			target[i] = NOBODY


## Everybody back to the leader; the pile falls apart.
func call_back() -> void:
	charging = false
	arena.clear_pile()
	piled = 0
	over = 0
	for i: int in count:
		if state[i] == State.PILED:
			_enter_square(i)
		if state[i] in [State.STORM, State.PILED, State.OVER, State.CHARGE]:
			state[i] = State.FOLLOW
			target[i] = NOBODY


func advance(delta: float) -> PackedInt32Array:
	var to := _camp - Vector2(leader.x, leader.z)
	_camp = Vector2(leader.x, leader.z) + to.limit_length(_behind())
	if charging and foes:
		_prey_in -= delta
		_lead_pack()
	return super(delta)


func _lead_pack() -> void:
	var sum := Vector2.ZERO
	var many := 0
	for i: int in count:
		if state[i] == State.CHARGE:
			sum += Vector2(x[i], z[i])
			many += 1
	_pack = sum / many if many > 0 else Vector2(leader.x, leader.z)
	# another prey when this one is gone or somebody else is much closer
	var gone := prey == NOBODY or not foes.alive[prey] or Vector2(foes.x[prey] - leader.x, foes.z[prey] - leader.z).length() > HUNT
	if arena.narrow and _prey_in > 0.0 and not gone:
		return
	_prey_in = 0.4
	var closest := NOBODY
	var least := INF
	for i: int in foes.count:
		if foes.alive[i] and Vector2(foes.x[i] - leader.x, foes.z[i] - leader.z).length_squared() < HUNT * HUNT:
			var d := _pack.distance_squared_to(Vector2(foes.x[i], foes.z[i]))
			if arena.narrow and d < least and not arena.clear(Vector2(leader.x, leader.z), Vector2(foes.x[i], foes.z[i])) and not arena.clear(_pack, Vector2(foes.x[i], foes.z[i])):
				d *= 9.0  # somewhere behind the houses
			if d < least:
				least = d
				closest = i
	if gone or least < _pack.distance_squared_to(Vector2(foes.x[prey], foes.z[prey])) * 0.36:
		prey = closest


func _behind() -> float:
	return 1.6 + 0.62 * sqrt(alive_count)


## Between houses the crowd flows into the streets around its leader: whose place is behind a wall comes closer to the
## middle, as close as he has to.
func _find_spot(i: int) -> void:
	var lead := Vector2(leader.x, leader.z)
	var middle := _camp if arena.clear(lead, _camp) else lead
	var off := Vector2(_place_x[i], _place_z[i])
	for part: float in [1.0, 0.75, 0.5, 0.25, 0.0]:
		var at := middle + off * part
		if part == 0.0 or arena.clear(middle, at) and arena.surface(at.x, at.y) <= Arena.CLIMB:
			_spot_x[i] = at.x
			_spot_z[i] = at.y
			return


func _place_in_crowd(i: int) -> Vector2:
	if arena.narrow:
		return Vector2(clampf(_spot_x[i], -arena.half_wide + 0.5, arena.half_wide - 0.5), clampf(_spot_z[i], arena.far + 0.5, arena.near - 0.5))
	return Vector2(clampf(_camp.x + _place_x[i], -arena.half_wide + 0.5, arena.half_wide - 0.5),
		clampf(_camp.y + _place_z[i], arena.far + 0.5, arena.near - 0.5))


func _think(i: int) -> void:
	_begin(i)
	var now := state[i]
	match now:
		State.GONE:
			return
		State.DEAD:
			_stunned(i)
			_rest[i] -= PERIOD
			if _rest[i] < 0.6:
				y[i] -= 0.15
			if _rest[i] <= 0.0:
				state[i] = State.GONE
				_free.append(i)
			return
		State.PILED:
			pose[i] = minf(pose[i] + 0.25, 1.0)
			gait[i] = 0.0
			y[i] = move_toward(y[i], _lies_at[i], CLIMB_SPEED * PERIOD)
			return
		State.RISING:
			if act[i] != Act.RISE:
				state[i] = State.CHARGE if charging else State.FOLLOW
			return
	if headless[i]:
		_rest[i] -= PERIOD
		if _rest[i] <= 0.0:
			hurt(i, 1e6, x[i], z[i], 0.0)
			return
	if _stunned(i):
		return
	match now:
		State.STORM:
			_storm_on(i)
		State.OVER:
			_walk(i, clampf(storm_x + _place_x[i] * 0.9, -arena.half_wide + 1.0, arena.half_wide - 1.0), -15.5 + clampf(_place_z[i] * 0.6, -7.0, 5.0), 0.35, _speed[i])
		_:
			if arena.narrow and (_turn + i) % 3 == 0:
				_find_spot(i)
			if foes and _attack(i, now == State.CHARGE):
				return
			var place := _place_in_crowd(i)
			_walk(i, place.x, place.y, 0.35, _hurry(i, place))


## The farther from the others, the faster: stragglers catch up even with the leader.
func _hurry(i: int, to: Vector2) -> float:
	return lerpf(_speed[i], maxf(_speed[i], HURRY), clampf((to.distance_to(Vector2(x[i], z[i])) - 1.0) / 3.0, 0.0, 1.0))


func has_weapon(i: int) -> bool:
	match kind[i]:
		Kind.GUARD, Kind.ZBYSZEK:
			return memory >= 1
		Kind.PEASANT:
			return memory >= 2
		Kind.ARCHER:
			return memory >= 3
	return false


func _reach(i: int) -> float:
	if not has_weapon(i) or kind[i] == Kind.ARCHER:
		return REACH
	return SPEAR_REACH if kind[i] == Kind.GUARD else TOOL_REACH


## Stands and shoots, if he has a bow and sees somebody. Who follows does it only near his place, so nobody stays behind.
func _shoot(i: int, in_pack: bool) -> bool:
	if kind[i] != Kind.ARCHER or memory < 3 or headless[i]:
		return false
	var here := Vector2(x[i], z[i])
	var who := target[i]
	if act[i] == Act.AIM:
		gait[i] *= 0.4
		if who < 0 or not foes.alive[who]:
			act[i] = Act.NONE
			return false
		var at := Vector2(foes.x[who], foes.z[who])
		yaw[i] = atan2(at.x - here.x, at.y - here.y)
		if progress[i] >= 0.7:
			act[i] = Act.NONE
			_cool[i] = BOW_EVERY / haste
			arrows.shoot(here, at, BOW_DAMAGE * bite, 0.0)
			events.append([&"bow", Vector3(x[i], y[i] + 1.2, z[i])])
		return true
	if not in_pack and here.distance_to(_place_in_crowd(i)) > 2.5:
		return false
	if who < 0 or not foes.alive[who] or (_turn + i) % 4 == 0:
		who = foes.nearest(here.x, here.y, BOW_REACH)
	if who < 0:
		return false
	var to := Vector2(foes.x[who], foes.z[who])
	var far := here.distance_to(to)
	if far > BOW_REACH or far < REACH or not arena.clear(here, to):
		return false
	target[i] = who
	yaw[i] = atan2(to.x - here.x, to.y - here.y)
	gait[i] *= 0.4
	if _cool[i] <= 0.0:
		act[i] = Act.AIM
		progress[i] = 0.0
	return true


## Goes for one of the living. Returns false when there is nobody for this body.
func _attack(i: int, in_pack: bool) -> bool:
	if _shoot(i, in_pack):
		return true
	var who := target[i]
	if who >= 0 and not foes.alive[who]:
		who = NOBODY
	if who == NOBODY or (_turn + i) % 4 == 0:
		who = foes.nearest(x[i], z[i], (60.0 if headless[i] else PACK_NOTICE if in_pack else NOTICE))
	if who >= 0 and not headless[i]:
		var middle := _pack if in_pack else Vector2(leader.x, leader.z)
		var leash := PACK + _behind() if in_pack else LEASH
		if middle.distance_to(Vector2(foes.x[who], foes.z[who])) > leash:
			who = NOBODY
		elif arena.narrow and who != prey and not arena.clear(Vector2(x[i], z[i]), Vector2(foes.x[who], foes.z[who])):
			who = NOBODY
	if who < 0 and in_pack:
		who = prey
	target[i] = who
	if who < 0:
		return false
	var tx := foes.x[who]
	var tz := foes.z[who]
	var reach := _reach(i)
	if Vector2(tx - x[i], tz - z[i]).length() < reach:
		_fight(i, tx, tz, STRIKE_EVERY / haste)
		gait[i] *= 0.5
	else:
		# on a long way, who has run ahead waits a little for the others
		var ahead := in_pack and Vector2(tx - x[i], tz - z[i]).length() > 7.0 and Vector2(tx, tz).distance_to(Vector2(x[i], z[i])) < _pack.distance_to(Vector2(tx, tz)) - _behind()
		var behind := in_pack and _pack.distance_to(Vector2(x[i], z[i])) > _behind()
		_walk(i, tx, tz, reach * 0.7, _speed[i] * 0.6 if ahead else (_hurry(i, _pack) if behind else _speed[i]))
	return true


func _land(i: int) -> void:
	var who := target[i]
	if foes and who >= 0 and foes.alive[who] and Vector2(foes.x[who] - x[i], foes.z[who] - z[i]).length() < _reach(i) + 0.6:
		var damage := DAMAGE[kind[i]] * bite
		var stun := 0
		if kind[i] == Kind.ZBYSZEK:
			damage *= veteran
		if has_weapon(i) and kind[i] in [Kind.PEASANT, Kind.ZBYSZEK]:
			damage *= TOOL_HITS
			if kind[i] == Kind.ZBYSZEK:
				stun = PAN_STUNS
				events.append([&"bonk", Vector3(foes.x[who], 1.7, foes.z[who])])
		foes.hurt(who, damage, x[i], z[i], 0.5, stun)


func _die(i: int) -> void:
	state[i] = State.DEAD
	if kind[i] == Kind.ZBYSZEK:
		events.append([&"zbyszek", Vector3(x[i], y[i] + 1.6, z[i])])
	_rest[i] = FALLEN
	events.append([&"bones", Vector3(x[i], y[i] + 0.6, z[i])])
	if boom_damage > 0.0 and foes:
		booms += 1
		events.append([&"boom", Vector3(x[i], y[i] + 0.6, z[i])])
		for j: int in foes.count:
			if foes.alive[j] and Vector2(foes.x[j] - x[i], foes.z[j] - z[i]).length() < boom_reach:
				foes.hurt(j, boom_damage, x[i], z[i], 6.0, 3)


func _storm_on(i: int) -> void:
	var px := x[i]
	var py := y[i]
	var pz := z[i]
	if not _walk(i, storm_x + clampf(_place_x[i], -BREACH, BREACH) * 0.8, -Arena.WALL_THICK, 0.35, _speed[i], true):
		# along the wall to the breach, if one can get up there; else here is the place to lie down
		var reach := arena.surface(px, pz) + Arena.CLIMB + 0.01
		var side := signf(storm_x - px)
		var along := px + side * _speed[i] * PERIOD
		if absf(storm_x - px) > BREACH and arena.surface(along, pz) <= reach and arena.surface(px + side * Arena.CELL, pz) <= reach:
			x[i] = along
			_after_step(i, px, py, pz, false)
		elif arena.column(px, pz) >= 0:
			_lie_down(i)
			return
	if z[i] < -Arena.WALL_THICK * 0.7:
		state[i] = State.OVER
		over += 1


func _lie_down(i: int) -> void:
	var c := arena.column(x[i], z[i])
	var middle := Arena.column_middle(c)
	_leave_square(i)
	state[i] = State.PILED
	piled += 1
	_lies_at[i] = arena.pile[c] * Arena.LAYER
	arena.pile[c] += 1
	x[i] = middle.x + _rng.randf_range(-0.18, 0.18)
	z[i] = middle.y + _rng.randf_range(-0.15, 0.18)
	# next to the wall along it, else anyhow
	if middle.y < Arena.CELL * 2.0:
		yaw[i] = (PI * 0.5 if _rng.randf() < 0.5 else -PI * 0.5) + _rng.randf_range(-0.5, 0.5)
	else:
		yaw[i] = _rng.randf_range(-PI, PI)
	old_yaw[i] = yaw[i]


## The middle of all of them, or of the leader when there is nobody.
func middle() -> Vector3:
	var sum := Vector3.ZERO
	for i: int in count:
		if alive[i]:
			sum += Vector3(x[i], y[i], z[i])
	return sum / alive_count if alive_count > 0 else leader
