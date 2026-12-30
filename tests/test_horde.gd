extends "res://tests/test_base.gd"
## The horde without a picture: it follows, builds a pile, gets over every wall and comes back; higher walls need more.

const STEP := 1.0 / 60.0


func run() -> void:
	var needed: Array[int] = []
	for wall: float in [2.0, 3.0, 4.5, 6.0]:
		var arena := Arena.new(wall)
		var horde := Horde.new(arena, 500, Vector3(0, 0, 10))
		horde.storm(3.0)
		var seconds := 0.0
		while horde.over == 0 and seconds < 60.0:
			horde.advance(STEP)
			seconds += STEP
		needed.append(horde.piled)
		var first := seconds
		while horde.over + horde.piled < horde.count and seconds < 90.0:
			horde.advance(STEP)
			seconds += STEP
		check(horde.over > 100, "wall %.1f m: first over after %.0f s with %d in the pile; after %.0f s %d over, %d in the pile" % [wall, first, needed[-1], seconds, horde.over, horde.piled])
		_whole(horde)
	check(needed[0] < needed[1] and needed[1] < needed[2] and needed[2] < needed[3], "a higher wall needs a bigger pile: %s" % [needed])

	var few := Horde.new(Arena.new(6.0), 40, Vector3(0, 0, 8))
	few.storm(0.0)
	_run(few, 25.0)
	check(few.over == 0, "forty do not get over the wall of the capital")
	few.leader = Vector3(-8, 0, 14)
	few.call_back()
	_run(few, 12.0)
	var worst := 0.0
	for i: int in few.count:
		worst = maxf(worst, Vector2(few.x[i], few.z[i]).distance_to(Vector2(-8, 14)))
	check(few.piled == 0 and few.arena.pile.count(0) == few.arena.pile.size(), "called back: no pile")
	check(worst < 14.0, "called back: all near the leader (the farthest %.1f m)" % worst)

	var back := Horde.new(Arena.new(2.0), 120, Vector3(0, 0, 8))
	back.storm(0.0)
	_run(back, 25.0)
	var were := back.over
	back.call_back()
	_run(back, 25.0)
	var outside := 0
	for i: int in back.count:
		outside += 1 if back.z[i] > 0.0 else 0
	check(were > 60 and outside == back.count, "they come back over the wall (%d of %d)" % [outside, back.count])

	var many := Horde.new(Arena.new(4.5), 1000, Vector3(0, 0, 10))
	many.storm(0.0)
	_run(many, 4.0)
	var start := Time.get_ticks_usec()
	_run(many, 4.0)
	print("      1000 bodies: %.2f ms per frame" % ((Time.get_ticks_usec() - start) / 1000.0 / 240.0))


func _run(horde: Horde, seconds: float) -> void:
	for i: int in int(seconds / STEP):
		horde.advance(STEP)


## Nobody lost, nobody counted twice, the pile as big as those who lie in it.
func _whole(horde: Horde) -> void:
	var lying := 0
	var inside := 0
	var fine := true
	for i: int in horde.count:
		lying += 1 if horde.state[i] == Horde.State.PILED else 0
		inside += 1 if horde.state[i] == Horde.State.OVER else 0
		fine = fine and is_finite(horde.x[i]) and is_finite(horde.y[i]) and is_finite(horde.z[i]) and horde.y[i] >= -0.01
	var bodies := 0
	for c: int in horde.arena.pile:
		bodies += c
	check(fine and lying == horde.piled and bodies == horde.piled and inside == horde.over, "    everybody counted")
