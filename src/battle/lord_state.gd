class_name LordState
extends RefCounted
## The lord himself, without a picture: where he is, how much he can still take and what he does.

const HEALTH := 100.0
const SPEED := 4.8
const STRIKE_TIME := 0.42
## The staff hits when this part of the blow has passed.
const STRIKE_AT := 0.45
const WAVE_TIME := 0.5
const WAVE_REACH := 8.5
const RAISE_TIME := 0.7

enum Doing { NOTHING, STRIKE, WAVE, RAISE }

const STRIKE_REACH := 2.4
const STRIKE_DAMAGE := 16.0
const WAVE_DAMAGE := 14.0
## Every raised body gives back some health.
const RAISE_HEALS := 3.0

# upgrades change these
var strike_reach := STRIKE_REACH
var strike_damage := STRIKE_DAMAGE
var wave_every := 7.0
var wave_damage := WAVE_DAMAGE
var raise_reach := 5.0
var raise_heals := RAISE_HEALS

var position := Vector3.ZERO
var yaw := PI
var health := HEALTH
var doing := Doing.NOTHING
## 0..1 of what he is doing.
var progress := 0.0
var wave_cool := 0.0
## Shines for a moment after he was hit.
var flash := 0.0
## The blow goes from the left, then from the right.
var side := 1.0
var moving := 0.0
## Seconds in a trap, and seconds when nothing hurts him.
var rooted := 0.0
var safe := 0.0


func ahead() -> Vector2:
	return Vector2(sin(yaw), cos(yaw))


func hurt(damage: float) -> void:
	if safe > 0.0 or health <= 0.0:
		return
	health = maxf(health - damage, 0.0)
	flash = 1.0


func start(what: Doing) -> void:
	doing = what
	progress = 0.0


func time_of(what: Doing) -> float:
	return [1.0, STRIKE_TIME, WAVE_TIME, RAISE_TIME][what]
