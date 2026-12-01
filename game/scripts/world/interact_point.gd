extends StaticBody3D
class_name InteractPoint
## Generic interactable volume with a callback (documents, locker, breaker, NPC, exit door...).

var prompt_key := ""
var prompt_fn: Callable
var action: Callable
var enabled := true

static func make(parent: Node, pos: Vector3, size: Vector3, pkey: String, cb: Callable) -> InteractPoint:
	var ip := InteractPoint.new()
	ip.prompt_key = pkey
	ip.action = cb
	ip.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = size
	cs.shape = bs
	ip.add_child(cs)
	parent.add_child(ip)
	ip.global_position = pos
	return ip

func _ready() -> void:
	add_to_group("interactable")

func get_prompt(_p) -> String:
	if not enabled:
		return ""
	if prompt_fn.is_valid():
		return prompt_fn.call()
	return tr(prompt_key)

func interact(p) -> void:
	if enabled and action.is_valid():
		action.call(p)
