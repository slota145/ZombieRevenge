class_name Crowd
extends RefCounted
## Many bodies of one side (the undead: Horde, the living: People), without any picture (CrowdView draws them). Made for
## hundreds of them on a phone: plain arrays instead of nodes, and every body thinks only once in PERIOD. The bodies are
## divided into SLICES that take turns, so each frame has the same small amount of work; between two thoughts the
## graphics card moves the body.

## What a body does with its limbs; the shader knows the same numbers.
enum Act { NONE, STRIKE, DEAD, PANIC, RISE, AIM }

const SLICES := 8
const PERIOD := 0.1333
## How long each Act takes, in seconds.
const ACT_TIME: Array[float] = [1.0, 0.5, 0.45, 1.0, 1.1, 1.1]
## Nobody wants to stand closer to another one.
const ROOM := 0.6
const GRID := 0.7
const CLIMB_SPEED := 2.4
const FALL_SPEED := 9.0
## The blow lands this many thoughts after it began.
const WIND_UP := 2
const NOBODY := -1
const LORD := -2

var arena: Arena
var count := 0
## How many are alive (or whatever the undead call it).
var alive_count := 0
var x := PackedFloat32Array()
var y := PackedFloat32Array()
var z := PackedFloat32Array()
var yaw := PackedFloat32Array()
## Where the body was at its last thought; the picture moves from there.
var old_x := PackedFloat32Array()
var old_y := PackedFloat32Array()
var old_z := PackedFloat32Array()
var old_yaw := PackedFloat32Array()
## 0 = stands, 1 = walks.
var gait := PackedFloat32Array()
## 0 = upright, 1 = lies in the pile.
var pose := PackedFloat32Array()
## A random number 0..1 for the clothes and habits; it stays with a person also after death.
var look := PackedFloat32Array()
## Depends on the side: Horde.Kind, People.Kind.
var kind := PackedInt32Array()
var state := PackedInt32Array()
var act := PackedInt32Array()
var progress := PackedFloat32Array()
var alive := PackedByteArray()
var health := PackedFloat32Array()
## Was hit a moment ago: shines.
var flash := PackedByteArray()
## Has lost the head and fights on without it.
var headless := PackedByteArray()
var target := PackedInt32Array()
## The clock of the crowd and the time when each slice thought last.
var clock := 0.0
var slice_start := PackedFloat32Array()
## Bodies that appeared since the picture was drawn last.
var fresh := PackedInt32Array()
## What happened, for sounds and dust: [what, where]. Whoever draws the battle empties it.
var events: Array[Array] = []

var _speed := PackedFloat32Array()
var _hit := PackedByteArray()
var _push_x := PackedFloat32Array()
var _push_z := PackedFloat32Array()
## Thoughts without a will of its own.
var _stun := PackedInt32Array()
var _cool := PackedFloat32Array()
var _wind := PackedInt32Array()
## The next corner on the way around a house, and whether there is one now.
var _via_x := PackedFloat32Array()
var _via_z := PackedFloat32Array()
var _around := PackedByteArray()
var _next_slice := 0
var _due := 0.0
var _turn := 0
# who stands in which square: the first one, and lists through the bodies
var _wide := 0
var _deep := 0
var _first := PackedInt32Array()
var _next := PackedInt32Array()
var _before := PackedInt32Array()
var _square := PackedInt32Array()
var _rng := RandomNumberGenerator.new()


func _init(where: Arena) -> void:
	arena = where
	_rng.seed = 5
	_wide = int(arena.half_wide * 2.0 / GRID) + 2
	_deep = int((arena.near - arena.far) / GRID) + 2
	_first.resize(_wide * _deep)
	_first.fill(-1)
	slice_start.resize(SLICES)


