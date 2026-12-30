class_name Pieces
extends RefCounted
## Pieces of the world, made by hand, about 30 x 30 m each; Field puts them together at random, some of them mirrored.
## Everything is measured from the middle of the piece. In the middle column the road goes along x = 0.
##   houses: [x, z, half of the width, half of the depth]
##   things: [what, x, z, half of the side, height]
##   people: [peasants, guards, x, z, how far apart]
##   grain:  Rect2 of a field;  chest: a place where a chest may stand

const EASY: Array[Dictionary] = [
	{"name": "mushrooms", "people": [[1, 0, -6.0, 5.0, 1.0], [1, 0, 7.0, -4.0, 1.0]], "things": [[&"logs", 3.0, 8.0, 1.0, 0.7]], "chest": Vector2(-9, -9)},
	{"name": "charcoal", "people": [[2, 0, 1.0, -2.0, 2.0], [1, 0, 8.0, 6.0, 1.0]], "things": [[&"kiln", -4.0, -5.0, 1.4, 1.6], [&"kiln", 5.0, -7.0, 1.4, 1.6], [&"logs", -5.0, 3.0, 1.0, 0.7]], "chest": Vector2(9, -10)},
	{"name": "graveyard", "people": [[2, 0, 0.0, 6.0, 2.0]], "things": [[&"grave", -6.0, -3.0, 0.4, 1.1], [&"grave", -3.0, -3.0, 0.4, 1.1], [&"grave", 0.0, -3.0, 0.4, 1.1], [&"grave", -6.0, -7.0, 0.4, 1.1],
		[&"grave", -3.0, -7.0, 0.4, 1.1], [&"grave", 0.0, -7.0, 0.4, 1.1], [&"grave", 4.0, -5.0, 0.8, 2.2]], "chest": Vector2(8, -8)},
]
const WOOD: Array[Dictionary] = [
	{"name": "woodcutters", "people": [[3, 0, -6.0, 0.0, 2.5]], "things": [[&"logs", -7.0, 5.0, 1.0, 0.7], [&"logs", -10.0, 3.0, 1.0, 0.7], [&"cart", 7.0, 2.0, 1.0, 1.0]], "chest": Vector2(10, -9)},
	{"name": "camp", "people": [[2, 1, -7.0, -2.0, 2.5]], "things": [[&"tent", -10.0, -6.0, 1.2, 1.7], [&"tent", -5.0, -7.0, 1.2, 1.7], [&"logs", 7.0, 5.0, 1.0, 0.7]], "chest": Vector2(-9, -11)},
	{"name": "patrol", "people": [[0, 2, 6.0, -3.0, 1.5], [2, 0, -8.0, 8.0, 1.5]], "things": [[&"tent", 9.0, -6.0, 1.2, 1.7]], "chest": Vector2(11, -10)},
	{"name": "barrow", "people": [[1, 1, 5.0, 4.0, 2.0]], "things": [[&"grave", -7.0, -4.0, 0.4, 1.1], [&"grave", -4.0, -5.0, 0.4, 1.1], [&"grave", -1.0, -5.0, 0.4, 1.1], [&"grave", -7.0, 1.0, 0.4, 1.1],
		[&"logs", 8.0, -3.0, 1.0, 0.7]], "chest": Vector2(-10, -10)},
	{"name": "forester", "houses": [[-7.0, -6.0, 3.0, 2.5]], "people": [[2, 1, -6.0, 1.0, 3.0], [1, 0, 8.0, 4.0, 1.0]], "things": [[&"logs", -11.0, -1.0, 1.0, 0.7], [&"cart", 6.0, -6.0, 1.0, 1.0]]},
]
const FARM: Array[Dictionary] = [
	{"name": "field", "people": [[5, 0, -7.0, 0.0, 4.0], [1, 1, 8.0, -6.0, 1.5]], "things": [[&"hay", 6.0, 5.0, 1.0, 1.4], [&"hay", 9.0, 3.0, 1.0, 1.4], [&"cart", 6.0, -9.0, 1.0, 1.0]], "grain": Rect2(-13, -7, 10, 14)},
	{"name": "farm", "houses": [[-7.0, -8.0, 3.0, 2.5], [8.0, -7.0, 2.5, 3.0]], "people": [[4, 1, -4.0, 1.0, 4.0]], "things": [[&"hay", -11.0, 0.0, 1.0, 1.4], [&"cart", 8.0, 2.0, 1.0, 1.0]], "chest": Vector2(12, -12)},
	{"name": "hamlet", "houses": [[-9.0, -6.0, 3.0, 2.5], [9.0, -8.0, 3.0, 2.5], [-9.0, 7.0, 2.5, 3.0]], "people": [[5, 2, 4.0, 1.0, 4.5]], "things": [[&"well", 7.0, 3.0, 1.0, 1.2], [&"hay", -4.0, -10.0, 1.0, 1.4]]},
	{"name": "barn", "houses": [[8.0, -4.0, 4.0, 3.0]], "people": [[3, 0, 6.0, 4.0, 2.5], [1, 2, -7.0, -3.0, 2.0]], "things": [[&"hay", 12.0, 3.0, 1.0, 1.4], [&"hay", 10.0, 6.0, 1.0, 1.4]], "grain": Rect2(-13, 3, 9, 9), "chest": Vector2(-11, -11)},
]
const START: Dictionary = {"name": "start", "people": [[1, 0, -4.0, -1.0, 0.5], [1, 0, 6.0, -6.0, 0.5]], "things": []}
## Where the Huntsman lives: an open glade, so that he can run and be cornered.
const LAIR: Dictionary = {"name": "lair", "houses": [[-9.0, -9.0, 3.0, 2.5]], "people": [[0, 2, -7.0, 2.0, 1.5], [0, 2, 7.0, 3.0, 1.5]],
	"things": [[&"logs", 9.0, -9.0, 1.0, 0.7], [&"tent", 4.0, -11.0, 1.2, 1.7]]}
