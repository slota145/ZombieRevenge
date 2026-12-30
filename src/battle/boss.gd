class_name Boss
extends RefCounted
## Somebody strong at the end of a place. His body is one of People; what he wants and does is here, in his own class.

var people: People
var me := -1
var home := Vector2.ZERO
var awake := false
## Whether he has called for help already.
var called := false
## Where a heavy blow will land, for the circle on the ground, and how wide; wide 0 = nowhere.
var spot := Vector2.ZERO
var wide := 0.0


func _init(who: People, at: Vector2, kind: People.Kind) -> void:
	people = who
	home = at
	me = people.settle(at + Vector2(0, -3), kind)
	people.boss = self


func title() -> String:
	return ""


func alive() -> bool:
	return people.alive[me] == 1


func health() -> float:
	return clampf(people.health[me] / People.HEALTH[people.kind[me]], 0.0, 1.0)


## Can he be hurt now as much as anybody else?
func open() -> bool:
	return true


## How much of a blow gets through to him.
func takes() -> float:
	return 1.0


## How much of a push moves him.
func moves() -> float:
	return 0.35


## The lord himself has hit him, with the wave or with the staff.
func struck(_by_wave: bool) -> void:
	pass


## The part that cannot wait for a thought, every frame.
func advance(_delta: float, _lord: LordState, _horde: Horde) -> void:
	pass


## One thought of his; People calls it like for everybody else.
func think() -> void:
	pass
