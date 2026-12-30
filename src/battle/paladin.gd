class_name Paladin
extends Boss
## The boss of the farms. Behind his shield the undead hardly hurt him, and with his hammer he smashes several at once.
## But he is proud: hit by the lord himself he forgets the shield and wants a duel. Then he strikes where the lord
## stands (a red circle, one can jump aside), the hammer sticks in the ground, and that is the time for the horde.

const HEALTH := 3200.0
const WAKES := 14.0
const HOME := 14.0
const SHIELD := 0.25
const STUCK_TAKES := 1.6
const DUEL := 6.0
const WALK := 2.5
const RUN := 3.5
const SWEEP_TIME := 0.7
const SWEEP_WIDE := 3.0
const SWEEP_EVERY := 2.6
const SWEEP_UNDEAD := 42.0
const SWEEP_LORD := 16.0
const SLAM_TIME := 1.15
## From now on the circle does not move any more.
const SLAM_FIXED := 0.6
const SLAM_FAR := 4.0
const SLAM_WIDE := 2.3
## In the second half of the fight.
const SLAM_WIDER := 3.0
const SLAM_UNDEAD := 80.0
const SLAM_LORD := 28.0
const STUCK := 1.9
## A blow never smashes more of the undead than this.
const SMASHES := 6

## Seconds until he goes behind his shield again, and until he gets the hammer out.
var duel := 0.0
var stuck := 0.0
var _slams := false
var _left := 0.0
var _cool := 1.0


func _init(who: People, at: Vector2) -> void:
	super(who, at, People.Kind.PALADIN)


func title() -> String:
	return "Paladyn"


func open() -> bool:
	return duel > 0.0 or stuck > 0.0


func takes() -> float:
	return STUCK_TAKES if stuck > 0.0 else 1.0 if duel > 0.0 else SHIELD


func moves() -> float:
	return 0.08


func struck(_by_wave: bool) -> void:
	if duel <= 0.0 and awake:
		people.events.append([&"duel", Vector3(people.x[me], 2.0, people.z[me])])
	duel = DUEL


func advance(delta: float, lord: LordState, horde: Horde) -> void:
	if not alive():
		wide = 0.0
		return
	duel = maxf(duel - delta, 0.0)
	stuck = maxf(stuck - delta, 0.0)
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			_smash(lord, horde)


func think() -> void:
	var p := people
	var here := Vector2(p.x[me], p.z[me])
	var lord := Vector2(p.lord.position.x, p.lord.position.z)
	var to_lord := here.distance_to(lord) if p.lord.health > 0.0 else INF
	if not awake:
		if to_lord < WAKES or p.health[me] < HEALTH or p.horde.nearest(here.x, here.y, 9.0) >= 0:
			awake = true
			p.events.append([&"paladin", Vector3(here.x, 1.5, here.y)])
		return
	if stuck > 0.0:
		p.gait[me] *= 0.3
		return
	if _left > 0.0:
		if _slams and _left > SLAM_FIXED:
			spot = here + (lord - here).limit_length(SLAM_FAR)
		if _slams:
			p.yaw[me] = atan2(spot.x - here.x, spot.y - here.y)
		p.gait[me] *= 0.4
		return
	_cool -= Crowd.PERIOD
	if not called and health() < 0.5:
		called = true
		p.arrive(home, 9.0, 16.0, 4)
		p.events.append([&"prayer", Vector3(here.x, 2.0, here.y)])
	var near := p.horde.nearest(here.x, here.y, 20.0)
	var target := lord
	if duel <= 0.0 and near >= 0:
		var at := Vector2(p.horde.x[near], p.horde.z[near])
		if here.distance_to(at) < to_lord:
			target = at
	if target.distance_to(home) > HOME + 6.0 or (target == lord and to_lord > 26.0):
		p._walk(me, home.x, home.y, 1.0, WALK)
		return
	var far := here.distance_to(target)
	if duel > 0.0 and far < SLAM_FAR and _cool <= 0.0:
		_begin(true, SLAM_TIME, SLAM_WIDER if called else SLAM_WIDE, here + (lord - here).limit_length(SLAM_FAR))
	elif duel <= 0.0 and far < 2.3 and _cool <= 0.0:
		_begin(false, SWEEP_TIME, SWEEP_WIDE, here)
	else:
		p._walk(me, target.x, target.y, 1.6, RUN if duel > 0.0 else WALK)


func _begin(slams: bool, time: float, how_wide: float, at: Vector2) -> void:
	_slams = slams
	_left = time
	wide = how_wide
	spot = at
	people.act[me] = Crowd.Act.AIM
	people.progress[me] = 0.0


func _smash(lord: LordState, horde: Horde) -> void:
	var p := people
	p.act[me] = Crowd.Act.STRIKE
	p.progress[me] = 0.3
	if lord.health > 0.0 and spot.distance_to(Vector2(lord.position.x, lord.position.z)) < wide:
		lord.hurt(SLAM_LORD if _slams else SWEEP_LORD)
	for n: int in SMASHES:
		var who := NOBODY_LEFT
		var least := wide
		for i: int in horde.count:
			if horde.alive[i] and horde._stun[i] < 7:  # not hit by this blow yet
				var d := spot.distance_to(Vector2(horde.x[i], horde.z[i]))
				if d < least:
					least = d
					who = i
		if who == NOBODY_LEFT:
			break
		horde.hurt(who, SLAM_UNDEAD if _slams else SWEEP_UNDEAD, spot.x, spot.y, 9.0, 7)
	p.events.append([&"slam" if _slams else &"kick", Vector3(spot.x, 0.3, spot.y)])
	if _slams:
		stuck = STUCK
		p.events.append([&"stuck", Vector3(spot.x, 0.5, spot.y)])
	_cool = 0.4 if _slams else SWEEP_EVERY
	wide = 0.0


const NOBODY_LEFT := -1
