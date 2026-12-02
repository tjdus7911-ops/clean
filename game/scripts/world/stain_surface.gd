extends MeshInstance3D
class_name StainSurface
## A dirt/contamination layer on a real surface. Cleaning happens per pixel at the exact point the
## tool touches (mask image R = remaining dirt, G = wetness). Progress = weighted remaining dirt.

signal cleaned_changed(surface: StainSurface)

static var registry: Array = []

@export var kind := "hand"           # hand | hand_long | grime | coffee
@export var tool_type := "rag"       # rag | mop | any
@export var stubborn := true         # needs to be wet (sprayed) to come off efficiently
@export var anomalous := false       # regrows; glows under UV
@export var px_per_m := 64.0
@export var seed_value := 1

var size := Vector2(1, 1)            # metres (u, v)
var axis_u := Vector3.RIGHT          # world axes of the surface
var axis_v := Vector3.UP             # v points "up" (top of the surface)
var normal := Vector3.BACK
var center := Vector3.ZERO
var layer_offset := 0.004

var mask: Image
var mask_tex: ImageTexture
var stain_img: Image
var weights := PackedFloat32Array()
var total_w := 0.0
var remaining_w := 0.0
var _dirty := false
var _wet_px := {}                    # index -> true
var _dry_clock := 0.0
var locked := false                  # anomalous & unresolved: wiping only smears it back
var mw := 0
var mh := 0

func _enter_tree() -> void:
	registry.append(self)

func _exit_tree() -> void:
	registry.erase(self)

# ------------------------------------------------------------------ setup
func setup_from_points(pts: PackedVector3Array, n: Vector3, offset := 0.004) -> void:
	## pts: 4 world corners of the placement plane, n: its outward normal
	normal = n.normalized()
	layer_offset = offset
	if abs(normal.y) > 0.9:
		axis_u = Vector3.RIGHT
		axis_v = Vector3.FORWARD if normal.y > 0 else Vector3.BACK
	else:
		axis_v = Vector3.UP
		axis_u = axis_v.cross(normal).normalized()
	center = Vector3.ZERO
	for p in pts: center += p
	center /= pts.size()
	var umin := INF; var umax := -INF; var vmin := INF; var vmax := -INF
	for p in pts:
		var d := p - center
		umin = min(umin, d.dot(axis_u)); umax = max(umax, d.dot(axis_u))
		vmin = min(vmin, d.dot(axis_v)); vmax = max(vmax, d.dot(axis_v))
	size = Vector2(umax - umin, vmax - vmin)
	center += axis_u * (umin + umax) * 0.5 + axis_v * (vmin + vmax) * 0.5
	_build_mesh()
	_build_textures()

func _subdiv() -> Vector2i:
	return Vector2i(0, 0)

func _build_mesh() -> void:
	var pm := PlaneMesh.new()
	pm.size = size
	var sd := _subdiv()
	pm.subdivide_width = sd.x
	pm.subdivide_depth = sd.y
	mesh = pm
	# basis: X = u, Y = normal, Z = -v (so UV.y grows downward = toward -v)
	var b := Basis(axis_u, normal, -axis_v)
	global_transform = Transform3D(b, center + normal * layer_offset)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build_textures() -> void:
	mw = clampi(int(size.x * px_per_m), 8, 512)
	mh = clampi(int(size.y * px_per_m), 8, 512)
	mask = Image.create(mw, mh, false, Image.FORMAT_RG8)
	mask.fill(Color(1, 0, 0))
	stain_img = _make_stain_image()
	weights.resize(mw * mh)
	total_w = 0.0
	var small := stain_img.duplicate()
	small.resize(mw, mh, Image.INTERPOLATE_BILINEAR)
	for y in mh:
		for x in mw:
			var a = small.get_pixel(x, y).a
			a = a if a > 0.04 else 0.0
			weights[y * mw + x] = a
			total_w += a
	remaining_w = total_w
	mask_tex = ImageTexture.create_from_image(mask)
	material_override = _make_material()

func _make_material() -> Material:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/stain.gdshader")
	m.set_shader_parameter("stain_tex", ImageTexture.create_from_image(stain_img))
	m.set_shader_parameter("mask_tex", mask_tex)
	m.set_shader_parameter("uv_glow", 1.0 if anomalous else 0.0)
	m.render_priority = 1
	return m

