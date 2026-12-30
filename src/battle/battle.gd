class_name Battle
extends RefCounted
## The first battle, without a picture, so that tests can play it: the lord comes alone, and the village is defended by
## a few guards. BattleScene gives it the wishes of the player and draws it.

enum Order { FOLLOW, CHARGE }

const LIMIT := 10

var field := Field.new()
var lord := LordState.new()
var horde: Horde
var people: People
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
var _wants := LordState.Doing.NOTHING
var _done := false


func _init() -> void:
	lord.position = Field.START
	horde = Horde.new(field, 0, lord.position)
	people = People.new(field)
	horde.foes = people
	people.horde = horde
	people.lord = lord
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for g: Array in Field.GROUPS:
		for n: int in int(g[0]) + int(g[1]):
			for attempt: int in 40:
				var at := Vector2(g[2], g[3]) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, g[4])
				if field.surface(at.x, at.y) == 0.0:
					people.settle(at, People.Kind.GUARD if n >= int(g[0]) else People.Kind.PEASANT)
					break


## The two crowds know each other; without this they would stay in the memory for ever.
func close() -> void:
	horde.foes = null
	people.horde = null


## How many undead he can hold; it grows with every one of the living that falls.
func limit() -> int:
	return LIMIT + people.fallen / 2


func won() -> bool:
	return people.alive_count == 0


func lost() -> bool:
	return lord.health <= 0.0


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
	return people.bodies_near(lord.position.x, lord.position.z, LordState.RAISE_REACH).size()


func advance(delta: float) -> void:
	if not over():
		seconds += delta
		_lord(delta)
	horde.leader = lord.position
	horde.leader_ahead = lord.ahead()
	thought_horde = horde.advance(delta)
	thought_people = people.advance(delta)
	most = maxi(most, horde.alive_count)


func _lord(delta: float) -> void:
	lord.flash = maxf(lord.flash - delta * 5.0, 0.0)
	lord.wave_cool = maxf(lord.wave_cool - delta, 0.0)
	if lord.doing == LordState.Doing.NOTHING:
		if _wants == LordState.Doing.WAVE and lord.wave_cool <= 0.0:
			lord.start(LordState.Doing.WAVE)
			lord.wave_cool = LordState.WAVE_EVERY
			_face_nearest(LordState.WAVE_REACH)
		elif _wants == LordState.Doing.RAISE:
			lord.start(LordState.Doing.RAISE)
		elif strike:
			lord.start(LordState.Doing.STRIKE)
			lord.side = -lord.side
			_face_nearest(3.6)
			events.append([&"swing", lord.position])
		_done = false
		_wants = LordState.Doing.NOTHING
	else:
		lord.progress += delta / lord.time_of(lord.doing)
		if not _done and lord.progress >= LordState.STRIKE_AT:
			_done = true
			match lord.doing:
				LordState.Doing.STRIKE:
					_hit(LordState.STRIKE_REACH, 0.2, LordState.STRIKE_DAMAGE, 3.0, 2)
				LordState.Doing.WAVE:
					_hit(LordState.WAVE_REACH, 0.55, LordState.WAVE_DAMAGE, 15.0, 9)
					events.append([&"wave", lord.position])
				LordState.Doing.RAISE:
					_raise()
		if lord.progress >= 1.0:
			lord.doing = LordState.Doing.NOTHING
	_walk(delta)


func _walk(delta: float) -> void:
	var go := way.limit_length(1.0)
	lord.moving = go.length()
	if go == Vector2.ZERO:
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


## Everybody in front of him; wide = the least cosine of the angle.
func _hit(reach: float, wide: float, damage: float, push: float, stun: int) -> void:
	var ahead := lord.ahead()
	for i: int in people.count:
		if people.alive[i]:
			var to := Vector2(people.x[i] - lord.position.x, people.z[i] - lord.position.z)
			if to.length() < reach and (to.length() < 0.7 or to.normalized().dot(ahead) > wide):
				# only the wave stops a guard who is about to strike
				var tough := people.kind[i] == People.Kind.GUARD and stun < 5
				people.hurt(i, damage, lord.position.x, lord.position.z, push * (0.4 if tough else 1.0), 0 if tough else stun)


func _raise() -> void:
	var up := 0
	var bodies := people.bodies_near(lord.position.x, lord.position.z, LordState.RAISE_REACH)
	for i: int in bodies:
		if horde.alive_count >= limit():
			events.append([&"full", lord.position])
			break
		horde.raise(Vector3(people.x[i], people.y[i], people.z[i]), people.yaw[i], people.look[i], people.kind[i])
		people.take_away(i)
		lord.health = minf(lord.health + LordState.RAISE_HEALS, LordState.HEALTH)
		up += 1
	raised += up
	events.append([&"raise" if up > 0 else &"nothing", lord.position])
