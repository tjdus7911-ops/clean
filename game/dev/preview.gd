extends Node3D
# Dev tool: renders a GLB from several angles. Args after "--": glb=res://... out=/tmp/x anim=Idle t=0.5 views=front,side,face
func _ready():
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv = a.split("=", true, 1)
		if kv.size() == 2: args[kv[0]] = kv[1]
	var scene: PackedScene = load(args.get("glb"))
	var inst := scene.instantiate()
	add_child(inst)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.32,0.33,0.35)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5,0.5,0.55)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.ssao_enabled = true
	env.environment = e
	add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, 30, 0)
	key.light_energy = 1.6
	key.shadow_enabled = true
	add_child(key)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-1.5, 1.6, 1.8)
	fill.light_energy = 0.8
	fill.omni_range = 6
	add_child(fill)
	var ap: AnimationPlayer = _find_ap(inst)
	if ap and args.has("anim"):
		ap.play(args["anim"])
		ap.seek(float(args.get("t", "0.5")), true)
		ap.pause()
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.fov = 35
	await get_tree().process_frame
	var aabb := _aabb(inst)
	print("AABB ", aabb)
	var c := aabb.get_center()
	var h := aabb.size.y
	var views: PackedStringArray = args.get("views", "front,side,face").split(",")
	var out: String = args.get("out", "/tmp/preview")
	for v in views:
		match v:
			"front": cam.position = c + Vector3(0, 0.05, h * 1.9)
			"back": cam.position = c + Vector3(0, 0.05, -h * 1.9)
			"side": cam.position = c + Vector3(h * 1.9, 0.05, 0)
			"q": cam.position = c + Vector3(h * 1.3, h*0.3, h * 1.3)
			"face": cam.position = Vector3(c.x, aabb.position.y + h * 0.93, c.z + 0.65)
			"top": cam.position = c + Vector3(0.01, h * 2.2, 0.0)
		var tgt := c if v != "face" else Vector3(c.x, aabb.position.y + h * 0.92, c.z)
		cam.look_at(tgt, Vector3.UP if v != "top" else Vector3.FORWARD)
		for i in 4: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [out, v])
	get_tree().quit()

func _find_ap(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer: return n
	for ch in n.get_children():
		var r = _find_ap(ch)
		if r: return r
	return null

func _aabb(n: Node) -> AABB:
	var r := AABB()
	var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
		if first: r = a; first = false
		else: r = r.merge(a)
	return r
