class_name SavedRun
extends RefCounted
## The run in the middle of which the player went away, one on the device. The map is made again from its number, and
## everything that changes is written down: all variables of the battle, the lord, both crowds, the boss and the bells.
## After an update of the game the map or the variables may be different; then the place starts anew, with the same army
## and upgrades. A finished run is forgotten at once: death is death.

const FORMAT := 1

## Tests use their own file.
static var file := "user://run.sav"
## The battle scene should go on with the saved run instead of a new one.
static var wanted := false


static func exists() -> bool:
	return not summary().is_empty()


static func forget() -> void:
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(file)


## What the menu says about it: place, seconds, army. Empty when there is no run.
static func summary() -> Dictionary:
	var head: Variant = _read(1)
	if head is Dictionary:
		var h: Dictionary = head
		var place: Variant = h.get("place")
		if place is int and int(place) >= 0 and int(place) < Field.Place.size() and h.get("seconds") is float and h.get("army") is int:
			return h
	return {}


## Returns whether it is really on the disk.
static func save(b: Battle, turned := 0.0) -> bool:
	# first beside, then in place: a phone switched off in the middle must not lose everything
	var f := FileAccess.open_compressed(file + ".new", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return false
	f.store_var({"place": int(b.field.place), "seconds": b.seconds, "army": b.horde.alive_count})
	f.store_var(_pack_all(b, turned))
	f.close()
	return f.get_error() in [OK, ERR_FILE_EOF] and DirAccess.rename_absolute(file + ".new", file) == OK


## The battle as it was, or null; "turned" of the camera comes back in extra.
static func restore(extra: Dictionary = {}) -> Battle:
	var h := summary()
	var all: Variant = _read(2)
	if h.is_empty() or not all is Dictionary:
		return null
	var d: Dictionary = all
	for key: String in ["battle", "lord", "horde", "people", "boss", "arrows"]:
		if not d.get(key) is Dictionary:
			if key != "arrows":  # there were none in older versions
				return null
	if not d.get("number") is int:
		return null
	extra["turned"] = float(d.get("turned", 0.0))
	var b := Battle.new(d["number"], {}, h["place"])
	if d.get("print") == _print_of(b) and _whole(d["horde"]) and _whole(d["people"]):
		_unpack_all(b, d)
		return b
	b.close()
	return _anew(d, h["place"])


## The n-th thing in the file, or null.
static func _read(n: int) -> Variant:
	if not FileAccess.file_exists(file):
		return null
	var f := FileAccess.open_compressed(file, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return null
	var out: Variant = null
	for i: int in n:
		if f.get_position() >= f.get_length():
			return null
		out = f.get_var()
	return out


static func _pack_all(b: Battle, turned: float) -> Dictionary:
	var bells: Array = []
	for bell: Bell in b.people.bells:
		bells.append(_pack(bell))
	var out := {"print": _print_of(b), "number": b.number, "turned": turned, "battle": _pack(b), "lord": _pack(b.lord), "horde": _pack(b.horde), "people": _pack(b.people), "boss": _pack(b.boss), "arrows": _pack(b.arrows), "bells": bells}
	if b.huntsman:
		var traps: Array = []
		for t: Huntsman.Trap in b.huntsman.traps:
			traps.append([t.at, t.closed])
		out["traps"] = traps  # his arrows in the air are not worth it
	return out


static func _unpack_all(b: Battle, d: Dictionary) -> void:
	_unpack(b, d["battle"])
	_unpack(b.lord, d["lord"])
	_unpack(b.horde, d["horde"])
	_unpack(b.people, d["people"])
	_unpack(b.boss, d["boss"])
	_unpack(b.arrows, d["arrows"])
	var bells: Array = d["bells"]
	for i: int in bells.size():
		_unpack(b.people.bells[i], bells[i])
	if b.huntsman:
		b.huntsman.traps.clear()
		for t: Array in d["traps"]:
			var trap := Huntsman.Trap.new()
			trap.at = t[0]
			trap.closed = t[1]
			b.huntsman.traps.append(trap)


## All variables of its script but other objects and what happened in this very moment.
static func _pack(what: RefCounted) -> Dictionary:
	var out := {}
	for name: String in _names(what):
		var value: Variant = what.get(name)
		if value is RandomNumberGenerator:
			out[name] = (value as RandomNumberGenerator).state
		elif value is Array or value is Dictionary:
			out[name] = value.duplicate(true)
		else:
			out[name] = value
	return out


static func _unpack(what: RefCounted, from: Dictionary) -> void:
	for name: String in _names(what):
		if not from.has(name):
			continue
		var now: Variant = what.get(name)
		if now is RandomNumberGenerator:
			(now as RandomNumberGenerator).state = from[name]
		elif now is Array:
			(now as Array).assign(from[name])
		elif now is Dictionary:
			(now as Dictionary).clear()
			(now as Dictionary).merge(from[name])
		else:
			what.set(name, from[name])


static func _names(what: RefCounted) -> Array[String]:
	var out: Array[String] = []
	for p: Dictionary in what.get_property_list():
		if not int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			continue
		var name: String = p["name"]
		var value: Variant = what.get(name)
		var is_object := int(p["type"]) == TYPE_OBJECT and not value is RandomNumberGenerator
		var of_objects := value is Array and (value as Array).get_typed_builtin() == TYPE_OBJECT
		if not is_object and not of_objects and name != "events":
			out.append(name)
	return out


## The same for two games whose saves fit each other: the map and the names of the variables.
static func _print_of(b: Battle) -> int:
	var parts: Array = [FORMAT, b.field._blocks, b.field.groups, b.field.hunters, b.field.chests, b.field.graves, b.field.bells]
	for what: RefCounted in [b, b.lord, b.horde, b.people, b.boss, b.arrows] as Array[RefCounted]:
		parts.append(_names(what))
	return hash(parts)


## Does everybody in this crowd have all his numbers?
static func _whole(crowd: Dictionary) -> bool:
	if not crowd.get("count") is int:
		return false
	for name: String in ["x", "z", "kind", "state", "health", "alive", "_speed", "_square"]:
		var a: Variant = crowd.get(name)
		if not (a is PackedFloat32Array or a is PackedInt32Array or a is PackedByteArray) or a.size() != crowd["count"]:
			return false
	return true


## The same place from its beginning, with the army, upgrades and souls of the saved run.
static func _anew(d: Dictionary, place: Field.Place) -> Battle:
	var before := Battle.new(1, {}, place)
	var battle: Dictionary = d["battle"]
	var people: Dictionary = d["people"]
	var horde: Dictionary = d["horde"]
	before.horde.veteran = float(horde.get("veteran", 1.0))
	before.lord.health = float((d["lord"] as Dictionary).get("health", LordState.HEALTH))
	before.people.fallen = int(people.get("fallen", 0))
	before.people.souls = int(people.get("souls", 0))
	for name: String in ["second_chance", "seconds", "raised", "most", "start_room", "_choices", "_owed"]:
		before.set(name, battle.get(name, before.get(name)))
	var levels: Dictionary = battle.get("levels", {})
	for id: Variant in levels:
		if id is int and Upgrades.TEXTS.has(id):
			before.levels[id as Upgrades.Id] = clampi(levels[id], 1, Upgrades.LEVELS)
	var crypt: Dictionary[Crypt.Id, int] = {}
	var bought: Dictionary = battle.get("_crypt", {})
	for id: Variant in bought:
		if id is int and Crypt.TEXTS.has(id):
			crypt[id as Crypt.Id] = clampi(bought[id], 0, Crypt.most(id as Crypt.Id))
	if _whole(horde) and horde.get("look") is PackedFloat32Array and horde["look"].size() == horde["count"]:
		for i: int in int(horde["count"]):
			if horde["alive"][i] and horde["kind"][i] >= 0 and horde["kind"][i] < Horde.Kind.size():
				before.horde.health[before.horde.raise(before.lord.position, 0.0, horde["look"][i], horde["kind"][i])] = horde["health"][i]
	var out := Battle.new(randi() % 1000000, crypt, place, 0, before)
	before.close()
	return out
