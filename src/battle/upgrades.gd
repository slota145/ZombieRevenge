class_name Upgrades
extends RefCounted
## What the lord can choose during a run, always one of three. Everything has five levels, the first one weak, the last
## one strong, and a rarity: how often it comes. Everything is gone after the run.

enum Id { BOOM, HEADLESS, STAFF, ECHO, GESTURE, COFFEE, BONES, LEASH, SLIPPERS, FROST, FEAR, RISING }
enum Rarity { COMMON, RARE, EPIC }

const LEVELS := 5
## So many of the living have to fall for the next choice.
const STEPS: Array[int] = [3, 8, 14, 21, 29, 38, 48, 60, 74, 90, 108, 128, 150, 175]
const WEIGHTS: Array[float] = [10.0, 5.0, 3.0]
const RARITY_NAMES: Array[String] = ["Zwykłe", "Rzadkie", "Epickie"]
const RARITY_COLORS: Array[Color] = [Color("#d3d8de"), Color("#5fb0ff"), Color("#cf86ff")]

const RARITIES: Dictionary[Id, Rarity] = {
	Id.BONES: Rarity.COMMON, Id.STAFF: Rarity.COMMON, Id.LEASH: Rarity.COMMON, Id.SLIPPERS: Rarity.COMMON, Id.GESTURE: Rarity.COMMON,
	Id.COFFEE: Rarity.RARE, Id.ECHO: Rarity.RARE, Id.BOOM: Rarity.RARE, Id.FROST: Rarity.RARE, Id.FEAR: Rarity.RARE,
	Id.HEADLESS: Rarity.EPIC, Id.RISING: Rarity.EPIC,
}
const TEXTS: Dictionary[Id, Array] = {
	Id.BOOM: ["Wybuchowe zombiaki", "Kto z hordy padnie, ten wybucha i rani ludzi dookoła."],
	Id.HEADLESS: ["Zgubiona głowa", "Powalony zombiak gubi głowę i walczy dalej. Nie słucha, bo nie ma czym."],
	Id.STAFF: ["Dłuższy kostur", "Twoje ciosy sięgają dalej i są mocniejsze."],
	Id.ECHO: ["Echo dusz", "Fala dusz wraca szybciej i rani mocniej."],
	Id.GESTURE: ["Szeroki gest", "WSTAŃ! sięga dalej, a wskrzeszeni lepiej Cię leczą."],
	Id.COFFEE: ["Grobowe espresso", "Horda szybciej biega i gryzie."],
	Id.BONES: ["Grube kości", "Horda ma więcej zdrowia."],
	Id.LEASH: ["Większe stado", "Rośnie limit armii."],
	Id.SLIPPERS: ["Filcowe kapcie", "Horda chodzi na paluszkach. Alarm rośnie wolniej."],
	Id.FROST: ["Grobowy mróz", "Ludzie blisko hordy marzną: tracą zdrowie i ruszają się wolniej."],
	Id.FEAR: ["Paraliż ze strachu", "Ludzie na widok hordy zamierają. Kto zamarł, ten nie krzyczy."],
	Id.RISING: ["Sami wstają", "Pokonani czasem sami dołączają do hordy, jeśli jest miejsce."],
}

# what every level gives, all together, not one after another
const BOOM_DAMAGE: Array[float] = [14.0, 20.0, 28.0, 38.0, 55.0]
const BOOM_REACH: Array[float] = [2.2, 2.5, 2.8, 3.2, 3.8]
const HEADLESS_TIME: Array[float] = [3.0, 5.0, 7.0, 10.0, 15.0]
const STAFF_DAMAGE: Array[float] = [1.2, 1.4, 1.65, 1.95, 2.4]
const STAFF_REACH: Array[float] = [1.1, 1.2, 1.35, 1.5, 1.7]
const ECHO_EVERY: Array[float] = [6.0, 5.0, 4.2, 3.4, 2.5]
const ECHO_DAMAGE: Array[float] = [1.15, 1.3, 1.5, 1.8, 2.3]
const GESTURE_REACH: Array[float] = [6.0, 7.0, 8.5, 10.0, 13.0]
const GESTURE_HEALS: Array[float] = [1.3, 1.6, 2.0, 2.6, 3.5]
const COFFEE_SPEED: Array[float] = [1.1, 1.18, 1.27, 1.38, 1.55]
const BONES_HEALTH: Array[float] = [1.15, 1.3, 1.5, 1.75, 2.1]
const LEASH_ROOM: Array[int] = [3, 6, 10, 15, 24]
const SLIPPERS_ALARM: Array[float] = [0.85, 0.7, 0.55, 0.4, 0.25]
## Health lost in a second; the same next to one zombie and next to fifty.
const FROST_DAMAGE: Array[float] = [2.0, 3.5, 5.0, 7.0, 10.0]
const FROST_SPEED: Array[float] = [0.9, 0.82, 0.74, 0.65, 0.55]
const FEAR_TIME: Array[float] = [1.0, 1.5, 2.0, 2.7, 3.5]
## From this level on guards are afraid too, for half of the time.
const FEAR_GUARDS := 3
const RISING_CHANCE: Array[float] = [0.1, 0.2, 0.3, 0.45, 0.6]


