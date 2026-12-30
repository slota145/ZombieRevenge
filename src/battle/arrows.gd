class_name Arrows
extends RefCounted
## Arrows of the hunters, and of hunters who have become undead. Plain arrays, so a saved run has them too. The arrows of
## the Huntsman are his own business.

const SPEED := 15.0
const FAR := 17.0
## An arrow looks for somebody to hit every so many metres.
const LOOKS := 0.5
const HITS := 0.6

var count := 0
var x := PackedFloat32Array()
var z := PackedFloat32Array()
var way_x := PackedFloat32Array()
var way_z := PackedFloat32Array()
var gone := PackedFloat32Array()
var damage := PackedFloat32Array()
## What the lord takes from it; 0 = an arrow of his own army.
var for_lord := PackedFloat32Array()


func shoot(from: Vector2, to: Vector2, hurts: float, hurts_lord: float) -> void:
	var way := (to - from).normalized()
	count += 1
	for a: PackedFloat32Array in [x, z, way_x, way_z, gone, damage, for_lord]:
		a.resize(count)
	var i := count - 1
	x[i] = from.x + way.x * 0.6
	z[i] = from.y + way.y * 0.6
	way_x[i] = way.x
	way_z[i] = way.y
	gone[i] = 0.0
	damage[i] = hurts
	for_lord[i] = hurts_lord


func advance(delta: float, lord: LordState, horde: Horde, people: People) -> void:
	for i: int in range(count - 1, -1, -1):
		var left := SPEED * delta
		while left > 0.0:
			var step := minf(left, LOOKS)
			left -= step
			var before := floorf(gone[i] / LOOKS)
			gone[i] += step
			x[i] += way_x[i] * step
			z[i] += way_z[i] * step
			if floorf(gone[i] / LOOKS) != before and _lands(i, lord, horde, people):
				_take_away(i)
				break


func _lands(i: int, lord: LordState, horde: Horde, people: People) -> bool:
	if gone[i] > FAR or horde.arena.surface(x[i], z[i]) > 1.3:
		return true
	var from_x := x[i] - way_x[i]
	var from_z := z[i] - way_z[i]
	if for_lord[i] == 0.0:
		var who := people.nearest(x[i], z[i], HITS)
		if who >= 0:
			people.hurt(who, damage[i], from_x, from_z, 0.8, 0)
		return who >= 0
	if lord.health > 0.0 and Vector2(lord.position.x - x[i], lord.position.z - z[i]).length() < HITS:
		lord.hurt(for_lord[i])
		return true
	var who := horde.nearest(x[i], z[i], HITS)
	if who >= 0:
		horde.hurt(who, damage[i], from_x, from_z, 2.0)
	return who >= 0


func _take_away(i: int) -> void:
	count -= 1
	for a: PackedFloat32Array in [x, z, way_x, way_z, gone, damage, for_lord]:
		a[i] = a[count]
		a.resize(count)
