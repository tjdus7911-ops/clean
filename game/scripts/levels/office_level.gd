extends LevelBase
## PROLOGUE - first day at Saebyeok Environment (새벽환경). Short, practical tutorial:
## talk to the CEO, take the notebook and request, PPE + tool bag, and one hands-on drill per tool.

var kang: NPC
const KANG_SEAT := Vector3(1.8, 0.0, -6.74)
var bucket: Bucket
var practice_box: ContainmentBox
var _talked := false
var _dlg_busy := false
var _said := {}

func level_glb() -> String:
	return "res://assets/models/levels/office.glb"

func light_spec(n: String) -> Dictionary:
	if n == "desklamp":
		return {"color": Color(1.0, 0.85, 0.6), "energy": 0.9, "range": 2.5, "shadow": true}
	if n == "outside":
		return {"color": Color(0.6, 0.7, 0.9), "energy": 0.6, "range": 5.0, "shadow": false}
	if n == "base":
		return {"color": Color(0.85, 0.95, 1.0), "energy": 0.0, "range": 4.0, "shadow": false, "on": false}
	# fluorescent tubes: cold, slightly green
	return {"color": Color(0.88, 0.97, 0.95), "energy": 1.5, "range": 7.5, "shadow": true}

func setup_level() -> void:
	site_id = "prologue"
	env.ambient_light_energy = 0.12
	kang = NPC.new("res://assets/characters/kang_taesik.glb")
	kang.name = "Kang"
	add_child(kang)
	# the boss sits in his chair behind the CEO desk, facing the room
	kang.global_position = KANG_SEAT
	kang.rotation.y = 0.0
	kang.sit()
	var tp := InteractPoint.make(self, KANG_SEAT + Vector3(0, 0.95, 0.05), Vector3(0.7, 0.9, 0.6), "", _talk)
	tp.prompt_fn = func(): return tr("PROMPT_TALK_KANG") if not _dlg_busy else ""
	# notebook + request document on the staff desk
	var nb = load("res://assets/models/props/notebook.glb").instantiate()
	add_child(nb)
	nb.global_transform = markers["notebook"].global_transform
	nb.name = "DeskNotebook"
	var ip_nb := InteractPoint.make(self, markers["notebook"].global_position + Vector3.UP * 0.03, Vector3(0.22, 0.08, 0.26), "PROMPT_TAKE_NOTEBOOK", func(_p):
		nb.queue_free()
		Audio.play("paper_pick", null, -6.0)
		Game.set_flag("has_notebook")
		Quests.complete("P02")
		Dialogue.say("", "TIP_NOTEBOOK", 4.0))
	ip_nb.name = "IP_notebook"
	var doc := MeshInstance3D.new()
	var qm := BoxMesh.new(); qm.size = Vector3(0.21, 0.004, 0.297)
	var dm := StandardMaterial3D.new(); dm.albedo_texture = load("res://assets/textures/paper_a.png")
	qm.material = dm
	doc.mesh = qm
	add_child(doc)
	doc.global_transform = markers["request_doc"].global_transform
	doc.position.y += 0.002
	var ip_doc := InteractPoint.make(self, markers["request_doc"].global_position + Vector3.UP * 0.02, Vector3(0.24, 0.06, 0.3), "PROMPT_READ_REQUEST", func(_p):
		if not Game.flag("has_notebook"):
			Dialogue.say("", "MSG_NEED_NOTEBOOK", 2.5); return
		notebook.open("request")
		Quests.complete("P03"))
	ip_doc.name = "IP_request"
	# locker (PPE)
	var ip_lock := InteractPoint.make(self, markers["locker"].global_position, Vector3(1.0, 1.8, 0.5), "PROMPT_LOCKER", func(_p):
		if Game.flag("ppe_taken"): return
		Game.set_flag("ppe_taken")
		Audio.play("locker_open", markers["locker"].global_position, -4.0)
		await get_tree().create_timer(0.6).timeout
		Audio.play("cloth_rustle", null, -6.0)
		Quests.progress("P04"))
	ip_lock.name = "IP_locker"
	ip_lock.prompt_fn = func(): return "" if Game.flag("ppe_taken") else tr("PROMPT_LOCKER")
	# tool bag on the workbench
	var bag = load("res://assets/models/props/toolbag.glb").instantiate()
	add_child(bag)
	bag.name = "OfficeToolbag"
	bag.global_position = markers["toolbag_office"].global_position + Vector3(0.55, 0, -0.05)
	var ip_bag := InteractPoint.make(self, bag.global_position + Vector3.UP * 0.15, Vector3(0.62, 0.36, 0.4), "PROMPT_TAKE_TOOLBAG", func(_p):
		if Game.flag("bag_taken"): return
		Game.set_flag("bag_taken")
		Game.set_flag("bag_deployed")
		bag.visible = false
		give_all_tools()
		(player.tools["spray"] as SprayTool).unlocked = ["general", "A", "B", "C", "D"]
		Audio.play("bag_zip", null, -4.0)
		Quests.progress("P04")
		Dialogue.say("", "TIP_TOOLS", 5.0))
	ip_bag.name = "IP_toolbag"
	ip_bag.prompt_fn = func(): return "" if Game.flag("bag_taken") else tr("PROMPT_TAKE_TOOLBAG")
	# practice items
	bucket = Bucket.new()
	add_child(bucket)
	bucket.global_position = Vector3(markers["spawn"].global_position.x - 1.6, 0, markers["spawn"].global_position.z - 1.0)
	var jar := spawn_item("sample_jar", "res://assets/models/props/sample_jar.glb", "ITEM_SAMPLE_JAR", markers["sample_jar"], 0.6)
	jar.anomaly_strength = 1.6
	jar.temperature = 14.2
	practice_box = ContainmentBox.new()
	practice_box.practice = true
	practice_box.site_no = "000"
	add_child(practice_box)
	practice_box.global_position = markers["practice_box"].global_position
	practice_box.rotation.y = PI     # front (latches/label) faces into the equipment room
	practice_box.sealed_item.connect(func(_b, it): if it.item_id == "practice_mug": Quests.complete("P08"))
	spawn_item("practice_mug", "res://assets/models/props/practice_mug.glb", "ITEM_MUG", markers["practice_mug"], 0.3)
	# exit + basement door
	var exit_ip := InteractPoint.make(self, markers["exit"].global_position, Vector3(1.0, 2.0, 0.3), "", func(_p): _leave())
	exit_ip.name = "IP_exit"
	exit_ip.prompt_fn = func(): return tr("PROMPT_LEAVE_SITE") if Quests.is_active("P09") else tr("PROMPT_NOT_YET")
	if doors.has("exit"):
		doors["exit"].interact_enabled = false
	if doors.has("basement"):
		doors["basement"].locked = true
		doors["basement"].locked_key = "PROMPT_BASEMENT_LOCKED"
	for k in stains:
		stains[k].cleaned_changed.connect(_on_clean)
	for k in traces:
		traces[k].revealed.connect(_on_trace)
	Evidence.evidence_added.connect(_on_evidence)

