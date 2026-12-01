extends StaticBody3D
class_name ContainmentBox
## Seal container. Steps (all manual): open lid -> place object -> close lid -> lock both latches
## -> write the label. Every step can be reversed to correct a wrong seal.

signal state_changed(box: ContainmentBox)
signal sealed_item(box: ContainmentBox, item: Holdable)
signal unsealed_item(box: ContainmentBox, item: Holdable)

var site_no := "001"
var lid_open := false
var latches := [false, false]
var item: Holdable = null
var label_text := ""
var label_item_key := ""
var model: Node3D
var lid: Node3D
var latch_nodes := []
var label3d: Label3D
var _busy := false
var practice := false

func _ready() -> void:
	add_to_group("interactable")
	collision_layer = 1
	model = load("res://assets/models/props/containment_box.glb").instantiate()
	add_child(model)
	lid = model.find_child("Lid", true, false)
	latch_nodes = [model.find_child("LatchL", true, false), model.find_child("LatchR", true, false)]
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = Vector3(0.5, 0.2, 0.34)
	cs.shape = bs; cs.position = Vector3(0, 0.1, 0)
	add_child(cs)
	# latch hotspots (front side is -Y in Blender = +Z in Godot)
	for i in 2:
		var x := -0.14 if i == 0 else 0.14
		var ip := InteractPoint.make(self, global_position, Vector3(0.07, 0.1, 0.06), "", _on_latch.bind(i))
		ip.position = Vector3(x, 0.2, 0.19)
		ip.prompt_fn = _latch_prompt.bind(i)
	# the lid itself is a grab point: closed -> open it, open (standing up) -> close it
	var lid_ip := InteractPoint.make(lid, global_position, Vector3(0.5, 0.07, 0.34), "", func(p): _on_lid(p))
	lid_ip.name = "LidGrab"
	lid_ip.position = Vector3(0, 0.035, 0.17)
	lid_ip.prompt_fn = func(): return "" if _busy else (tr("PROMPT_CLOSE_LID") if lid_open else (tr("PROMPT_UNLATCH_FIRST") if (latches[0] or latches[1]) else tr("PROMPT_OPEN_LID")))
	var lp := InteractPoint.make(self, global_position, Vector3(0.18, 0.08, 0.04), "", _on_label)
	lp.position = Vector3(0, 0.09, 0.18)
	lp.prompt_fn = _label_prompt
	label3d = Label3D.new()
	label3d.font = load("res://assets/fonts/NanumPen.ttf")
	label3d.font_size = 48
	label3d.pixel_size = 0.00045
	label3d.modulate = Color(0.08, 0.08, 0.12)
	label3d.outline_size = 0
	label3d.position = Vector3(0, 0.09, 0.1725)
	label3d.double_sided = false
	label3d.text = ""
	add_child(label3d)
	_ready_latches_open()

func is_sealed() -> bool:
	return item != null and not lid_open and latches[0] and latches[1] and label_text != ""

func get_prompt(p) -> String:
	if _busy:
		return ""
	if lid_open:
		if p.held and p.held is Holdable and item == null:
			return tr("PROMPT_PLACE_IN_BOX") % tr(p.held.name_key)
		if item != null and p.held == null:
			return tr("PROMPT_CLOSE_LID") + "   (" + tr("PROMPT_TAKE_OUT_HINT") + ")"
		return tr("PROMPT_CLOSE_LID")
	if latches[0] or latches[1]:
		return tr("PROMPT_UNLATCH_FIRST")
	return tr("PROMPT_OPEN_LID")

func interact(p) -> void:
	if _busy:
		return
	if lid_open:
		if p.held and p.held is Holdable and item == null:
			_place(p.release_held_to(self))
			return
		_set_lid(false)
		return
	if latches[0] or latches[1]:
		Audio.play("latch_rattle", global_position, -6.0)
		return
	_set_lid(true)

func _on_lid(p) -> void:
	if _busy:
		return
	if lid_open:
		if p.held and p.held is Holdable and item == null:
			_place(p.release_held_to(self))
			return
		_set_lid(false)
	else:
		interact(p)

func take_out(p) -> void:
	## alt interaction: RMB-free design -> taking out uses interact on the item itself
	if item and lid_open:
		var it := item
		_remove_item()
		p.hold(it)