## A new body; returns its number.
func add(at: Vector3, turned: float, its_look: float, its_kind: int, its_health: float) -> int:
	var i := count
	count += 1
	for a: PackedFloat32Array in [x, y, z, yaw, old_x, old_y, old_z, old_yaw, gait, pose, look, progress, health, _speed, _push_x, _push_z, _cool, _via_x, _via_z]:
		a.resize(count)
	for a: PackedInt32Array in [kind, state, act, target, _stun, _wind, _next, _before, _square]:
		a.resize(count)
	for a: PackedByteArray in [alive, flash, _hit, _around, headless]:
		a.resize(count)
	_square[i] = -1
	_settle(i, at, turned, its_look, its_kind, its_health)
	return i


## Puts somebody new into a number, also one used before.
func _settle(i: int, at: Vector3, turned: float, its_look: float, its_kind: int, its_health: float) -> void:
	x[i] = at.x
	y[i] = at.y
	z[i] = at.z
	yaw[i] = turned
	_stay(i)
	gait[i] = 0.0
	pose[i] = 0.0
	look[i] = its_look
	kind[i] = its_kind
	act[i] = Act.NONE
	progress[i] = 0.0
	alive[i] = 1
	alive_count += 1
	health[i] = its_health
	flash[i] = 0
	target[i] = NOBODY
	_hit[i] = 0
	_push_x[i] = 0.0
	_push_z[i] = 0.0
	_stun[i] = 0
	_cool[i] = 0.0
	_wind[i] = 0
	_around[i] = 0
	headless[i] = 0
	_enter_square(i)
	fresh.append(i)


## Moves the time on. Returns the slices that thought now.
func advance(delta: float) -> PackedInt32Array:
	var thought := PackedInt32Array()
	clock += delta
	_due += delta
	var each := PERIOD / SLICES
	while _due >= each and thought.size() < SLICES:
		_due -= each
		for i: int in range(_next_slice, count, SLICES):
			_think(i)
		slice_start[_next_slice] = clock
		thought.append(_next_slice)
		_next_slice += 1
		if _next_slice == SLICES:
			_next_slice = 0
			_turn += 1
	_due = minf(_due, each)  # a slow phone gets a slower crowd, not more and more work
	return thought


## The nearest living body of this crowd, or NOBODY.
func nearest(px: float, pz: float, within: float) -> int:
	var best := NOBODY
	var least := within * within
	for i: int in count:
		if alive[i]:
			var dx := x[i] - px
			var dz := z[i] - pz
			var d := dx * dx + dz * dz
			if d < least:
				least = d
				best = i
	return best


## Somebody hits this body; push = how fast it flies away from the place the blow came from.
func hurt(i: int, damage: float, from_x: float, from_z: float, push: float, stun := 1) -> void:
	if not alive[i]:
		return
	health[i] -= damage
	_hit[i] = 1
	var dx := x[i] - from_x
	var dz := z[i] - from_z
	var d := maxf(sqrt(dx * dx + dz * dz), 0.01)
	_push_x[i] += dx / d * push
	_push_z[i] += dz / d * push
	_stun[i] = maxi(_stun[i], stun)
	events.append([&"hit", Vector3(x[i], y[i] + 1.0, z[i])])
	if health[i] <= 0.0:
		alive[i] = 0
		alive_count -= 1
		_leave_square(i)
		act[i] = Act.DEAD
		progress[i] = 0.0
		_die(i)
	elif stun > 0:
		_wind[i] = 0  # the blow it was preparing is lost


## Overridden by the sides.
func _think(_i: int) -> void:
	pass


func _die(_i: int) -> void:
	pass


## The blow of this body reaches its target now.
func _land(_i: int) -> void:
	pass


func _stay(i: int) -> void:
	old_x[i] = x[i]
	old_y[i] = y[i]
	old_z[i] = z[i]
	old_yaw[i] = yaw[i]


