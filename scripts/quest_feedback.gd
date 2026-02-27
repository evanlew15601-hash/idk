extends Node

var GameData := preload("res://scripts/game_data.gd")
var WorldRules := preload("res://scripts/world_rules.gd")

func _ready() -> void:
	call_deferred("_wire")

func _wire() -> void:
	game_state.quest_stage_changed.connect(_on_quest_stage_changed)
	game_state.companion_recruited.connect(_on_companion_recruited)

func _toast(text: String, bgcolor: Color) -> void:
	if not get_tree().get_root().has_node("ToastParty"):
		return
	var toast = get_tree().get_root().get_node("ToastParty")
	toast.show({
		"text": text,
		"gravity": "top",
		"direction": "right",
		"bgcolor": bgcolor,
		"color": Color(1, 1, 1, 1),
		"text_size": 18,
	})

func _on_companion_recruited(companion_id: String) -> void:
	_toast("Recruited: %s" % GameData.get_companion_name(companion_id), Color(0, 0, 0, 0.75))

func _on_quest_stage_changed(quest_id: String, old_stage: int, new_stage: int) -> void:
	var name := GameData.get_quest_name(quest_id)
	if old_stage < 1 and new_stage >= 1 and new_stage < WorldRules.QUEST_COMPLETE_STAGE:
		_toast("Quest started: %s" % name, Color(0.15, 0.2, 0.55, 0.85))
		return

	if old_stage < WorldRules.QUEST_COMPLETE_STAGE and new_stage >= WorldRules.QUEST_COMPLETE_STAGE:
		_toast("Quest complete: %s" % name, Color(0.15, 0.5, 0.2, 0.85))
		return

	if new_stage >= 1 and new_stage < WorldRules.QUEST_COMPLETE_STAGE:
		_toast("Quest updated: %s" % name, Color(0.1, 0.1, 0.1, 0.8))
