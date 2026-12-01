extends Node
## Evidence log (notebook page 3). Every entry is produced by the player's own tool use.
## Category ids are used by the diagnosis page to require independent evidence.

signal evidence_added(entry: Dictionary)
signal photo_added(index: int)

const CATEGORIES := ["regrowth", "observation", "uv", "temperature", "analyzer", "photo", "recording", "block_test", "movement", "document"]

var entries: Array = []     # [{id, cat, text_key, args, value, site, time, supports:[...]}]
var photos: Array = []      # [{image, texture, zones:[], tags:[], site, time, label}]
var recordings: Array = []  # [{id, sound, location_key, time, site}]

func reset() -> void:
	entries.clear(); photos.clear(); recordings.clear()

func add(id: String, cat: String, text_key: String, args := [], supports := [], value = null) -> Dictionary:
	## Re-measuring the same thing updates the existing entry.
	for e in entries:
		if e["id"] == id:
			e["args"] = args; e["value"] = value; e["time"] = _clock()
			e["supports"] = supports
			evidence_added.emit(e)
			return e
	var e := {"id": id, "cat": cat, "text_key": text_key, "args": args, "value": value,
		"site": Quests.chapter, "time": _clock(), "supports": supports}
	entries.append(e)
	Audio.play("pen_scribble", null, -10.0)
	evidence_added.emit(e)
	return e

func has(id: String) -> bool:
	for e in entries:
		if e["id"] == id:
			return true
	return false

func get_entry(id: String) -> Dictionary:
	for e in entries:
		if e["id"] == id:
			return e
	return {}

func for_site(site: String) -> Array:
	return entries.filter(func(e): return e["site"] == site)

func text(e: Dictionary) -> String:
	var t := tr(e["text_key"])
	var args: Array = e.get("args", [])
	var targs := []
	for a in args:
		targs.append(tr(a) if a is String else a)
	if targs.size() > 0:
		t = t % targs
	return t

func add_photo(img: Image, zones: Array, tags: Array) -> int:
	var tex := ImageTexture.create_from_image(img)
	photos.append({"image": img, "texture": tex, "zones": zones, "tags": tags, "site": Quests.chapter, "time": _clock()})
	photo_added.emit(photos.size() - 1)
	return photos.size() - 1

func photos_with_zone(zone: String, tag := "") -> int:
	var n := 0
	for p in photos:
		if p["site"] == Quests.chapter and zone in p["zones"] and (tag == "" or tag in p["tags"]):
			n += 1
	return n

func add_recording(id: String, sound: String, loc_key: String, supports := []) -> void:
	recordings.append({"id": id, "sound": sound, "location_key": loc_key, "time": _clock(), "site": Quests.chapter})
	if sound != "rec_roomtone":
		add("rec_" + id, "recording", "EV_RECORDING_ANOMALY", [loc_key], supports)
	else:
		add("rec_" + id, "recording", "EV_RECORDING_NORMAL", [loc_key], [])

func _clock() -> String:
	# in-game clock: starts 21:40, 1 real minute = 2 game minutes
	var m := int(Game.playtime_minutes() * 2.0) + 21 * 60 + 40
	return "%02d:%02d" % [(m / 60) % 24, m % 60]

func serialize() -> Dictionary:
	var ph := []
	var dir := "user://save/photos/"
	DirAccess.make_dir_recursive_absolute(dir)
	for i in photos.size():
		var p: Dictionary = photos[i]
		var path := dir + "p%03d.png" % i
		(p["image"] as Image).save_png(path)
		ph.append({"path": path, "zones": p["zones"], "tags": p["tags"], "site": p["site"], "time": p["time"]})
	return {"entries": entries.duplicate(true), "photos": ph, "recordings": recordings.duplicate(true)}

func deserialize(d: Dictionary) -> void:
	entries = d.get("entries", [])
	recordings = d.get("recordings", [])
	photos.clear()
	for p in d.get("photos", []):
		var img := Image.load_from_file(p["path"])
		if img:
			photos.append({"image": img, "texture": ImageTexture.create_from_image(img), "zones": p["zones"], "tags": p["tags"], "site": p["site"], "time": p["time"]})
