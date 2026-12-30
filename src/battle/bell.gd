class_name Bell
extends RefCounted
## A bell on a farm. Peasants who run away ring it, and the whole country hears; a few blows of the staff silence it.

const HEALTH := 45.0
const EVERY := 2.6
## So loud is every ring, and so far away guards come running.
const NOISE := 6.0
const HEARD := 38.0
## A frightened peasant runs to a bell this close, and rings it this many times.
const NEAR := 24.0
const RINGS := 3

var at := Vector2.ZERO
var health := HEALTH
var cool := 0.0


func _init(where: Vector2) -> void:
	at = where
