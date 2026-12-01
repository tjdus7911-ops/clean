extends Node
## Subtitled dialogue (no voice acting yet: text + optional radio/phone noise).

signal line_shown(speaker: String, text: String, dur: float)
signal line_cleared
signal sequence_finished(id: String)

var _queue: Array = []
var _busy := false
var current_seq := ""

func say(speaker_key: String, text_key: String, dur := -1.0, sfx := "") -> void:
	_queue.append({"speaker": speaker_key, "text": text_key, "dur": dur, "sfx": sfx})
	if not _busy:
		_next()

func sequence(id: String, lines: Array) -> void:
	## lines: [[speaker_key, text_key], ...]; emits sequence_finished(id)
	current_seq = id
	for l in lines:
		say(l[0], l[1], l[2] if l.size() > 2 else -1.0, l[3] if l.size() > 3 else "")
	_queue.append({"end": id})
	if not _busy:
		_next()

func is_busy() -> bool:
	return _busy

func _next() -> void:
	if _queue.is_empty():
		_busy = false
		line_cleared.emit()
		return
	_busy = true
	var l: Dictionary = _queue.pop_front()
	if l.has("end"):
		sequence_finished.emit(l["end"])
		_next()
		return
	var txt := tr(l["text"])
	var dur: float = l["dur"] if l["dur"] > 0 else clamp(1.6 + txt.length() * 0.075, 2.2, 7.0)
	if Game.autotest:
		dur = min(dur, 0.6)
	if l["sfx"] != "":
		Audio.play(l["sfx"], null, -10.0)
	line_shown.emit(tr(l["speaker"]) if l["speaker"] != "" else "", txt, dur)
	await get_tree().create_timer(dur, false).timeout
	_next()

func skip() -> void:
	## (not bound by default) clears pending lines
	_queue = _queue.filter(func(l): return l.has("end"))
