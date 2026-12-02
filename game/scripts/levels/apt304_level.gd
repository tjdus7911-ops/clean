extends LevelBase
## CHAPTER 01 - "Nobody lives in 304". TYPE A (residual) anomaly; the medium is the old vanity mirror.
## Investigate with multiple tools, file a judgement, treat (remover A), seal, residual-check, report.
## Wrong treatment/seal is recoverable: re-open the box, re-treat, re-seal.

const SITE := "ch1"
var bucket: Bucket
var box: ContainmentBox
var toolbag: Holdable
var mirror: Holdable
var cassette: Holdable
var doll: Holdable
var cloth: Holdable
var entity: NPC
var tape: MeshInstance3D

# anomaly state
var wall_anomaly_active := true   # handprints keep coming back until the medium is contained
var mirror_treatment := ""        # remover sprayed on the mirror ("A" correct)
var wrong_treatments := {}        # item_id -> liquid
var regrow_count := 0
var _away_clock := 0.0
var _regrow_pending := false
var _footsteps_left := 0
var _footstep_buffer := 0.0
var _h104_done := false
var _residual := {"wall": -1.0, "master": -1.0, "ward": -1.0}
var _report_submitted := false
var _cloth_clock := 0.0
var _cloth_logged := false
var _cassette_clock := 0.0
var _wardrobe_seen := false
var _ceiling_prints: StainSurface
var _before_zones := {}
var _after_zones := {}
var _memo := ""

func level_glb() -> String:
	return "res://assets/models/levels/apt304.glb"

func light_spec(n: String) -> Dictionary:
	match n:
		"living", "master":
			return {"color": Color(1.0, 0.93, 0.82), "energy": 1.25, "range": 5.5, "shadow": true}
		"hall", "kitchen", "small", "bath":
			return {"color": Color(1.0, 0.92, 0.8), "energy": 0.9, "range": 4.0, "shadow": true}
		"corr0", "corr1":
			return {"color": Color(0.85, 0.95, 1.0), "energy": 1.0, "range": 5.0, "shadow": true}
		"veranda":
			return {"color": Color(0.55, 0.65, 0.85), "energy": 0.25, "range": 6.0, "shadow": false}
	return {"color": Color(1, 0.9, 0.8), "energy": 1.0, "range": 4.0}

# ------------------------------------------------------------------ setup
func setup_level() -> void:
	site_id = SITE
	ambient_c = 18.5
	env.ambient_light_energy = 0.05
	# start with only corridor + hall lights; the tenant left the rest switched off
	for k in ["living", "master", "small", "kitchen", "bath"]:
		set_light_on(k, false)
	_make_switches()
	# candidates in the wardrobe
	mirror = spawn_item("old_mirror", "res://assets/models/props/old_mirror.glb", "ITEM_MIRROR", markers["item_mirror"], 2.2, 180.0)
	mirror.temperature = 9.4
	mirror.anomaly_strength = 3.6
	mirror.candidate = true
	cassette = spawn_item("cassette", "res://assets/models/props/cassette_recorder.glb", "ITEM_CASSETTE", markers["item_recorder"], 1.4, 180.0)
	cassette.temperature = 17.9
	cassette.anomaly_strength = 0.9
	cassette.candidate = true
	doll = spawn_item("doll", "res://assets/models/props/old_doll.glb", "ITEM_DOLL", markers["item_doll"], 0.3, 180.0)
	doll.temperature = 12.6
	doll.anomaly_strength = 0.55
	doll.candidate = true
	for it in [mirror, cassette, doll]:
		it.sprayed.connect(_on_item_sprayed_signal)
	# UV residue on the back of the mirror (only under UV)
	var mt := UVTrace.new()
	mt.trace_id = "mirror_back"
	mirror.add_child(mt)
	var pts := PackedVector3Array([Vector3(-0.12, 0.12, -0.01), Vector3(0.12, 0.12, -0.01), Vector3(0.12, 0.5, -0.01), Vector3(-0.12, 0.5, -0.01)])
	mt.setup(pts, Vector3(0, 0, -1), "res://assets/textures/stain_hand_long_a.png")
	mt.position = Vector3(0, 0, 0)
	traces["mirror_back"] = mt
	# the tool bag is carried in from the corridor
	toolbag = spawn_item("toolbag", "res://assets/models/props/toolbag.glb", "ITEM_TOOLBAG", markers["spawn"], 6.0)
	toolbag.global_position = markers["spawn"].global_position + Vector3(0.7, 0.01, 0.2)
	toolbag.set_meta("hold_basis", Basis())
	# designated drop area (tape square on the floor)
	tape = MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(0.8, 0.6)
	var tm := StandardMaterial3D.new(); tm.albedo_color = Color(0.9, 0.75, 0.1, 0.0)
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.albedo_texture = _tape_texture()
	tm.uv1_scale = Vector3(1, 1, 1)
	pm.material = tm
	tape.mesh = pm
	add_child(tape)
	tape.global_position = markers["toolbag"].global_position + Vector3.UP * 0.004
	# stains behaviour
	for k in stains:
		var s: StainSurface = stains[k]
		s.cleaned_changed.connect(_on_clean)
		if s is WallpaperPanel:
			s.peeled.connect(_on_panel_peeled)
		if s is BehindPanel:
			s.visible = false
			s.locked = true
	stains["STAIN_hand_wall"].anomalous = false
	for k in traces:
		traces[k].revealed.connect(_on_trace)
	if doors.has("ward_L"):
		doors["ward_L"].opened.connect(_on_wardrobe_opened)
		doors["ward_R"].opened.connect(_on_wardrobe_opened)
	if doors.has("front"):
		doors["front"].open_angle = 95.0
	Evidence.evidence_added.connect(_on_evidence)
	Horror.event_requested.connect(_on_horror_request)
	# hidden company record (true-ending material) in the small room desk
	var ip := InteractPoint.make(self, Vector3(4.56, 0.6, -5.6), Vector3(0.7, 0.2, 1.1), "", _read_hidden_note)
	ip.name = "IP_hidden_note"
	ip.prompt_fn = func(): return "" if Game.hidden_records.has("ch1") else tr("PROMPT_DESK_DRAWER")
	# PPE at the entrance
	var ppe := InteractPoint.make(self, markers["ppe"].global_position + Vector3.UP * 0.9, Vector3(0.9, 1.6, 0.7), "", func(_p):
		if Game.flag("ch1_ppe") or not Quests.is_active("C1-02"): return
		Game.set_flag("ch1_ppe")
		Audio.play("gloves_snap", null, -4.0)
		await get_tree().create_timer(0.5).timeout
		Audio.play("mask_on", null, -6.0)
		Quests.complete("C1-02"))
	ppe.name = "IP_ppe"
	ppe.prompt_fn = func(): return tr("PROMPT_WEAR_PPE") if Quests.is_active("C1-02") else ""
	# breaker box
	var br := InteractPoint.make(self, markers["breaker"].global_position, Vector3(0.12, 0.45, 0.45), "", func(_p): _breaker())
	br.name = "IP_breaker"
	br.prompt_fn = func(): return tr("PROMPT_BREAKER") if not power_on else ""

