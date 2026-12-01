extends Tool
class_name RecorderTool
## Voice recorder. LMB start/stop recording (max 10 s). RMB plays the last clip from the device.
## What the recorder captures can differ from what you hear in the room.

var recording := false
var rec_time := 0.0
var rec_pos := Vector3.ZERO
var last_clip := ""
var label: Label3D
var _blink := 0.0

func _init() -> void:
	tool_id = "recorder"; name_key = "TOOL_RECORDER"; slot = 7
	model_path = "res://assets/models/props/recorder.glb"
	rest_pos = Vector3(0.16, -0.17, -0.34)
	rest_rot = Vector3(10, 0, 0)

func _tool_ready() -> void:
	label = screen_label(46, Color(0.75, 0.9, 1.0))
	label.text = "STOP"

func _on_equip() -> void:
	set_screen_glow(true, 0.8)

func use_start() -> void:
	if recording:
		_stop()
	else:
		recording = true
		rec_time = 0.0
		rec_pos = global_position
		Audio.play("rec_button", null, -8.0)

func use_end() -> void:
	pass

func _stop() -> void:
	recording = false
	Audio.play("rec_button", null, -8.0)
	if rec_time < 2.0:
		Dialogue.say("", "MSG_REC_TOO_SHORT", 2.0)
		label.text = "STOP"
		return
	var res := {"sound": "rec_roomtone", "loc_key": "TGT_AREA", "supports": []}
	if Game.level and Game.level.has_method("recording_result"):
		res = Game.level.recording_result(rec_pos, rec_time)
	var id := "%s_%d" % [res["loc_key"].to_lower(), Evidence.recordings.size()]
	Evidence.add_recording(id, res["sound"], res["loc_key"], res["supports"])
	last_clip = res["sound"]
	label.text = "SAVED"

func alt_use() -> void:
	if last_clip == "" or recording:
		return
	label.text = "PLAY"
	var p := Audio.play(last_clip, self, -2.0, 0.0, "Voice")
	if p:
		await p.finished
	label.text = "STOP"

func _tool_process(delta: float) -> void:
	if recording:
		rec_time += delta
		_blink += delta
		label.text = ("● " if fmod(_blink, 1.0) < 0.5 else "  ") + "REC %02d" % int(rec_time)
		if rec_time >= 10.0:
			_stop()

func context_prompt() -> String:
	if recording:
		return "[LMB] " + tr("PROMPT_REC_STOP")
	return "[LMB] " + tr("PROMPT_REC_START") + ("   [RMB] " + tr("PROMPT_REC_PLAY") if last_clip != "" else "")