func start_level(from_save: bool) -> void:
	Audio.ambience("amb_office", -8.0)
	Audio.loop("fluor", "fluorescent_hum", markers["L_off2"], -18.0, "Ambience")
	if not from_save and Game.chapter == "prologue":
		player.input_locked = true
		await Fade.show_title(tr("TITLE_GAME"), tr("PROLOGUE_CARD"), 2.2)
		player.input_locked = false
		Dialogue.say("", "MSG_PROLOGUE_START", 3.5)

func request_info() -> Dictionary:
	return {"no": "REQ1_NO", "address": "REQ1_ADDR", "client": "REQ1_CLIENT", "report": "REQ1_REPORT",
		"request": "REQ1_REQUEST", "pay": "REQ1_PAY", "caution": "REQ1_CAUTION"}

func _talk(_p) -> void:
	if _dlg_busy:
		return
	_dlg_busy = true
	kang.talk(true)
	player.input_locked = true
	player.look_at_point(kang.head_position())
	if not _talked:
		Dialogue.sequence("intro", [["SPK_KANG", "DLG_P_1"], ["SPK_KANG", "DLG_P_2"], ["SPK_KANG", "DLG_P_3"], ["SPK_KANG", "DLG_P_4"],
			["SPK_KANG", "DLG_P_5"], ["SPK_HYUNWOO", "DLG_P_6"], ["SPK_KANG", "DLG_P_7"], ["SPK_KANG", "DLG_P_8"]])
		await Dialogue.sequence_finished
		_talked = true
		Quests.complete("P01")
	else:
		var line := "DLG_P_REPEAT"
		if Quests.is_active("P09"): line = "DLG_P_GO"
		elif Quests.is_active("P05"): line = "DLG_P_PRACTICE_CLEAN"
		elif Quests.is_active("P08"): line = "DLG_P_PRACTICE_SEAL"
		Dialogue.say("SPK_KANG", line)
		await get_tree().create_timer(2.5).timeout
	kang.talk(false)
	player.input_locked = false
	_dlg_busy = false

