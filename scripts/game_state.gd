extends Node

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 1

var _autosave_enabled := true

var _current_region_id: String = ""
var current_region_id: String:
	get:
		return _current_region_id
	set(value):
		if _current_region_id == value:
			return
		_current_region_id = value
		_maybe_save()

var _current_location_id: String = ""
var current_location_id: String:
	get:
		return _current_location_id
	set(value):
		if _current_location_id == value:
			return
		_current_location_id = value
		_maybe_save()

var flags := {}
var quest_stages := {}

var party: Array[String] = ["player", "sera"]

var companion_approval := {
	"sera": 0,
	"brann": 0,
}

var skills := {
	"persuasion": 3,
}

func _ready() -> void:
	load_game()

func get_flag(flag_id: String, default_value := false):
	return flags.get(flag_id, default_value)

func set_flag(flag_id: String, value) -> void:
	if flags.get(flag_id, null) == value:
		return
	flags[flag_id] = value
	_maybe_save()

func get_quest_stage(quest_id: String) -> int:
	return int(quest_stages.get(quest_id, 0))

func set_quest_stage(quest_id: String, stage: int) -> void:
	if int(quest_stages.get(quest_id, 0)) == stage:
		return
	quest_stages[quest_id] = stage
	_maybe_save()

func get_approval(companion_id: String) -> int:
	return int(companion_approval.get(companion_id, 0))

func add_approval(companion_id: String, delta: int) -> void:
	companion_approval[companion_id] = int(companion_approval.get(companion_id, 0)) + delta
	_maybe_save()

func is_in_party(member_id: String) -> bool:
	return party.has(member_id)

func add_to_party(member_id: String) -> void:
	if party.has(member_id):
		return
	party.append(member_id)
	_maybe_save()

func remove_from_party(member_id: String) -> void:
	if member_id == "player":
		return
	var idx := party.find(member_id)
	if idx == -1:
		return
	party.remove_at(idx)
	_maybe_save()

func get_skill_bonus(skill_id: String) -> int:
	return int(skills.get(skill_id, 0))

func _maybe_save() -> void:
	if not _autosave_enabled:
		return
	save_game()

func save_game() -> void:
	var data := {
		"version": SAVE_VERSION,
		"current_region_id": _current_region_id,
		"current_location_id": _current_location_id,
		"flags": flags,
		"quest_stages": quest_stages,
		"party": party,
		"companion_approval": companion_approval,
	}

	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data, "\t"))

func reset_game() -> void:
	_autosave_enabled = false
	_current_region_id = ""
	_current_location_id = ""
	flags = {}
	quest_stages = {}
	party = ["player", "sera"]
	companion_approval = {
		"sera": 0,
		"brann": 0,
	}
	_autosave_enabled = true

	var dir := DirAccess.open("user://")
	if dir != null and dir.file_exists("save.json"):
		dir.remove("save.json")

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var text := FileAccess.get_file_as_string(SAVE_PATH)
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed

	_current_region_id = String(data.get("current_region_id", ""))
	_current_location_id = String(data.get("current_location_id", ""))

	var loaded_flags = data.get("flags", {})
	if typeof(loaded_flags) == TYPE_DICTIONARY:
		flags = loaded_flags

	var loaded_quests = data.get("quest_stages", {})
	if typeof(loaded_quests) == TYPE_DICTIONARY:
		quest_stages = loaded_quests

	var loaded_party = data.get("party", null)
	if typeof(loaded_party) == TYPE_ARRAY:
		party = []
		for m in loaded_party:
			party.append(String(m))
		if not party.has("player"):
			party.push_front("player")

	var approvals := companion_approval.duplicate(true)
	var loaded_approvals = data.get("companion_approval", {})
	if typeof(loaded_approvals) == TYPE_DICTIONARY:
		for k in loaded_approvals.keys():
			approvals[String(k)] = int(loaded_approvals[k])
	companion_approval = approvals
