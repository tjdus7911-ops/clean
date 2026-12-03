extends Node3D
class_name LevelBase
## Common level setup: imports the Blender level, converts naming conventions into gameplay
## objects, sets lighting/environment, power control, UI, saving of world state.

var world: Node3D
var markers := {}               # name (without M_) -> Node3D
var doors := {}                 # id -> Door
var stains := {}                # name -> StainSurface
var traces := {}                # id -> UVTrace
var items := {}                 # item_id -> Holdable
var lights: Array = []          # [{light, fixture_meshes, base_energy}]
var lamp_mats: Array = []
var power_on := true
var player: Player
var hud: Node
var notebook: Node
var env: Environment
var we: WorldEnvironment
var site_id := ""
var level_ready := false
var ambient_c := 19.0

func level_glb() -> String:
	return ""

func _ready() -> void:
	Game.level = self
	world = load(level_glb()).instantiate()
	world.name = "World"
	add_child(world)
	_scan(world)
	_setup_environment()
	_setup_lights()
	_spawn_player()
	_setup_ui()
	setup_level()
	await get_tree().physics_frame
	await get_tree().physics_frame
	for k in stains:
		stains[k].exclude_occluded()
	var pend := SaveManager.take_pending()
	if not pend.is_empty():
		deserialize_state(pend)
	Fade.fade_in(1.0)
	await start_level(not pend.is_empty())
	level_ready = true
	_validate_scene()

# ------------------------------------------------------------------ overridables
func setup_level() -> void: pass
func start_level(_from_save: bool) -> void: pass

# ------------------------------------------------------------------ import conventions
func _scan(root: Node) -> void:
	var todo := [root]
	var found := []
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		for c in n.get_children(): todo.append(c)
		found.append(n)
	for n in found:
		var nm := String(n.name)
		if nm.begins_with("M_"):
			markers[nm.substr(2)] = n
		elif nm.begins_with("DOOR_") or nm.begins_with("WDOOR_") or nm.begins_with("FAKE_"):
			_make_door(n)
		elif n is MeshInstance3D and (nm.begins_with("STAIN_") or nm.begins_with("WP_") or nm.begins_with("BEHIND_") or nm.begins_with("UVT_")):
			_make_surface(n)
		elif n is MeshInstance3D:
			_fix_material(n)

func _fix_material(mi: MeshInstance3D) -> void:
	for i in mi.get_surface_override_material_count():
		var m := mi.mesh.surface_get_material(i)
		if m is StandardMaterial3D:
			var nm := String(m.resource_name)
			if nm.begins_with("LampDiffuser") or nm.begins_with("Tube"):
				var mm: StandardMaterial3D = m.duplicate()
				mm.emission_enabled = true
				mm.emission = Color(1, 0.95, 0.85)
				mm.emission_energy_multiplier = 2.5
				mi.set_surface_override_material(i, mm)
				lamp_mats.append(mm)
			elif nm.begins_with("Screen"):
				var mm2: StandardMaterial3D = m.duplicate()
				mm2.emission_enabled = true
				mm2.emission = Color(0.55, 0.65, 0.7)
				mm2.emission_energy_multiplier = 0.6
				mi.set_surface_override_material(i, mm2)
			elif nm.begins_with("NightSky"):
				var mm3: StandardMaterial3D = m.duplicate()
				mm3.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mm3.albedo_color = Color(0.015, 0.02, 0.035)
				mi.set_surface_override_material(i, mm3)
			elif nm.begins_with("Glass"):
				var g: StandardMaterial3D = m.duplicate()
				g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				g.albedo_color = Color(0.5, 0.58, 0.62, 0.16)
				g.roughness = 0.04
				g.metallic_specular = 0.9
				mi.set_surface_override_material(i, g)
			elif nm.begins_with("MirrorSilver") or nm.begins_with("MirrorGlass"):
				var mg: StandardMaterial3D = m.duplicate()
				mg.metallic = 1.0; mg.roughness = 0.02
				mi.set_surface_override_material(i, mg)

