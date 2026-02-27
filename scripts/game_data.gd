extends Node

const WorldRules = preload("res://scripts/world_rules.gd")

static var _loaded := false
static var _regions: Array[Dictionary] = []
static var _regions_by_id := {}
static var _quests: Array[Dictionary] = []
static var _quests_by_id := {}
static var _companions_by_id := {}

static func list_regions() -> Array[Dictionary]:
	_ensure_loaded()
	return _regions

static func get_region(region_id: String) -> Dictionary:
	_ensure_loaded()
	return _regions_by_id.get(region_id, {})

static func list_quests() -> Array[Dictionary]:
	_ensure_loaded()
	return _quests

static func get_region_id_for_location(location_id: String) -> String:
	_ensure_loaded()
	for r in _regions:
		var region_id := String(r.get("id", ""))
		for loc in r.get("locations", []):
			if typeof(loc) != TYPE_DICTIONARY:
				continue
			if String(loc.get("id", "")) == location_id:
				return region_id
	return ""

static func get_quest(quest_id: String) -> Dictionary:
	_ensure_loaded()
	return _quests_by_id.get(quest_id, {})

static func get_quest_name(quest_id: String) -> String:
	var q := get_quest(quest_id)
	return String(q.get("name", quest_id))

static func get_quest_summary(quest_id: String) -> String:
	var q := get_quest(quest_id)
	return String(q.get("summary", ""))

static func get_quest_stage_info(quest_id: String, stage: int) -> Dictionary:
	var q := get_quest(quest_id)
	var stages = q.get("stages", {})
	if typeof(stages) != TYPE_DICTIONARY:
		return {}
	var sd: Dictionary = stages
	var key := str(stage)
	if sd.has(key) and typeof(sd[key]) == TYPE_DICTIONARY:
		return sd[key]

	var best_key := -1
	var best: Dictionary = {}
	for k in sd.keys():
		var ks := int(k)
		if ks <= stage and ks > best_key and typeof(sd[k]) == TYPE_DICTIONARY:
			best_key = ks
			best = sd[k]
	return best

static func get_quest_stage_title(quest_id: String, stage: int) -> String:
	return String(get_quest_stage_info(quest_id, stage).get("title", ""))

static func get_quest_objective(quest_id: String, stage: int) -> String:
	return String(get_quest_stage_info(quest_id, stage).get("objective", ""))

static func get_quest_target_location(quest_id: String, stage: int) -> String:
	return String(get_quest_stage_info(quest_id, stage).get("target_location", ""))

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
	_validate_data()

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

	_quests = []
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
		_quests.append(q)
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

static func _validate_data() -> void:
	var location_ids := {}
	for region in _regions:
		for loc in region.get("locations", []):
			if typeof(loc) != TYPE_DICTIONARY:
				continue
			var location_id := String(loc.get("id", ""))
			if location_id != "":
				location_ids[location_id] = true

	for region in _regions:
		var region_id := String(region.get("id", ""))

		for loc in region.get("locations", []):
			if typeof(loc) != TYPE_DICTIONARY:
				continue
			var ld: Dictionary = loc
			var location_id := String(ld.get("id", ""))
			if location_id != "":
				var dlg_path := "res://data/dialogue/%s.dlg" % location_id
				if not FileAccess.file_exists(dlg_path):
					push_warning("Missing location dialogue: %s" % dlg_path)

			for cid in WorldRules.required_companions(ld):
				if not _companions_by_id.has(cid):
					push_error("regions.json: region '%s' location '%s' requires unknown companion '%s'" % [region_id, location_id, cid])

		for q in region.get("quests", []):
			if typeof(q) != TYPE_DICTIONARY:
				continue
			var qd: Dictionary = q
			var quest_id := String(qd.get("id", ""))
			if quest_id == "":
				continue
			if not _quests_by_id.has(quest_id):
				push_error("regions.json: region '%s' references unknown quest '%s'" % [region_id, quest_id])
			for cid in WorldRules.required_companions(qd):
				if not _companions_by_id.has(cid):
					push_error("regions.json: region '%s' quest '%s' requires unknown companion '%s'" % [region_id, quest_id, cid])
			var dlg_path := "res://data/dialogue/%s.dlg" % quest_id
			if not FileAccess.file_exists(dlg_path):
				push_warning("Missing quest dialogue: %s" % dlg_path)

	for q in _quests:
		var quest_id := String(q.get("id", ""))
		if quest_id == "":
			continue
		var stages = q.get("stages", {})
		if typeof(stages) != TYPE_DICTIONARY:
			continue
		var sd: Dictionary = stages
		for k in sd.keys():
			if typeof(sd[k]) != TYPE_DICTIONARY:
				continue
			var stage_info: Dictionary = sd[k]
			var target_location := String(stage_info.get("target_location", ""))
			if target_location != "" and not location_ids.has(target_location):
				push_warning("quests.json: quest '%s' stage '%s' targets unknown location '%s'" % [quest_id, String(k), target_location])
