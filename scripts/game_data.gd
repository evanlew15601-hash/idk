extends Node

static var _loaded := false
static var _regions: Array[Dictionary] = []
static var _regions_by_id := {}
static var _quests_by_id := {}

static func list_regions() -> Array[Dictionary]:
	_ensure_loaded()
	return _regions

static func get_region(region_id: String) -> Dictionary:
	_ensure_loaded()
	return _regions_by_id.get(region_id, {})

static func get_quest(quest_id: String) -> Dictionary:
	_ensure_loaded()
	return _quests_by_id.get(quest_id, {})

static func get_quest_name(quest_id: String) -> String:
	var q := get_quest(quest_id)
	return String(q.get("name", quest_id))

static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_load_quests()
	_load_regions()

static func _load_regions() -> void:
	var text := FileAccess.get_file_as_string("res://data/regions.json")
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	var list = data.get("regions", [])
	if typeof(list) != TYPE_ARRAY:
		return

	_regions = []
	_regions_by_id = {}

	for r in list:
		if typeof(r) != TYPE_DICTIONARY:
			continue
		var id := String(r.get("id", ""))
		if id == "":
			continue
		_regions.append(r)
		_regions_by_id[id] = r

static func _load_quests() -> void:
	var text := FileAccess.get_file_as_string("res://data/quests.json")
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	var list = data.get("quests", [])
	if typeof(list) != TYPE_ARRAY:
		return

	_quests_by_id = {}
	for q in list:
		if typeof(q) != TYPE_DICTIONARY:
			continue
		var id := String(q.get("id", ""))
		if id == "":
			continue
		_quests_by_id[id] = q