func _make_door(n: Node3D) -> void:
	var nm := String(n.name)
	var d := Door.new()
	d.name = nm
	var parent := n.get_parent()
	var xf := n.transform
	parent.add_child(d)
	d.transform = xf
	var aabb := AABB()
	var first := true
	for c in n.get_children():
		c.reparent(d, false)
	for m in d.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var a: AABB = mi.transform * mi.get_aabb()
		if "slab" in String(mi.name) or first:
			aabb = a if first else aabb.merge(a)
			first = false
	n.queue_free()
	if nm.begins_with("FAKE_"):
		d.door_id = nm.substr(5)
		d.locked = true
		d.locked_key = "PROMPT_NOT_MY_JOB"
		d.setup(aabb)
		doors[nm] = d
		return
	d.door_id = nm.substr(nm.find("_") + 1)
	if nm.begins_with("WDOOR_"):
		d.open_angle = -115.0 if d.door_id == "L" else 115.0
		d.sound_open = "wardrobe_open"; d.sound_close = "wardrobe_close"
		d.door_id = "ward_" + d.door_id
	d.setup(aabb)
	doors[d.door_id] = d

func _surface_points(mi: MeshInstance3D) -> Array:
	var arr := mi.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var pts := PackedVector3Array()
	for v in verts:
		pts.append(mi.global_transform * v)
	var n := (mi.global_transform.basis * norms[0]).normalized()
	return [pts, n]

func _make_surface(mi: MeshInstance3D) -> void:
	var nm := String(mi.name)
	var pn := _surface_points(mi)
	mi.visible = false
	if nm.begins_with("UVT_"):
		var t := UVTrace.new()
		t.name = nm
		t.trace_id = nm.substr(4)
		add_child(t)
		t.setup(pn[0], pn[1])
		traces[t.trace_id] = t
		return
	var s: StainSurface
	if nm.begins_with("WP_"):
		s = WallpaperPanel.new()
		s.kind = "hand"; s.stubborn = true; s.tool_type = "rag"; s.px_per_m = 64
	elif nm.begins_with("BEHIND_"):
		s = BehindPanel.new()
		s.kind = "hand_long"; s.anomalous = true; s.tool_type = "rag"; s.px_per_m = 64
	else:
		s = StainSurface.new()
		var parts := nm.split("_")
		s.kind = parts[1]
		match s.kind:
			"hand":
				s.tool_type = "rag"; s.stubborn = true; s.px_per_m = 72
			"grime":
				s.tool_type = "mop"; s.stubborn = false; s.px_per_m = 28
			"coffee":
				s.tool_type = "mop"; s.stubborn = false; s.px_per_m = 48
	s.name = nm
	s.seed_value = nm.hash() & 0xffff
	add_child(s)
	s.setup_from_points(pn[0], pn[1], 0.001)
	stains[nm] = s

# ------------------------------------------------------------------ environment / lights
func _setup_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.0, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.44, 0.5)
	env.ambient_light_energy = 0.06
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0 * float(Settings.get_v("brightness"))
	env.ssao_enabled = Settings.get_v("quality") >= 1
	env.ssao_radius = 0.8
	env.ssao_intensity = 1.6
	env.ssil_enabled = Settings.get_v("quality") >= 2
	env.ssil_intensity = 0.6
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.04
	env.fog_enabled = false
	env.volumetric_fog_enabled = Settings.get_v("quality") >= 2
	env.volumetric_fog_density = 0.012
	env.volumetric_fog_albedo = Color(0.8, 0.8, 0.85)
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.86
	env.adjustment_contrast = 1.06
	we = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	Settings.changed.connect(func(): env.tonemap_exposure = float(Settings.get_v("brightness")))

func light_spec(_name: String) -> Dictionary:
	## per-level override: {"color": Color, "energy": float, "range": float, "shadow": bool}
	return {"color": Color(1.0, 0.92, 0.8), "energy": 1.6, "range": 6.0, "shadow": true}

