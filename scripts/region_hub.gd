extends Control

signal back_to_world_map
signal enter_location(location_id: String)
signal start_combat

var GameData := preload("res://data/game_data.gd")

func _ready() -> void:
	$Panel/Root/Header/Back.pressed.connect(func(): back_to_world_map.emit())
	$Panel/Root/Footer/Combat.pressed.connect(func(): start_combat.emit())
	_refresh()

func _refresh() -> void:
	var region := GameData.get_region(game_state.current_region_id)
	$Panel/Root/Header/RegionName.text = region.get("name", "Unknown Region")

	for child in $Panel/Root/Body/Locations/LocationsList.get_children():
		child.queue_free()
	for loc in region.get("locations", []):
		var b := Button.new()
		b.text = loc.get("name", loc.get("id", "Location"))
		b.pressed.connect(func(): enter_location.emit(String(loc.get("id", ""))))
		$Panel/Root/Body/Locations/LocationsList.add_child(b)

	for child in $Panel/Root/Body/Quests/QuestsList.get_children():
		child.queue_free()
	for q in region.get("quests", []):
		var quest_id := String(q.get("id", ""))
		var stage := game_state.get_quest_stage(quest_id)
		var label := Label.new()
		label.text = "%s (stage %d)" % [String(q.get("name", quest_id)), stage]
		$Panel/Root/Body/Quests/QuestsList.add_child(label)
