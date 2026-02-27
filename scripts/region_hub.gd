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
	$Panel/Root/Body/Party/PartyActions/DismissBrann.pressed.connect(_on_dismiss_brann)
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

	for member_id in game_state.party:
		var label := Label.new()
		if member_id == "player":
			label.text = "You"
		else:
			var name := GameData.get_companion_name(member_id)
			var approval := game_state.get_approval(member_id)
			label.text = "%s (approval %d)" % [name, approval]
		$Panel/Root/Body/Party/PartyList.add_child(label)

	var brann_in_party := game_state.is_in_party("brann")
	$Panel/Root/Body/Party/PartyActions/RecruitBrann.disabled = brann_in_party
	$Panel/Root/Body/Party/PartyActions/DismissBrann.disabled = not brann_in_party

func _on_recruit_brann() -> void:
	game_state.add_to_party("brann")
	_refresh_party()

func _on_dismiss_brann() -> void:
	game_state.remove_from_party("brann")
	_refresh_party()
