class_name Huntsman
extends RefCounted
## The boss of the wood. His body is one of People; here is his head. He keeps away and shoots, leaves traps where he
## runs, and at half of his health whistles for help. But he smokes a pipe: after a long run he has to catch his breath,
## and then he can be caught.

class Arrow:
	var at: Vector2
	var way: Vector2
	var left := 26.0
	var pierces := 3
	## Who was hit already.
	var hit: Array[int] = []

class Trap:
	var at: Vector2
	## Seconds since it closed, or -1.
	var closed := -1.0

const HEALTH := 1800.0
const WAKES := 16.0
## He does not leave his glade.
const HOME := 13.0
const RUN := 4.7
const TIRED := 1.5
const AIM_TIME := 1.0
## From now on he does not turn any more, so one can jump aside.
const AIM_FIXED := 0.35
const SHOOT_EVERY := 1.9
const ARROW_SPEED := 19.0
const ARROW_LORD := 20.0
const ARROW_UNDEAD := 45.0
const TRAP_LORD := 10.0
const TRAP_UNDEAD := 70.0
const TRAP_HOLDS := 1.5
const TRAPS := 10
const KICK_EVERY := 3.4
const KICK_UNDEAD := 24.0
const KICK_LORD := 14.0

var people: People
var me := -1
var home := Vector2.ZERO
var awake := false
var called := false
var arrows: Array[Arrow] = []
var traps: Array[Trap] = []
## Where he aims, for the line on the ground; ZERO = he does not.
var aim := Vector2.ZERO
## Seconds left of catching his breath.
var tired := 0.0
var breath := 1.0
var _aiming := 0.0
var _shoot := 1.5
var _trap := 0.0
var _kick := 2.0
var _turn := 0
var _to := Vector2.ZERO
var _rng := RandomNumberGenerator.new()


func _init(who: People, at: Vector2, number: int) -> void:
	people = who
	home = at
	_rng.seed = number
	me = people.settle(at + Vector2(0, -3), People.Kind.HUNTSMAN)
	people.huntsman = self
	for i: int in 5:
		_put_trap(home + Vector2.from_angle(PI * (0.08 + 0.21 * i)) * _rng.randf_range(8.0, 12.0))


func alive() -> bool:
	return people.alive[me] == 1


func health() -> float:
	return clampf(people.health[me] / HEALTH, 0.0, 1.0)


func _put_trap(at: Vector2) -> void:
	if people.arena.surface(at.x, at.y) > 0.0:
		return
	for t: Trap in traps:
		if t.at.distance_to(at) < 2.0:
			return
	var t := Trap.new()
	t.at = at
	traps.append(t)


## The part that cannot wait for a thought: arrows fly every frame, traps close.
func advance(delta: float, lord: LordState, horde: Horde) -> void:
	for a: Arrow in arrows.duplicate():
		var step := ARROW_SPEED * delta
		a.at += a.way * step
		a.left -= step
		if a.left <= 0.0 or people.arena.surface(a.at.x, a.at.y) > 1.3:
			arrows.erase(a)
			continue
		if lord.health > 0.0 and a.at.distance_to(Vector2(lord.position.x, lord.position.z)) < 0.65:
			lord.hurt(ARROW_LORD)
			arrows.erase(a)
			continue
		var who := horde.nearest(a.at.x, a.at.y, 0.6)
		if who >= 0 and not who in a.hit:
			a.hit.append(who)
			horde.hurt(who, ARROW_UNDEAD, a.at.x - a.way.x, a.at.y - a.way.y, 4.0)
			a.pierces -= 1
			if a.pierces <= 0:
				arrows.erase(a)
	for t: Trap in traps.duplicate():
		if t.closed >= 0.0:
			t.closed += delta
			if t.closed > 2.5:
				traps.erase(t)
			continue
		if lord.health > 0.0 and t.at.distance_to(Vector2(lord.position.x, lord.position.z)) < 0.7:
			lord.hurt(TRAP_LORD)
			lord.rooted = TRAP_HOLDS
			_close(t)
			continue
		var who := horde.nearest(t.at.x, t.at.y, 0.55)
		if who >= 0:
			horde.hurt(who, TRAP_UNDEAD, t.at.x, t.at.y, 0.0, 6)
			_close(t)


func _close(t: Trap) -> void:
	t.closed = 0.0
	people.events.append([&"trap", Vector3(t.at.x, 0.3, t.at.y)])


