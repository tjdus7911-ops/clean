extends Node
## Site instability (hidden 0..100) + anomaly definitions (data/anomalies.json).
## The value is never shown as a number; it drives equipment readings and ambient events.

signal instability_changed(value: float, level: int)

enum Level { STABLE, CAUTION, DANGER, CRITICAL }
var instability := 10.0
var defs := {}
var resolved := {}         # anomaly_id -> true
var residual := {}         # anomaly_id -> true when residual contamination remained

func _ready() -> void:
	var path := "res://data/anomalies.json"
	if FileAccess.file_exists(path):
		var d = JSON.parse_string(FileAccess.get_file_as_string(path))
		for a in d["anomalies"]:
			defs[a["anomaly_id"]] = a

func reset() -> void:
	instability = 10.0
	resolved.clear(); residual.clear()

func add(amount: float, reason := "") -> void:
	var before := level()
	instability = clamp(instability + amount, 0.0, 100.0)
	instability_changed.emit(instability, level())
	if level() != before and level() > before:
		Horror.on_level_raised(level())

func set_value(v: float) -> void:
	instability = clamp(v, 0, 100)
	instability_changed.emit(instability, level())

func level() -> int:
	if instability < 25: return Level.STABLE
	if instability < 50: return Level.CAUTION
	if instability < 75: return Level.DANGER
	return Level.CRITICAL

func serialize() -> Dictionary:
	return {"instability": instability, "resolved": resolved, "residual": residual}

func deserialize(d: Dictionary) -> void:
	instability = d.get("instability", 10.0)
	resolved = d.get("resolved", {})
	residual = d.get("residual", {})