func _setup_lights() -> void:
	for k in markers:
		if not k.begins_with("L_"):
			continue
		var spec := light_spec(k.substr(2))
		if spec.is_empty():
			continue
		var l := OmniLight3D.new()
		l.name = "Light_" + k
		l.light_color = spec["color"]
		l.light_energy = spec["energy"]
		l.omni_range = spec["range"]
		l.omni_attenuation = 1.4
		l.shadow_enabled = spec.get("shadow", true)
		l.shadow_bias = 0.05
		l.light_volumetric_fog_energy = 0.3
		add_child(l)
		l.global_position = (markers[k] as Node3D).global_position
		lights.append({"light": l, "base": spec["energy"], "name": k.substr(2), "on": spec.get("on", true)})
		l.visible = spec.get("on", true)
		# one interior reflection probe per lit room (mirrors, glass, wet floors)
		if spec.get("probe", true) and Settings.get_v("quality") >= 1:
			var rp := ReflectionProbe.new()
			rp.size = spec.get("probe_size", Vector3(3.6, 2.4, 4.2))
			rp.interior = true
			rp.box_projection = true
			rp.update_mode = ReflectionProbe.UPDATE_ONCE
			rp.max_distance = 8.0
			add_child(rp)
			rp.global_position = Vector3(l.global_position.x, 1.2, l.global_position.z)

func set_power(on: bool, silent := false) -> void:
	power_on = on
	for e in lights:
		(e["light"] as OmniLight3D).visible = on and e["on"]
	for m in lamp_mats:
		(m as StandardMaterial3D).emission_energy_multiplier = 2.5 if on else 0.0
	if not silent:
		Audio.play("power_down" if not on else "power_up", null, -2.0)

func set_light_on(name_: String, on: bool) -> void:
	for e in lights:
		if e["name"] == name_:
			e["on"] = on
			(e["light"] as OmniLight3D).visible = on and power_on

func flicker(duration := 1.2, names := []) -> void:
	## light flicker event (respects "reduce flicker" accessibility option)
	var reduce: bool = Settings.get_v("reduce_flicker")
	var t := 0.0
	Audio.play("light_buzz", player.global_position + Vector3.UP, -6.0)
	while t < duration:
		var dt := randf_range(0.05, 0.14) * (3.0 if reduce else 1.0)
		for e in lights:
			if names.is_empty() or e["name"] in names:
				var l: OmniLight3D = e["light"]
				l.light_energy = e["base"] * (randf_range(0.05, 0.4) if randf() < 0.5 else 1.0) if not reduce else e["base"] * 0.6
		await get_tree().create_timer(dt).timeout
		t += dt
	for e in lights:
		(e["light"] as OmniLight3D).light_energy = e["base"]

# ------------------------------------------------------------------ player / UI
func _spawn_player() -> void:
	player = Player.new()
	player.name = "Player"
	add_child(player)
	var sp: Node3D = markers.get("spawn")
	if sp:
		player.global_position = sp.global_position + Vector3.UP * 0.05
		player.set_view(sp.global_rotation_degrees.y)

func _setup_ui() -> void:
	hud = load("res://scripts/ui/hud.gd").new()
	add_child(hud)
	notebook = load("res://scripts/ui/notebook.gd").new()
	add_child(notebook)
	add_child(load("res://scripts/ui/pause_menu.gd").new())
	add_child(load("res://scripts/ui/controls_guide.gd").new())
	add_child(load("res://scripts/ui/label_dialog.gd").new())

func give_all_tools(list := ["rag", "mop", "spray", "uv", "thermo", "analyzer", "scraper", "recorder", "camera"]) -> void:
	var map := {"rag": RagTool, "mop": MopTool, "spray": SprayTool, "uv": UVTool, "thermo": ThermometerTool,
		"analyzer": AnalyzerTool, "scraper": ScraperTool, "recorder": RecorderTool, "camera": CameraTool}
	for id in list:
		if not player.has_tool(id):
			player.give_tool(map[id].new())

func spawn_item(id: String, glb: String, nkey: String, at: Node3D, mass := 0.5, yaw_deg := 0.0) -> Holdable:
	var h := Holdable.create(id, glb, nkey, mass)
	add_child(h)
	var aabb: AABB = h.get_meta("aabb")
	h.global_position = at.global_position + Vector3.UP * (-aabb.position.y + 0.003)
	h.rotation_degrees.y = yaw_deg
	h.home = h.global_transform
	items[id] = h
	return h

