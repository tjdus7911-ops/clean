extends Node3D
# Renders a contact sheet: each GLB in dir rendered in its own cell. args: dir=res://... out=/tmp/x.png cols=6
func _ready():
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv = a.split("=", true, 1)
		if kv.size() == 2: args[kv[0]] = kv[1]
	var dir: String = args.get("dir")
	var files: Array = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".glb"): files.append(dir + "/" + f)
	files.sort()
	var cols := int(args.get("cols", "6"))
	var cell := 384
	var rows := int(ceil(files.size() / float(cols)))
	var sheet := Image.create(cell * cols, cell * rows, false, Image.FORMAT_RGBA8)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.3, 0.31, 0.33)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.6, 0.65)
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var key := DirectionalLight3D.new(); key.rotation_degrees = Vector3(-40, 35, 0); key.light_energy = 1.8; key.shadow_enabled = true; add_child(key)
	var cam := Camera3D.new(); add_child(cam); cam.current = true; cam.fov = 30
	get_viewport().size = Vector2i(cell, cell)
	for i in files.size():
		var inst: Node3D = (load(files[i]) as PackedScene).instantiate()
		add_child(inst)
		await get_tree().process_frame
		var bb := _aabb(inst)
		var r: float = max(bb.size.length() * 0.5, 0.05)
		var c := bb.get_center()
		cam.position = c + Vector3(0.75, 0.55, 1.0).normalized() * r * 3.6
		cam.look_at(c)
		for k in 3: await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(img, Rect2i(0, 0, cell, cell), Vector2i((i % cols) * cell, (i / cols) * cell))
		print(files[i].get_file(), " size=", bb.size)
		inst.queue_free()
		await get_tree().process_frame
	sheet.save_png(args.get("out", "/tmp/contact.png"))
	get_tree().quit()

func _aabb(n: Node) -> AABB:
	var r := AABB(); var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
		if first: r = a; first = false
		else: r = r.merge(a)
	return r
