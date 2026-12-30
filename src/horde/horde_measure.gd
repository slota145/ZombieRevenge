class_name HordeMeasure
extends RefCounted
## Measures how many undead this device can carry: bigger and bigger hordes follow the lord and storm the wall, and for
## each the frames are counted. HordeTest runs it; this class only keeps the time and the results.

const COUNTS: Array[int] = [50, 100, 200, 300, 500, 750, 1000, 1500]
const WALK := 3.0
const STORM := 5.0
## The first moment after a change does not count.
const SETTLE := 0.7
## Nobody needs to see more than this.
const TOO_SLOW := 12.0


class Row:
	extends RefCounted
	var count := 0
	var fps := 0.0
	## The frame rate of the slowest frames, one in twenty.
	var slow := 0.0
	## Time of the brain of the horde in one frame, ms.
	var brain := 0.0


var rows: Array[Row] = []
var number := 0
var done := false
var _time := 0.0
var _frames := PackedFloat32Array()
var _brain := 0.0


func count() -> int:
	return COUNTS[number]


func storming() -> bool:
	return _time >= WALK


## One frame passed. Returns true when the next, bigger horde should come.
func frame(delta: float, brain_ms: float) -> bool:
	_time += delta
	if _time > SETTLE:
		_frames.append(delta)
		_brain += brain_ms
	if _time < WALK + STORM:
		return false
	var row := Row.new()
	row.count = count()
	var sum := 0.0
	for f: float in _frames:
		sum += f
	row.fps = _frames.size() / sum
	row.brain = _brain / _frames.size()
	var sorted := _frames.duplicate()
	sorted.sort()
	row.slow = 1.0 / sorted[mini(int(sorted.size() * 0.95), sorted.size() - 1)]
	rows.append(row)
	_time = 0.0
	_brain = 0.0
	_frames.clear()
	if number + 1 >= COUNTS.size() or row.fps < TOO_SLOW:
		done = true
		return false
	number += 1
	return true


## The biggest horde that still runs at this frame rate (0 = none).
func best(fps: float) -> int:
	var most := 0
	for row: Row in rows:
		if row.fps < fps * 0.93:
			break
		most = row.count
	return most
