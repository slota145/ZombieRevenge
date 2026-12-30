class_name Executioner
extends Boss
## The boss of the city. He whirls his great axe around him (a red circle): whoever of the undead stands there loses his
## head for good, whatever upgrades say, so the horde has to be called back in time. Afterwards he is out of breath, and
## that is the time to attack. Between two whirls he goes to the bodies on the ground and makes sure that nobody raises
## them. Only the pot of Zbyszek is too hard for him.

const HEALTH := 6000.0
const WAKES := 13.0
const HOME := 13.0
const WALK := 2.7
const WHIRL_TIME := 1.5
const WHIRL_WIDE := 3.5
## In the second half of the fight there are two whirls, the second one quicker and wider.
const AGAIN_TIME := 0.9
const AGAIN_WIDE := 4.1
const WHIRL_EVERY := 3.6
const WHIRL_LORD := 26.0
const POT_TAKES := 25.0
## No whirl takes more heads than this.
const HEADS := 7
const TIRED := 2.4
const TIRED_TAKES := 1.25
## With his breath back he hardly minds a bite.
const THICK_SKIN := 0.45
## He sees bodies this near, and needs so long for one.
const BODY_SEES := 8.0
const CHOP_TIME := 0.7
const CHOP_EVERY := 1.6

## Seconds until he has got his breath back.
var tired := 0.0
var heads := 0
var chopped := 0
var _left := 0.0
var _cool := 1.0
var _chop_cool := 0.0
## The body under his axe, or -1.
var _body := -1
var _second := false


func _init(who: People, at: Vector2) -> void:
	super(who, at, People.Kind.EXECUTIONER)


func title() -> String:
	return "Kat"


func takes() -> float:
	return TIRED_TAKES if tired > 0.0 else THICK_SKIN


func moves() -> float:
	return 0.06


func advance(delta: float, lord: LordState, horde: Horde) -> void:
	if not alive():
		wide = 0.0
		return
	tired = maxf(tired - delta, 0.0)
	if wide > 0.0:
		spot = Vector2(people.x[me], people.z[me])
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			if _body >= 0:
				_chop()
			else:
				_whirl(lord, horde)


func think() -> void:
	var p := people
	var here := Vector2(p.x[me], p.z[me])
	var lord := Vector2(p.lord.position.x, p.lord.position.z)
	var to_lord := here.distance_to(lord) if p.lord.health > 0.0 else INF
	if not awake:
		if to_lord < WAKES or p.health[me] < HEALTH or p.horde.nearest(here.x, here.y, 9.0) >= 0:
			awake = true
			p.events.append([&"executioner", Vector3(here.x, 1.5, here.y)])
		return
	if tired > 0.0 or _left > 0.0:
		p.gait[me] *= 0.3
		return
	_cool -= Crowd.PERIOD
	_chop_cool -= Crowd.PERIOD
	if not called and health() < 0.5:
		called = true
		p.arrive(home, 7.0, 14.0, 4)
		p.events.append([&"verdict", Vector3(here.x, 2.0, here.y)])
	var near := p.horde.nearest(here.x, here.y, 20.0)
	var target := lord
	var far := to_lord
	if near >= 0:
		var at := Vector2(p.horde.x[near], p.horde.z[near])
		if here.distance_to(at) < to_lord:
			target = at
			far = here.distance_to(at)
	if _cool <= 0.0 and far < 2.4:
		_second = false
		_begin(WHIRL_TIME, WHIRL_WIDE)
		p.events.append([&"axe", Vector3(here.x, 2.0, here.y)])
		return
	if _chop_cool <= 0.0:
		for i: int in p.bodies_near(here.x, here.y, BODY_SEES):
			var at := Vector2(p.x[i], p.z[i])
			if at.distance_to(home) > HOME:
				continue
			if here.distance_to(at) < 1.5:
				_body = i
				p.yaw[me] = atan2(at.x - here.x, at.y - here.y)
				_begin(CHOP_TIME, 0.0)
			else:
				p._walk(me, at.x, at.y, 1.2, WALK)
			return
	if far == INF or target.distance_to(home) > HOME + 5.0:
		p._walk(me, home.x, home.y, 1.0, WALK)
	else:
		p._walk(me, target.x, target.y, 1.5, WALK)


func _begin(time: float, how_wide: float) -> void:
	_left = time
	wide = how_wide
	spot = Vector2(people.x[me], people.z[me])
	people.act[me] = Crowd.Act.AIM
	people.progress[me] = 0.0


## The body is his only if nobody has raised it in the meantime.
func _chop() -> void:
	var p := people
	p.act[me] = Crowd.Act.STRIKE
	p.progress[me] = 0.4
	if p.state[_body] == People.State.DEAD:
		p.take_away(_body)
		chopped += 1
		p.events.append([&"chopped", Vector3(p.x[_body], 0.4, p.z[_body])])
	_body = -1
	_chop_cool = CHOP_EVERY


func _whirl(lord: LordState, horde: Horde) -> void:
	var p := people
	p.act[me] = Crowd.Act.STRIKE
	p.progress[me] = 0.0
	if lord.health > 0.0 and spot.distance_to(Vector2(lord.position.x, lord.position.z)) < wide:
		lord.hurt(WHIRL_LORD)
	var near: Array[Vector2] = []
	for i: int in horde.count:
		if horde.alive[i]:
			var d := spot.distance_to(Vector2(horde.x[i], horde.z[i]))
			if d < wide:
				near.append(Vector2(d, i))
	near.sort()
	var taken := 0
	for one: Vector2 in near:
		var i := int(one.y)
		if horde.kind[i] == Horde.Kind.ZBYSZEK:
			p.events.append([&"bonk", Vector3(horde.x[i], 1.7, horde.z[i])])
			horde.hurt(i, POT_TAKES, spot.x, spot.y, 9.0, 5)
		elif taken < HEADS:
			horde.behead(i)
			taken += 1
			heads += 1
		else:
			horde.hurt(i, 1.0, spot.x, spot.y, 9.0, 5)
	p.events.append([&"whirl", Vector3(spot.x, 1.0, spot.y)])
	wide = 0.0
	if called and not _second:
		_second = true
		_begin(AGAIN_TIME, AGAIN_WIDE)
		return
	tired = TIRED
	_cool = WHIRL_EVERY - TIRED
	p.events.append([&"tired", Vector3(spot.x, 2.2, spot.y)])
