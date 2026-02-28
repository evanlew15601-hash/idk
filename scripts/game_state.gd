extends Node

signal quest_stage_changed(quest_id: String, old_stage: int, new_stage: int)
signal companion_recruited(companion_id: String)

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 2

const DEFAULT_SKILLS := {
	"persuasion": 3,
}

var player_name := ""
var player_portrait_id := ""
var player_portrait_path := ""
var player_background_id := ""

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

var _current_quest_id: String = ""
var current_quest_id: String:
	get:
		return _current_quest_id
	set(value):
		if _current_quest_id == value:
			return
		_current_quest_id = value
		_maybe_save()

var flags := {}
var quest_stages := {}

var _tracked_quest_id: String = ""
var tracked_quest_id: String:
	get:
		return _tracked_quest_id
	set(value):
		if _tracked_quest_id == value:
			return
		_tracked_quest_id = value
		_maybe_save()

var roster: Array[String] = ["sera"]
var active_party: Array[String] = ["sera"]

var companion_approval := {
	"sera": 0,
	"brann": 0,
}

var skills := DEFAULT_SKILLS.duplicate(true)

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
	var old_stage := int(quest_stages.get(quest_id, 0))
	if old_stage == stage:
		return
	quest_stages[quest_id] = stage
	quest_stage_changed.emit(quest_id, old_stage, stage)
	if old_stage < 1 and stage >= 1 and _tracked_quest_id == "":
		_tracked_quest_id = quest_id
	_maybe_save()

func get_approval(companion_id: String) -> int:
	return int(companion_approval.get(companion_id, 0))

func add_approval(companion_id: String, delta: int) -> void:
	companion_approval[companion_id] = int(companion_approval.get(companion_id, 0)) + delta
	_maybe_save()

func is_recruited(companion_id: String) -> bool:
	return roster.has(companion_id)

func recruit(companion_id: String) -> void:
	if roster.has(companion_id):
		return
	roster.append(companion_id)
	companion_recruited.emit(companion_id)
	_maybe_save()

func dismiss(companion_id: String) -> void:
	var idx := roster.find(companion_id)
	if idx == -1:
		return
	roster.remove_at(idx)
	remove_from_active_party(companion_id)
	_maybe_save()

func is_in_active_party(companion_id: String) -> bool:
	return active_party.has(companion_id)

func add_to_active_party(companion_id: String) -> void:
	if not roster.has(companion_id):
		return
	if active_party.has(companion_id):
		return
	active_party.append(companion_id)
	_maybe_save()

func remove_from_active_party(companion_id: String) -> void:
	var idx := active_party.find(companion_id)
	if idx == -1:
		return
	active_party.remove_at(idx)
	_maybe_save()

func get_skill_bonus(skill_id: String) -> int:
	return int(skills.get(skill_id, 0))

func get_default_skills() -> Dictionary:
	return DEFAULT_SKILLS.duplicate(true)

func is_character_created() -> bool:
	return player_name.strip_edges() != ""

func create_character(new_player_name: String, new_portrait_id: String, new_portrait_path: String, new_background_id: String, new_skills: Dictionary) -> void:
	player_name = new_player_name.strip_edges()
	player_portrait_id = new_portrait_id
	player_portrait_path = new_portrait_path
	player_background_id = new_background_id
	skills = new_skills.duplicate(true)
	_maybe_save()

func _maybe_save() -> void:
	if not _autosave_enabled:
		return
	save_game()

func save_game() -> void:
	var data := {
		"version": SAVE_VERSION,
		"player_name": player_name,
		"player_portrait_id": player_portrait_id,
		"player_portrait_path": player_portrait_path,
		"player_background_id": player_background_id,
		"skills": skills,
		"current_region_id": _current_region_id,
		"current_location_id": _current_location_id,
		"current_quest_id": _current_quest_id,
		"flags": flags,
		"quest_stages": quest_stages,
		"tracked_quest_id": _tracked_quest_id,
		"roster": roster,
		"active_party": active_party,
		"companion_approval": companion_approval,
	}

	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data, "\t"))

func reset_game() -> void:
	_autosave_enabled = false
	player_name = ""
	player_portrait_id = ""
	player_portrait_path = ""
	player_background_id = ""
	skills = DEFAULT_SKILLS.duplicate(true)
	_current_region_id = ""
	_current_location_id = ""
	_current_quest_id = ""
	flags = {}
	quest_stages = {}
	_tracked_quest_id = ""
	roster = ["sera"]
	active_party = ["sera"]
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

	player_name = String(data.get("player_name", ""))
	player_portrait_id = String(data.get("player_portrait_id", ""))
	player_portrait_path = String(data.get("player_portrait_path", ""))
	player_background_id = String(data.get("player_background_id", ""))

	var loaded_version := int(data.get("version", 0))
	if loaded_version < 2 and player_name.strip_edges() == "":
		player_name = "Player"

	var loaded_skills = data.get("skills", null)
	var merged_skills := DEFAULT_SKILLS.duplicate(true)
	if typeof(loaded_skills) == TYPE_DICTIONARY:
		for k in loaded_skills.keys():
			merged_skills[String(k)] = int(loaded_skills[k])
	skills = merged_skills

	_current_region_id = String(data.get("current_region_id", ""))
	_current_location_id = String(data.get("current_location_id", ""))
	_current_quest_id = String(data.get("current_quest_id", ""))
	_tracked_quest_id = String(data.get("tracked_quest_id", ""))

	var loaded_flags = data.get("flags", {})
	if typeof(loaded_flags) == TYPE_DICTIONARY:
		flags = loaded_flags

	var loaded_quests = data.get("quest_stages", {})
	if typeof(loaded_quests) == TYPE_DICTIONARY:
		quest_stages = loaded_quests

	var loaded_roster = data.get("roster", null)
	if typeof(loaded_roster) == TYPE_ARRAY:
		roster = []
		for m in loaded_roster:
			roster.append(String(m))

	var loaded_active = data.get("active_party", null)
	var has_active := typeof(loaded_active) == TYPE_ARRAY
	if has_active:
		active_party = []
		for m in loaded_active:
			active_party.append(String(m))

	var legacy_party = data.get("party", null)
	if (typeof(loaded_roster) != TYPE_ARRAY or typeof(loaded_active) != TYPE_ARRAY) and typeof(legacy_party) == TYPE_ARRAY:
		roster = []
		active_party = []
		for m in legacy_party:
			var id := String(m)
			if id == "player":
				continue
			roster.append(id)
			active_party.append(id)

	if roster.size() == 0:
		roster = ["sera"]

	var filtered_active: Array[String] = []
	for id in active_party:
		if roster.has(id):
			filtered_active.append(id)
	active_party = filtered_active

	if not has_active and typeof(legacy_party) != TYPE_ARRAY:
		active_party = roster.duplicate()

	var approvals := companion_approval.duplicate(true)
	var loaded_approvals = data.get("companion_approval", {})
	if typeof(loaded_approvals) == TYPE_DICTIONARY:
		for k in loaded_approvals.keys():
			approvals[String(k)] = int(loaded_approvals[k])
	companion_approval = approvals
