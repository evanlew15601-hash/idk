extends Control

signal region_selected(region_id: String)
signal new_game_requested

var GameData := preload("res://scripts/game_data.gd")
var WorldRules := preload("res://scripts/world_rules.gd")

func _ready() -> void:
	$Panel/VBox/NewGame.pressed.connect(_on_new_game)
	_refresh_regions()

func _refresh_regions() -> void:
	for child in $Panel/VBox/RegionsList.get_children():
		child.queue_free()

	var objective_region_id := ""
	var tracked := String(game_state.tracked_quest_id)
	if tracked != "":
		var stage := game_state.get_quest_stage(tracked)
		if stage > 0 and stage < WorldRules.QUEST_COMPLETE_STAGE:
			var target_location := GameData.get_quest_target_location(tracked, stage)
			if target_location != "":
				objective_region_id = GameData.get_region_id_for_location(target_location)

	for r in GameData.list_regions():
		var b := Button.new()
		var region_id := String(r.get("id", ""))
		var name := String(r.get("name", region_id != "" ? region_id : "Region"))
		b.text = "Go to %s" % name
		if region_id != "" and region_id == objective_region_id:
			b.text += " [Objective]"
			b.tooltip_text = "Tracked quest objective"
		b.pressed.connect(func(): region_selected.emit(region_id))
		$Panel/VBox/RegionsList.add_child(b)

func _on_new_game() -> void:
	new_game_requested.emit()