## One thought of his; People calls it like for everybody else.
func think() -> void:
	var p := people
	var here := Vector2(p.x[me], p.z[me])
	var lord := Vector2(p.lord.position.x, p.lord.position.z)
	var to_lord := here.distance_to(lord) if p.lord.health > 0.0 else INF
	_turn += 1
	if not awake:
		if to_lord < WAKES or p.health[me] < HEALTH or p.horde.nearest(here.x, here.y, 11.0) >= 0:
			awake = true
			p.events.append([&"huntsman", Vector3(here.x, 1.5, here.y)])
		return
	var near := p.horde.nearest(here.x, here.y, 24.0)
	var danger := lord
	var close := to_lord
	if near >= 0:
		var at := Vector2(p.horde.x[near], p.horde.z[near])
		if here.distance_to(at) < close:
			close = here.distance_to(at)
			danger = at
	_shoot -= Crowd.PERIOD
	_trap -= Crowd.PERIOD
	_kick -= Crowd.PERIOD
	tired = maxf(tired - Crowd.PERIOD, 0.0)
	if not called and health() < 0.5:
		called = true
		p.arrive(home, 9.0, 16.0, 3)
		p.events.append([&"whistle", Vector3(here.x, 1.5, here.y)])
	if _aiming > 0.0:
		_take_aim(here)
		return
	if close < 2.2 and _kick <= 0.0:
		_kick_around(here)
	if _shoot <= 0.0 and close < 24.0 and close > 2.5:
		_aiming = AIM_TIME
		p.act[me] = Crowd.Act.AIM
		p.progress[me] = 0.0
		p.target[me] = Crowd.LORD if to_lord < 24.0 and (near < 0 or _rng.randf() < 0.55) else near
		_take_aim(here)
		return
	if close < 7.0:
		_run_away(here, danger, lord)
	else:
		breath = minf(breath + Crowd.PERIOD / 7.0, 1.0)
		# not too far from the lord, if he is around
		var to := home if to_lord > 30.0 else lord + (here - lord).normalized() * 11.0
		p._walk(me, home.x + clampf(to.x - home.x, -HOME, HOME) * 0.8, home.y + clampf(to.y - home.y, -HOME, HOME) * 0.8, 1.0, 2.6)


func _take_aim(here: Vector2) -> void:
	var p := people
	_aiming -= Crowd.PERIOD
	if _aiming > AIM_FIXED or aim == Vector2.ZERO:
		var who := p.target[me]
		var at := Vector2(p.lord.position.x, p.lord.position.z)
		if who >= 0:
			at = Vector2(p.horde.x[who], p.horde.z[who])
		aim = (at - here).normalized()
	p.yaw[me] = atan2(aim.x, aim.y)
	p.gait[me] *= 0.5
	if _aiming > 0.0:
		return
	for turned: float in ([-0.26, 0.0, 0.26] if called else [0.0]):
		var a := Arrow.new()
		a.way = aim.rotated(turned)
		a.at = here + a.way * 0.6
		arrows.append(a)
	p.events.append([&"shot", Vector3(here.x, 1.3, here.y)])
	aim = Vector2.ZERO
	_aiming = 0.0
	_shoot = SHOOT_EVERY


## A blow of the wave spoils his aim.
func disturb() -> void:
	if _aiming > 0.0:
		_aiming = 0.0
		aim = Vector2.ZERO
		_shoot = 1.0
		people.act[me] = Crowd.Act.NONE


func _kick_around(here: Vector2) -> void:
	var p := people
	_kick = KICK_EVERY
	p.act[me] = Crowd.Act.STRIKE
	p.progress[me] = 0.0
	for i: int in p.horde.count:
		if p.horde.alive[i] and here.distance_to(Vector2(p.horde.x[i], p.horde.z[i])) < 3.0:
			p.horde.hurt(i, KICK_UNDEAD, here.x, here.y, 12.0, 8)
	if here.distance_to(Vector2(p.lord.position.x, p.lord.position.z)) < 2.4:
		p.lord.hurt(KICK_LORD)
	p.events.append([&"kick", Vector3(here.x, 0.8, here.y)])


func _run_away(here: Vector2, danger: Vector2, lord: Vector2) -> void:
	var p := people
	if tired <= 0.0:
		breath -= Crowd.PERIOD / 4.5
		if breath <= 0.0:
			tired = 3.2
			breath = 1.0
			p.events.append([&"puff", Vector3(here.x, 2.2, here.y)])
	if _turn % 3 == 0 or here.distance_to(_to) < 1.0:
		var best := -INF
		for k: int in 12:
			var to := here + Vector2.from_angle(k * TAU / 12.0) * 6.0
			var other := p.horde.nearest(to.x, to.y, 12.0)
			var score := minf(to.distance_to(danger), to.distance_to(lord))
			if other >= 0:
				score = minf(score, to.distance_to(Vector2(p.horde.x[other], p.horde.z[other])))
			score -= maxf(to.distance_to(home) - HOME, 0.0) * 3.0
			if not p.arena.clear(here, to):
				score -= 6.0
			if score > best:
				best = score
				_to = to
	if _trap <= 0.0 and traps.size() < TRAPS and tired <= 0.0:
		_trap = 2.6
		_put_trap(here)
	p._walk(me, _to.x, _to.y, 0.2, TIRED if tired > 0.0 else RUN)