func _place(it: Holdable) -> void:
	if it == null:
		return
	item = it
	if not it.picked.is_connected(_on_taken):
		it.picked.connect(_on_taken)
	it.freeze = true
	it.collision_layer = 0
	it.pickable = false
	var slot: Node3D = model.find_child("ItemSlot", true, false)
	var aabb: AABB = it.get_meta("aabb", AABB())
	it.reparent(self)
	# lay the object flat inside the foam, keep it fully inside the box (no clipping through walls)
	var b := Basis()
	if aabb.size.y > 0.18:
		b = Basis(Vector3.RIGHT, -PI / 2)
	it.transform = Transform3D(b, slot.position)
	var rot_aabb: AABB = Transform3D(b, Vector3.ZERO) * aabb
	it.position -= Vector3(rot_aabb.get_center().x, rot_aabb.position.y - 0.0, rot_aabb.get_center().z)
	it.position.y += slot.position.y
	var fit := minf(0.42 / max(0.01, rot_aabb.size.x), minf(0.26 / max(0.01, rot_aabb.size.z), 0.16 / max(0.01, rot_aabb.size.y)))
	if fit < 1.0:
		it.scale = Vector3.ONE * fit   # visual squeeze only for oversized items (never happens for ch1 items)
	Audio.play("item_place_foam", global_position, -4.0)
	if Game.level and Game.level.has_method("on_item_boxed"):
		Game.level.on_item_boxed(self, it)
	state_changed.emit(self)
	_update_takeout()

func _update_takeout() -> void:
	# when the lid is open the stored item becomes interactable again to take it out
	if item:
		item.pickable = lid_open and not latches[0] and not latches[1]
		item.collision_layer = 4 if item.pickable else 0

func _on_taken(it: Holdable) -> void:
	if it == item:
		_remove_item()
		it.freeze = false

func _remove_item() -> void:
	if item == null:
		return
	var it := item
	item = null
	var gt := it.global_transform
	it.reparent(Game.level if Game.level else get_parent())
	it.global_transform = gt
	it.scale = Vector3.ONE
	it.freeze = false
	it.pickable = true
	it.collision_layer = 4
	if it.sealed:
		it.sealed = false
		unsealed_item.emit(self, it)
	label_text = ""
	label3d.text = ""
	state_changed.emit(self)

func _set_lid(on: bool) -> void:
	_busy = true
	lid_open = on
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(lid, "rotation:x", -deg_to_rad(105) if on else 0.0, 0.7)
	Audio.play("lid_open" if on else "lid_close", global_position, -3.0)
	await tw.finished
	_busy = false
	_update_takeout()
	state_changed.emit(self)
	if item and item.get_parent() == self and lid_open:
		pass

func _latch_prompt(i: int) -> String:
	if lid_open:
		return ""
	return tr("PROMPT_UNLATCH") if latches[i] else tr("PROMPT_LATCH")

func _on_latch(_p, i: int) -> void:
	if lid_open or _busy:
		return
	latches[i] = not latches[i]
	var tw := create_tween()
	tw.tween_property(latch_nodes[i], "rotation:x", deg_to_rad(0.0) if latches[i] else deg_to_rad(-75.0), 0.18)
	Audio.play("latch_click", global_position, -2.0)
	if not latches[i] and item and item.sealed:
		item.sealed = false
		unsealed_item.emit(self, item)
	_update_takeout()
	state_changed.emit(self)
	_check_sealed()

func _label_prompt() -> String:
	if lid_open or item == null:
		return ""
	return tr("PROMPT_WRITE_LABEL") if label_text == "" else tr("PROMPT_REWRITE_LABEL")

func _on_label(_p) -> void:
	if lid_open or item == null:
		return
	var ui = get_tree().get_first_node_in_group("label_dialog")
	if ui:
		ui.open(self)

func write_label(item_key: String) -> void:
	label_item_key = item_key
	var date := "12.01"
	label_text = "%s %s\n%s\n%s" % [tr("LABEL_SITE"), site_no, tr(item_key), date]
	label3d.text = label_text
	Audio.play("pen_scribble", global_position, -4.0)
	state_changed.emit(self)
	_check_sealed()

func _check_sealed() -> void:
	if is_sealed() and item and not item.sealed:
		item.sealed = true
		Audio.play("seal_hiss", global_position, -6.0)
		sealed_item.emit(self, item)

func _ready_latches_open() -> void:
	for i in 2:
		latch_nodes[i].rotation.x = deg_to_rad(-75.0)

func analyzer_value(at: Vector3) -> float:
	if item and item.anomaly_strength > 0:
		return item.analyzer_value(at)
	return 0.0

func serialize() -> Dictionary:
	return {"lid": lid_open, "latches": latches, "item": item.item_id if item else "", "label": label_item_key}

func deserialize(d: Dictionary, items: Dictionary) -> void:
	var iid: String = d.get("item", "")
	if iid != "" and items.has(iid):
		lid_open = true
		lid.rotation.x = -deg_to_rad(105)
		_place(items[iid])
		lid_open = d.get("lid", false)
		lid.rotation.x = -deg_to_rad(105) if lid_open else 0.0
	latches = d.get("latches", [false, false])
	for i in 2:
		latch_nodes[i].rotation.x = 0.0 if latches[i] else deg_to_rad(-75.0)
	if d.get("label", "") != "":
		write_label(d["label"])
	_update_takeout()
