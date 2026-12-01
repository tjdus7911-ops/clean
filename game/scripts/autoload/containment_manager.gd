extends Node
## Record of sealed objects across sites (carried into chapter 5 storage room).

signal sealed(record: Dictionary)
signal unsealed(item_id: String)

var records: Array = []   # [{item_id, site, label, remover, correct, residual}]

func reset() -> void:
	records.clear()

func seal(item_id: String, site: String, label: String, remover: String, correct: bool) -> void:
	unseal(item_id)
	var r := {"item_id": item_id, "site": site, "label": label, "remover": remover, "correct": correct}
	records.append(r)
	sealed.emit(r)

func unseal(item_id: String) -> void:
	for i in range(records.size() - 1, -1, -1):
		if records[i]["item_id"] == item_id:
			records.remove_at(i)
			unsealed.emit(item_id)

func sealed_at(site: String) -> Array:
	return records.filter(func(r): return r["site"] == site)

func serialize() -> Array:
	return records.duplicate(true)

func deserialize(d: Array) -> void:
	records = d
