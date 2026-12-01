extends Node3D
class_name Tool
## Base class for hand-less equipment. Only the device itself is drawn, anchored to the camera
## (lower right), with sway/bob, a retract when close to walls, and per-tool work poses.

var tool_id := ""
var name_key := ""
var slot := 0
var model_path := ""
var rest_pos := Vector3(0.22, -0.2, -0.42)
var rest_rot := Vector3.ZERO           # degrees
var model_scale := 1.0
var requires_flag := "bag_deployed"
var slow_while_using := false
var player: Player
var model: Node3D
var using := false
var work_offset := Vector3.ZERO        # added to rest pose (tool animations)
var work_rot := Vector3.ZERO
var free_world := false                # true while the tool is placed in the world (rag on wall, mop on floor)
var _sway := Vector2.ZERO
var _equip_t := 0.0
var _tw: Tween
var _shown := false

func _ready() -> void:
	if model_path != "":
		model = load(model_path).instantiate()
		model.scale = Vector3.ONE * model_scale
		add_child(model)
		for m in model.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position = rest_pos
	rotation_degrees = rest_rot
	_tool_ready()

func _tool_ready() -> void:
	pass

func equip() -> void:
	visible = true
	_shown = true
	free_world = false
	if _tw: _tw.kill()
	position = rest_pos + Vector3(0.05, -0.28, 0.12)
	rotation_degrees = rest_rot + Vector3(-25, 0, 10)
	_equip_t = 0.0
	_on_equip()

func unequip() -> void:
	if using:
		use_end()
	_shown = false
	_on_unequip()
	free_world = false
	if _tw: _tw.kill()
	_tw = create_tween()
	_tw.tween_property(self, "position", rest_pos + Vector3(0.05, -0.3, 0.12), 0.18)
	_tw.tween_callback(func(): if not _shown: visible = false)

func _on_equip() -> void: pass
func _on_unequip() -> void: pass
func use_start() -> void: using = true
func use_end() -> void: using = false
func alt_use() -> void: pass
func hud_status() -> String: return ""
func context_prompt() -> String: return ""

func _process(delta: float) -> void:
	if not visible or player == null:
		return
	_equip_t = min(1.0, _equip_t + delta * 5.0)
	_tool_process(delta)
	if free_world:
		return
	# sway from mouse look and bob from walking
	var md := player.mouse_delta
	_sway = _sway.lerp(Vector2(clamp(-md.x * 0.0009, -0.03, 0.03), clamp(md.y * 0.0009, -0.03, 0.03)), delta * 8.0)
	var hv := Vector2(player.velocity.x, player.velocity.z).length()
	var bob = Vector3(cos(player._bob) * 0.006, -abs(sin(player._bob)) * 0.008, 0) * clamp(hv / 1.5, 0, 1.5) * float(Settings.get_v("screen_shake"))
	var target = rest_pos + work_offset + Vector3(_sway.x, _sway.y, 0) + bob
	# retract when the camera is close to a wall so the device never clips into geometry
	var hit := player.aim(0.75, 1)
	if not hit.is_empty():
		var d: float = player.cam.global_position.distance_to(hit.position)
		var pull: float = clamp(0.72 - d, 0.0, 0.5)
		target += Vector3(0.03, -0.08, 0.6) * pull
	var k: float = 1.0 - pow(0.0005, delta)
	position = position.lerp(target, max(k, 0.0) if _equip_t >= 1.0 else delta * 12.0)
	rotation_degrees = rotation_degrees.lerp(rest_rot + work_rot + Vector3(_sway.y * 200.0, _sway.x * 200.0, 0), min(1.0, delta * 12.0))

func _tool_process(_delta: float) -> void:
	pass

func screen_label(text_size := 32, color := Color(0.7, 1.0, 0.8)) -> Label3D:
	## places a Label3D on the model's "Screen" mesh (devices show their own readings)
	var scr: Node3D = model.find_child("Screen", true, false) if model else null
	var l := Label3D.new()
	l.font = load("res://assets/fonts/NotoSansCJK-Bold.ttc")
	l.font_size = text_size
	l.pixel_size = 0.00028
	l.modulate = color
	l.outline_size = 0
	l.no_depth_test = false
	l.shaded = false
	l.double_sided = false
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.render_priority = 3
	if scr:
		scr.add_child(l)
		l.position = Vector3(0, 0, 0.0015)
	else:
		model.add_child(l)
	return l

func set_screen_glow(on: bool, energy := 1.2) -> void:
	var scr: MeshInstance3D = model.find_child("Screen", true, false) if model else null
	if scr == null:
		return
	var m := scr.get_active_material(0)
	if m is StandardMaterial3D:
		var mm: StandardMaterial3D = m.duplicate() if not scr.has_meta("dup") else m
		mm.emission_enabled = true
		mm.emission_energy_multiplier = energy if on else 0.0
		scr.set_surface_override_material(0, mm)
		scr.set_meta("dup", true)

func ground_point(p: Vector3) -> Vector3:
	## world->local helper used when tools are placed in the world
	return p
