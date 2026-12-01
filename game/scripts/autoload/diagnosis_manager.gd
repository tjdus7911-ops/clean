extends Node
## Field judgement (notebook page 5). The player picks type, cause object, treatment and the
## evidence that supports it. The game never tells whether the judgement is correct; consequences
## come from the physical treatment the player then performs.

signal submitted(site: String, record: Dictionary)

var records := {}     # site -> {type, cause, treatment, evidence:[ids], revisions:int}

func reset() -> void:
	records.clear()

func validate(sel: Dictionary) -> String:
	## returns "" when the record can be filed, else a translation key with the reason
	if sel.get("type", "") == "":
		return "DX_ERR_TYPE"
	if sel.get("cause", "") == "":
		return "DX_ERR_CAUSE"
	if sel.get("treatment", "") == "":
		return "DX_ERR_TREATMENT"
	var ev: Array = sel.get("evidence", [])
	var cats := {}
	for id in ev:
		var e := Evidence.get_entry(id)
		if not e.is_empty():
			cats[e["cat"]] = true
	if cats.size() < 2:
		return "DX_ERR_EVIDENCE"
	return ""

func submit(site: String, sel: Dictionary) -> String:
	var err := validate(sel)
	if err != "":
		return err
	var prev: Dictionary = records.get(site, {})
	var rec := sel.duplicate(true)
	rec["revisions"] = int(prev.get("revisions", -1)) + 1
	records[site] = rec
	if rec["revisions"] > 0:
		Game.set_flag("diagnosis_revised")
	Audio.play("pen_scribble", null, -6.0)
	submitted.emit(site, rec)
	return ""

func get_record(site: String) -> Dictionary:
	return records.get(site, {})

func supporting_count(site: String, cause: String) -> int:
	## how many independent evidence categories in the record actually point at `cause`
	var rec: Dictionary = records.get(site, {})
	var cats := {}
	for id in rec.get("evidence", []):
		var e := Evidence.get_entry(id)
		if not e.is_empty() and ("item:" + cause) in e.get("supports", []):
			cats[e["cat"]] = true
	return cats.size()

func serialize() -> Dictionary:
	return records.duplicate(true)

func deserialize(d: Dictionary) -> void:
	records = d
