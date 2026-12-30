class_name Upgrades
extends RefCounted
## What the lord can choose during a run, always one of three. Everything is gone after the run.

enum Id { BOOM, HEADLESS, STAFF, ECHO, GESTURE, COFFEE, BONES, LEASH, SLIPPERS }

## So many of the living have to fall for the next choice.
const STEPS: Array[int] = [3, 8, 14, 21, 29, 38, 48, 60]
const TEXTS: Dictionary[Id, Array] = {
	Id.BOOM: ["Wybuchowe zombiaki", "Kto z hordy padnie, ten wybucha i rani ludzi dookoła."],
	Id.HEADLESS: ["Zgubiona głowa", "Powalony zombiak gubi głowę i walczy dalej jeszcze 7 sekund. Nie słucha, bo nie ma czym."],
	Id.STAFF: ["Dłuższy kostur", "Twoje ciosy sięgają dalej i są o połowę mocniejsze."],
	Id.ECHO: ["Echo dusz", "Fala wraca po 4 sekundach zamiast 7 i rani o połowę mocniej."],
	Id.GESTURE: ["Szeroki gest", "WSTAŃ! sięga daleko, a każdy wskrzeszony leczy Cię dwa razy lepiej."],
	Id.COFFEE: ["Grobowe espresso", "Horda biega i gryzie o jedną czwartą szybciej."],
	Id.BONES: ["Grube kości", "Horda ma o połowę więcej zdrowia."],
	Id.LEASH: ["Większe stado", "Limit armii rośnie o 8."],
	Id.SLIPPERS: ["Filcowe kapcie", "Horda chodzi na paluszkach. Alarm rośnie prawie o połowę wolniej."],
}


static func title(id: Id) -> String:
	return TEXTS[id][0]


static func about(id: Id) -> String:
	return TEXTS[id][1]
