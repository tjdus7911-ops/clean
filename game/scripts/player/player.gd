extends CharacterBody3D
class_name Player
## First-person player WITHOUT a body or hands: only the equipped tool / held object is visible.

signal prompt_changed(text: String)
signal tool_changed(tool_id: String)
signal held_changed(item: Node)

const EYE_STAND := 1.62
const EYE_CROUCH := 1.02
const WALK := 1.55
const SPRINT := 3.1
const CROUCH_SPEED := 0.85
const INTERACT_DIST := 2.1

var head: Node3D
var cam: Camera3D
var tool_root: Node3D
var hold_point: Node3D
var chest_light: SpotLight3D
var col_shape: CollisionShape3D

var yaw := 0.0
var pitch := 0.0
var look_scale := 1.0          # tools reduce this while working (wiping) or set 0 (peeling)
var mouse_delta := Vector2.ZERO  # mouse motion of the current render frame (read by tools)
var _mouse_accum := Vector2.ZERO
var crouching := false
var eye := EYE_STAND
var _step_dist := 0.0
var _bob := 0.0
var _prompt := ""
var input_locked := false        # cutscenes
var look_locked := false

var tools := {}                  # id -> Tool
var tool_order: Array = []
var current_tool: Node = null
var held: RigidBody3D = null
var _held_rot_mode := false
var _inspecting := false
var _inspect_rot := Basis()
var _focus: Node = null          # current interactable under crosshair
var surface := "jangpan"

func _ready() -> void:
	Game.player = self
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1 | 4
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(50)
	col_shape = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.75
	col_shape.shape = cap
	col_shape.position.y = 0.875
	add_child(col_shape)
	head = Node3D.new(); head.name = "Head"; head.position.y = EYE_STAND
	add_child(head)
	cam = Camera3D.new(); cam.name = "Camera"
	cam.near = 0.02; cam.far = 80.0
	cam.fov = Settings.get_v("fov")
	head.add_child(cam)
	cam.current = true
	tool_root = Node3D.new(); tool_root.name = "Tools"
	cam.add_child(tool_root)
	hold_point = Node3D.new(); hold_point.name = "HoldPoint"; hold_point.position = Vector3(0.0, -0.12, -0.62)
	cam.add_child(hold_point)
	chest_light = SpotLight3D.new()
	chest_light.name = "ChestLight"
	chest_light.position = Vector3(0.12, -0.32, -0.05)
	chest_light.spot_range = 14.0
	chest_light.spot_angle = 34.0
	chest_light.spot_angle_attenuation = 0.9
	chest_light.spot_attenuation = 1.2
	chest_light.light_energy = 2.2
	chest_light.light_color = Color(1.0, 0.95, 0.86)
	chest_light.shadow_enabled = true
	chest_light.light_volumetric_fog_energy = 0.4
	chest_light.visible = false
	cam.add_child(chest_light)
	Settings.changed.connect(func(): cam.fov = Settings.get_v("fov"))
	if not Game.autotest:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func set_view(y_deg: float, p_deg := 0.0) -> void:
	yaw = deg_to_rad(y_deg); pitch = deg_to_rad(p_deg)
	rotation.y = yaw; head.rotation.x = pitch

func look_at_point(p: Vector3) -> void:
	## used by cutscenes and the automated play test
	var from := cam.global_position
	var d := (p - from)
	yaw = atan2(-d.x, -d.z)
	pitch = clamp(atan2(d.y, Vector2(d.x, d.z).length()), deg_to_rad(-85), deg_to_rad(85))
	rotation.y = yaw; head.rotation.x = pitch

