extends RigidBody3D
class_name Holdable
## Physical item that can be picked up (E), rotated (R), inspected (RMB) and dropped (G).
## Investigation properties are read by the thermometer and analyzer.

signal picked(item: Holdable)
signal dropped(item: Holdable)
signal sprayed(item: Holdable, liquid: String)

@export var item_id := ""
@export var name_key := ""
@export var temperature := -999.0      # surface temperature (C); -999 = room temperature
@export var anomaly_strength := 0.0    # analyzer contribution at the object
@export var anomaly_radius := 1.2
@export var candidate := false         # one of the chapter's cause candidates
var model: Node3D
var home: Transform3D
var inspected := {}                    # tool -> true (temp / analyzer / look)
var covered := false                   # cover cloth applied
var sealed := false
var pickable := true
var _settle_clock := 0.0

static func create(id: String, glb: String, nkey: String, mass_kg := 0.5) -> Holdable:
	var h := Holdable.new()
	h.item_id = id
	h.name_key = nkey
	h.mass = mass_kg
	h.name = "Item_" + id
	var scene: PackedScene = load(glb)
	h.model = scene.instantiate()
	h.add_child(h.model)
	h._make_collision()
	return h

func _make_collision() -> void:
	var aabb := AABB()
	var first := true
	for m in model.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var a := _rel_xform(mi) * mi.get_aabb()
		if first: aabb = a; first = false
		else: aabb = aabb.merge(a)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = aabb.size.max(Vector3(0.02, 0.02, 0.02))
	cs.shape = bs
	cs.position = aabb.get_center()
	add_child(cs)
	set_meta("radius", aabb.size.length() * 0.5)
	set_meta("aabb", aabb)

func _rel_xform(n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur and cur != self:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("holdable")
	collision_layer = 4
	collision_mask = 1 | 4
	continuous_cd = true
	can_sleep = true
	linear_damp = 0.4
	angular_damp = 1.0
	contact_monitor = true
	max_contacts_reported = 2
	body_entered.connect(_on_hit)
	home = global_transform

func _on_hit(_b) -> void:
	if linear_velocity.length() > 1.2:
		Audio.play("thud_small", global_position, -10.0)

func get_prompt(p) -> String:
	if not pickable or sealed:
		return ""
	if p.held == self:
		return ""
	# special: holding the cover cloth while looking at a mirror-type candidate
	if p.held and p.held is Holdable and p.held.item_id == "cover_cloth" and can_be_covered():
		return tr("PROMPT_COVER") % tr(name_key)
	if covered:
		return tr("PROMPT_UNCOVER") % tr(name_key)
	return tr("PROMPT_PICK") % tr(name_key)

func can_be_covered() -> bool:
	return item_id == "old_mirror" and not covered

func interact(p) -> void:
	if not pickable or sealed:
		return
	if p.held and p.held is Holdable and p.held.item_id == "cover_cloth" and can_be_covered():
		var cloth: Holdable = p.release_held_to(self)
		cloth.get_parent().remove_child(cloth)      # the cloth now IS the drape on this object
		set_meta("cloth_node", cloth)
		set_covered(true)
		Audio.play("cloth_rustle", global_position, -4.0)
		if Game.level and Game.level.has_method("on_item_covered"):
			Game.level.on_item_covered(self, true)
		return
	if covered:
		set_covered(false)
		Audio.play("cloth_rustle", global_position, -4.0)
		var cl: Holdable = get_meta("cloth_node", null)
		if cl:
			remove_meta("cloth_node")
			get_parent().add_child(cl)
			cl.global_position = global_position + Vector3(0.0, 0.05, 0.0) + global_basis.z * 0.35
			p.hold(cl)                                    # you take the cloth off into your hands
		if Game.level and Game.level.has_method("on_item_covered"):
			Game.level.on_item_covered(self, false)
		return
	freeze = false
	p.hold(self)
	inspected["look"] = true

func set_covered(on: bool) -> void:
	covered = on
	var drape := get_node_or_null("Drape")
	if on and drape == null:
		var d: Node3D = load("res://assets/models/props/cover_cloth_draped.glb").instantiate()
		d.name = "Drape"
		add_child(d)
		d.position = Vector3(0, -0.02, 0)
	elif not on and drape:
		drape.queue_free()

func on_picked(_p) -> void:
	sleeping = false
	picked.emit(self)

func on_dropped(_p) -> void:
	dropped.emit(self)

func apply_liquid(liquid: String) -> void:
	sprayed.emit(self, liquid)

func analyzer_value(at: Vector3) -> float:
	if anomaly_strength <= 0.0:
		return 0.0
	var d := at.distance_to(global_position + Vector3.UP * 0.15)
	var k := 1.0
	if covered: k = 0.35
	if sealed: k = 0.08
	return anomaly_strength * k / (1.0 + pow(d / max(0.05, anomaly_radius * 0.35), 2.0))

func serialize() -> Dictionary:
	var t := global_transform
	return {"pos": [t.origin.x, t.origin.y, t.origin.z], "basis": [t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z, t.basis.z.x, t.basis.z.y, t.basis.z.z],
		"covered": covered, "sealed": sealed, "inspected": inspected, "visible": visible}

func deserialize(d: Dictionary) -> void:
	if d.has("pos"):
		var b: Array = d["basis"]
		global_transform = Transform3D(Basis(Vector3(b[0], b[1], b[2]), Vector3(b[3], b[4], b[5]), Vector3(b[6], b[7], b[8])), Vector3(d["pos"][0], d["pos"][1], d["pos"][2]))
	inspected = d.get("inspected", {})
	visible = d.get("visible", true)
	if d.get("covered", false): set_covered(true)