# ------------------------------------------------------------------ photo zones
func photo_zone_defs() -> Dictionary:
	## zone -> {"marker": name, "max_dist": m}
	return {}

func photo_tags(cam: Camera3D) -> Dictionary:
	var zones := []
	var vp := cam.get_viewport().get_visible_rect().size
	for z in photo_zone_defs():
		var d: Dictionary = photo_zone_defs()[z]
		var m: Node3D = markers.get(d["marker"])
		if m == null:
			continue
		var p := m.global_position
		if cam.is_position_behind(p):
			continue
		var sp := cam.unproject_position(p)
		var c := sp / vp
		if c.x < 0.2 or c.x > 0.8 or c.y < 0.15 or c.y > 0.85:
			continue
		var dist := cam.global_position.distance_to(p)
		if dist > d.get("max_dist", 5.0) or dist < d.get("min_dist", 0.5):
			continue
		var q := PhysicsRayQueryParameters3D.create(cam.global_position, p, 1)
		q.exclude = [player.get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and hit.position.distance_to(p) > 0.35:
			continue
		zones.append(z)
	return {"zones": zones, "tags": extra_photo_tags(cam)}

func extra_photo_tags(_cam: Camera3D) -> Array:
	return []

# ------------------------------------------------------------------ save / load
func serialize_state() -> Dictionary:
	var d := {"player": [player.global_position.x, player.global_position.y, player.global_position.z, player.yaw, player.pitch],
		"stains": {}, "items": {}, "doors": {}, "extra": serialize_extra()}
	for k in stains:
		d["stains"][k] = stains[k].serialize()
	for k in items:
		d["items"][k] = items[k].serialize()
	for k in doors:
		d["doors"][k] = doors[k].serialize()
	d["tools"] = player.tools.keys()
	return d

func deserialize_state(d: Dictionary) -> void:
	for k in d.get("stains", {}):
		if stains.has(k): stains[k].deserialize(d["stains"][k])
	for k in d.get("items", {}):
		if items.has(k): items[k].deserialize(d["items"][k])
	for k in d.get("doors", {}):
		if doors.has(k): doors[k].deserialize(d["doors"][k])
	give_all_tools(d.get("tools", []))
	var p: Array = d.get("player", [])
	if p.size() == 5:
		player.global_position = Vector3(p[0], p[1], p[2])
		player.yaw = p[3]; player.pitch = p[4]
		player.rotation.y = p[3]; player.head.rotation.x = p[4]
	deserialize_extra(d.get("extra", {}))

func serialize_extra() -> Dictionary: return {}
func deserialize_extra(_d: Dictionary) -> void: pass

# ------------------------------------------------------------------ validation (runs every load)
var validation_log: Array = []
func _validate_scene() -> void:
	## Guards against the defects seen in earlier projects: floating props, camera height, z-fighting.
	await get_tree().create_timer(1.5).timeout
	validation_log.clear()
	for k in items:
		var h: Holdable = items[k]
		if not h.visible or h.freeze:
			continue
		var aabb: AABB = h.get_meta("aabb")
		var q := PhysicsRayQueryParameters3D.create(h.global_position + Vector3.UP * 0.05, h.global_position + Vector3.DOWN * 0.3, 1 | 4)
		q.exclude = [h.get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		var gap: float = 999.0 if hit.is_empty() else (h.global_position.y + aabb.position.y) - hit.position.y
		if gap > 0.03:
			validation_log.append("FLOATING item %s gap=%.3f" % [k, gap])
		if h.global_position.y < h.home.origin.y - 0.25 and h.home.origin.y > 0.3:
			validation_log.append("FELL item %s from %.2f to %.2f (missing support collision)" % [k, h.home.origin.y, h.global_position.y])
	var eye := player.cam.global_position.y - player.global_position.y
	if eye < 1.5 or eye > 1.75:
		validation_log.append("CAMERA eye height %.2f" % eye)
	for msg in validation_log:
		push_warning("[validate] " + msg)