# ------------------------------------------------------------------ input
func _unhandled_input(event: InputEvent) -> void:
	if Game.is_input_blocked() or input_locked:
		return
	if event is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Game.autotest):
		var rel: Vector2 = event.relative
		_mouse_accum += rel
		if _held_rot_mode or _inspecting:
			_inspect_rot = Basis(Vector3.UP, rel.x * 0.006) * Basis(Vector3.RIGHT, rel.y * 0.006) * _inspect_rot
			return
		if look_locked:
			return
		var s: float = Settings.get_v("sensitivity") * 0.01 * look_scale
		yaw -= rel.x * s
		pitch -= rel.y * s * (-1.0 if Settings.get_v("invert_y") else 1.0)
		pitch = clamp(pitch, deg_to_rad(-86), deg_to_rad(86))
		rotation.y = yaw
		head.rotation.x = pitch
	elif event.is_action_pressed("interact"):
		_do_interact()
	elif event.is_action_pressed("flashlight"):
		chest_light.visible = not chest_light.visible
		Audio.play("flashlight_click", null, -8.0)
		Quests.poke_hint_clock()
	elif event.is_action_pressed("drop_item") and held:
		drop_held(true)
	elif event.is_action_pressed("holster"):
		equip("")
	elif event.is_action_pressed("camera_tool"):
		equip("camera" if (current_tool == null or current_tool.tool_id != "camera") else "")
	elif event.is_action_pressed("tool_next"):
		_cycle_tool(1)
	elif event.is_action_pressed("tool_prev"):
		_cycle_tool(-1)
	else:
		for i in range(1, 9):
			if event.is_action_pressed("tool_%d" % i):
				_equip_slot(i - 1)
	if event.is_action_pressed("use"):
		if held and not current_tool:
			return
		if current_tool:
			current_tool.use_start()
	elif event.is_action_released("use"):
		if current_tool:
			current_tool.use_end()
	if event.is_action_pressed("alt_use"):
		if held:
			_inspecting = true
			_inspect_rot = held.global_basis.orthonormalized()
		elif current_tool:
			current_tool.alt_use()
	elif event.is_action_released("alt_use"):
		_inspecting = false
	if event.is_action_pressed("rotate_item") and held:
		_held_rot_mode = true
		_inspect_rot = held.global_basis.orthonormalized()
	elif event.is_action_released("rotate_item"):
		_held_rot_mode = false

func _equip_slot(i: int) -> void:
	if i < tool_order.size():
		var id: String = tool_order[i]
		equip(id if (current_tool == null or current_tool.tool_id != id) else "")

func _cycle_tool(dir: int) -> void:
	if tool_order.is_empty() or held:
		return
	var idx := -1
	if current_tool:
		idx = tool_order.find(current_tool.tool_id)
	idx = wrapi(idx + dir, 0, tool_order.size())
	equip(tool_order[idx])

# ------------------------------------------------------------------ tools
func give_tool(t: Node) -> void:
	if tools.has(t.tool_id):
		return
	tools[t.tool_id] = t
	tool_order.append(t.tool_id)
	tool_order.sort_custom(func(a, b): return tools[a].slot < tools[b].slot)
	tool_root.add_child(t)
	t.player = self
	t.visible = false

func has_tool(id: String) -> bool:
	return tools.has(id)

func equip(id: String) -> void:
	if held and id != "":
		drop_held(true)
	if current_tool and current_tool.tool_id == id:
		return
	if id != "" and not tools.has(id):
		return
	if id != "" and tools[id].requires_flag != "" and not Game.flag(tools[id].requires_flag):
		Dialogue.say("", "MSG_TOOL_IN_BAG", 2.0)
		return
	if current_tool:
		current_tool.unequip()
	current_tool = tools.get(id, null)
	if current_tool:
		current_tool.equip()
		Audio.play("tool_equip", null, -12.0)
	look_scale = 1.0
	tool_changed.emit(id)

