extends Node
## Dev: screenshot of the main menu (args: out=/tmp/x.png settings=1)
func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv = a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	await get_tree().process_frame
	reparent(get_tree().root)
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	await get_tree().create_timer(4.0).timeout
	if args.get("settings", "0") == "1":
		get_tree().current_scene._settings()
		await get_tree().create_timer(1.0).timeout
	if args.get("chapters", "0") == "1":
		get_tree().current_scene._chapters()
		await get_tree().create_timer(1.0).timeout
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args.get("out", "/tmp/menu.png"))
	get_tree().quit()
