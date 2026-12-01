extends Node
## Sound library + 2D/3D playback, loops, ambience crossfade.
## Files live in res://assets/audio/<name>.wav ; variants: <name>_1.wav, <name>_2.wav ...

const DIR := "res://assets/audio/"
var _cache := {}          # name -> Array[AudioStream]
var _loops := {}          # key -> player
var _amb: AudioStreamPlayer = null
var _amb_name := ""
var duck := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_index()

func _index() -> void:
	var files := DirAccess.get_files_at(DIR)
	for f in files:
		var fn := f.trim_suffix(".import")
		if not fn.ends_with(".wav") and not fn.ends_with(".ogg"):
			continue
		var base := fn.get_basename()
		var key := base
		var parts := base.rsplit("_", true, 1)
		if parts.size() == 2 and parts[1].is_valid_int():
			key = parts[0]
		if not _cache.has(key):
			_cache[key] = []
		var path := DIR + fn
		if not (_cache[key] as Array).has(path):
			_cache[key].append(path)

func has_sound(n: String) -> bool:
	return _cache.has(n)

func _stream(n: String) -> AudioStream:
	if not _cache.has(n):
		push_warning("missing sound " + n)
		return null
	var arr: Array = _cache[n]
	return load(arr[randi() % arr.size()])

func play(n: String, at = null, vol_db := 0.0, pitch_var := 0.06, bus := "SFX", max_dist := 18.0) -> Node:
	var s := _stream(n)
	if s == null:
		return null
	var p: Node
	if at is Vector3 or at is Node3D:
		var p3 := AudioStreamPlayer3D.new()
		p3.stream = s
		p3.volume_db = vol_db
		p3.max_distance = max_dist
		p3.unit_size = 2.5
		p3.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p3.bus = bus
		p3.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
		p3.attenuation_filter_cutoff_hz = 9000
		if at is Node3D:
			(at as Node3D).add_child(p3)
		else:
			_world_root().add_child(p3)
			p3.global_position = at
		p = p3
		p3.play()
	else:
		var p2 := AudioStreamPlayer.new()
		p2.stream = s
		p2.volume_db = vol_db
		p2.bus = bus
		p2.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
		add_child(p2)
		p2.play()
		p = p2
	p.finished.connect(p.queue_free)
	return p

func _world_root() -> Node:
	var cs := get_tree().current_scene
	return cs if cs else self

func loop(key: String, n: String, at = null, vol_db := 0.0, bus := "SFX") -> Node:
	if _loops.has(key) and is_instance_valid(_loops[key]):
		return _loops[key]
	var s := _stream(n)
	if s == null:
		return null
	if s is AudioStreamWAV:
		s = s.duplicate()
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
	var p: Node
	if at is Vector3 or at is Node3D:
		var p3 := AudioStreamPlayer3D.new()
		p3.stream = s; p3.volume_db = vol_db; p3.bus = bus; p3.unit_size = 2.5; p3.max_distance = 20
		if at is Node3D: (at as Node3D).add_child(p3)
		else:
			_world_root().add_child(p3); p3.global_position = at
		p3.play(); p = p3
	else:
		var p2 := AudioStreamPlayer.new()
		p2.stream = s; p2.volume_db = vol_db; p2.bus = bus
		add_child(p2); p2.play(); p = p2
	_loops[key] = p
	return p

func set_loop_volume(key: String, vol_db: float) -> void:
	if _loops.has(key) and is_instance_valid(_loops[key]):
		_loops[key].volume_db = vol_db

func stop_loop(key: String, fade := 0.15) -> void:
	if not _loops.has(key):
		return
	var p = _loops[key]
	_loops.erase(key)
	if not is_instance_valid(p):
		return
	if fade <= 0:
		p.queue_free(); return
	var tw = p.create_tween()
	tw.tween_property(p, "volume_db", -60.0, fade)
	tw.tween_callback(p.queue_free)

func ambience(n: String, vol_db := -6.0, fade := 2.0) -> void:
	if n == _amb_name:
		return
	_amb_name = n
	if _amb and is_instance_valid(_amb):
		var old := _amb
		var tw := old.create_tween()
		tw.tween_property(old, "volume_db", -60.0, fade)
		tw.tween_callback(old.queue_free)
	if n == "":
		_amb = null
		return
	var s := _stream(n)
	if s == null:
		return
	if s is AudioStreamWAV:
		s = s.duplicate()
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
	_amb = AudioStreamPlayer.new()
	_amb.stream = s
	_amb.bus = "Ambience"
	_amb.volume_db = -60
	add_child(_amb)
	_amb.play()
	var tw2 := _amb.create_tween()
	tw2.tween_property(_amb, "volume_db", vol_db, fade)

func silence(t := 1.5) -> void:
	## "sudden silence" used before scares: duck ambience bus
	var idx := AudioServer.get_bus_index("Ambience")
	AudioServer.set_bus_mute(idx, true)
	await get_tree().create_timer(t).timeout
	AudioServer.set_bus_mute(idx, false)

func stop_all() -> void:
	for k in _loops.keys():
		stop_loop(k, 0)
	ambience("", -60, 0.3)