# ------------------------------------------------------------------ physics
func _physics_process(delta: float) -> void:
	var blocked := Game.is_input_blocked() or input_locked
	var dir := Vector3.ZERO
	if not blocked:
		var iv := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		dir = (transform.basis * Vector3(iv.x, 0, iv.y))
		if dir.length() > 1: dir = dir.normalized()
		if Input.is_action_just_pressed("crouch"):
			_set_crouch(not crouching)
	var speed := WALK
	if crouching: speed = CROUCH_SPEED
	elif not blocked and Input.is_action_pressed("sprint") and not held: speed = SPRINT
	if current_tool and current_tool.slow_while_using and current_tool.using:
		speed *= 0.5
	var target := dir * speed
	var accel := 10.0 if dir.length() > 0.01 else 12.0
	velocity.x = move_toward(velocity.x, target.x, accel * delta)
	velocity.z = move_toward(velocity.z, target.z, accel * delta)
	if not is_on_floor():
		velocity.y -= 9.8 * delta
	else:
		velocity.y = -0.5
	move_and_slide()
	# eye height (crouch) + subtle bob (respects screen-shake setting)
	var want := EYE_CROUCH if crouching else EYE_STAND
	eye = move_toward(eye, want, delta * 2.8)
	var hv := Vector2(velocity.x, velocity.z).length()
	if hv > 0.2 and is_on_floor():
		_bob += delta * hv * 4.2
		_step_dist += hv * delta
		var stride := 0.62 if speed <= WALK else 0.9
		if _step_dist > stride:
			_step_dist = 0.0
			_footstep(hv)
	else:
		_bob = lerp(_bob, round(_bob / PI) * PI, delta * 4.0)
	var shake: float = Settings.get_v("screen_shake")
	head.position.y = eye + sin(_bob * 2.0) * 0.012 * shake
	head.position.x = cos(_bob) * 0.008 * shake
	_update_held(delta)
	_update_focus()

func _process(_delta: float) -> void:
	# tools (children) are processed after the player, so they all see this frame's motion exactly once
	mouse_delta = _mouse_accum
	_mouse_accum = Vector2.ZERO

func _set_crouch(on: bool) -> void:
	if not on:
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.0, global_position + Vector3.UP * 1.85, 1)
		q.exclude = [get_rid()]
		if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			return
	crouching = on
	var cap: CapsuleShape3D = col_shape.shape
	cap.height = 1.15 if on else 1.75
	col_shape.position.y = cap.height / 2.0

func _footstep(speed: float) -> void:
	surface = _floor_surface()
	var vol := -14.0 if crouching else (-6.0 if speed > 2.0 else -10.0)
	Audio.play("step_" + surface, global_position, vol, 0.08)
	if Game.level and Game.level.has_method("on_player_step"):
		Game.level.on_player_step(global_position)

func _floor_surface() -> String:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.2, global_position + Vector3.DOWN * 0.3, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return surface
	var n := String(hit.collider.get_parent().name) if hit.collider.get_parent() else ""
	if "bath" in n or "entry" in n or "veranda" in n: return "tile"
	if "corridor" in n or "outside" in n or "stair" in n: return "concrete"
	if "office" in n: return "concrete"
	return "jangpan"

# ------------------------------------------------------------------ aiming / interaction
func aim(max_dist := 3.0, mask := 1 | 4 | 8, exclude := []) -> Dictionary:
	var from := cam.global_position
	var to := from - cam.global_basis.z * max_dist
	var q := PhysicsRayQueryParameters3D.create(from, to, mask)
	var ex := [get_rid()]
	if held: ex.append(held.get_rid())
	for e in exclude:
		ex.append(e)
	q.exclude = ex
	q.collide_with_areas = true
	return get_world_3d().direct_space_state.intersect_ray(q)

static func find_interactable(n: Node) -> Node:
	var cur := n
	while cur:
		if cur.is_in_group("interactable"):
			return cur
		cur = cur.get_parent()
	return null

func _update_focus() -> void:
	var text := ""
	_focus = null
	if not (Game.is_input_blocked() or input_locked):
		var hit := aim(INTERACT_DIST)
		if not hit.is_empty():
			var it := find_interactable(hit.collider)
			if it and it.has_method("get_prompt"):
				var p: String = it.get_prompt(self)
				if p != "":
					_focus = it
					text = "[%s] %s" % [Settings.key_name("interact"), p]
		if text == "" and current_tool and current_tool.has_method("context_prompt"):
			text = current_tool.context_prompt()
		if text == "" and held:
			text = "[%s] %s   [%s] %s   [%s] %s" % [Settings.key_name("drop_item"), tr("UI_DROP"), Settings.key_name("rotate_item"), tr("UI_ROTATE"), "RMB", tr("UI_INSPECT")]
	if text != _prompt:
		_prompt = text
		prompt_changed.emit(text)