static func title(id: Id) -> String:
	return TEXTS[id][0]


static func about(id: Id) -> String:
	return TEXTS[id][1]


static func color(id: Id) -> Color:
	return RARITY_COLORS[RARITIES[id]]


static func rarity_name(id: Id) -> String:
	return RARITY_NAMES[RARITIES[id]]


## The numbers of a level (1 to 5) in words.
static func numbers(id: Id, level: int) -> String:
	var n := level - 1
	match id:
		Id.BOOM:
			return "Obrażenia %d, zasięg %s m" % [roundi(BOOM_DAMAGE[n]), _short(BOOM_REACH[n])]
		Id.HEADLESS:
			return "Jeszcze %d s walki" % roundi(HEADLESS_TIME[n])
		Id.STAFF:
			return "Siła +%d%%, zasięg +%d%%" % [_more(STAFF_DAMAGE[n]), _more(STAFF_REACH[n])]
		Id.ECHO:
			return "Fala co %s s, siła +%d%%" % [_short(ECHO_EVERY[n]), _more(ECHO_DAMAGE[n])]
		Id.GESTURE:
			return "Zasięg %s m, leczenie +%d%%" % [_short(GESTURE_REACH[n]), _more(GESTURE_HEALS[n])]
		Id.COFFEE:
			return "Szybkość +%d%%" % _more(COFFEE_SPEED[n])
		Id.BONES:
			return "Zdrowie +%d%%" % _more(BONES_HEALTH[n])
		Id.LEASH:
			return "Limit armii +%d" % LEASH_ROOM[n]
		Id.SLIPPERS:
			return "Alarm wolniejszy o %d%%" % -_more(SLIPPERS_ALARM[n])
		Id.FROST:
			return "%s zdrowia na sekundę, ruch −%d%%%s" % [_short(FROST_DAMAGE[n]), -_more(FROST_SPEED[n]), ", zamarzają na kość" if level == LEVELS else ""]
		Id.FEAR:
			return "Na %s s%s" % [_short(FEAR_TIME[n]), ", strażnicy też" if level >= FEAR_GUARDS else ""]
		Id.RISING:
			return "Szansa %d%%" % roundi(RISING_CHANCE[n] * 100.0)
	return ""


static func _more(times: float) -> int:
	return roundi((times - 1.0) * 100.0)


static func _short(number: float) -> String:
	return str(snappedf(number, 0.1)).trim_suffix(".0").replace(".", ",")


## Three different ones to choose from. The first is always the next level of something he already has, if there is any;
## the others come by their rarity. Fewer when everything is at the top.
static func draw(levels: Dictionary[Id, int], rng: RandomNumberGenerator) -> Array[Id]:
	var out: Array[Id] = []
	var left: Array[Id] = []
	var known: Array[Id] = []
	for id: Id in TEXTS:
		var level: int = levels.get(id, 0)
		if level < LEVELS:
			left.append(id)
			if level > 0:
				known.append(id)
	if not known.is_empty():
		out.append(known[rng.randi() % known.size()])
		left.erase(out[0])
	while out.size() < 3 and not left.is_empty():
		var weights := PackedFloat32Array()
		for id: Id in left:
			weights.append(WEIGHTS[RARITIES[id]])
		out.append(left.pop_at(rng.rand_weighted(weights)))
	return out
