class_name Horde
extends RefCounted
## The crowd of the undead, without any picture (HordeView draws it), made for hundreds of bodies on a phone:
## plain arrays instead of nodes, and every body thinks only once in PERIOD. The bodies are divided into SLICES that take
## turns, so each frame has the same small amount of work; between two thoughts the graphics card moves the body.
##
## The pile has no shape given from above. Whoever storms the wall walks to one place of it and climbs what is not
## higher than Arena.CLIMB. Who cannot get higher lies down where he stands and becomes a step for the others.
## So the pile grows into a ramp by itself, and a higher wall needs many more bodies.

enum State { FOLLOW, STORM, PILED, OVER }

const SLICES := 8
const PERIOD := 0.1333
## Nobody wants to stand closer to another one.
const ROOM := 0.6
const GRID := 0.7
const GRID_WIDE := 82
const GRID_DEEP := 86
## Half of the width of the place where they go over the wall.
const BREACH := 0.9
const CLIMB_SPEED := 2.4
const FALL_SPEED := 9.0

var arena: Arena
var count := 0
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
var state := PackedInt32Array()
var piled := 0
var over := 0
## Whom they follow.
var leader := Vector3.ZERO
var leader_ahead := Vector2(0, -1)
var storm_x := 0.0
## The clock of the horde and the time when each slice thought last.
var clock := 0.0
var slice_start := PackedFloat32Array()

var _speed := PackedFloat32Array()
var _place_x := PackedFloat32Array()
var _place_z := PackedFloat32Array()
## Height of the place in the pile.
var _lies_at := PackedFloat32Array()
var _next_slice := 0
var _due := 0.0
# who stands in which square: the first one, and lists through the bodies
var _first := PackedInt32Array()
var _next := PackedInt32Array()
var _before := PackedInt32Array()
var _square := PackedInt32Array()
var _rng := RandomNumberGenerator.new()


func _init(where: Arena, how_many: int, start: Vector3) -> void:
	arena = where
	count = how_many
	leader = start
	_rng.seed = 5
	for a: PackedFloat32Array in [x, y, z, yaw, old_x, old_y, old_z, old_yaw, gait, pose, _speed, _place_x, _place_z, _lies_at]:
		a.resize(count)
	for a: PackedInt32Array in [state, _next, _before, _square]:
		a.resize(count)
	_square.fill(-1)
	_first.resize(GRID_WIDE * GRID_DEEP)
	_first.fill(-1)
	slice_start.resize(SLICES)
	for i: int in count:
		# places around the middle of the crowd, like seeds in a sunflower
		var r := 0.62 * sqrt(i + 0.5)
		_place_x[i] = r * cos(i * 2.39996)
		_place_z[i] = r * sin(i * 2.39996)
		_speed[i] = _rng.randf_range(2.3, 3.6)
		var at := _place_in_crowd(i)
		x[i] = at.x
		z[i] = at.y
		y[i] = arena.surface(x[i], z[i])
		yaw[i] = PI + _rng.randf_range(-0.5, 0.5)
		old_x[i] = x[i]
		old_y[i] = y[i]
		old_z[i] = z[i]
		old_yaw[i] = yaw[i]
		_enter_square(i)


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
		_next_slice = (_next_slice + 1) % SLICES
	_due = minf(_due, each)  # a slow phone gets a slower horde, not more and more work
	return thought


## Everybody to the wall, at the place across from at_x.
func storm(at_x: float) -> void:
	storm_x = clampf(at_x, -Arena.HALF_WIDE + 4.0, Arena.HALF_WIDE - 4.0)
	for i: int in count:
		if state[i] == State.FOLLOW:
			state[i] = State.OVER if z[i] < -Arena.WALL_THICK else State.STORM
	_count_over()


## Everybody back to the leader; the pile falls apart.
func call_back() -> void:
	arena.clear_pile()
	piled = 0
	for i: int in count:
		if state[i] == State.PILED:
			_enter_square(i)
		state[i] = State.FOLLOW
	over = 0


func _count_over() -> void:
	over = 0
	for i: int in count:
		over += 1 if state[i] == State.OVER else 0


func _place_in_crowd(i: int) -> Vector2:
	var behind := 1.6 + 0.62 * sqrt(count)
	return Vector2(clampf(leader.x - leader_ahead.x * behind + _place_x[i], -Arena.HALF_WIDE + 0.5, Arena.HALF_WIDE - 0.5),
		clampf(leader.z - leader_ahead.y * behind + _place_z[i], Arena.FAR + 0.5, Arena.NEAR - 0.5))


