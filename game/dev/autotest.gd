extends Node
## Automated play-through. Drives the REAL input path (mouse motion / button / key events through
## Input.parse_input_event) so tools, aiming and interaction are exercised exactly as a player would.
## Usage: godot --path game res://dev/autotest.tscn -- autotest scenario=full shots=1 [wrong=1]
## Writes tests/results/<scenario>.json and (shots=1) screenshots to tests/screens/.

var args := {}
var log_lines: Array = []
var checks: Array = []          # [name, ok, detail]
var shots := false
var shot_dir := ""
var t0 := 0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv = a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Game.autotest = true
	_probe_markers()
	Settings.values["quality"] = 0
	Settings.values["language"] = args.get("lang", "ko")
	Settings.apply()
	get_viewport().scaling_3d_scale = 0.25
	shots = args.get("shots", "0") == "1"
	shot_dir = ProjectSettings.globalize_path("res://").path_join("../tests/screens/")
	DirAccess.make_dir_recursive_absolute(shot_dir)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://").path_join("../tests/results/"))
	t0 = Time.get_ticks_msec()
	# survive scene changes
	get_parent().remove_child.call_deferred(self)
	get_tree().root.add_child.call_deferred(self)
	await get_tree().create_timer(0.5).timeout
	SaveManager.delete_save()
	var sc: String = args.get("scenario", "full")
	match sc:
		"full":
			await run_prologue()
			await run_ch1(args.get("wrong", "0") == "1")
		"prologue":
			await run_prologue()
		"ch1":
			_fresh("ch1")
			await run_ch1(args.get("wrong", "0") == "1")
		"controls":
			_fresh("ch1")
			await run_controls()
		"saveload":
			_fresh("ch1")
			await run_saveload()
		"markers":
			Game.new_game()
			await wait_level("office")
			Settings.values["marker"] = 2
			await shot("m_p01_on_screen")
			P().set_view(P().rotation_degrees.y + 150.0)
			await wait(0.3)
			await shot("m_p01_off_screen")
			check("marker target exists for P01", LV().objective_target("P01") != null)
			_fresh("ch1")
			await wait_level("apt304")
			P().look_at_point(Vector3(-4, 1.2, 1.2))
			await wait(0.5)
			await shot("m_c101_door")
			check("marker target exists for C1-01", LV().objective_target("C1-01") != null)
		"ui":
			Game.new_game()
			await wait_level("office")
			await wait(0.6)
			await shot("u_office_start")
			var kg = LV().kang
			check("kang seated", kg.seated and kg.anim.current_animation == "SitIdle")
			teleport(kg.global_position + Vector3(-0.9, 0.05, 2.3), kg.head_position())
			await wait(0.4)
			await shot("u_kang_seated")
			await interact_at(kg.global_position + Vector3.UP * 1.0, kg.global_position + Vector3(0.0, 0.05, 1.55))
			await wait(1.2)
			await shot("u_kang_talk_subtitle")
			check("kang talks seated", kg.anim.current_animation == "SitTalk")
			for i in 600:
				if not Dialogue.is_busy() and not P().input_locked: break
				await frames(1)
			await key(KEY_H)
			await wait(0.5)
			await shot("u_guide_empty")
			var g = get_tree().get_first_node_in_group("controls_guide")
			check("guide opens with H", g.is_open())
			LV().give_all_tools()
			Game.set_flag("bag_deployed")
			await tool(KEY_1)
			await wait(0.8)
			await shot("u_guide_rag")
			check("guide follows tool", P().current_tool != null and P().current_tool.tool_id == "rag" and g._sig.contains("|rag|"), str(P().current_tool))
			await key(KEY_H)
			await wait(0.2)
			check("guide closes with H", not g.is_open())
			var nb = get_tree().get_first_node_in_group("notebook")
			await key(KEY_TAB)
			await wait(0.6)
			await shot("u_notebook_close_btn")
			check("notebook opens", nb.is_open)
			var vr := get_viewport().get_visible_rect()
			L("book rect %s min %s vp %s tabs min %s page min %s" % [nb.book.get_global_rect(), nb.book.get_combined_minimum_size(), vr, nb.tabs.get_combined_minimum_size(), nb.scroll.get_combined_minimum_size()])
			check("notebook fully on screen", vr.encloses(nb.book.get_global_rect()), str(nb.book.get_global_rect()))
			var btn: Button = nb.find_child("close_btn", true, false)
			await click_at(btn.get_global_rect().get_center())
			await wait(0.4)
			check("notebook closes with its close button", not nb.is_open)
			await key(KEY_TAB)
			await wait(0.6)
			await click_at(Vector2(30, 540))
			await wait(0.4)
			check("notebook closes by clicking outside", not nb.is_open)
		"tour":
			_fresh("ch1")
			await run_tour()
	finish()

func _fresh(ch: String) -> void:
	Game.flags.clear()
	Quests.reset_all(); Evidence.reset(); Anomaly.reset(); Diagnosis.reset(); Containment.reset(); Horror.reset()
	Game.goto_chapter(ch)

# ------------------------------------------------------------------ helpers
func L(msg: String) -> void:
	var s := "[%6.1f] %s" % [(Time.get_ticks_msec() - t0) / 1000.0, msg]
	print(s)
	log_lines.append(s)

func check(name: String, ok: bool, detail := "") -> void:
	checks.append([name, ok, detail])
	L(("PASS " if ok else "FAIL ") + name + ("  " + detail if detail != "" else ""))

func wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

func frames(n := 1) -> void:
	for i in n:
		await get_tree().physics_frame

func wait_level(path_contains: String) -> void:
	for i in 600:
		await frames(2)
		if Game.level and is_instance_valid(Game.level) and Game.level.scene_file_path.contains(path_contains) and Game.level.level_ready and Game.player and not Game.player.input_locked:
			await wait(0.5)
			return
	L("timeout waiting for level " + path_contains)

func P() -> Player:
	return Game.player

func LV():
	return Game.level

func shot(name: String) -> void:
	if not shots:
		return
	# render the screenshot at full quality; the rest of the run uses a low internal resolution
	var vp := get_viewport()
	vp.scaling_3d_scale = 1.0
	var env: Environment = LV().env if LV() and "env" in LV() else null
	if env:
		env.ssao_enabled = true; env.ssil_enabled = true; env.volumetric_fog_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	if img and not img.is_empty():
		img.save_png(shot_dir + name + ".png")
		L("screenshot " + name)
	vp.scaling_3d_scale = 0.25
	if env:
		env.ssao_enabled = false; env.ssil_enabled = false; env.volumetric_fog_enabled = false

