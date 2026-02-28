extends Control

var WorldRules := preload("res://scripts/world_rules.gd")

@onready var container := Control.new()

func _ready() -> void:
	add_child(container)
	container.anchors_preset = Control.PRESET_FULL_RECT

	if not game_state.is_character_created():
		_show_character_creator()
		return

	if game_state.current_region_id != "":
		_show_region_hub()
		return
	_show_world_map()

func _clear_container() -> void:
	for child in container.get_children():
		child.queue_free()

func _show_character_creator() -> void:
	_clear_container()
	var scene := preload("res://scenes/character_creator.tscn").instantiate()
	container.add_child(scene)
	scene.finished.connect(_on_character_creator_finished)

func _on_character_creator_finished() -> void:
	_show_world_map()

func _on_new_game_requested() -> void:
	game_state.reset_game()
	_show_character_creator()

func _show_world_map() -> void:
	_clear_container()
	var scene := preload("res://scenes/world_map.tscn").instantiate()
	container.add_child(scene)
	scene.region_selected.connect(_on_region_selected)
	scene.new_game_requested.connect(_on_new_game_requested)

func _on_region_selected(region_id: String) -> void:
	game_state.current_region_id = region_id
	_show_region_hub()

func _show_region_hub() -> void:
	_clear_container()
	var scene := preload("res://scenes/region_hub.tscn").instantiate()
	container.add_child(scene)
	scene.back_to_world_map.connect(_on_back_to_world_map)
	scene.enter_location.connect(_on_enter_location)
	scene.start_quest.connect(_on_start_quest)
	scene.start_combat.connect(_show_combat)
	scene.open_journal.connect(_show_journal)

func _on_back_to_world_map() -> void:
	game_state.current_location_id = ""
	game_state.current_quest_id = ""
	game_state.current_region_id = ""
	_show_world_map()

func _on_enter_location(location_id: String) -> void:
	game_state.current_location_id = location_id

	var dialogue_id := location_id
	if not FileAccess.file_exists("res://data/dialogue/%s.dlg" % dialogue_id):
		dialogue_id = "intro"

	_show_dialogue(dialogue_id)

func _on_start_quest(quest_id: String) -> void:
	game_state.current_location_id = ""
	game_state.current_quest_id = quest_id
	_show_dialogue(quest_id)

func _show_dialogue(dialogue_id: String) -> void:
	_clear_container()
	var scene := preload("res://scenes/dialogue.tscn").instantiate()
	container.add_child(scene)
	scene.finished.connect(_on_dialogue_finished)
	scene.start(dialogue_id)

func _on_dialogue_finished() -> void:
	if game_state.current_location_id != "":
		game_state.current_location_id = ""

	if game_state.current_quest_id != "":
		var quest_id := game_state.current_quest_id
		if game_state.get_quest_stage(quest_id) >= WorldRules.QUEST_COMPLETE_STAGE:
			game_state.current_quest_id = ""

	_show_region_hub()

func _show_journal() -> void:
	_clear_container()
	var scene := preload("res://scenes/quest_journal.tscn").instantiate()
	container.add_child(scene)
	scene.closed.connect(_show_region_hub)

func _show_combat() -> void:
	_clear_container()
	var scene := preload("res://scenes/combat.tscn").instantiate()
	container.add_child(scene)
	scene.finished.connect(_show_region_hub)