func _think(i: int) -> void:
	var px := x[i]
	var py := y[i]
	var pz := z[i]
	old_x[i] = px
	old_y[i] = py
	old_z[i] = pz
	old_yaw[i] = yaw[i]
	var now := state[i]
	if now == State.PILED:
		pose[i] = minf(pose[i] + 0.25, 1.0)
		gait[i] = 0.0
		y[i] = move_toward(py, _lies_at[i], CLIMB_SPEED * PERIOD)
		return
	var tx := 0.0
	var tz := 0.0
	if now == State.FOLLOW:
		var place := _place_in_crowd(i)
		tx = place.x
		tz = place.y
	elif now == State.STORM:
		tx = storm_x + clampf(_place_x[i], -BREACH, BREACH) * 0.8
		tz = -Arena.WALL_THICK
	else:
		tx = clampf(storm_x + _place_x[i] * 0.9, -Arena.HALF_WIDE + 1.0, Arena.HALF_WIDE - 1.0)
		tz = -15.5 + clampf(_place_z[i] * 0.6, -7.0, 5.0)
	var dx := tx - px
	var dz := tz - pz
	var far := sqrt(dx * dx + dz * dz)
	var ground := arena.surface(px, pz)
	var climbing := ground - py > 0.15
	var pace := 0.0
	if far > 0.35:
		pace = _speed[i] * minf(far / 1.2, 1.0) * (0.35 if climbing else 1.0)
		dx *= pace / far
		dz *= pace / far
	else:
		dx = 0.0
		dz = 0.0
	# away from those who are too close
	var sx := 0.0
	var sz := 0.0
	var gx := int((px + Arena.HALF_WIDE) / GRID)
	var gz := int((pz - Arena.FAR) / GRID)
	for cz: int in range(maxi(gz - 1, 0), mini(gz + 2, GRID_DEEP)):
		for cx: int in range(maxi(gx - 1, 0), mini(gx + 2, GRID_WIDE)):
			var other := _first[cz * GRID_WIDE + cx]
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
	var nx := clampf(px + (dx + sx * 3.5) * PERIOD, -Arena.HALF_WIDE + 0.3, Arena.HALF_WIDE - 0.3)
	var nz := clampf(pz + (dz + sz * 3.5) * PERIOD, Arena.FAR + 0.3, Arena.NEAR - 0.3)
	var reach := ground + Arena.CLIMB + 0.01
	if arena.surface(nx, nz) > reach:
		if now == State.STORM and not climbing:
			# along the wall to the breach, if one can get up there; else here is the place to lie down
			var side := signf(storm_x - px)
			var along := px + side * _speed[i] * PERIOD
			if absf(storm_x - px) > BREACH and arena.surface(along, pz) <= reach and arena.surface(px + side * Arena.CELL, pz) <= reach:
				nx = along
				nz = pz
			elif arena.column(px, pz) >= 0:
				_lie_down(i)
				return
			else:
				nx = px
				nz = pz
		elif arena.surface(nx, pz) <= reach:
			nz = pz
		elif arena.surface(px, nz) <= reach:
			nx = px
		else:
			nx = px
			nz = pz
	x[i] = nx
	z[i] = nz
	ground = arena.surface(nx, nz)
	y[i] = minf(py + CLIMB_SPEED * PERIOD, ground) if ground > py else maxf(py - FALL_SPEED * PERIOD, ground)
	var mx := nx - px
	var mz := nz - pz
	var moved := sqrt(mx * mx + mz * mz) / PERIOD
	gait[i] = lerpf(gait[i], clampf(moved / 1.6, 0.0, 1.0) if far > 0.35 else 0.0, 0.4)
	pose[i] = lerpf(pose[i], 0.35 if climbing else 0.0, 0.35)
	if moved > 0.5 and pace > 0.3:
		yaw[i] = lerp_angle(yaw[i], atan2(dx, dz), 0.4)
	if now == State.STORM and nz < -Arena.WALL_THICK * 0.7:
		state[i] = State.OVER
		over += 1
	_enter_square(i)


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


func _enter_square(i: int) -> void:
	var s := clampi(int((z[i] - Arena.FAR) / GRID), 0, GRID_DEEP - 1) * GRID_WIDE + clampi(int((x[i] + Arena.HALF_WIDE) / GRID), 0, GRID_WIDE - 1)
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