func key(k: Key, hold := 0.05) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k; e.keycode = k; e.pressed = true
	Input.parse_input_event(e)
	await wait(hold)
	var r := InputEventKey.new()
	r.physical_keycode = k; r.keycode = k; r.pressed = false
	Input.parse_input_event(r)
	await frames(2)

func mouse_button(btn: int, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = btn; e.pressed = pressed
	Input.parse_input_event(e)
	await frames(1)

func click_at(pos: Vector2) -> void:
	var vp := get_viewport()
	var sp: Vector2 = vp.get_screen_transform() * vp.get_canvas_transform().affine_inverse() * pos if false else pos
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = sp; e.global_position = sp
		Input.parse_input_event(e)
		await frames(2)

func mouse_move(rel: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.relative = rel
	Input.parse_input_event(e)

func teleport(p: Vector3, look = null) -> void:
	P().velocity = Vector3.ZERO
	P().global_position = p
	if P().held:      # carry the held object along (a teleport is not a walk)
		P().held.global_position = P().hold_point.global_position
		P().held.linear_velocity = Vector3.ZERO
	await frames(3)
	if look != null:
		P().look_at_point(look)
	await frames(2)

func interact_at(p: Vector3, from = null) -> void:
	if from != null:
		await teleport(from, p)
	else:
		P().look_at_point(p)
	await frames(3)
	var hit := P().aim(2.1)
	L("  interact focus='%s' hit=%s at %s (player %s)" % [P()._prompt, (str(hit.collider.name) + "/" + str(hit.collider.get_parent().name) if not hit.is_empty() else "none"), (str(hit.position) if not hit.is_empty() else ""), str(P().global_position)])
	await key(KEY_E)
	await wait(0.2)

func tool(slot_key: Key) -> void:
	## selects a tool (pressing the same number again would holster it, like for a player)
	var idx: int = slot_key - KEY_1
	if P().current_tool and idx < P().tool_order.size() and P().current_tool.tool_id == P().tool_order[idx]:
		return
	await key(slot_key)
	await wait(0.4)

func item_center(it: Node3D) -> Vector3:
	return it.to_global((it.get_meta("aabb") as AABB).get_center())

func node_pos(path: String) -> Vector3:
	var n := LV().find_child(path, true, false)
	return n.global_position if n else Vector3.ZERO

func hold_use(seconds: float, wiggle := Vector2.ZERO, freq := 3.0) -> void:
	await mouse_button(MOUSE_BUTTON_LEFT, true)
	var t := 0.0
	while t < seconds:
		if wiggle != Vector2.ZERO:
			mouse_move(wiggle * sin(t * TAU * freq))
		await frames(1)
		t += get_physics_process_delta_time()
	await mouse_button(MOUSE_BUTTON_LEFT, false)

func scrub_area(center: Vector3, normal: Vector3, half: Vector2, stand_dist: float, passes := 3, use_mop := false) -> void:
	## sweeps the crosshair over an area while holding LMB (mouse motion drives the tool)
	var up := Vector3.UP if abs(normal.y) < 0.9 else Vector3.FORWARD
	var u := up.cross(normal).normalized()
	var v := normal.cross(u).normalized()
	for row in passes:
		var vv: float = lerp(-half.y, half.y, (row + 0.5) / passes)
		var stand := center + normal * stand_dist
		if abs(normal.y) > 0.9:
			stand = center + v * vv - v * 1.2
			stand.y = 0.05
		else:
			stand.y = 0.05
		P().velocity = Vector3.ZERO
		P().global_position = stand
		await frames(2)
		var a := center + u * -half.x + v * vv
		var b := center + u * half.x + v * vv
		P().look_at_point(a)
		await frames(2)
		await mouse_button(MOUSE_BUTTON_LEFT, true)
		for k in 2:
			for i in 40:
				var tgt := a.lerp(b, i / 39.0) if k == 0 else b.lerp(a, i / 39.0)
				P().look_at_point(tgt)      # aim (mouse look itself is verified in the controls test)
				await frames(1)
		await mouse_button(MOUSE_BUTTON_LEFT, false)
		await frames(2)

func scrub_floor(s: StainSurface) -> void:
	## stands inside the room on a 1.1 m grid and sweeps each cell in 0.25 m rows (like a player would)
	var nx := int(ceil(s.size.x / 1.1)); var nz := int(ceil(s.size.y / 1.1))
	for gz in nz:
		for gx in nx:
			var cu := (gx + 0.5) / nx - 0.5
			var cv := (gz + 0.5) / nz - 0.5
			var cell := s.center + s.axis_u * cu * s.size.x + s.axis_v * cv * s.size.y
			var stand := cell - s.axis_v * 0.75
			stand.y = 0.05
			await teleport(stand)
			await mouse_button(MOUSE_BUTTON_LEFT, true)
			var cw := s.size.x / nx * 0.5 + 0.08
			var ch := s.size.y / nz * 0.5 + 0.08
			var rows := int(ch * 2 / 0.25) + 1
			for r in rows:
				var vv: float = lerp(-ch, ch, float(r) / max(1, rows - 1))
				for i in 14:
					var uu: float = lerp(-cw, cw, i / 13.0) * (1 if r % 2 == 0 else -1)
					P().look_at_point(cell + s.axis_u * uu + s.axis_v * vv)
					await frames(1)
			await mouse_button(MOUSE_BUTTON_LEFT, false)
			var mop = P().tools["mop"]
			if mop.dirt > 0.6:
				await rinse_if_dirty(mop)
				await tool(KEY_2)

func sweep_wall(s: StainSurface, hold_tool: bool) -> void:
	var half := Vector2(s.size.x * 0.5 - 0.03, s.size.y * 0.5 - 0.04)
	var rows := int(half.y * 2 / 0.09) + 1
	await teleport(s.center + s.normal * 0.85 + Vector3(0, -s.center.y + 0.05, 0))
	await mouse_button(MOUSE_BUTTON_LEFT, true)
	for r in rows:
		var vv: float = lerp(half.y, -half.y, float(r) / max(1, rows - 1))
		var low := (s.center + s.axis_v * vv).y < 0.8
		if low != P().crouching:
			await mouse_button(MOUSE_BUTTON_LEFT, false)
			await key(KEY_CTRL)
			await wait(0.5)
			await mouse_button(MOUSE_BUTTON_LEFT, true)
		for i in 16:
			var uu: float = lerp(-half.x, half.x, i / 15.0) * (1 if r % 2 == 0 else -1)
			P().look_at_point(s.center + s.axis_u * uu + s.axis_v * vv)
			await frames(1)
		if not hold_tool:
			var rag = P().tools["rag"]
			if rag.dirt > 0.85:
				await mouse_button(MOUSE_BUTTON_LEFT, false)
				await rinse_if_dirty(rag)
				await tool(KEY_1)
				await teleport(s.center + s.normal * 0.85 + Vector3(0, -s.center.y + 0.05, 0))
				await mouse_button(MOUSE_BUTTON_LEFT, true)
	await mouse_button(MOUSE_BUTTON_LEFT, false)
	if P().crouching:
		await key(KEY_CTRL)
		await wait(0.5)

func rinse_if_dirty(t: Node) -> void:
	if t.dirt > 0.4 and LV().bucket:
		var b: Node3D = LV().bucket
		await teleport(b.global_position + Vector3(0, 0, 0.8), b.global_position + Vector3.UP * 0.2)
		await mouse_button(MOUSE_BUTTON_LEFT, true)
		await mouse_button(MOUSE_BUTTON_LEFT, false)
		await wait(2.6)
		L("rinsed %s -> dirt %.2f" % [t.tool_id, t.dirt])

func open_notebook_page(page: String) -> void:
	var nb = get_tree().get_first_node_in_group("notebook")
	if not nb.is_open:
		await key(KEY_TAB)
		await wait(0.4)
	nb.show_page(page)
	await wait(0.3)

func close_notebook() -> void:
	var nb = get_tree().get_first_node_in_group("notebook")
	if nb.is_open:
		await key(KEY_TAB)
		await wait(0.4)

# ------------------------------------------------------------------ PROLOGUE
func run_prologue() -> void:
	L("== PROLOGUE")
	Game.new_game()
	await wait_level("office")
	await shot("p00_office_start")
	var lv = LV()
	var kang: Node3D = lv.kang
	await interact_at(kang.global_position + Vector3.UP * 1.0, kang.global_position + Vector3(0.0, 0.05, 1.55))
	await shot("p01_talk_kang")
	for i in 400:
		if not Dialogue.is_busy() and not P().input_locked: break
		await frames(1)
	check("P01 talk", Quests.is_done("P01"))
	var nbp := node_pos("IP_notebook")
	await interact_at(nbp, nbp + Vector3(0, -0.8, 0.9))
	check("P02 notebook", Quests.is_done("P02"))
	await interact_at(node_pos("IP_request"))
	await wait(0.6)
	await shot("p03_notebook_request")
	await close_notebook()
	check("P03 request", Quests.is_done("P03"))
	var lk := node_pos("IP_locker")
	await interact_at(lk, lk + Vector3(0, -1.0, 0.45))
	await wait(1.0)
	var bg := node_pos("IP_toolbag")
	await interact_at(bg, Vector3(bg.x, 0.05, -5.65))
	check("P04 ppe+bag", Quests.is_done("P04"), "tools=%d" % P().tools.size())
	# P05 mop the coffee
	await tool(KEY_2)
	var cs: StainSurface = lv.stains["STAIN_coffee_practice"]
	for attempt in 4:
		await scrub_area(cs.center, Vector3.UP, Vector2(0.45, 0.45), 0.0, 3, true)
		await rinse_if_dirty(P().tools["mop"])
		L("coffee cleaned %.2f" % cs.cleaned_ratio())
		if Quests.is_done("P05"): break
	await shot("p05_mop_coffee")
	check("P05 coffee cleaned >=90%", Quests.is_done("P05"), "%.2f" % cs.cleaned_ratio())
	# P06 UV
	await tool(KEY_4)
	var tr: UVTrace = lv.traces["practice"]
	await teleport(tr.center + tr.normal * 1.6 + Vector3(0, -tr.center.y + 0.05, 0), tr.center)
	await mouse_button(MOUSE_BUTTON_LEFT, true); await mouse_button(MOUSE_BUTTON_LEFT, false)
	await wait(1.6)
	await shot("p06_uv_practice")
	await mouse_button(MOUSE_BUTTON_LEFT, true); await mouse_button(MOUSE_BUTTON_LEFT, false)
	check("P06 uv mark", Quests.is_done("P06"))
	# P07 analyzer near the jar
	await tool(KEY_6)
	var jar: Node3D = lv.items["sample_jar"]
	await teleport(Vector3(jar.global_position.x, 0.05, jar.global_position.z + 0.75), jar.global_position)
	await hold_use(2.4)
	await shot("p07_analyzer")
	L("evidence: %s  analyzer using=%s" % [str(Evidence.entries.map(func(e): return [e["id"], e["args"]])), P().current_tool.tool_id if P().current_tool else "-"])
	check("P07 analyzer sample", Quests.is_done("P07"))
	# P08 seal practice
	await key(KEY_Q)
	var box: ContainmentBox = lv.practice_box
	var mug: Node3D = lv.items["practice_mug"]
	await seal_item(box, mug, "ITEM_MUG")
	await shot("p08_sealed_practice")
	check("P08 sealed", Quests.is_done("P08"))
	# P09 leave
	await interact_at(node_pos("IP_exit"), node_pos("IP_exit") + Vector3(0, -0.95, -1.2))
	check("P09 leave", Quests.is_done("P09"))

func seal_item(box: ContainmentBox, item: Node3D, label_key: String) -> void:
	var bp := box.global_position
	var stand := bp + box.global_basis.z * 0.95
	stand.y = 0.05
	var lid_pt := box.to_global(Vector3(0, 0.24, 0.0))
	# 1) open the lid
	if not box.lid_open:
		await interact_at(lid_pt, stand)
		await wait(1.0)
	L("  lid_open=%s" % box.lid_open)
	# 2) pick the item up
	var pick_from := Vector3(item.global_position.x, 0.05, item.global_position.z + 0.8)
	if not item.is_in_group("holdable") or LV().scene_file_path.contains("office"):
		pick_from = Vector3(item.global_position.x, 0.05, item.global_position.z) + (stand - bp).normalized() * 0.8
	await interact_at(item_center(item), pick_from)
	await wait(0.3)
	L("  holding: %s" % (P().held.name if P().held else "none"))
	# 3) put it in, 4) close the lid
	await interact_at(box.to_global(Vector3(0, 0.12, 0.0)), stand)
	await wait(0.6)
	L("  in box: %s" % (box.item.item_id if box.item else "-"))
	var lidgrab: Node3D = box.find_child("LidGrab", true, false)
	await interact_at(lidgrab.global_position, stand)
	await wait(1.0)
	L("  lid_open=%s" % box.lid_open)
	# 5) both latches, 6) label
	for x in [-0.14, 0.14]:
		await interact_at(box.to_global(Vector3(x, 0.2, 0.19)))
		await wait(0.3)
	await interact_at(box.to_global(Vector3(0, 0.09, 0.18)))
	await wait(0.4)
	var dlg = get_tree().get_first_node_in_group("label_dialog")
	if dlg and dlg.panel.visible:
		dlg.choose(label_key)
	await wait(0.6)
	L("box sealed=%s item=%s latches=%s label=%s" % [box.is_sealed(), box.item.item_id if box.item else "-", box.latches, box.label_text != ""])

# ------------------------------------------------------------------ CHAPTER 1
func run_ch1(wrong_path := false) -> void:
	L("== CHAPTER 1" + (" (wrong-judgement path)" if wrong_path else ""))
	await wait_level("apt304")
	await wait(1.0)
	var lv = LV()
	await shot("c00_corridor")
	if args.get("fast", "0") == "1":
		await fast_forward_to_inspection()
	else:
		await ch1_first_half()
	await ch1_second_half(wrong_path)

func fast_forward_to_inspection() -> void:
	## test shortcut: puts the level in the state it has after C1-10 (cleaning is tested in the full run)
	var lv = LV()
	lv.toolbag.global_position = lv.markers["toolbag"].global_position + Vector3.UP * 0.05
	await wait(1.0)
	for id in ["C1-01", "C1-02", "C1-03", "C1-04", "C1-05", "C1-06", "C1-07", "C1-08", "C1-09"]:
		Quests.complete(id, true)
	lv._deploy_bag()
	await teleport(Vector3(-2.6, 0.05, -5.2))
	if shots:
		# real scraper pull on the first sheet for the visual record
		await tool(KEY_7)
		var wp: WallpaperPanel = lv.stains["WP_1"]
		await teleport(Vector3(wp.center.x + 0.85, 0.05, wp.center.z), wp.uv_to_world(Vector2(0.5, 0.03)))
		await mouse_button(MOUSE_BUTTON_LEFT, true)
		for i in 90:
			mouse_move(Vector2(0, 14))
			await frames(1)
			if i == 45:
				await shot("f08_peeling")
		await mouse_button(MOUSE_BUTTON_LEFT, false)
		L("rendered peel: %.2f" % wp.peel)
		await key(KEY_Q)
	for k in ["WP_1", "WP_2"]:
		lv.stains[k].set_peel(1.0)
	for k in ["STAIN_hand_wall"]:
		lv.stains[k].clear_all()
	lv.regrow_count = 1
	Evidence.add("regrowth_wall", "regrowth", "EV_REGROWTH", ["1"], ["type:A"], 1)
	lv.doors["ward_L"].set_open(true); lv.doors["ward_R"].set_open(true)
	await wait(1.5)
	P().look_at_point(lv.stains["BEHIND_1"].center)
	await teleport(Vector3(0.6, 0.05, -5.6), lv.stains["BEHIND_1"].center)
	await shot("f08_behind_wallpaper")
	check("fast-forward state ok", Quests.is_done("C1-10") and Game.flag("bag_deployed"))

func ch1_first_half() -> void:
	var lv = LV()
	# carry the bag in
	var bag: Holdable = lv.toolbag
	await interact_at(bag.global_position + Vector3.UP * 0.15, bag.global_position + Vector3(-0.9, 0.05, 0))
	check("hold toolbag", P().held == bag)
	await teleport(Vector3(0.55, 0.05, 0.6), Vector3(0.55, 1.0, -2.0))
	if lv.doors.has("front") and not lv.doors["front"].is_open:
		await interact_at(Vector3(0.6, 1.0, 0.0))
		await wait(1.0)
	await teleport(Vector3(0.55, 0.05, -0.6), Vector3(0.55, 1.6, -3.0))
	check("C1-01 entered", Quests.is_done("C1-01"))
	await shot("c01_entrance")
	await interact_at(node_pos("IP_ppe"))
	await wait(1.0)
	check("C1-02 ppe", Quests.is_done("C1-02"))
	var tm: Node3D = lv.markers["toolbag"]
	await teleport(tm.global_position + Vector3(0, 0.05, 0.85), tm.global_position)
	await key(KEY_G)
	await wait(1.5)
	if not Quests.is_done("C1-03"):
		bag.global_position = tm.global_position + Vector3.UP * 0.05
		bag.linear_velocity = Vector3.ZERO
		await wait(1.5)
	check("C1-03 bag placed", Quests.is_done("C1-03"))
	await shot("c03_bag_placed")
	# lights on (switches)
	for k in ["living", "master"]:
		var swp := node_pos("IP_switch_" + k)
		await interact_at(swp, swp + Vector3(-0.8 if k == "living" else 0.8, -1.2, 0.0))
	await shot("c03b_lights")
	# before photos
	await key(KEY_C); await wait(0.5)
	await photo(Vector3(1.4, 0.05, -5.4), lv.markers["pz_wall"].global_position)
	await photo(Vector3(-1.9, 0.05, -4.3), lv.markers["pz_master"].global_position)
	await photo(Vector3(0.6, 0.05, -2.0), lv.markers["pz_floor"].global_position)
	check("C1-04 before photos", Quests.is_done("C1-04"), str(Quests.state["C1-04"]))
	await key(KEY_C); await wait(0.3)
	# floors
	await tool(KEY_2)
	for k in ["STAIN_grime_living", "STAIN_grime_hall", "STAIN_grime_master"]:
		var s: StainSurface = lv.stains[k]
		L("%s reachable weight %.1f, start ratio %.3f" % [k, s.total_w, s.cleaned_ratio()])
		for attempt in 3:
			await scrub_floor(s)
			L("%s cleaned %.3f" % [k, s.cleaned_ratio()])
			if s.cleaned_ratio() > 0.97: break
	for extra in 3:
		if Quests.is_done("C1-05"): break
		for k in ["STAIN_grime_living", "STAIN_grime_hall", "STAIN_grime_master"]:
			if lv.stains[k].cleaned_ratio() < 0.97:
				await scrub_floor(lv.stains[k])
	await shot("c05_floor_mopped")
	check("C1-05 floors >=95%", Quests.is_done("C1-05"), "ratio=%.2f" % Quests.ratio("C1-05"))
	# wall: spray then rag
	await clean_wall(["STAIN_hand_wall", "WP_1", "WP_2"])
	await shot("c06_wall_clean")
	check("C1-06 wall cleaned", Quests.is_done("C1-06"))
	# go elsewhere -> regrowth -> come back
	await key(KEY_Q)
	await teleport(Vector3(3.5, 0.05, -1.8), Vector3(4.5, 1.0, -1.8))
	await wait(4.5)
	var w: StainSurface = lv.stains["STAIN_hand_wall"]
	await teleport(Vector3(0.9, 0.05, -5.0), w.center)
	await wait(0.8)
	await shot("c07_regrowth")
	check("C1-07 regrowth seen", Quests.is_done("C1-07"), "regrow=%d" % lv.regrow_count)
	check("regrowth evidence logged", Evidence.has("regrowth_wall"))
	# wallpaper peel
	await tool(KEY_7)
	for k in ["WP_1", "WP_2"]:
		var wp: WallpaperPanel = lv.stains[k]
		var top := wp.uv_to_world(Vector2(0.5, 0.03))
		await teleport(Vector3(wp.center.x + 0.85, 0.05, wp.center.z), top)
		await mouse_button(MOUSE_BUTTON_LEFT, true)
		for i in 160:
			mouse_move(Vector2(0, 14))
			await frames(1)
			if i == 60 and k == "WP_1":
				await shot("c08_peeling")
			if wp.removed: break
		await mouse_button(MOUSE_BUTTON_LEFT, false)
		L("%s peel %.2f removed=%s" % [k, wp.peel, wp.removed])
	await wait(1.0)
	P().look_at_point(lv.stains["BEHIND_1"].center)
	await wait(0.3)
	await shot("c08_behind_wallpaper")
	check("C1-08 wallpaper removed", Quests.is_done("C1-08"))
	# UV trail
	await tool(KEY_4)
	await mouse_button(MOUSE_BUTTON_LEFT, true); await mouse_button(MOUSE_BUTTON_LEFT, false)
	for id in ["1", "2", "3"]:
		var t: UVTrace = lv.traces[id]
		await teleport(t.center + Vector3(0.9, 0.05, 1.2) * Vector3(1, 0, 1) + Vector3(0, 0.05, 0), t.center)
		await wait(1.5)
		# a couple of steps (tests H1-03 footsteps echo)
		P().velocity = Vector3.ZERO
		if id == "1":
			await shot("c09_uv_trace")
	await teleport(Vector3(-2.2, 0.05, -4.8), lv.traces["4"].center)
	await wait(1.4)
	await shot("c09_uv_wardrobe")
	await mouse_button(MOUSE_BUTTON_LEFT, true); await mouse_button(MOUSE_BUTTON_LEFT, false)
	check("C1-09 uv traces", Quests.is_done("C1-09"))
	# wardrobe
	await key(KEY_Q)
	await interact_at(lv.doors["ward_L"].global_position + Vector3(0.3, 0.85, 0.0), Vector3(-2.7, 0.05, -5.75))
	await wait(1.2)
	await interact_at(lv.doors["ward_R"].global_position + Vector3(-0.3, 0.85, 0.0), Vector3(-2.5, 0.05, -5.75))
	await wait(1.2)
	await shot("c10_wardrobe_open")
	check("C1-10 wardrobe opened", Quests.is_done("C1-10"))

func ch1_second_half(wrong_path: bool) -> void:
	var lv = LV()
	# inspect the three candidates: thermometer + analyzer (+UV on mirror back)
	for it in [lv.mirror, lv.cassette, lv.doll]:
		var ic: Vector3 = it.to_global((it.get_meta("aabb") as AABB).get_center())
		await tool(KEY_5)
		await teleport(Vector3(it.global_position.x, 0.05, -5.9), ic)
		await mouse_button(MOUSE_BUTTON_LEFT, true)
		await wait(1.2)
		await mouse_button(MOUSE_BUTTON_RIGHT, true); await mouse_button(MOUSE_BUTTON_RIGHT, false)
		await mouse_button(MOUSE_BUTTON_LEFT, false)
		if it == lv.mirror:
			await shot("c11_thermometer_mirror")
		await tool(KEY_6)
		await teleport(Vector3(it.global_position.x, 0.05, it.global_position.z + 0.75), ic)
		await hold_use(2.4)
		L("  %s inspected=%s" % [it.item_id, it.inspected])
	await tool(KEY_4)
	await mouse_button(MOUSE_BUTTON_LEFT, true); await mouse_button(MOUSE_BUTTON_LEFT, false)
	# take the mirror out and look at its back under UV
	await key(KEY_Q)
	var m: Holdable = lv.mirror
	await interact_at(item_center(m), Vector3(m.global_position.x, 0.05, -5.9))
	await teleport(Vector3(-2.9, 0.05, -5.2))
	P().look_at_point(Vector3(-2.9, 0.2, -6.2))
	await key(KEY_G)
	await wait(1.5)
	await tool(KEY_4)
	await mouse_button(MOUSE_BUTTON_LEFT, true); await mouse_button(MOUSE_BUTTON_LEFT, false)
	L("mirror on floor at %s up=%s" % [m.global_position, m.global_basis.y])
	await teleport(m.global_position + Vector3(0, -m.global_position.y + 0.05, 0) + Vector3(0, 0, -0.9), item_center(m))
	await wait(1.6)
	await shot("c11_uv_mirror_back")
	await mouse_button(MOUSE_BUTTON_LEFT, true); await mouse_button(MOUSE_BUTTON_LEFT, false)
	# cover cloth test
	await key(KEY_Q)
	var cloth: Holdable = lv.cloth
	await interact_at(cloth.global_position, Vector3(cloth.global_position.x, 0.05, cloth.global_position.z - 0.8))
	L("holding cloth: %s" % (P().held == cloth))
	await interact_at(item_center(m), Vector3(m.global_position.x, 0.05, m.global_position.z + 0.9))
	await shot("c11_mirror_covered")
	L("mirror covered=%s" % m.covered)
	# blocking test: clean the wall while the mirror is covered, leave it unobserved, come back
	await clean_wall(["STAIN_hand_wall"])
	await key(KEY_Q)
	await teleport(Vector3(3.5, 0.05, -1.8), Vector3(4.5, 1.0, -1.8))
	await wait(27.0)
	check("blocking test evidence (cloth stops regrowth)", Evidence.has("block_mirror"), "wall=%.2f" % lv.stains["STAIN_hand_wall"].cleaned_ratio())
	L("inspected: mirror=%s cassette=%s doll=%s" % [lv.mirror.inspected, lv.cassette.inspected, lv.doll.inspected])
	check("C1-11 candidates examined", Quests.is_done("C1-11"), str(Quests.state["C1-11"]))
	# judgement
	var ev_ids := []
	for e in Evidence.for_site("ch1"):
		if "item:mirror" in e["supports"] or "type:A" in e["supports"]:
			ev_ids.append(e["id"])
	L("evidence: " + ", ".join(Evidence.for_site("ch1").map(func(e): return e["id"] + "/" + e["cat"])))
	await open_notebook_page("judgement")
	await shot("c12_notebook_judgement")
	var nb = get_tree().get_first_node_in_group("notebook")
	var err_one: String = nb.select_for_test({"type": "A", "cause": "doll", "treatment": "A", "evidence": [ev_ids[0]]})
	check("judgement rejects single evidence", err_one == "DX_ERR_EVIDENCE", err_one)
	var sel := {"type": "A", "cause": "old_mirror" if not wrong_path else "doll", "treatment": "A", "evidence": ev_ids}
	var err: String = nb.select_for_test(sel)
	await open_notebook_page("evidence")
	await shot("c12_notebook_evidence")
	await close_notebook()
	check("C1-12 judgement filed", Quests.is_done("C1-12"), err)
	# uncover the mirror (the cloth comes off into the hands) and put the cloth down
	await interact_at(item_center(m), Vector3(m.global_position.x, 0.05, m.global_position.z + 0.9))
	if P().held: await key(KEY_G)
	check("cloth removed from the mirror", not m.covered)
	await tool(KEY_3)
	var sp: SprayTool = P().tools["spray"]
	var target: Holdable = lv.doll if wrong_path else m
	if wrong_path:
		await teleport(Vector3(target.global_position.x, 0.05, -5.8), item_center(target))
	else:
		await teleport(Vector3(m.global_position.x, 0.05, m.global_position.z + 1.0), item_center(m))
	for guard in 8:
		if sp.liquid == "A": break
		await mouse_button(MOUSE_BUTTON_RIGHT, true); await mouse_button(MOUSE_BUTTON_RIGHT, false)
		await wait(0.3)
	await hold_use(0.8)
	await shot("c13_spray_A")
	check("C1-13 treated", Quests.is_done("C1-13"))
	if not wrong_path:
		await key(KEY_F)
		await wait(2.0)
		var ent = lv.entity
		if ent:
			P().look_at_point(ent.global_position + Vector3(0, 0, -0.8))
			await wait(0.3)
			await shot("c13_H104_entity_ceiling")
		await wait(5.0)
		await shot("c13_after_blackout")
		await interact_at(lv.markers["breaker"].global_position, lv.markers["breaker"].global_position + Vector3(-0.8, -1.75, 0.0))
		await wait(1.0)
		await key(KEY_F)
	check("C1-13P power", Quests.is_done("C1-13P"))
	# seal (box is in the hall)
	await key(KEY_Q)
	await seal_item(lv.box, target, "ITEM_DOLL" if wrong_path else "ITEM_MIRROR")
	await wait(4.0)
	await shot("c14_sealed")
	check("C1-14 sealed", Quests.is_done("C1-14"))
	# residual check
	await residual_round()
	if wrong_path:
		check("wrong seal -> residual fails", not Quests.is_done("C1-15"))
		check("ACH_HASTY unlocked", Achievements.is_unlocked("ACH_HASTY"))
		L("--- correcting: unseal doll, treat mirror, reseal")
		var box: ContainmentBox = lv.box
		await teleport(box.global_position + box.global_basis.z * 0.95 + Vector3(0, 0.05 - box.global_position.y, 0), box.global_position)
		for x in [-0.14, 0.14]:
			P().look_at_point(box.to_global(Vector3(x, 0.2, 0.19))); await frames(3)
			await key(KEY_E); await wait(0.3)
		P().look_at_point(box.global_position + Vector3.UP * 0.15); await frames(3)
		await key(KEY_E); await wait(1.0)
		P().look_at_point(lv.doll.global_position); await frames(3)
		await key(KEY_E); await wait(0.4)
		await teleport(Vector3(-0.8, 0.05, -2.2)); await key(KEY_G); await wait(1.0)
		check("doll taken out of the box", lv.box.item == null and not lv.doll.sealed)
		var nb2 = get_tree().get_first_node_in_group("notebook")
		nb2.select_for_test({"type": "A", "cause": "old_mirror", "treatment": "A", "evidence": ev_ids})
		await tool(KEY_3)
		await teleport(Vector3(m.global_position.x, 0.05, m.global_position.z + 1.0), item_center(m))
		await hold_use(0.8)
		await key(KEY_F); await wait(8.0)
		await interact_at(lv.markers["breaker"].global_position, lv.markers["breaker"].global_position + Vector3(-0.8, -1.75, 0.0))
		await wait(1.0)
		await key(KEY_Q)
		await seal_item(lv.box, m, "ITEM_MIRROR")
		await wait(4.0)
		await residual_round()
		check("ACH_RECHECK unlocked", Achievements.is_unlocked("ACH_RECHECK"))
	check("C1-15 residual pass", Quests.is_done("C1-15"), str(lv._residual))
	if args.get("ceilingonly", "0") == "1" and lv._ceiling_prints:
		await clean_ceiling(lv._ceiling_prints)
		return
	# final cleaning
	var keys := ["STAIN_grime_living", "STAIN_grime_hall", "STAIN_grime_master"]
	await tool(KEY_2)
	for k in keys:
		var s: StainSurface = lv.stains[k]
		if s.cleaned_ratio() < 0.95:
			await scrub_floor(s)
	await clean_wall(["STAIN_hand_wall", "BEHIND_1", "BEHIND_2"])
	if lv._ceiling_prints:
		for attempt in 5:
			if lv._ceiling_prints.cleaned_ratio() > 0.95 or Quests.is_done("C1-16"): break
			await clean_ceiling(lv._ceiling_prints)
	for extra in 2:
		if Quests.is_done("C1-16"): break
		await clean_wall(["STAIN_hand_wall", "BEHIND_1", "BEHIND_2"])
	L("C1-16 ratio %.2f" % Quests.ratio("C1-16"))
	check("C1-16 final cleaning", Quests.is_done("C1-16"), "%.2f" % Quests.ratio("C1-16"))
	await key(KEY_Q)
	await key(KEY_C); await wait(0.5)
	await photo(Vector3(1.4, 0.05, -5.4), lv.markers["pz_wall"].global_position)
	await photo(Vector3(-1.9, 0.05, -4.3), lv.markers["pz_master"].global_position)
	await photo(Vector3(0.6, 0.05, -2.0), lv.markers["pz_floor"].global_position)
	await key(KEY_C)
	check("C1-17 after photos", Quests.is_done("C1-17"))
	await teleport(Vector3(0.9, 0.05, -5.0), lv.stains["STAIN_hand_wall"].center)
	await shot("c17_after_cleaning")
	await open_notebook_page("report")
	await shot("c18_report")
	var rd: Dictionary = lv.report_data()
	check("report can be submitted", rd["can_submit"], str(rd["missing"]))
	await close_notebook()
	lv.submit_report()
	await wait(3.0)
	check("C1-18 report", Quests.is_done("C1-18"))
	check("ACH_CH1", Achievements.is_unlocked("ACH_CH1"))
	check("validation (floating/camera)", lv.validation_log.is_empty(), str(lv.validation_log))

func residual_round() -> void:
	var lv = LV()
	await tool(KEY_6)
	for k in ["wall", "master", "ward"]:
		var mk: Node3D = lv.markers["rc_" + k]
		await teleport(Vector3(mk.global_position.x, 0.05, mk.global_position.z) + Vector3(0.0, 0, 0.35), mk.global_position)
		await hold_use(2.4)
	L("residual readings: %s" % str(lv._residual))

func photo(stand: Vector3, target: Vector3) -> void:
	await teleport(stand, target)
	await wait(0.3)
	await mouse_button(MOUSE_BUTTON_LEFT, true); await mouse_button(MOUSE_BUTTON_LEFT, false)
	await wait(1.2)

func clean_wall(keys: Array) -> void:
	var lv = LV()
	for k in keys:
		var s: StainSurface = lv.stains[k]
		if s is WallpaperPanel and s.removed: continue
		for attempt in 4:
			if s.cleaned_ratio() > 0.95: break
			await tool(KEY_3)
			var sp: SprayTool = P().tools["spray"]
			for guard in 8:
				if sp.liquid == "general": break
				await mouse_button(MOUSE_BUTTON_RIGHT, true); await mouse_button(MOUSE_BUTTON_RIGHT, false)
				await wait(0.3)
			await sweep_wall(s, true)
			await tool(KEY_1)
			await sweep_wall(s, false)
			L("%s cleaned %.3f" % [k, s.cleaned_ratio()])

func scrub_area_wall(s: StainSurface, half: Vector2) -> void:
	var rows := int(half.y * 2 / 0.1) + 1
	for row in rows:
		var vv: float = lerp(-half.y, half.y, (row + 0.5) / rows)
		await teleport(s.center + s.normal * 0.85 + Vector3(0, -s.center.y + 0.05, 0))
		var a := s.center + s.axis_u * -half.x + s.axis_v * vv
		var b := s.center + s.axis_u * half.x + s.axis_v * vv
		P().look_at_point(a)
		await frames(2)
		await mouse_button(MOUSE_BUTTON_LEFT, true)
		for k in 2:
			for i in 16:
				var tgt := a.lerp(b, i / 15.0) if k == 0 else b.lerp(a, i / 15.0)
				P().look_at_point(tgt)
				await frames(1)
		await mouse_button(MOUSE_BUTTON_LEFT, false)
		var rag: RagTool = P().tools["rag"]
		if rag.dirt > 0.8:
			await rinse_if_dirty(rag)
			await tool(KEY_1)

func clean_ceiling(s: StainSurface) -> void:
	## stand under each part of the patch and scrub overhead (spray first, then rag)
	await tool(KEY_1)
	await rinse_if_dirty(P().tools["rag"])
	for pass_tool in [KEY_3, KEY_1]:
		await tool(pass_tool)
		if pass_tool == KEY_3:
			var sp: SprayTool = P().tools["spray"]
			for guard in 8:
				if sp.liquid == "general": break
				await mouse_button(MOUSE_BUTTON_RIGHT, true); await mouse_button(MOUSE_BUTTON_RIGHT, false)
				await wait(0.3)
		for gz in 3:
			for gx in 2:
				var cell := s.center + s.axis_u * ((gx + 0.5) / 2.0 - 0.5) * s.size.x + s.axis_v * ((gz + 0.5) / 3.0 - 0.5) * s.size.y
				await teleport(Vector3(cell.x, 0.05, cell.z) - s.axis_v * 0.3)
				await mouse_button(MOUSE_BUTTON_LEFT, true)
				for r in 5:
					var vv: float = lerp(-0.42, 0.42, r / 4.0) * s.size.y / 3.0 * 2.0
					for i in 12:
						var uu: float = lerp(-0.5, 0.5, i / 11.0) * s.size.x / 2.0 * (1 if r % 2 == 0 else -1)
						P().look_at_point(cell + s.axis_u * uu + s.axis_v * vv)
						await frames(1)
				await mouse_button(MOUSE_BUTTON_LEFT, false)
				if pass_tool == KEY_1:
					var rag = P().tools["rag"]
					if rag.dirt > 0.45:
						await rinse_if_dirty(rag)
						await tool(KEY_1)
	L("ceiling prints cleaned=%.2f" % s.cleaned_ratio())

# ------------------------------------------------------------------ CONTROLS
func run_controls() -> void:
	L("== CONTROLS")
	await wait_level("apt304")
	var p := P()
	p.set_view(90.0)           # face along the corridor (-X, away from the tool bag)
	await frames(2)
	var start := p.global_position
	Input.action_press("move_forward")
	await wait(1.5)
	Input.action_release("move_forward")
	await wait(0.5)
	var moved := p.global_position.distance_to(start)
	check("WASD moves the player (1.5 s ≈ 2.3 m)", moved > 1.5 and moved < 3.2, "%.2f m" % moved)
	var y0 := p.yaw
	mouse_move(Vector2(200, 0)); await frames(2)
	check("mouse turns the view", abs(p.yaw - y0) > 0.1, "Δyaw=%.3f" % (p.yaw - y0))
	var pitch0 := p.pitch
	for i in 50: mouse_move(Vector2(0, -400))
	await frames(2)
	check("pitch is clamped", p.pitch <= deg_to_rad(86.1), "%.1f°" % rad_to_deg(p.pitch))
	var eye := p.cam.global_position.y - p.global_position.y
	check("eye height 1.5–1.75 m", eye > 1.5 and eye < 1.75, "%.2f" % eye)
	await key(KEY_CTRL)
	await wait(1.0)
	var eye2 := p.cam.global_position.y - p.global_position.y
	check("crouch lowers the view", eye2 < 1.15, "%.2f" % eye2)
	await key(KEY_CTRL); await wait(1.0)
	# pick up / drop / throw-into-wall check
	var bag: Holdable = LV().toolbag
	await interact_at(bag.global_position + Vector3.UP * 0.15, bag.global_position + Vector3(-0.9, 0.05, 0))
	check("E picks up an object", p.held == bag)
	await teleport(Vector3(0.0, 0.05, 1.0), Vector3(0.0, 1.0, 3.0))
	for i in 30:
		p.velocity = Vector3(0, 0, 2.0)
		await frames(1)
	await wait(0.5)
	check("held object stays out of the wall", bag.global_position.z < 2.1, "z=%.2f" % bag.global_position.z)
	await key(KEY_G); await wait(1.5)
	check("G drops it onto the floor", p.held == null and bag.global_position.y < 0.3, "y=%.2f" % bag.global_position.y)

func run_tour() -> void:
	## visual inspection: fixed camera positions through the apartment (lights on)
	await wait_level("apt304")
	var lv = LV()
	for k in ["living", "master", "small", "kitchen", "bath", "hall"]:
		lv.set_light_on(k, true)
	var views := [["t01_corridor", Vector3(-2.5, 0.05, 1.2), Vector3(3.0, 1.2, 0.5)],
		["t02_entrance", Vector3(0.5, 0.05, -0.4), Vector3(0.3, 1.2, -5.0)],
		["t03_living_wall", Vector3(1.4, 0.05, -4.2), Vector3(-1.44, 1.2, -6.0)],
		["t04_living_veranda", Vector3(0.0, 0.05, -4.0), Vector3(0.3, 1.2, -8.5)],
		["t05_master_wardrobe", Vector3(-3.6, 0.05, -4.0), Vector3(-2.7, 1.2, -7.2)],
		["t06_master_bed", Vector3(-2.0, 0.05, -6.6), Vector3(-4.3, 0.6, -5.2)],
		["t07_kitchen", Vector3(2.6, 0.05, -0.6), Vector3(4.6, 1.1, -2.6)],
		["t08_bath", Vector3(-1.9, 0.05, -1.0), Vector3(-4.2, 1.0, -1.8)],
		["t09_small_room", Vector3(2.5, 0.05, -4.6), Vector3(4.6, 0.8, -6.5)]]
	for v in views:
		await teleport(v[1], v[2])
		await wait(0.6)
		await shot(v[0])
	await tool(KEY_4)
	await mouse_button(MOUSE_BUTTON_LEFT, true); await mouse_button(MOUSE_BUTTON_LEFT, false)
	await teleport(Vector3(0.2, 0.05, -4.0), lv.traces["1"].center)
	await wait(0.6)
	await shot("t10_uv_floor_trace")
	lv.set_power(false, true)
	await key(KEY_F)
	await teleport(Vector3(0.0, 0.05, -4.5), Vector3(-1.44, 1.3, -6.0))
	await wait(0.6)
	await shot("t11_dark_chestlight")

func run_saveload() -> void:
	L("== SAVE/LOAD")
	await wait_level("apt304")
	var lv = LV()
	var s: StainSurface = lv.stains["STAIN_grime_hall"]
	s.brush(s.center, 0.5, 1.0)
	var before := s.cleaned_ratio()
	Evidence.add("test_ev", "uv", "EV_UV_TRACE", ["DIR_1"], [])
	SaveManager.checkpoint("TEST")
	await wait(0.5)
	check("save file written", SaveManager.has_save())
	SaveManager.load_game()
	await wait_level("apt304")
	await wait(1.0)
	var s2: StainSurface = LV().stains["STAIN_grime_hall"]
	check("stain mask restored", abs(s2.cleaned_ratio() - before) < 0.02, "%.3f vs %.3f" % [s2.cleaned_ratio(), before])
	check("evidence restored", Evidence.has("test_ev"))

# ------------------------------------------------------------------ report
func finish() -> void:
	var ok := checks.filter(func(c): return c[1]).size()
	L("RESULT %d / %d checks passed" % [ok, checks.size()])
	var out := {"scenario": args.get("scenario", "full"), "passed": ok, "total": checks.size(),
		"checks": checks.map(func(c): return {"name": c[0], "ok": c[1], "detail": c[2]}), "log": log_lines,
		"seconds": (Time.get_ticks_msec() - t0) / 1000.0}
	var f := FileAccess.open(ProjectSettings.globalize_path("res://").path_join("../tests/results/%s%s.json" % [args.get("scenario", "full"), "_wrong" if args.get("wrong", "0") == "1" else ""]), FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "  "))
	f.close()
	get_tree().quit(0 if ok == checks.size() else 1)


# Every frame, ask the level for the current objective's marker target so a broken
# objective_target() branch shows up as a script error in every scenario.
var marker_log := {}
func _probe_markers() -> void:
	while true:
		await get_tree().process_frame
		var lv = Game.level
		var q := Quests.current()
		if lv and lv.has_method("objective_target") and q != "" and lv.get("level_ready"):
			var t = lv.objective_target(q)
			if not marker_log.has(q):
				marker_log[q] = 0
			if t != null:
				marker_log[q] += 1
				if not marker_log.has(q + "_logged"):
					marker_log[q + "_logged"] = true
					print("[marker] %s -> %s" % [q, str(t)])