func _do_interact() -> void:
	if _focus and is_instance_valid(_focus):
		_focus.interact(self)
		Quests.poke_hint_clock()
		return
	if held:
		drop_held(true)

func focus_node() -> Node:
	return _focus

# ------------------------------------------------------------------ holding physical objects
func hold(body: RigidBody3D) -> void:
	if held:
		drop_held(true)
	if current_tool:
		current_tool.unequip()
		current_tool = null
		tool_changed.emit("")
	held = body
	held.set_meta("prev_damp", held.angular_damp)
	held.gravity_scale = 0.0
	held.angular_damp = 8.0
	held.collision_layer = 8
	held.collision_mask = 1
	_inspect_rot = held.global_basis.orthonormalized()
	if held.has_method("on_picked"):
		held.on_picked(self)
	Audio.play("pickup", held.global_position, -8.0)
	held_changed.emit(held)

func drop_held(gentle := true) -> void:
	if not held:
		return
	var b := held
	# "put down": settle the object upright on the surface below it instead of letting it tumble
	if gentle:
		var q := PhysicsRayQueryParameters3D.create(b.global_position + Vector3.UP * 0.1, b.global_position + Vector3.DOWN * 2.2, 1 | 4)
		q.exclude = [get_rid(), b.get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and hit.normal.y > 0.7:
			var aabb: AABB = b.get_meta("aabb", AABB())
			var basis: Basis = Basis(Vector3.UP, yaw) * b.get_meta("hold_basis", Basis())
			b.global_transform = Transform3D(basis, hit.position + Vector3.UP * (-aabb.position.y + 0.004))
			b.linear_velocity = Vector3.ZERO
			b.angular_velocity = Vector3.ZERO
			Audio.play("thud_small", b.global_position, -14.0)
	held = null
	_held_rot_mode = false
	_inspecting = false
	b.gravity_scale = 1.0
	b.angular_damp = b.get_meta("prev_damp", 1.0)
	b.collision_layer = 4
	b.collision_mask = 1 | 4
	if gentle:
		b.linear_velocity = b.linear_velocity.limit_length(0.8)
	if b.has_method("on_dropped"):
		b.on_dropped(self)
	held_changed.emit(null)

func release_held_to(_n: Node) -> RigidBody3D:
	## hands the held body to a container/receiver (no physics drop)
	var b := held
	held = null
	_held_rot_mode = false
	_inspecting = false
	if b:
		b.gravity_scale = 1.0
		b.angular_damp = b.get_meta("prev_damp", 1.0)
		b.collision_layer = 4
		b.collision_mask = 1 | 4
	held_changed.emit(null)
	return b

func _update_held(delta: float) -> void:
	if not held or not is_instance_valid(held):
		held = null
		return
	var tgt: Vector3 = hold_point.global_position
	if _inspecting:
		tgt = cam.global_position - cam.global_basis.z * 0.42
	# keep the object out of walls: shorten the hold distance when something is in front
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, tgt, 1)
	q.exclude = [get_rid(), held.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		tgt = hit.position + hit.normal * held.get_meta("radius", 0.12)
	var to := tgt - held.global_position
	if to.length() > 1.6:
		drop_held(true)
		return
	held.linear_velocity = to * 14.0
	# rotation: follow camera yaw unless the player is rotating/inspecting it
	var want: Basis
	if _held_rot_mode or _inspecting:
		want = _inspect_rot
	else:
		want = Basis(Vector3.UP, yaw) * held.get_meta("hold_basis", Basis())
		_inspect_rot = want
	var cur := held.global_basis.orthonormalized()
	var diff := (want * cur.inverse()).get_rotation_quaternion()
	var axis := diff.get_axis()
	var ang := diff.get_angle()
	if ang > PI: ang -= TAU
	if axis.is_finite() and ang == ang:
		held.angular_velocity = axis * ang * 10.0
	look_locked = _held_rot_mode or _inspecting
