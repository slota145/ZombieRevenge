class_name Crypt
extends RefCounted
## What stays between the runs: souls and what was bought for them. Kept on the device.

enum Id { OLD_BONES, ATTACK, DEFENCE }

const TEXTS: Dictionary[Id, Array] = {
	Id.OLD_BONES: ["Stare Kości", "WSTAŃ! działa też na groby: wychodzą z nich szybkie szkielety. Musisz mieć już kogoś, kto odkopie resztę."],
	Id.ATTACK: ["Ostre zęby", "Każdy z hordy gryzie mocniej, w każdym runie."],
	Id.DEFENCE: ["Twarde czaszki", "Każdy z hordy wytrzyma więcej, w każdym runie."],
}
## One price for every level; there is nothing above the last one.
const PRICES: Dictionary[Id, Array] = {Id.OLD_BONES: [50], Id.ATTACK: [15, 30, 50, 80, 120], Id.DEFENCE: [15, 30, 50, 80, 120]}
const ATTACK: Array[float] = [1.0, 1.08, 1.16, 1.24, 1.32, 1.4]
const DEFENCE: Array[float] = [1.0, 1.08, 1.16, 1.24, 1.32, 1.4]

## Tests use their own file.
static var file := "user://crypt.cfg"
static var souls := 0
static var levels: Dictionary[Id, int] = {}
static var _loaded := false


static func prepare() -> void:
	if _loaded:
		return
	_loaded = true
	var config := ConfigFile.new()
	config.load(file)  # none yet = an empty crypt
	souls = maxi(_number(config, "souls"), 0)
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
	return "Szkielety z grobów"


## 1 dusza, 2 dusze, 5 dusz.
static func count_souls(many: int) -> String:
	var few := many % 10 >= 2 and many % 10 <= 4 and (many % 100 < 12 or many % 100 > 14)
	return "%d %s" % [many, "dusza" if many == 1 else "dusze" if few else "dusz"]
