extends Node

static var _loaded := false
static var _regions: Array[Dictionary] = []
static var _regions_by_id := {}
static var _quests_by_id := {}
static var _companions_by_id := {}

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

static func get_companion(companion_id: String) -> Dictionary:
	_ensure_loaded()
	return _companions_by_id.get(companion_id, {})

static func get_companion_name(companion_id: String) -> String:
	var c := get_companion(companion_id)
	return String(c.get("name", companion_id))

static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_load_quests()
	_load_regions()
	_load_companions()

static func _load_regions() -> void:
	var path := "res://data/regions.json"
	if not FileAccess.file_exists(path):
		push_error("Missing %s" % path)
		return

	var text := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Invalid JSON in %s" % path)
		return
	var data: Dictionary = parsed
	var list = data.get("regions", [])
	if typeof(list) != TYPE_ARRAY:
		push_error("%s: expected { regions: [] }" % path)
		return

	_regions = []
	_regions_by_id = {}

	for r in list:
		if typeof(r) != TYPE_DICTIONARY:
			push_error("%s: region entry is not an object" % path)
			continue
		var id := String(r.get("id", ""))
		if id == "":
			push_error("%s: region missing id" % path)
			continue
		if _regions_by_id.has(id):
			push_error("%s: duplicate region id '%s'" % [path, id])
			continue
		_regions.append(r)
		_regions_by_id[id] = r

static func _load_quests() -> void:
	var path := "res://data/quests.json"
	if not FileAccess.file_exists(path):
		push_error("Missing %s" % path)
		return

	var text := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Invalid JSON in %s" % path)
		return
	var data: Dictionary = parsed
	var list = data.get("quests", [])
	if typeof(list) != TYPE_ARRAY:
		push_error("%s: expected { quests: [] }" % path)
		return

	_quests_by_id = {}
	for q in list:
		if typeof(q) != TYPE_DICTIONARY:
			push_error("%s: quest entry is not an object" % path)
			continue
		var id := String(q.get("id", ""))
		if id == "":
			push_error("%s: quest missing id" % path)
			continue
		if _quests_by_id.has(id):
			push_error("%s: duplicate quest id '%s'" % [path, id])
			continue
		_quests_by_id[id] = q

static func _load_companions() -> void:
	var path := "res://data/companions.json"
	if not FileAccess.file_exists(path):
		push_error("Missing %s" % path)
		return

	var text := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Invalid JSON in %s" % path)
		return
	var data: Dictionary = parsed
	var list = data.get("companions", [])
	if typeof(list) != TYPE_ARRAY:
		push_error("%s: expected { companions: [] }" % path)
		return

	_companions_by_id = {}
	for c in list:
		if typeof(c) != TYPE_DICTIONARY:
			push_error("%s: companion entry is not an object" % path)
			continue
		var id := String(c.get("id", ""))
		if id == "":
			push_error("%s: companion missing id" % path)
			continue
		if _companions_by_id.has(id):
			push_error("%s: duplicate companion id '%s'" % [path, id])
			continue
		_companions_by_id[id] = c