func _tape_texture() -> Texture2D:
	var img := Image.create(160, 120, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in 120:
		for x in 160:
			if x < 8 or x > 151 or y < 8 or y > 111:
				img.set_pixel(x, y, Color(0.92, 0.75, 0.12, 0.95))
	return ImageTexture.create_from_image(img)

func _make_switches() -> void:
	## wall switches next to each room door (real light control, used during the blackout too)
	# on wall faces next to the doors (x = +-1.44 / 1.94 / 2.06 are the plaster faces)
	var sw := {"living": Vector3(1.925, 1.25, -2.9), "master": Vector3(-1.425, 1.25, -3.33), "small": Vector3(1.925, 1.25, -4.85),
		"kitchen": Vector3(2.075, 1.25, -0.85), "bath": Vector3(-1.425, 1.25, -1.25)}
	for k in sw:
		var plate := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = Vector3(0.02, 0.12, 0.08)
		var m := StandardMaterial3D.new(); m.albedo_color = Color(0.9, 0.89, 0.85)
		bm.material = m
		plate.mesh = bm
		add_child(plate)
		plate.global_position = sw[k]
		var ip := InteractPoint.make(self, sw[k], Vector3(0.15, 0.2, 0.15), "", func(_p): _toggle_light(k))
		ip.name = "IP_switch_" + k
		ip.prompt_fn = func(): return tr("PROMPT_SWITCH") % tr("ROOM_" + k.to_upper())

func _toggle_light(k: String) -> void:
	for e in lights:
		if e["name"] == k:
			set_light_on(k, not e["on"])
			Audio.play("light_switch", player.global_position, -6.0)
			if not power_on:
				Dialogue.say("", "MSG_NO_POWER", 2.0)
			return

func start_level(from_save: bool) -> void:
	Audio.ambience("amb_apartment", -9.0)
	Audio.loop("fridge", "fridge_hum", Vector3(2.5, 1.0, -3.8), -16.0, "Ambience")
	if from_save:
		return
	give_all_tools()
	(player.tools["spray"] as SprayTool).unlocked = ["general", "A", "B", "C", "D"]
	Game.set_flag("bag_deployed", false)
	player.input_locked = true
	Fade.set_black(true)
	await Fade.show_title(tr("CH1_TITLE"), tr("CH1_SUB"), 2.4)
	await Fade.fade_in(1.2)
	player.input_locked = false
	Dialogue.say("SPK_KANG_PHONE", "DLG_C1_PHONE_1", -1.0, "phone_beep")
	Dialogue.say("SPK_KANG_PHONE", "DLG_C1_PHONE_2")

# ------------------------------------------------------------------ notebook API
func request_info() -> Dictionary:
	return {"no": "REQ1_NO", "address": "REQ1_ADDR", "client": "REQ1_CLIENT", "report": "REQ1_REPORT",
		"request": "REQ1_REQUEST", "pay": "REQ1_PAY", "caution": "REQ1_CAUTION"}

func candidate_items() -> Array:
	var r := []
	for it in [mirror, cassette, doll]:
		if it.inspected.size() > 0 or _wardrobe_seen:
			r.append([it.item_id, it.name_key])
	return r

func label_options() -> Array:
	return ["ITEM_MIRROR", "ITEM_CASSETTE", "ITEM_DOLL", "ITEM_MUG"].filter(func(k): return k != "ITEM_MUG")

func work_memo() -> String:
	return _memo

func personal_notes() -> Array:
	return []

func on_judgement_filed(rec: Dictionary) -> void:
	Quests.complete("C1-12")
	if rec["revisions"] > 0 and Containment.sealed_at(SITE).size() == 0:
		pass

# ------------------------------------------------------------------ main loop: quest conditions
func _process(delta: float) -> void:
	if player == null:
		return
	var pp := player.global_position
	# C1-01: entered the apartment
	if Quests.is_active("C1-01") and pp.z < -0.35 and abs(pp.x) < 5.0:
		Quests.complete("C1-01")
		Dialogue.say("", "MSG_LIGHTS", 4.5)
	# C1-03: bag set down inside the taped area
	if Quests.is_active("C1-03") and player.held != toolbag and not toolbag.freeze:
		if toolbag.global_position.distance_to(markers["toolbag"].global_position) < 0.55 and toolbag.linear_velocity.length() < 0.05:
			_deploy_bag()
	(tape.mesh.material as StandardMaterial3D).albedo_color.a = 1.0 if not Game.flag("bag_deployed") else 0.6
	# floor cleaning progress (95%)
	var g := _avg_clean(["STAIN_grime_living", "STAIN_grime_hall", "STAIN_grime_master"])
	Quests.set_ratio("C1-05", min(1.0, g / 0.95))
	var w := _avg_clean(["STAIN_hand_wall", "WP_1", "WP_2"])
	if Quests.is_active("C1-06") and w >= 0.9:
		Quests.complete("C1-06")
	_update_regrowth(delta)
	_update_cloth_test(delta)
	_update_cassette(delta)
	# candidate inspection: each item measured/inspected with at least two methods
	var n := 0
	for it in [mirror, cassette, doll]:
		if it.inspected.size() >= 2: n += 1
	Quests.set_progress("C1-11", n)
	# final cleaning: everything visible
	if Quests.is_active("C1-16"):
		var keys := ["STAIN_grime_living", "STAIN_grime_hall", "STAIN_grime_master", "STAIN_hand_wall", "BEHIND_1", "BEHIND_2"]
		var all := _avg_clean(keys)
		if _ceiling_prints: all = (all * keys.size() + _ceiling_prints.cleaned_ratio()) / (keys.size() + 1)
		Quests.set_ratio("C1-16", min(1.0, all / 0.85))
	if Quests.is_active("C1-13P") and power_on and (mirror_treatment != "A" or Game.flag("h104_finished")):
		Quests.complete("C1-13P")
	for i in ["1", "2"]:
		if stains["WP_" + i].peel > 0.0 and not stains["BEHIND_" + i].visible:
			stains["BEHIND_" + i].visible = true
	# behind-wallpaper prints press harder when instability is high
	for k in ["BEHIND_1", "BEHIND_2"]:
		var b: BehindPanel = stains[k]
		if wall_anomaly_active:
			b.set_press(0.6 + Anomaly.instability / 60.0)

func _avg_clean(keys: Array) -> float:
	var t := 0.0
	for k in keys:
		var s: StainSurface = stains[k]
		if s is WallpaperPanel and s.removed:
			t += 1.0
		else:
			t += s.cleaned_ratio()
	return t / keys.size()

func _deploy_bag() -> void:
	toolbag.freeze = true
	toolbag.pickable = false
	Game.set_flag("bag_deployed")
	Audio.play("bag_zip", toolbag.global_position, -4.0)
	bucket = Bucket.new()
	add_child(bucket)
	bucket.global_position = markers["bucket"].global_position
	box = ContainmentBox.new()
	box.site_no = "001"
	add_child(box)
	box.global_position = markers["container"].global_position
	box.rotation.y = PI
	box.sealed_item.connect(_on_sealed)
	box.unsealed_item.connect(_on_unsealed)
	cloth = spawn_item("cover_cloth", "res://assets/models/props/cover_cloth.glb", "ITEM_CLOTH", markers["toolbag"], 0.2)
	cloth.global_position = toolbag.global_position + Vector3(0.0, 0.3, 0.0)
	Quests.complete("C1-03")
	Dialogue.say("", "TIP_TOOLS_READY", 4.0)

# ------------------------------------------------------------------ cleaning / regrowth (H1-01)
func _on_clean(s: StainSurface) -> void:
	if Quests.is_active("C1-04") and s.cleaned_ratio() > 0.05 and s.name.begins_with("STAIN_grime"):
		pass

func on_surface_scrubbed(s: StainSurface, _p: Vector3) -> void:
	if s is BehindPanel and wall_anomaly_active:
		# wiping the prints behind the paper: they come back while you watch
		if s.cleaned_ratio() > 0.35:
			s.regrow(0.5)
			Audio.play("wet_slap", s.center, -4.0)
			Anomaly.add(2.0)
			if not Evidence.has("obs_behind_regrow"):
				Evidence.add("obs_behind_regrow", "regrowth", "EV_BEHIND_REGROW", [], ["type:A"])

func _wall_watched() -> bool:
	var s: StainSurface = stains["STAIN_hand_wall"]
	var to := s.center - player.cam.global_position
	return to.length() < 6.0 and to.normalized().dot(-player.cam.global_basis.z) > 0.55

func _update_regrowth(delta: float) -> void:
	if not wall_anomaly_active:
		return
	var watched := _wall_watched()
	# first recurrence: after the wall was cleaned and the player worked elsewhere
	if Quests.is_done("C1-06") and not Quests.is_done("C1-07"):
		if not _regrow_pending:
			_away_clock = _away_clock + delta if not watched and player.global_position.distance_to(stains["STAIN_hand_wall"].center) > 2.5 else 0.0
			if _away_clock > (3.0 if Game.autotest else 9.0) and not _cloth_blocks():
				_do_regrow()
		elif watched and player.global_position.distance_to(stains["STAIN_hand_wall"].center) < 4.5:
			Quests.complete("C1-07")
			_regrow_pending = false
			Audio.play("sting_soft", null, -10.0)
	elif Quests.is_done("C1-07") and wall_anomaly_active:
		# later recurrences (once per ~25 s when unobserved) unless the medium is blocked
		var s: StainSurface = stains["STAIN_hand_wall"]
		if s.cleaned_ratio() > 0.5 and not watched:
			_away_clock += delta
			if _away_clock > 25.0:
				_away_clock = 0.0
				if not _cloth_blocks():
					_do_regrow()
				else:
					_note_cloth_block()

func _cloth_blocks() -> bool:
	return mirror.covered or mirror.sealed and mirror_treatment == "A"

func _do_regrow() -> void:
	regrow_count += 1
	_regrow_pending = true
	_away_clock = 0.0
	for k in ["STAIN_hand_wall", "WP_1", "WP_2"]:
		var s: StainSurface = stains[k]
		if s is WallpaperPanel and s.removed: continue
		s.restore_all(0.85)
	Audio.play("wet_slap", stains["STAIN_hand_wall"].center, -6.0)
	Audio.play("wall_scratch", stains["STAIN_hand_wall"].center, -10.0)
	Anomaly.add(6.0)
	Evidence.add("regrowth_wall", "regrowth", "EV_REGROWTH", [str(regrow_count)], ["type:A"], regrow_count)
	_memo = "MEMO_REGROWTH"
	if regrow_count >= 2:
		_memo = "MEMO_STOP_CLEANING"

func _update_cloth_test(delta: float) -> void:
	if not mirror.covered or _cloth_logged or not Quests.is_done("C1-07"):
		_cloth_clock = 0.0
		return
	_cloth_clock += delta
	# with the mirror covered for a while the wall stays clean and the field drops -> evidence
	if _cloth_clock > 20.0 and stains["STAIN_hand_wall"].cleaned_ratio() > 0.5:
		_note_cloth_block()

func _note_cloth_block() -> void:
	if _cloth_logged: return
	_cloth_logged = true
	Evidence.add("block_mirror", "block_test", "EV_BLOCK_TEST", ["ITEM_MIRROR"], ["item:mirror", "type:A"])

func on_item_covered(it: Holdable, on: bool) -> void:
	if it == mirror and on:
		Quests.poke_hint_clock()
		Anomaly.add(-4.0)

# ------------------------------------------------------------------ wallpaper (H1-02)
func _on_panel_peeled(p: WallpaperPanel) -> void:
	p.visible = false
	var scrap = load("res://assets/models/props/wallpaper_scrap.glb").instantiate()
	add_child(scrap)
	scrap.global_position = Vector3(p.center.x + p.normal.x * 0.45, 0.0, p.center.z + p.normal.z * 0.45)
	scrap.rotation.y = randf() * TAU
	var n := 0
	for k in ["WP_1", "WP_2"]:
		if stains[k].removed: n += 1
	Quests.set_progress("C1-08", n)
	if n == 1:
		Horror.request("H1-02")
		Evidence.add("obs_behind", "observation", "EV_BEHIND_WALLPAPER", [], ["type:A"])
		Game.set_flag("manual_A_hint")

# ------------------------------------------------------------------ UV (H1-03)
func _on_trace(t: UVTrace) -> void:
	match t.trace_id:
		"1", "2", "3":
			Evidence.add("uv_" + t.trace_id, "uv", "EV_UV_TRACE", ["DIR_" + t.trace_id], ["type:A"])
			var n := 0
			for k in ["1", "2", "3"]:
				if traces[k].is_revealed: n += 1
			Quests.set_progress("C1-09", n)
			if n == 1 and not Horror.fired.has("H1-03"):
				Horror.request("H1-03")
		"4":
			Evidence.add("uv_4", "uv", "EV_UV_WARDROBE", [], [])
		"mirror_back":
			Evidence.add("uv_mirror", "uv", "EV_UV_MIRROR", [], ["item:mirror"])
			mirror.inspected["uv"] = true

func on_player_step(_pos: Vector3) -> void:
	if _footsteps_left > 0:
		_footstep_buffer += 1.0
		await get_tree().create_timer(0.32).timeout
		var behind := player.global_position + player.global_basis.z * 2.6
		Audio.play("step_jangpan", behind, -8.0, 0.04)
		_footsteps_left -= 1
		if _footsteps_left == 0:
			Horror.end("H1-03", 20.0)

# ------------------------------------------------------------------ wardrobe / candidates
func _on_wardrobe_opened(_d) -> void:
	if not _wardrobe_seen:
		_wardrobe_seen = true
		Quests.complete("C1-10")
		Audio.play("wardrobe_dust", markers["ward_inside"].global_position, -8.0)

func _update_cassette(delta: float) -> void:
	# red herring: the old cassette recorder clicks and hisses on its own when the player is near
	if not _wardrobe_seen or cassette.sealed:
		return
	_cassette_clock += delta
	if _cassette_clock > 40.0 and player.global_position.distance_to(cassette.global_position) < 3.0 and not Horror.is_calm():
		_cassette_clock = 0.0
		Audio.play("cassette_click", cassette.global_position, -4.0)
		Audio.play("tape_hiss", cassette.global_position, -8.0)
		Evidence.add("mov_cassette", "movement", "EV_CASSETTE_SELF", [], ["item:cassette", "type:D"])

func evidence_supports(kind: String, id: String) -> Array:
	match kind:
		"temp":
			if id == "old_mirror": return ["item:mirror"]
			if id == "doll": return ["item:doll"]       # cold too: stored against the outer wall
		"analyzer":
			if id == "old_mirror": return ["item:mirror"]
	return []

func temperature_at(p: Vector3, _n: Vector3) -> Array:
	var t := ambient_c + sin(p.x * 2.1 + p.z) * 0.25
	var name_ := "TGT_SURFACE"
	var wall: StainSurface = stains["STAIN_hand_wall"]
	if wall_anomaly_active and abs((p - wall.center).dot(wall.normal)) < 0.08 and p.distance_to(wall.center) < 2.2:
		t = 16.4 + randf() * 0.2
		name_ = "TGT_HAND_WALL"
	var dm := p.distance_to(mirror.global_position)
	if dm < 0.8 and not mirror.sealed:
		t = lerp(t, 13.0, 1.0 - dm / 0.8)
	return [t, name_]

func ambient_temperature() -> float:
	return ambient_c

func zone_name(p: Vector3) -> String:
	var b := Vector3(p.x, 0, p.z)
	if b.x < -1.5 and b.z < -3.2: return "TGT_MASTER"
	if b.x > -1.5 and b.x < 2.0 and b.z < -3.2: return "TGT_LIVING"
	if b.z > 0: return "TGT_CORRIDOR"
	return "TGT_AREA"

func anomaly_field(p: Vector3) -> float:
	var v := 0.0
	if wall_anomaly_active:
		var w: StainSurface = stains["STAIN_hand_wall"]
		var d := p.distance_to(Vector3(w.center.x, p.y, -5.8))
		v += 0.9 / (1.0 + d * d * 1.5)
		if _ceiling_prints and _ceiling_prints.visible:
			v += 0.6 / (1.0 + pow(p.distance_to(_ceiling_prints.center), 2.0))
	return v

func recording_result(pos: Vector3, _dur: float) -> Dictionary:
	if mirror.global_position.distance_to(pos) < 1.6 and not (mirror.sealed and mirror_treatment == "A"):
		mirror.inspected["recorder"] = true
		return {"sound": "rec_glass_knock", "loc_key": "LOC_NEAR_MIRROR", "supports": ["item:mirror"]}
	if wall_anomaly_active and pos.distance_to(stains["STAIN_hand_wall"].center) < 2.0:
		return {"sound": "rec_wall_scratch", "loc_key": "LOC_HAND_WALL", "supports": ["type:A"]}
	if cassette.global_position.distance_to(pos) < 1.2:
		cassette.inspected["recorder"] = true
		return {"sound": "tape_hiss", "loc_key": "LOC_NEAR_CASSETTE", "supports": []}
	return {"sound": "rec_roomtone", "loc_key": zone_name(pos), "supports": []}

func photo_zone_defs() -> Dictionary:
	return {"wall": {"marker": "pz_wall", "max_dist": 5.0}, "master": {"marker": "pz_master", "max_dist": 4.5},
		"floor": {"marker": "pz_floor", "max_dist": 5.5, "min_dist": 1.0}}

func on_photo_taken(_idx: int, tags: Dictionary) -> void:
	var zones: Array = tags["zones"]
	if Quests.is_active("C1-04"):
		for z in zones: _before_zones[z] = true
		Quests.set_progress("C1-04", _before_zones.size())
	if Quests.is_active("C1-17"):
		for z in zones: _after_zones[z] = true
		Quests.set_progress("C1-17", _after_zones.size())
	if "entity" in tags["tags"]:
		Evidence.add("photo_entity", "photo", "EV_PHOTO_ENTITY", [], ["type:A"])

func extra_photo_tags(cam: Camera3D) -> Array:
	var t := []
	if entity and entity.visible and not cam.is_position_behind(entity.global_position):
		t.append("entity")
	return t

func on_temperature_recorded(_node: Node, _name: String, _v: float) -> void:
	pass

func on_analyzer_recorded(pos: Vector3, value: float, _node: Node, _tname: String) -> void:
	if not Quests.is_active("C1-15"):
		return
	for k in ["wall", "master", "ward"]:
		var m: Node3D = markers["rc_" + k]
		if Vector2(pos.x, pos.z).distance_to(Vector2(m.global_position.x, m.global_position.z)) < 1.0:
			_residual[k] = value
	var done := 0
	var fail := false
	for k in _residual:
		if _residual[k] >= 0.0:
			done += 1
			if _residual[k] > 0.6: fail = true
	if fail:
		_memo = "MEMO_RESIDUAL_FAIL"
		Anomaly.add(5.0)
	Quests.set_progress("C1-15", done if not fail else min(done, 2))
	if done == 3 and fail:
		Dialogue.say("", "MSG_RESIDUAL_FAIL", 4.0)
		for k in _residual: _residual[k] = -1.0
		Quests.set_progress("C1-15", 0)

# ------------------------------------------------------------------ treatment (C1-13) and H1-04
func _on_item_sprayed_signal(_it: Holdable, _liquid: String) -> void:
	pass

func on_item_sprayed(it: Holdable, liquid: String) -> void:
	if liquid == "general" or it.sealed:
		return
	if not Quests.is_done("C1-12"):
		Dialogue.say("", "MSG_JUDGE_FIRST", 3.0)
		return
	if it == mirror:
		if mirror_treatment == "A":
			return
		mirror_treatment = liquid
		if liquid == "A":
			Quests.complete("C1-13")
			Horror.request("H1-04")
		else:
			Quests.complete("C1-13")
			_wrong_reaction(it, liquid)
	elif it.candidate:
		if wrong_treatments.get(it.item_id, "") == liquid:
			return
		wrong_treatments[it.item_id] = liquid
		Quests.complete("C1-13")
		_wrong_reaction(it, liquid)

func _wrong_reaction(it: Holdable, liquid: String) -> void:
	## wrong remover / wrong object: the site gets more unstable (not a game over)
	Anomaly.add(18.0)
	flicker(1.4)
	Audio.play("wet_slap", stains["STAIN_hand_wall"].center, -2.0)
	for k in ["STAIN_hand_wall", "BEHIND_1", "BEHIND_2"]:
		stains[k].regrow(0.6)
	Evidence.add("react_" + it.item_id + "_" + liquid, "observation", "EV_WRONG_REACTION", [it.name_key, "LIQ_" + liquid], [])
	_memo = "MEMO_WRONG_REACTION"
	if doors.has("master") and doors["master"].is_open and player.global_position.distance_to(doors["master"].global_position) > 1.2:
		await get_tree().create_timer(1.2).timeout
		doors["master"].slam()

func _on_horror_request(id: String) -> void:
	match id:
		"H1-02": _h102()
		"H1-03": _h103()
		"H1-04": _h104()
		"H1-05": _h105()

func _h102() -> void:
	Horror.begin("H1-02")
	await get_tree().create_timer(0.6).timeout
	Audio.play("wall_press", stains["BEHIND_1"].center, -2.0)
	Anomaly.add(6.0)
	await get_tree().create_timer(3.0).timeout
	Horror.end("H1-02", 15.0)

func _h103() -> void:
	Horror.begin("H1-03")
	Horror.running = "H1-03"
	_footsteps_left = 7

func _h104() -> void:
	if _h104_done:
		return
	_h104_done = true
	Horror.begin("H1-04")
	Horror.running = "H1-04"
	hud.hide_for_event(true)
	await get_tree().create_timer(0.8).timeout
	Audio.silence(1.2)
	set_power(false)
	Audio.stop_loop("fridge", 0.3)
	# prints climb from the wardrobe to the ceiling
	_ceiling_prints = StainSurface.new()
	_ceiling_prints.kind = "hand_long"; _ceiling_prints.anomalous = true; _ceiling_prints.tool_type = "rag"
	_ceiling_prints.px_per_m = 48; _ceiling_prints.seed_value = 77
	add_child(_ceiling_prints)
	# patch on the ceiling in front of the wardrobe (reachable from the floor, not over the wardrobe top)
	var c := Vector3(-2.7, 2.348, -6.0)
	_ceiling_prints.setup_from_points(PackedVector3Array([c + Vector3(-0.7, 0, -0.8), c + Vector3(0.7, 0, -0.8), c + Vector3(0.7, 0, 0.8), c + Vector3(-0.7, 0, 0.8)]), Vector3.DOWN, 0.002)
	stains["CEILING"] = _ceiling_prints
	_ceiling_prints.cleaned_changed.connect(_on_clean)
	# the entity, clinging to the ceiling, head bent back toward the player
	entity = NPC.new("res://assets/characters/entity_residual.glb")
	entity.face_player = false
	add_child(entity)
	var m: Node3D = markers["entity_ceiling"]
	entity.global_position = m.global_position + Vector3(0.0, -0.32, 0.6)
	entity.rotation = Vector3(-PI / 2, 0, 0)
	entity.rotation.y = 0.0
	entity.play("Cling", 0.0)
	Audio.play("ceiling_creak", entity.global_position, -4.0)
	if not player.chest_light.visible:
		Dialogue.say("", "MSG_DARK_FLASHLIGHT", 3.0)
	# wait until the player actually sees it (chest light or UV on it) or a timeout
	var t := 0.0
	while t < 14.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		var to := entity.global_position + Vector3(0, 0, -0.8) - player.cam.global_position
		if to.normalized().dot(-player.cam.global_basis.z) > 0.8 and to.length() < 6.0 and (player.chest_light.visible or t > 9.0):
			break
	Audio.play("sting_entity", entity.global_position, 0.0)
	await get_tree().create_timer(0.7).timeout
	# it crawls away into the dark toward the veranda window
	entity.play("Crawl", 0.2)
	Audio.play("ceiling_crawl", entity.global_position, -2.0)
	var tw := create_tween()
	tw.tween_property(entity, "global_position", entity.global_position + Vector3(-0.9, 0, -1.9), 1.6)
	await tw.finished
	entity.visible = false
	Evidence.add("obs_entity", "observation", "EV_ENTITY_CEILING", [], ["type:A"])
	await get_tree().create_timer(1.0).timeout
	hud.hide_for_event(false)
	Dialogue.say("", "MSG_FIND_BREAKER", 4.0)
	Game.set_flag("h104_finished")
	Horror.end("H1-04", 35.0)

func _breaker() -> void:
	if power_on:
		return
	Audio.play("breaker_flip", markers["breaker"].global_position, 0.0)
	await get_tree().create_timer(0.4).timeout
	set_power(true)
	Audio.loop("fridge", "fridge_hum", Vector3(2.5, 1.0, -3.8), -16.0, "Ambience")
	Quests.complete("C1-13P")

func _h105() -> void:
	Horror.begin("H1-05")
	await get_tree().create_timer(2.5).timeout
	for i in 3:
		Audio.play("box_knock", box.global_position + Vector3.UP * 0.15, 0.0, 0.02)
		await get_tree().create_timer(0.55).timeout
	Horror.end("H1-05", 20.0)

# ------------------------------------------------------------------ sealing (C1-14)
func on_item_boxed(_b: ContainmentBox, _it: Holdable) -> void:
	Quests.poke_hint_clock()

func _on_sealed(_b: ContainmentBox, it: Holdable) -> void:
	var correct := it == mirror and mirror_treatment == "A"
	Containment.seal(it.item_id, SITE, box.label_item_key, mirror_treatment if it == mirror else wrong_treatments.get(it.item_id, ""), correct)
	Quests.complete("C1-14")
	if it != mirror:
		Achievements.unlock("ACH_HASTY")
		Game.set_flag("ch1_wrong_seal")
	if correct:
		wall_anomaly_active = false
		for k in ["BEHIND_1", "BEHIND_2"]:
			stains[k].locked = false
			stains[k].set_press(0.0)
		Anomaly.set_value(8.0)
		Horror.request("H1-05")
		if Game.flag("ch1_wrong_seal") or Diagnosis.get_record(SITE).get("revisions", 0) > 0:
			Achievements.unlock("ACH_RECHECK")
	else:
		Anomaly.add(10.0)

func _on_unsealed(_b: ContainmentBox, it: Holdable) -> void:
	Containment.unseal(it.item_id)
	Quests.reopen("C1-14")
	Quests.reopen("C1-15")
	for k in _residual: _residual[k] = -1.0

# ------------------------------------------------------------------ hidden record / report
func _read_hidden_note(_p) -> void:
	if Game.hidden_records.has("ch1"):
		return
	Audio.play("drawer_open", player.global_position, -4.0)
	Game.hidden_records["ch1"] = ["NOTE_CH1_TITLE", "NOTE_CH1_BODY"]
	Dialogue.say("", "MSG_FOUND_NOTE", 3.0)

func report_data() -> Dictionary:
	var g := _avg_clean(["STAIN_grime_living", "STAIN_grime_hall", "STAIN_grime_master", "STAIN_hand_wall"])
	var rec := Diagnosis.get_record(SITE)
	var sealed := Containment.sealed_at(SITE)
	var res := "RPT_RES_PENDING"
	if Quests.is_done("C1-15"): res = "RPT_RES_PASS"
	var photos := []
	for p in Evidence.photos:
		if p["site"] == SITE and not p["zones"].is_empty():
			photos.append(p["texture"])
	var missing := []
	for id in Quests.order:
		if id != "C1-18" and not Quests.is_done(id) and not Quests.defs[id].get("optional", false):
			missing.append(Quests.defs[id]["title_key"])
	var note := "RPT_NOTE_NONE"
	if Game.flag("ch1_wrong_seal"): note = "RPT_NOTE_RESEAL"
	if regrow_count >= 2: note = "RPT_NOTE_REGROW" if note == "RPT_NOTE_NONE" else note
	return {"rows": [
		["RPT_SITE", tr("REQ1_ADDR")],
		["RPT_CLEAN_RATE", "%d%%" % int(g * 100)],
		["RPT_TYPE", tr("TYPE_" + rec.get("type", "")) if not rec.is_empty() else "-"],
		["RPT_SEALED", ", ".join(sealed.map(func(r): return tr(_item_key(r["item_id"])))) if not sealed.is_empty() else "-"],
		["RPT_RESIDUAL", tr(res)],
		["RPT_NOTES", tr(note)]],
		"photos": photos.slice(max(0, photos.size() - 6)),
		"missing": missing, "can_submit": missing.is_empty(), "submitted": _report_submitted}

func _item_key(id: String) -> String:
	return {"old_mirror": "ITEM_MIRROR", "cassette": "ITEM_CASSETTE", "doll": "ITEM_DOLL"}.get(id, id)

func submit_report() -> void:
	if _report_submitted:
		return
	_report_submitted = true
	Quests.complete("C1-18")
	Achievements.unlock("ACH_CH1")
	Game.set_flag("ch1_complete")
	if not Game.flag("ch1_wrong_seal") and Diagnosis.get_record(SITE).get("cause", "") == "old_mirror":
		Game.set_flag("ch1_perfect")
	player.input_locked = true
	await get_tree().create_timer(1.0).timeout
	Dialogue.say("SPK_KANG_PHONE", "DLG_C1_END_1", -1.0, "phone_ring")
	Dialogue.say("SPK_KANG_PHONE", "DLG_C1_END_2")
	Dialogue.say("SPK_KANG_PHONE", "DLG_C1_END_3")
	Dialogue.say("SPK_HYUNWOO", "DLG_C1_END_4")
	Dialogue.say("SPK_KANG_PHONE", "DLG_C1_END_5")
	await get_tree().create_timer(14.0 if not Game.autotest else 4.0).timeout
	await Fade.fade_out(1.5)
	SaveManager.checkpoint("C1-END")
	await Fade.show_title(tr("DEMO_END_TITLE"), tr("DEMO_END_SUB"), 4.0)
	Game.to_main_menu()

# ------------------------------------------------------------------ ambient events
func ambient_event(lvl: int) -> void:
	var choices := ["neighbour_steps", "pipe"]
	if lvl >= 1: choices += ["door_ajar", "flicker", "knock_wall"]
	if lvl >= 2: choices += ["breath", "slam"]
	match choices[randi() % choices.size()]:
		"neighbour_steps": Audio.play("upstairs_steps", player.global_position + Vector3(0, 2.6, 0), -10.0)
		"pipe": Audio.play("pipe_knock", Vector3(-3.2, 1.0, -1.5), -8.0)
		"door_ajar":
			if doors.has("small"): doors["small"].creak_ajar(14.0)
		"flicker": flicker(0.8)
		"knock_wall": Audio.play("wall_knock", stains["STAIN_hand_wall"].center, -6.0)
		"breath": Audio.play("breath_close", player.global_position + player.global_basis.z * 0.9 + Vector3.UP * 1.5, -14.0)
		"slam":
			if doors.has("bath") and doors["bath"].is_open: doors["bath"].slam()

# ------------------------------------------------------------------ save
func serialize_extra() -> Dictionary:
	return {"wall_active": wall_anomaly_active, "mirror_t": mirror_treatment, "wrong": wrong_treatments, "regrow": regrow_count,
		"h104": _h104_done, "power": power_on, "bag": Game.flag("bag_deployed"), "box": box.serialize() if box else {},
		"ward": _wardrobe_seen, "before": _before_zones, "after": _after_zones, "residual": _residual, "memo": _memo,
		"cloth_logged": _cloth_logged}

func deserialize_extra(d: Dictionary) -> void:
	wall_anomaly_active = d.get("wall_active", true)
	mirror_treatment = d.get("mirror_t", "")
	wrong_treatments = d.get("wrong", {})
	regrow_count = d.get("regrow", 0)
	_h104_done = d.get("h104", false)
	_wardrobe_seen = d.get("ward", false)
	_before_zones = d.get("before", {})
	_after_zones = d.get("after", {})
	_residual = d.get("residual", _residual)
	_memo = d.get("memo", "")
	_cloth_logged = d.get("cloth_logged", false)
	(player.tools["spray"] as SprayTool).unlocked = ["general", "A", "B", "C", "D"]
	if d.get("bag", false):
		toolbag.global_position = markers["toolbag"].global_position + Vector3.UP * 0.01
		_deploy_bag()
		Quests.complete("C1-03", true)
		if d.has("box"):
			box.deserialize(d["box"], items)
	if not d.get("power", true):
		set_power(false, true)
	if not wall_anomaly_active:
		for k in ["BEHIND_1", "BEHIND_2"]:
			stains[k].locked = false
			stains[k].set_press(0.0)
	if _wardrobe_seen and doors.has("ward_L"):
		doors["ward_L"].set_open(true, 10.0, true)

func _on_evidence(_e: Dictionary) -> void:
	Quests.poke_hint_clock()

# ------------------------------------------------------------------ objective marker
## Points at where the CURRENT task is done. It never reveals the answer of the judgement:
## for treatment/sealing it points at the object the player chose in the notebook.
func _ipos(n: String):
	var node := find_child(n, true, false)
	return node.global_position if node else null

func _least_clean(keys: Array, thresh: float):
	var best: StainSurface = null
	for k in keys:
		if not stains.has(k): continue
		var s: StainSurface = stains[k]
		if s is WallpaperPanel and s.removed: continue
		if not s.is_visible_in_tree() and not (s is BehindPanel): continue
		if s.cleaned_ratio() < thresh and (best == null or s.cleaned_ratio() < best.cleaned_ratio()):
			best = s
	return best.dirtiest_point() if best else null

func _chosen_item() -> Holdable:
	var cause: String = Diagnosis.get_record(SITE).get("cause", "")
	for it in [mirror, cassette, doll]:
		if it.item_id == cause: return it
	return null

func objective_target(id: String):
	match id:
		"C1-01": return doors["front"].global_position + Vector3(0.45, 1.1, 0.0) if doors.has("front") else null
		"C1-02": return _ipos("IP_ppe")
		"C1-03":
			if player.held != toolbag:
				return toolbag.global_position + Vector3.UP * 0.35
			return markers["toolbag"].global_position + Vector3.UP * 0.05
		"C1-04", "C1-17":
			var done: Dictionary = _before_zones if id == "C1-04" else _after_zones
			var best = null
			for z in ["wall", "floor", "master"]:
				if done.has(z): continue
				var p: Vector3 = markers["pz_" + z].global_position
				if best == null or p.distance_to(player.global_position) < best.distance_to(player.global_position):
					best = p
			return best
		"C1-05": return _least_clean(["STAIN_grime_living", "STAIN_grime_hall", "STAIN_grime_master"], 0.97)
		"C1-06": return _least_clean(["STAIN_hand_wall", "WP_1", "WP_2"], 0.92)
		"C1-07": return stains["STAIN_hand_wall"].center if _regrow_pending else null
		"C1-08":
			for k in ["WP_1", "WP_2"]:
				var w: WallpaperPanel = stains[k]
				if not w.removed: return w.uv_to_world(Vector2(0.5, max(0.03, w.peel)))
		"C1-09":
			for k in ["1", "2", "3"]:
				if not traces[k].is_revealed: return traces[k].center + Vector3.UP * 0.05
		"C1-10": return markers["hint_wardrobe"].global_position
		"C1-11":
			for it in [mirror, cassette, doll]:
				if it.inspected.size() < 2: return it.to_global((it.get_meta("aabb") as AABB).get_center())
		"C1-13":
			var c := _chosen_item()
			return c.to_global((c.get_meta("aabb") as AABB).get_center()) if c else null
		"C1-13P": return markers["breaker"].global_position
		"C1-14":
			if box == null: return null
			var c := _chosen_item()
			if box.item == null and c and player.held != c:
				return c.to_global((c.get_meta("aabb") as AABB).get_center())
			return box.global_position + Vector3.UP * 0.3
		"C1-15":
			for k in ["wall", "master", "ward"]:
				if _residual[k] < 0.0: return markers["rc_" + k].global_position
		"C1-16":
			var keys := ["STAIN_grime_living", "STAIN_grime_hall", "STAIN_grime_master", "STAIN_hand_wall", "BEHIND_1", "BEHIND_2", "CEILING"]
			return _least_clean(keys, 0.9)
	return null
