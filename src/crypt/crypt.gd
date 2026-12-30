class_name Crypt
extends RefCounted
## What stays between the runs: souls and what was bought for them. Kept on the device.

enum Id { OLD_BONES, ATTACK, DEFENCE, ZBYSZEK, MEMORY }

const TEXTS: Dictionary[Id, Array] = {
	Id.OLD_BONES: ["Stare Kości", "WSTAŃ! działa też na groby: wychodzą z nich szybkie szkielety. Musisz mieć już kogoś, kto odkopie resztę."],
	Id.ATTACK: ["Ostre zęby", "Każdy z hordy gryzie mocniej, w każdym runie."],
	Id.DEFENCE: ["Twarde czaszki", "Każdy z hordy wytrzyma więcej, w każdym runie."],
	Id.ZBYSZEK: ["Trumna Zbyszka", "Zbyszek rusza z Tobą od początku runu. Jeśli go przeżyje, awansuje. Jeśli padnie, wróci do trumny się dąsać."],
	Id.MEMORY: ["Pamięć mięśni", "Umarli walczą tym, czym za życia. Zbyszek ma patelnię."],
}
## One price for every level; there is nothing above the last one.
const PRICES: Dictionary[Id, Array] = {Id.OLD_BONES: [50], Id.ATTACK: [15, 30, 50, 80, 120], Id.DEFENCE: [15, 30, 50, 80, 120], Id.ZBYSZEK: [40], Id.MEMORY: [60, 90, 120]}
const ATTACK: Array[float] = [1.0, 1.08, 1.16, 1.24, 1.32, 1.4]
const DEFENCE: Array[float] = [1.0, 1.08, 1.16, 1.24, 1.32, 1.4]

## What Zbyszek is called after every run he lived through, and how much better he gets each time.
const RANKS: Array[String] = ["Świeżak", "Starszy świeżak", "Kapral Garnek", "Sierżant Garnek", "Chorąży Garnek", "Kapitan Garnek", "Major Garnek", "Generał Garnek"]
const WEAPONS: Array[String] = ["", "Włócznie", "Widły i sierpy", "Łuki"]
const RANK_GIVES := 0.12
## The living that have to fall in a run before it counts for him.
const RANK_NEEDS := 20

## Tests use their own file.
static var file := "user://crypt.cfg"
static var souls := 0
static var levels: Dictionary[Id, int] = {}
static var rank := 0
## How many places he has already conquered, and where the next run starts.
static var beaten := 0
static var start := Field.Place.WOOD
static var _loaded := false


static func prepare() -> void:
	if _loaded:
		return
	_loaded = true
	var config := ConfigFile.new()
	config.load(file)  # none yet = an empty crypt
	souls = maxi(_number(config, "souls"), 0)
	rank = clampi(_number(config, "rank"), 0, RANKS.size() - 1)
	beaten = clampi(_number(config, "beaten"), 0, Field.Place.size())
	start = clampi(_number(config, "start"), 0, farthest_start()) as Field.Place
	levels.clear()
	for id: Id in TEXTS:
		levels[id] = clampi(_number(config, String(Id.find_key(id)).to_lower()), 0, most(id))


## As after a new start of the game.
static func forget() -> void:
	_loaded = false


static func _number(config: ConfigFile, what: String) -> int:
	var saved: Variant = config.get_value("crypt", what, 0)
	return int(saved) if saved is int or saved is float else 0


static func _save() -> void:
	var config := ConfigFile.new()
	config.set_value("crypt", "souls", souls)
	config.set_value("crypt", "rank", rank)
	config.set_value("crypt", "beaten", beaten)
	config.set_value("crypt", "start", int(start))
	for id: Id in levels:
		config.set_value("crypt", String(Id.find_key(id)).to_lower(), levels[id])
	# first beside, then in place: a phone switched off in the middle must not lose everything
	if config.save(file + ".new") == OK:
		DirAccess.rename_absolute(file + ".new", file)


static func add(many: int) -> void:
	prepare()
	if many > 0:
		souls += many
		_save()


## The boss of a place has fallen: from now on a run may start in the next one.
static func conquer(place: Field.Place) -> void:
	prepare()
	if place + 1 > beaten:
		beaten = place + 1
		_save()


static func farthest_start() -> int:
	return mini(beaten, Field.Place.size() - 1)


static func start_next() -> void:
	prepare()
	start = ((start + 1) % (farthest_start() + 1)) as Field.Place
	_save()


## Zbyszek has lived through a run. Returns false when there is no higher rank.
static func promote() -> bool:
	prepare()
	if rank >= RANKS.size() - 1:
		return false
	rank += 1
	_save()
	return true


static func veteran_at(at: int) -> float:
	return 1.0 + RANK_GIVES * at


static func level(id: Id) -> int:
	prepare()
	return levels[id]


static func most(id: Id) -> int:
	return PRICES[id].size()


## Of the next level; 0 when there is none.
static func price(id: Id) -> int:
	return PRICES[id][level(id)] if level(id) < most(id) else 0


static func can_buy(id: Id) -> bool:
	return level(id) < most(id) and souls >= price(id)


static func can_buy_anything() -> bool:
	for id: Id in TEXTS:
		if can_buy(id):
			return true
	return false


static func buy(id: Id) -> bool:
	if not can_buy(id):
		return false
	souls -= price(id)
	levels[id] += 1
	_save()
	return true


static func title(id: Id) -> String:
	return TEXTS[id][0]


static func about(id: Id) -> String:
	return TEXTS[id][1]


static func numbers(id: Id, at: int) -> String:
	match id:
		Id.ATTACK:
			return "Siła hordy +%d%%" % roundi((ATTACK[at] - 1.0) * 100.0)
		Id.DEFENCE:
			return "Zdrowie hordy +%d%%" % roundi((DEFENCE[at] - 1.0) * 100.0)
		Id.MEMORY:
			return WEAPONS[at]
		Id.ZBYSZEK:
			return "%s, siła i zdrowie +%d%%" % [RANKS[rank], roundi(RANK_GIVES * rank * 100.0)]
	return "Szkielety z grobów"


## 1 dusza, 2 dusze, 5 dusz.
static func count_souls(many: int) -> String:
	var few := many % 10 >= 2 and many % 10 <= 4 and (many % 100 < 12 or many % 100 > 14)
	return "%d %s" % [many, "dusza" if many == 1 else "dusze" if few else "dusz"]