## The start of every thought: what goes on by itself.
func _begin(i: int) -> void:
	_stay(i)
	flash[i] = _hit[i]
	_hit[i] = 0
	if act[i] != Act.NONE:
		progress[i] += PERIOD / ACT_TIME[act[i]]
		if progress[i] >= 1.0:
			if act[i] == Act.DEAD:
				progress[i] = 1.0
			elif act[i] == Act.PANIC:
				progress[i] = 0.0
			else:
				act[i] = Act.NONE
				progress[i] = 0.0
	_cool[i] -= PERIOD
	if _wind[i] > 0:
		_wind[i] -= 1
		if _wind[i] == 0:
			_land(i)


## A body that was hit flies back and cannot do anything else. Returns false when it is free again.
func _stunned(i: int) -> bool:
	var flying := absf(_push_x[i]) + absf(_push_z[i]) > 0.3
	if _stun[i] <= 0 and not flying:
		return false
	_stun[i] -= 1
	if flying:
		var nx := clampf(x[i] + _push_x[i] * PERIOD, -arena.half_wide + 0.3, arena.half_wide - 0.3)
		var nz := clampf(z[i] + _push_z[i] * PERIOD, arena.far + 0.3, arena.near - 0.3)
		if arena.surface(nx, nz) <= y[i] + Arena.CLIMB:
			x[i] = nx
			z[i] = nz
		_push_x[i] *= 0.55
		_push_z[i] *= 0.55
		y[i] = maxf(y[i] - FALL_SPEED * PERIOD, arena.surface(x[i], z[i]))
		if alive[i]:
			_enter_square(i)
	gait[i] *= 0.5
	return true


## Hits as soon as it can what is within reach at (tx, tz).
func _fight(i: int, tx: float, tz: float, every: float) -> void:
	yaw[i] = lerp_angle(yaw[i], atan2(tx - x[i], tz - z[i]), 0.6)
	if _cool[i] <= 0.0:
		_cool[i] = every * _rng.randf_range(0.9, 1.15)
		_wind[i] = WIND_UP
		act[i] = Act.STRIKE
		progress[i] = 0.0


