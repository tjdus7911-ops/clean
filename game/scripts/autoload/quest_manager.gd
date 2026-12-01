extends Node
## Data-driven quests (data/quests/<chapter>.json). Tracks progress, prerequisites, hints and checkpoints.

signal quest_updated(id: String)
signal quest_completed(id: String)
signal objective_changed

var defs := {}            # id -> dict
var order: Array = []     # ids in chapter order
var state := {}           # id -> {"progress": int, "done": bool, "active_since": float}
var chapter := ""
var _hint_clock := 0.0
var hint_stage := 0

func reset_all() -> void:
	defs.clear(); order.clear(); state.clear(); chapter = ""

func load_chapter(id: String) -> void:
	chapter = id
	defs.clear(); order.clear(); state.clear()
	var path := "res://data/quests/%s.json" % id
	if not FileAccess.file_exists(path):
		objective_changed.emit()
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	for q in data["quests"]:
		defs[q["id"]] = q
		order.append(q["id"])
		state[q["id"]] = {"progress": 0, "done": false}
	_hint_clock = 0.0
	objective_changed.emit()

func is_done(id: String) -> bool:
	return state.has(id) and state[id]["done"]

func is_active(id: String) -> bool:
	if not defs.has(id) or is_done(id):
		return false
	for p in defs[id].get("prerequisites", []):
		if not is_done(p):
			return false
	return true

func progress(id: String, amount := 1) -> void:
	if not is_active(id):
		return
	var st: Dictionary = state[id]
	st["progress"] = min(int(defs[id].get("target_count", 1)), int(st["progress"]) + amount)
	quest_updated.emit(id)
	if st["progress"] >= int(defs[id].get("target_count", 1)):
		complete(id)
	else:
		objective_changed.emit()

func set_progress(id: String, value: int) -> void:
	if not is_active(id):
		return
	state[id]["progress"] = clampi(value, 0, int(defs[id].get("target_count", 1)))
	quest_updated.emit(id)
	if state[id]["progress"] >= int(defs[id].get("target_count", 1)):
		complete(id)
	else:
		objective_changed.emit()

func set_ratio(id: String, ratio: float) -> void:
	## for percentage quests (target_count = 100)
	set_progress(id, int(round(ratio * 100.0)))

func complete(id: String, force := false) -> void:
	if not defs.has(id) or is_done(id):
		return
	if not force and not is_active(id):
		return
	state[id]["done"] = true
	state[id]["progress"] = int(defs[id].get("target_count", 1))
	_hint_clock = 0.0
	hint_stage = 0
	Audio.play("ui_check", null, -8.0, 0.0, "SFX")
	quest_completed.emit(id)
	quest_updated.emit(id)
	objective_changed.emit()
	for ev in defs[id].get("trigger_events", []):
		Horror.request(ev)
	if defs[id].get("checkpoint_on_complete", false):
		SaveManager.checkpoint(id)

func reopen(id: String) -> void:
	## used when the player undoes something (e.g. unseals a wrong item)
	if state.has(id):
		state[id]["done"] = false
		state[id]["progress"] = 0
		quest_updated.emit(id)
		objective_changed.emit()

func current() -> String:
	for id in order:
		if is_active(id) and not defs[id].get("optional", false):
			return id
	return ""

func active_list() -> Array:
	var r := []
	for id in order:
		if is_active(id):
			r.append(id)
	return r

func all_done() -> bool:
	for id in order:
		if not is_done(id) and not defs[id].get("optional", false):
			return false
	return true

func title(id: String) -> String:
	return tr(defs[id]["title_key"]) if defs.has(id) else ""

func desc(id: String) -> String:
	return tr(defs[id].get("description_key", "")) if defs.has(id) else ""

func ratio(id: String) -> float:
	if not defs.has(id):
		return 0.0
	return float(state[id]["progress"]) / max(1.0, float(defs[id].get("target_count", 1)))

func _process(delta: float) -> void:
	if Game.is_input_blocked() or get_tree().paused:
		return
	var cur := current()
	if cur == "":
		return
	_hint_clock += delta
	var stage := 0
	if _hint_clock > 150: stage = 3
	elif _hint_clock > 90: stage = 2
	elif _hint_clock > 45: stage = 1
	if stage != hint_stage:
		hint_stage = stage
		objective_changed.emit()

func poke_hint_clock() -> void:
	## any meaningful player action toward the objective resets hints
	_hint_clock = min(_hint_clock, 20.0)

func hint_text() -> String:
	var cur := current()
	if cur == "" or hint_stage == 0 or not Settings.get_v("hints"):
		return ""
	var keys: Array = defs[cur].get("hint_keys", [])
	if keys.is_empty():
		return ""
	return tr(keys[min(hint_stage, keys.size()) - 1])

func highlight_target() -> String:
	## 150 s: name of a world node that may receive a faint highlight
	var cur := current()
	if cur == "" or hint_stage < 3:
		return ""
	return defs[cur].get("hint_target", "")

func serialize() -> Dictionary:
	return {"chapter": chapter, "state": state.duplicate(true)}

func deserialize(d: Dictionary) -> void:
	load_chapter(d.get("chapter", ""))
	for id in d.get("state", {}):
		if state.has(id):
			state[id] = d["state"][id]
	objective_changed.emit()
