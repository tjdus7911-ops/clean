extends Node
## Horror event registry (data/horror_events.json). Scripted events are requested by quests/levels;
## the level script performs them (it knows where things are). Ambient events are rolled from the
## site instability with cooldowns so scares never repeat back to back.

signal event_requested(id: String)
signal event_started(id: String)
signal event_finished(id: String)

var defs := {}
var fired := {}           # id -> count
var _cooldown := {}       # id -> time left
var _ambient_clock := 0.0
var running := ""         # id of a blocking scripted event
var calm_until := 0.0     # after a big scare: quiet period

func _ready() -> void:
	var path := "res://data/horror_events.json"
	if FileAccess.file_exists(path):
		var d = JSON.parse_string(FileAccess.get_file_as_string(path))
		for e in d["events"]:
			defs[e["event_id"]] = e

func reset() -> void:
	fired.clear(); _cooldown.clear(); running = ""; calm_until = 0.0

func request(id: String) -> void:
	if not can_fire(id):
		return
	event_requested.emit(id)

func can_fire(id: String) -> bool:
	var d: Dictionary = defs.get(id, {})
	if d.get("once", true) and fired.get(id, 0) > 0:
		return false
	if _cooldown.get(id, 0.0) > 0:
		return false
	for f in d.get("required_flags", []):
		if not Game.flag(f): return false
	for f in d.get("blocked_flags", []):
		if Game.flag(f): return false
	return true

func begin(id: String) -> void:
	fired[id] = fired.get(id, 0) + 1
	_cooldown[id] = float(defs.get(id, {}).get("cooldown", 30.0))
	event_started.emit(id)

func end(id: String, calm := 25.0) -> void:
	if running == id:
		running = ""
	calm_until = Time.get_ticks_msec() / 1000.0 + calm
	event_finished.emit(id)

func is_calm() -> bool:
	return Time.get_ticks_msec() / 1000.0 < calm_until or running != ""

func on_level_raised(_lvl: int) -> void:
	_ambient_clock = 0.0

func _process(delta: float) -> void:
	for k in _cooldown.keys():
		_cooldown[k] = max(0.0, _cooldown[k] - delta)
	if get_tree().paused or Game.level == null or not Game.level.has_method("ambient_event"):
		return
	_ambient_clock += delta
	var lvl := Anomaly.level()
	var period = [70.0, 45.0, 28.0, 18.0][lvl]
	if _ambient_clock > period:
		_ambient_clock = randf() * 6.0
		if not is_calm() and randf() < [0.35, 0.6, 0.8, 0.95][lvl]:
			Game.level.ambient_event(lvl)

func serialize() -> Dictionary:
	return {"fired": fired}

func deserialize(d: Dictionary) -> void:
	fired = d.get("fired", {})
