extends MeshInstance3D
class_name UVTrace
## Trace visible only under the UV flashlight. Lighting it long enough "documents" it.

signal revealed(trace: UVTrace)

static var registry: Array = []
@export var trace_id := ""
@export var evidence_key := "EV_UV_TRACE"
@export var direction_key := ""        # e.g. DIR_TOWARD_MASTER
@export var supports: Array = []
var lit_time := 0.0
var is_revealed := false
var center := Vector3.ZERO
var normal := Vector3.UP

func _enter_tree() -> void: registry.append(self)
func _exit_tree() -> void: registry.erase(self)

func setup(pts: PackedVector3Array, n: Vector3, tex_path := "res://assets/textures/uv_trace_a.png") -> void:
	normal = n.normalized()
	var au: Vector3; var av: Vector3
	if abs(normal.y) > 0.9:
		au = Vector3.RIGHT; av = Vector3.FORWARD
	else:
		av = Vector3.UP; au = av.cross(normal).normalized()
	center = Vector3.ZERO
	for p in pts: center += p
	center /= pts.size()
	var umin := INF; var umax := -INF; var vmin := INF; var vmax := -INF
	for p in pts:
		var d := p - center
		umin = min(umin, d.dot(au)); umax = max(umax, d.dot(au))
		vmin = min(vmin, d.dot(av)); vmax = max(vmax, d.dot(av))
	var pm := PlaneMesh.new()
	pm.size = Vector2(umax - umin, vmax - vmin)
	mesh = pm
	global_transform = Transform3D(Basis(au, normal, -av), center + normal * 0.006)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/uv_trace.gdshader")
	m.set_shader_parameter("trace_tex", load(tex_path))
	m.render_priority = 2
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func illuminate(delta: float, light_pos: Vector3, light_dir: Vector3) -> bool:
	## called by the UV flashlight every frame; true when it is inside the cone
	var d := center - light_pos
	var dist := d.length()
	if dist > 5.5:
		return false
	if d.normalized().dot(light_dir) < 0.93:
		return false
	lit_time += delta
	if lit_time > 1.0 and not is_revealed:
		is_revealed = true
		revealed.emit(self)
	return true