## One step towards (tx, tz), away from those who are too close, around what is in the way. Stops at the distance stop.
## stubborn: does not go around. Returns false when the way is blocked.
func _walk(i: int, tx: float, tz: float, stop: float, speed: float, stubborn := false) -> bool:
	var px := x[i]
	var py := y[i]
	var pz := z[i]
	var dx := tx - px
	var dz := tz - pz
	var far := sqrt(dx * dx + dz * dz)
	if arena.paths and far > stop:
		if (_turn + i) % 3 == 0:
			var to := arena.way(Vector2(px, pz), Vector2(tx, tz))
			_around[i] = int(absf(to.x - tx) + absf(to.y - tz) > 0.01)
			_via_x[i] = to.x
			_via_z[i] = to.y
		if _around[i]:
			dx = _via_x[i] - px
			dz = _via_z[i] - pz
			far = sqrt(dx * dx + dz * dz)
			stop = -1.0  # does not slow down at a corner
			if far < 0.3:
				_around[i] = 0
	var ground := arena.surface(px, pz)
	var climbing := ground - py > 0.15
	var pace := 0.0
	if far > stop:
		pace = speed * minf((far - stop + 0.35) / 1.2, 1.0) * (0.35 if climbing else 1.0)
		dx *= pace / maxf(far, 0.01)
		dz *= pace / maxf(far, 0.01)
	else:
		dx = 0.0
		dz = 0.0
	# away from those who are too close
	var sx := 0.0
	var sz := 0.0
	var gx := int((px + arena.half_wide) / GRID)
	var gz := int((pz - arena.far) / GRID)
	for cz: int in range(maxi(gz - 1, 0), mini(gz + 2, _deep)):
		for cx: int in range(maxi(gx - 1, 0), mini(gx + 2, _wide)):
			var other := _first[cz * _wide + cx]
			while other >= 0:
				if other != i:
					var ox := px - x[other]
					var oz := pz - z[other]
					var apart := ox * ox + oz * oz
					if apart < ROOM * ROOM and absf(py - y[other]) < 1.0:
						if apart < 0.0001:
							ox = 0.01 * (1 if i > other else -1)
							oz = 0.013 * (1 if i % 2 else -1)
							apart = ox * ox + oz * oz
						var d := sqrt(apart)
						var push := (ROOM - d) / d
						sx += ox * push
						sz += oz * push
				other = _next[other]
	var push_long := sqrt(sx * sx + sz * sz)
	if push_long > 0.6:
		sx *= 0.6 / push_long
		sz *= 0.6 / push_long
	var nx := clampf(px + (dx + sx * 3.5) * PERIOD, -arena.half_wide + 0.3, arena.half_wide - 0.3)
	var nz := clampf(pz + (dz + sz * 3.5) * PERIOD, arena.far + 0.3, arena.near - 0.3)
	var reach := ground + Arena.CLIMB + 0.01
	var free := true
	if arena.surface(nx, nz) > reach:
		free = climbing
		if stubborn and not climbing:
			return false
		if arena.surface(nx, pz) <= reach:
			nz = pz
			if absf(dx) < absf(dz) * 0.4:  # straight against it: along it, everybody to his own side
				nx = _aside(i, px, pz, pace, true, reach)
		elif arena.surface(px, nz) <= reach:
			nx = px
			if absf(dz) < absf(dx) * 0.4:
				nz = _aside(i, px, pz, pace, false, reach)
		else:
			nx = px
			nz = pz
	x[i] = nx
	z[i] = nz
	_after_step(i, px, py, pz, climbing)
	if pace > 0.3:
		var mx := nx - px
		var mz := nz - pz
		if mx * mx + mz * mz > 0.004:
			yaw[i] = lerp_angle(yaw[i], atan2(dx, dz) if free else atan2(mx, mz), 0.4)
	else:
		gait[i] *= 0.6
	return free


## The new place along an obstacle: along x or along z.
func _aside(i: int, px: float, pz: float, pace: float, on_x: bool, reach: float) -> float:
	for side: float in ([1.0, -1.0] if i % 2 else [-1.0, 1.0]):
		var to := (px if on_x else pz) + side * pace * PERIOD
		if (arena.surface(to, pz) if on_x else arena.surface(px, to)) <= reach:
			return to
	return px if on_x else pz


## Height, legs and square after a step from (px, py, pz).
func _after_step(i: int, px: float, py: float, pz: float, climbing: bool) -> void:
	var ground := arena.surface(x[i], z[i])
	y[i] = minf(py + CLIMB_SPEED * PERIOD, ground) if ground > py else maxf(py - FALL_SPEED * PERIOD, ground)
	var mx := x[i] - px
	var mz := z[i] - pz
	gait[i] = lerpf(gait[i], clampf(sqrt(mx * mx + mz * mz) / PERIOD / 1.6, 0.0, 1.0), 0.4)
	pose[i] = lerpf(pose[i], 0.35 if climbing else 0.0, 0.35)
	_enter_square(i)


func _enter_square(i: int) -> void:
	var s := clampi(int((z[i] - arena.far) / GRID), 0, _deep - 1) * _wide + clampi(int((x[i] + arena.half_wide) / GRID), 0, _wide - 1)
	if _square[i] == s:
		return
	_leave_square(i)
	_square[i] = s
	_before[i] = -1
	_next[i] = _first[s]
	if _first[s] >= 0:
		_before[_first[s]] = i
	_first[s] = i


func _leave_square(i: int) -> void:
	if _square[i] < 0:
		return
	if _before[i] >= 0:
		_next[_before[i]] = _next[i]
	else:
		_first[_square[i]] = _next[i]
	if _next[i] >= 0:
		_before[_next[i]] = _before[i]
	_square[i] = -1