func _make_stain_image() -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var res_w := clampi(int(size.x * 256), 64, 1024)
	var res_h := clampi(int(size.y * 256), 64, 1024)
	if kind == "grime":
		res_w = clampi(int(size.x * 128), 64, 1024); res_h = clampi(int(size.y * 128), 64, 1024)
	var img := Image.create(res_w, res_h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	match kind:
		"hand", "hand_long":
			var atlas: Image = load("res://assets/textures/%s_a.png" % ("stain_hand" if kind == "hand" else "stain_hand_long")).get_image()
			atlas.convert(Image.FORMAT_RGBA8)
			var count := int(size.x * size.y * (5.0 if kind == "hand" else 9.0)) + 2
			var hand_px := int(0.2 * res_w / size.x) if kind == "hand" else int(0.26 * res_w / size.x)
			for i in count:
				var cell := rng.randi() % 4
				var src := atlas.get_region(Rect2i((cell % 2) * 512, (cell / 2) * 512, 512, 512))
				src.resize(hand_px, hand_px, Image.INTERPOLATE_BILINEAR)
				if rng.randf() < 0.5: src.flip_x()
				if kind == "hand_long" and rng.randf() < 0.3: src.flip_y()
				var px := rng.randi_range(0, max(1, res_w - hand_px))
				var py := rng.randi_range(int(res_h * 0.05), max(1, res_h - hand_px))
				_blend_max(img, src, Vector2i(px, py), rng.randf_range(0.55, 1.0))
		"grime":
			var g: Image = load("res://assets/textures/stain_grime_a.png").get_image()
			g.convert(Image.FORMAT_RGBA8)
			var tile := int(res_w / max(1.0, size.x / 1.6))
			g.resize(tile, tile, Image.INTERPOLATE_BILINEAR)
			var y := 0
			while y < res_h:
				var x := 0
				while x < res_w:
					img.blit_rect(g, Rect2i(0, 0, min(tile, res_w - x), min(tile, res_h - y)), Vector2i(x, y))
					x += tile
				y += tile
		"coffee":
			var c: Image = load("res://assets/textures/stain_coffee_a.png").get_image()
			c.convert(Image.FORMAT_RGBA8)
			c.resize(res_w, res_h, Image.INTERPOLATE_BILINEAR)
			img = c
	return img

static func _blend_max(dst: Image, src: Image, at: Vector2i, k: float) -> void:
	for y in src.get_height():
		var dy := at.y + y
		if dy < 0 or dy >= dst.get_height(): continue
		for x in src.get_width():
			var dx := at.x + x
			if dx < 0 or dx >= dst.get_width(): continue
			var s := src.get_pixel(x, y)
			var a := s.a * k
			if a < 0.02: continue
			var d := dst.get_pixel(dx, dy)
			if a > d.a:
				dst.set_pixel(dx, dy, Color(s.r, s.g, s.b, a))

func exclude_occluded() -> void:
	## Floors: dirt that sits under furniture can't be reached with a mop - drop it from the job
	## so the progress target is always achievable.
	if normal.y < 0.9:
		return
	var space := get_world_3d().direct_space_state
	var removed := 0
	for y in mh:
		for x in mw:
			var i := y * mw + x
			if weights[i] <= 0.0:
				continue
			var p := uv_to_world(Vector2((x + 0.5) / mw, (y + 0.5) / mh))
			var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.0, p + Vector3.UP * 0.02, 1)
			if not space.intersect_ray(q).is_empty():
				total_w -= weights[i]
				weights[i] = 0.0
				var c := mask.get_pixel(x, y)
				c.r = 0.0
				mask.set_pixel(x, y, c)
				removed += 1
	_recount()
	total_w = max(total_w, 0.001)

# ------------------------------------------------------------------ queries
static func find_at(p: Vector3, n: Vector3, tool := "", tol := 0.05) -> StainSurface:
	var best: StainSurface = null
	var best_d := tol
	for s in registry:
		if not is_instance_valid(s) or not s.is_visible_in_tree():
			continue
		if tool != "" and s.tool_type != "any" and s.tool_type != tool:
			continue
		if n != Vector3.ZERO and s.normal.dot(n) < 0.7:
			continue
		var d: float = abs((p - s.center).dot(s.normal))
		if d > best_d:
			continue
		var uv = s.world_to_uv(p)
		if uv == null:
			continue
		best = s
		best_d = d
	return best

func world_to_uv(p: Vector3):
	var d := p - center
	var u := d.dot(axis_u) / size.x + 0.5
	var v := 0.5 - d.dot(axis_v) / size.y
	if u < 0.0 or u > 1.0 or v < 0.0 or v > 1.0:
		return null
	return Vector2(u, v)

func uv_to_world(uv: Vector2) -> Vector3:
	return center + axis_u * (uv.x - 0.5) * size.x + axis_v * (0.5 - uv.y) * size.y

func dirt_ratio() -> float:
	return remaining_w / max(0.0001, total_w)

func cleaned_ratio() -> float:
	return 1.0 - dirt_ratio()

func dirtiest_point() -> Vector3:
	## centre of the 8x8 cell with the most dirt left (objective marker: "the rest is here")
	var best := -1.0
	var bc := Vector2(0.5, 0.5)
	var gx := 8; var gy := 8
	for cy in gy:
		for cx in gx:
			var sum := 0.0
			for y in range(cy * mh / gy, (cy + 1) * mh / gy, 2):
				for x in range(cx * mw / gx, (cx + 1) * mw / gx, 2):
					sum += weights[y * mw + x] * mask.get_pixel(x, y).r
			if sum > best:
				best = sum
				bc = Vector2((cx + 0.5) / gx, (cy + 0.5) / gy)
	return uv_to_world(bc)

