extends Node
## Checkpoint saves (user://save/slot.json). Restores chapter, quests, flags, evidence, photos,
## sealed objects, level state (stain masks, item positions, doors) and player transform.

const PATH := "user://save/slot.json"
var pending: Dictionary = {}     # loaded data waiting for the level to apply
var last_checkpoint := ""
signal saved(checkpoint: String)

func has_save() -> bool:
	return FileAccess.file_exists(PATH)

func checkpoint(id: String) -> void:
	if Game.level == null:
		return
	if Horror.running != "":
		# never save in the middle of a scripted scare; retry when it ends
		await Horror.event_finished
	last_checkpoint = id
	var d := {
		"version": 1,
		"checkpoint": id,
		"chapter": Game.chapter,
		"flags": Game.flags.duplicate(true),
		"records": Game.hidden_records.duplicate(true),
		"playtime": Game.playtime_minutes(),
		"quests": Quests.serialize(),
		"evidence": Evidence.serialize(),
		"anomaly": Anomaly.serialize(),
		"diagnosis": Diagnosis.serialize(),
		"containment": Containment.serialize(),
		"horror": Horror.serialize(),
		"level": Game.level.serialize_state() if Game.level.has_method("serialize_state") else {},
	}
	DirAccess.make_dir_recursive_absolute("user://save")
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(d, "", false))
	f.close()
	saved.emit(id)

func load_game() -> bool:
	if not has_save():
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if typeof(d) != TYPE_DICTIONARY:
		return false
	Game.flags = d.get("flags", {})
	Game.hidden_records = d.get("records", {})
	Game.start_time_msec = Time.get_ticks_msec() - int(float(d.get("playtime", 0)) * 60000.0)
	Quests.deserialize(d.get("quests", {}))
	Evidence.deserialize(d.get("evidence", {}))
	Anomaly.deserialize(d.get("anomaly", {}))
	Diagnosis.deserialize(d.get("diagnosis", {}))
	Containment.deserialize(d.get("containment", []))
	Horror.deserialize(d.get("horror", {}))
	pending = d.get("level", {})
	Game.goto_chapter(d.get("chapter", "prologue"), true)
	return true

func take_pending() -> Dictionary:
	var p := pending
	pending = {}
	return p

func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(PATH)
