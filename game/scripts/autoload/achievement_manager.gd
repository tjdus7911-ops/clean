extends Node
## Local achievements (Steamworks hook point: _push_to_steam). Persisted in user://achievements.cfg

signal unlocked(id: String)

const IDS := ["ACH_FIRST_DAY", "ACH_CH1", "ACH_CH2", "ACH_CH3", "ACH_CH4", "ACH_SECRET", "ACH_PERFECT",
	"ACH_HASTY", "ACH_RECHECK", "ACH_ARCHIVIST", "ACH_END_NORMAL", "ACH_END_BAD", "ACH_END_TRUE", "ACH_ALL"]
const PATH := "user://achievements.cfg"
var got := {}

func _ready() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		for id in IDS:
			got[id] = cf.get_value("a", id, false)

func unlock(id: String) -> void:
	if got.get(id, false):
		return
	got[id] = true
	var cf := ConfigFile.new()
	for k in got:
		cf.set_value("a", k, got[k])
	cf.save(PATH)
	unlocked.emit(id)
	_push_to_steam(id)

func is_unlocked(id: String) -> bool:
	return got.get(id, false)

func _push_to_steam(_id: String) -> void:
	pass  # Steamworks (GodotSteam) integration point - not connected yet
