extends Node

var current_region_id: String = ""
var current_location_id: String = ""

var flags := {}
var quest_stages := {}
var companion_approval := {
	"sera": 0,
}

var skills := {
	"persuasion": 3,
}

func get_flag(flag_id: String, default_value := false):
	return flags.get(flag_id, default_value)

func set_flag(flag_id: String, value) -> void:
	flags[flag_id] = value

func get_quest_stage(quest_id: String) -> int:
	return int(quest_stages.get(quest_id, 0))

func set_quest_stage(quest_id: String, stage: int) -> void:
	quest_stages[quest_id] = stage

func add_approval(companion_id: String, delta: int) -> void:
	companion_approval[companion_id] = int(companion_approval.get(companion_id, 0)) + delta

func get_skill_bonus(skill_id: String) -> int:
	return int(skills.get(skill_id, 0))
