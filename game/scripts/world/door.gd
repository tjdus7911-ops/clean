extends Node3D
class_name Door
## Hinged door built from an imported DOOR_* / WDOOR_* node (origin = hinge).
## The slab gets an AnimatableBody3D so it blocks the player when closed.

signal opened(door: Door)
signal closed(door: Door)

@export var door_id := ""
@export var open_angle := -100.0
@export var locked := false
@export var locked_key := "PROMPT_LOCKED"
@export var sound_open := "door_open"
@export var sound_close := "door_close"
var is_open := false
var angle := 0.0
var _base_rot := 0.0
var _tw: Tween
var body: AnimatableBody3D
var interact_enabled := true
var prompt_open_key := "PROMPT_OPEN"
var prompt_close_key := "PROMPT_CLOSE"

func setup(slab_aabb: AABB) -> void:
	add_to_group("interactable")
	_base_rot = rotation.y
	body = AnimatableBody3D.new()
	body.collision_layer = 1
	body.sync_to_physics = false
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = slab_aabb.size.max(Vector3(0.03, 0.03, 0.03))
	cs.shape = bs
	cs.position = slab_aabb.get_center()
	body.add_child(cs)
	add_child(body)

func get_prompt(_p) -> String:
	if not interact_enabled:
		return ""
	if locked:
		return tr(locked_key)
	return tr(prompt_close_key if is_open else prompt_open_key)

func interact(_p) -> void:
	if not interact_enabled:
		return
	if locked:
		Audio.play("door_locked", global_position, -4.0)
		return
	set_open(not is_open)

func set_open(on: bool, speed := 1.0, silent := false) -> void:
	if on == is_open:
		return
	is_open = on
	if _tw: _tw.kill()
	_tw = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var target := _base_rot + (deg_to_rad(open_angle) if on else 0.0)
	_tw.tween_property(self, "rotation:y", target, 0.9 / speed)
	if not silent:
		Audio.play(sound_open if on else sound_close, global_position, -4.0)
	if on: opened.emit(self)
	else: closed.emit(self)

func slam() -> void:
	is_open = false
	if _tw: _tw.kill()
	_tw = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.tween_property(self, "rotation:y", _base_rot, 0.25)
	Audio.play("door_slam", global_position, 0.0)
	closed.emit(self)

func creak_ajar(deg := 12.0) -> void:
	if is_open or locked:
		return
	if _tw: _tw.kill()
	_tw = create_tween()
	_tw.tween_property(self, "rotation:y", _base_rot + deg_to_rad(sign(open_angle) * deg), 3.0)
	Audio.play("door_creak", global_position, -6.0)

func serialize() -> Dictionary:
	return {"open": is_open, "locked": locked}

func deserialize(d: Dictionary) -> void:
	locked = d.get("locked", locked)
	if d.get("open", false) != is_open:
		set_open(d.get("open", false), 10.0, true)