func _on_clean(s: StainSurface) -> void:
	if s.name.begins_with("STAIN_coffee"):
		Quests.set_ratio("P05", min(1.0, s.cleaned_ratio() / 0.9))

func _on_trace(t: UVTrace) -> void:
	if t.trace_id == "practice":
		Audio.play("ui_check", null, -10.0)
		Quests.complete("P06")
		_kang_once("uvp", "DLG_P_UV_DONE")

func _on_evidence(e: Dictionary) -> void:
	if e["cat"] == "analyzer" and e["args"].size() > 0 and e["args"][0] == "ITEM_SAMPLE_JAR":
		Quests.complete("P07")

func _kang_once(key: String, line: String) -> void:
	if _said.has(key): return
	_said[key] = true
	Dialogue.say("SPK_KANG", line)

func _process(_d: float) -> void:
	if Quests.is_done("P04") and not _said.has("p05"):
		_kang_once("p05", "DLG_P_PRACTICE_CLEAN")
	if Quests.is_done("P05") and not _said.has("p06"):
		_kang_once("p06", "DLG_P_PRACTICE_UV")
	if Quests.is_done("P06") and not _said.has("p07"):
		_kang_once("p07", "DLG_P_PRACTICE_ANALYZER")
	if Quests.is_done("P07") and not _said.has("p08"):
		_kang_once("p08", "DLG_P_PRACTICE_SEAL")
	if Quests.is_done("P08") and not _said.has("p09"):
		_kang_once("p09", "DLG_P_GO")

func _leave() -> void:
	if not Quests.is_active("P09"):
		Dialogue.say("", "MSG_FINISH_PRACTICE", 2.5)
		return
	Quests.complete("P09")
	Achievements.unlock("ACH_FIRST_DAY")
	Audio.play("door_open", markers["exit"].global_position, -2.0)
	player.input_locked = true
	await Fade.fade_out(1.0)
	Game.goto_chapter("ch1")

func temperature_at(p: Vector3, _n: Vector3) -> Array:
	return [19.6 + sin(p.x * 3.0) * 0.2, "TGT_SURFACE"]

func ambient_temperature() -> float:
	return 19.6

func zone_name(_p: Vector3) -> String:
	return "TGT_OFFICE"

func evidence_supports(_kind: String, _id: String) -> Array:
	return []

func ambient_event(_lvl: int) -> void:
	pass

func serialize_extra() -> Dictionary:
	return {"talked": _talked, "box": practice_box.serialize()}

func deserialize_extra(d: Dictionary) -> void:
	_talked = d.get("talked", false)
	practice_box.deserialize(d.get("box", {}), items)
	if Game.flag("bag_taken"):
		var b := get_node_or_null("OfficeToolbag")
		if b: b.visible = false
		(player.tools["spray"] as SprayTool).unlocked = ["general", "A", "B", "C", "D"]
	if Game.flag("has_notebook"):
		var n := get_node_or_null("DeskNotebook")
		if n: n.queue_free()

# ------------------------------------------------------------------ objective marker
func _ip(n: String):
	var node := find_child(n, true, false)
	return node.global_position if node else null

func objective_target(id: String):
	match id:
		"P01": return kang.head_position() + Vector3.UP * 0.3
		"P02": return _ip("IP_notebook")
		"P03": return _ip("IP_request")
		"P04": return _ip("IP_locker") if not Game.flag("ppe_taken") else _ip("IP_toolbag")
		"P05":
			var s: StainSurface = stains["STAIN_coffee_practice"]
			return s.dirtiest_point() if s.cleaned_ratio() > 0.3 else s.center
		"P06": return traces["practice"].center
		"P07": return items["sample_jar"].global_position + Vector3.UP * 0.1
		"P08":
			if practice_box.item == null and player.held != items["practice_mug"]:
				return items["practice_mug"].global_position + Vector3.UP * 0.1
			return practice_box.global_position + Vector3.UP * 0.3
		"P09": return _ip("IP_exit")
	return null