func dirt_at(p: Vector3, radius := 0.15) -> float:
	var uv = world_to_uv(p)
	if uv == null: return 0.0
	var cx := int(uv.x * mw); var cy := int(uv.y * mh)
	var r := int(radius * px_per_m)
	var sum := 0.0; var n := 0
	for y in range(max(0, cy - r), min(mh, cy + r + 1)):
		for x in range(max(0, cx - r), min(mw, cx + r + 1)):
			sum += weights[y * mw + x] * mask.get_pixel(x, y).r
			n += 1
	return sum / max(1, n)

# ------------------------------------------------------------------ cleaning
func brush(p: Vector3, radius: float, amount: float, wet_factor_dry := 0.15) -> float:
	## Removes dirt around world point p. amount ~ fraction per stroke at the centre.
	## Returns removed weight (so tools can get dirty / sound can react).
	var uv = world_to_uv(p)
	if uv == null:
		return 0.0
	var cx = uv.x * mw; var cy = uv.y * mh
	var r := radius * px_per_m
	var removed := 0.0
	for y in range(max(0, int(cy - r)), min(mh, int(cy + r) + 1)):
		for x in range(max(0, int(cx - r)), min(mw, int(cx + r) + 1)):
			var dd := Vector2(x - cx, y - cy).length() / r
			if dd > 1.0: continue
			var c := mask.get_pixel(x, y)
			if c.r <= 0.0: continue
			var fall := 1.0 - dd * dd
			var k := 1.0 if (not stubborn or c.g > 0.15) else wet_factor_dry
			var dec: float = min(c.r, amount * fall * k)
			if locked:
				dec *= 0.6
			if c.r - dec < 0.07 and fall > 0.15:
				dec = c.r      # last faint residue comes off (avoids 8-bit mask leftovers)
			c.r -= dec
			var idx := y * mw + x
			removed += dec * weights[idx]
			mask.set_pixel(x, y, c)
	if removed > 0.0:
		remaining_w = max(0.0, remaining_w - removed)
		_dirty = true
		cleaned_changed.emit(self)
	return removed

func wet(p: Vector3, radius: float, amount := 0.5) -> void:
	var uv = world_to_uv(p)
	if uv == null:
		return
	var cx = uv.x * mw; var cy = uv.y * mh
	var r := radius * px_per_m
	for y in range(max(0, int(cy - r)), min(mh, int(cy + r) + 1)):
		for x in range(max(0, int(cx - r)), min(mw, int(cx + r) + 1)):
			var dd := Vector2(x - cx, y - cy).length() / r
			if dd > 1.0: continue
			var c := mask.get_pixel(x, y)
			c.g = min(1.0, c.g + amount * (1.0 - dd * 0.7))
			mask.set_pixel(x, y, c)
			_wet_px[y * mw + x] = true
	_dirty = true

func restore_all(level := 1.0) -> void:
	## regrowth (anomalous) or reset
	for y in mh:
		for x in mw:
			var c := mask.get_pixel(x, y)
			c.r = max(c.r, level)
			mask.set_pixel(x, y, c)
	_recount()

func regrow(amount: float) -> void:
	for y in mh:
		for x in mw:
			var c := mask.get_pixel(x, y)
			if weights[y * mw + x] > 0.0:
				c.r = min(1.0, c.r + amount)
				mask.set_pixel(x, y, c)
	_recount()

func clear_all() -> void:
	for y in mh:
		for x in mw:
			var c := mask.get_pixel(x, y)
			c.r = 0.0
			mask.set_pixel(x, y, c)
	_recount()

func _recount() -> void:
	remaining_w = 0.0
	for y in mh:
		for x in mw:
			remaining_w += weights[y * mw + x] * mask.get_pixel(x, y).r
	_dirty = true
	cleaned_changed.emit(self)

func _process(delta: float) -> void:
	_dry_clock += delta
	if _dry_clock > 0.3 and not _wet_px.is_empty():
		var dry := _dry_clock / 22.0
		_dry_clock = 0.0
		var done := []
		for idx in _wet_px:
			var x: int = idx % mw; var y: int = idx / mw
			var c := mask.get_pixel(x, y)
			c.g = max(0.0, c.g - dry)
			mask.set_pixel(x, y, c)
			if c.g <= 0.0: done.append(idx)
		for i in done: _wet_px.erase(i)
		_dirty = true
	if _dirty:
		_dirty = false
		mask_tex.update(mask)

# ------------------------------------------------------------------ save/load
func serialize() -> Dictionary:
	return {"mask": Marshalls.raw_to_base64(mask.get_data())}

func deserialize(d: Dictionary) -> void:
	if not d.has("mask"):
		return
	var raw := Marshalls.base64_to_raw(d["mask"])
	if raw.size() == mw * mh * 2:
		mask = Image.create_from_data(mw, mh, false, Image.FORMAT_RG8, raw)
		mask_tex.update(mask)
		_recount()
