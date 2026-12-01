extends Node
## Global game state: current chapter, flags, scene transitions, pause, checkpoints.

signal flag_changed(name: String, value)
signal chapter_changed(id: String)
signal ui_block_changed(blocked: bool)

const CHAPTER_SCENES := {
	"prologue": "res://scenes/office.tscn",
	"ch1": "res://scenes/apt304.tscn",
	"interlude1": "res://scenes/office.tscn",
}

var chapter := "prologue"
var flags := {}
var player: Node = null           # set by Player._ready
var level: Node = null            # current level script root
var ui_blockers := {}             # name -> true; when non-empty player input is blocked
var autotest := false
var start_time_msec := 0
var hidden_records := {}          # company records found (true ending)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("autotest"):
			autotest = true
	_setup_audio_buses()

func _setup_audio_buses() -> void:
	for bus in ["SFX", "Voice", "Ambience", "Reverb"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var rv := AudioServer.get_bus_index("Reverb")
	if AudioServer.get_bus_effect_count(rv) == 0:
		var r := AudioEffectReverb.new()
		r.room_size = 0.35; r.damping = 0.6; r.wet = 0.18; r.dry = 0.9
		AudioServer.add_bus_effect(rv, r)
	AudioServer.set_bus_send(AudioServer.get_bus_index("SFX"), "Reverb")
	AudioServer.set_bus_send(AudioServer.get_bus_index("Reverb"), "Master")

func set_flag(n: String, v = true) -> void:
	if flags.get(n) == v:
		return
	flags[n] = v
	flag_changed.emit(n, v)

func flag(n: String, default = false):
	return flags.get(n, default)

func block_input(who: String, on: bool) -> void:
	if on:
		ui_blockers[who] = true
	else:
		ui_blockers.erase(who)
	ui_block_changed.emit(is_input_blocked())

func is_input_blocked() -> bool:
	return not ui_blockers.is_empty()

func new_game() -> void:
	flags.clear()
	hidden_records.clear()
	Quests.reset_all()
	Evidence.reset()
	Anomaly.reset()
	Diagnosis.reset()
	Containment.reset()
	Horror.reset()
	start_time_msec = Time.get_ticks_msec()
	goto_chapter("prologue")

func goto_chapter(id: String, from_save := false) -> void:
	chapter = id
	ui_blockers.clear()
	chapter_changed.emit(id)
	if not from_save:
		Quests.load_chapter(id)
	var path: String = CHAPTER_SCENES.get(id, "res://scenes/main_menu.tscn")
	_change_scene(path)

func _change_scene(path: String) -> void:
	await Fade.fade_out(0.6)
	get_tree().paused = false
	get_tree().change_scene_to_file(path)

func to_main_menu() -> void:
	ui_blockers.clear()
	get_tree().paused = false
	Audio.stop_all()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func playtime_minutes() -> float:
	return (Time.get_ticks_msec() - start_time_msec) / 60000.0
