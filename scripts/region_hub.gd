extends Control

signal back_to_world_map
signal enter_location(location_id: String)
signal start_combat

var GameData := preload("res://scripts/game_data.gd")
var WorldRules := preload("res://scripts/world_rules.gd")

func _ready() -> void:
	$Panel/Root/Header/Back.pressed.connect(func(): back_to_world_map.emit())
	$Panel/Root/Footer/Combat.pressed.connect(func(): start_combat.emit())
	$Panel/Root/Body/Party/PartyActions/RecruitBrann.pressed.connect(_on_recruit_brann)
	_refresh()

func _refresh() -> void:
	var region := GameData.get_region(game_state.current_region_id)
	$Panel/Root/Header/RegionName.text = String(region.get("name", "Unknown Region"))

	for child in $Panel/Root/Body/Locations/LocationsList.get_children():
		child.queue_free()
	for loc in WorldRules.available_locations(region, game_state):
		var b := Button.new()
		b.text = String(loc.get("name", loc.get("id", "Location")))
		b.pressed.connect(func(): enter_location.emit(String(loc.get("id", ""))))
		$Panel/Root/Body/Locations/LocationsList.add_child(b)

	for child in $Panel/Root/Body/Quests/QuestsList.get_children():
		child.queue_free()
	for q in WorldRules.available_quests(region, game_state):
		var quest_id := String(q.get("id", ""))
		var stage := game_state.get_quest_stage(quest_id)
		var label := Label.new()
		label.text = "%s (stage %d)" % [GameData.get_quest_name(quest_id), stage]
		$Panel/Root/Body/Quests/QuestsList.add_child(label)

	_refresh_party()

func _refresh_party() -> void:
	for child in $Panel/Root/Body/Party/PartyList.get_children():
		child.queue_free()

	for companion_id in game_state.roster:
		var row := HBoxContainer.new()

		var label := Label.new()
		var name := GameData.get_companion_name(companion_id)
		var approval := game_state.get_approval(companion_id)
		label.text = "%s (approval %d)" % [name, approval]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)

		var btn := Button.new()
		btn.text = game_state.is_in_active_party(companion_id) ? "Leave" : "Bring"
		btn.pressed.connect(func(): _toggle_active(companion_id))
		row.add_child(btn)

		$Panel/Root/Body/Party/PartyList.add_child(row)

	$Panel/Root/Body/Party/PartyActions/RecruitBrann.disabled = game_state.is_recruited("brann")

func _toggle_active(companion_id: String) -> void:
	if game_state.is_in_active_party(companion_id):
		game_state.remove_from_active_party(companion_id)
	else:
		game_state.add_to_active_party(companion_id)
	_refresh_party()

func _on_recruit_brann() -> void:
	game_state.recruit("brann")
	game_state.add_to_active_party("brann")
	_refresh_party()
