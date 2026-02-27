extends Control

signal back_to_world_map
signal enter_location(location_id: String)
signal start_combat
signal start_quest(quest_id: String)
signal open_journal

var GameData := preload("res://scripts/game_data.gd")
var WorldRules := preload("res://scripts/world_rules.gd")

var _pending_action_type := ""
var _pending_action_id := ""
var _pending_required_to_add: Array[String] = []

func _ready() -> void:
	$Panel/Root/Header/Back.pressed.connect(func(): back_to_world_map.emit())
	$Panel/Root/Footer/Combat.pressed.connect(_on_combat_pressed)
	$Panel/Root/Footer/Journal.pressed.connect(func(): open_journal.emit())
	$RequireBringDialog.confirmed.connect(_on_require_confirmed)
	$RequireBringDialog.canceled.connect(_on_require_canceled)
	_refresh()

func _refresh() -> void:
	var region := GameData.get_region(game_state.current_region_id)
	var region_name := String(region.get("name", "Unknown Region"))
	var tracked_text := _tracked_objective_text()
	$Panel/Root/Header/RegionName.text = tracked_text == "" ? region_name : (region_name + "\n" + tracked_text)

	for child in $Panel/Root/Body/Locations/LocationsList.get_children():
		child.queue_free()
	for loc in WorldRules.available_locations(region, game_state):
		var b := Button.new()
		var loc_id := String(loc.get("id", ""))
		var label := String(loc.get("name", loc_id != "" ? loc_id : "Location"))

		var required := WorldRules.required_companions(loc)
		if required.size() > 0:
			label += " (requires %s)" % ", ".join(required.map(func(id): return GameData.get_companion_name(id)))

		var objective_hint := _objective_hint_for_location(loc_id)
		if objective_hint != "":
			label += " [Objective]"

		var not_recruited := _missing_not_recruited(required)
		b.disabled = not_recruited.size() > 0
		if not_recruited.size() > 0:
			label += " [recruit %s]" % ", ".join(not_recruited.map(func(id): return GameData.get_companion_name(id)))
			b.tooltip_text = "Recruit: %s" % ", ".join(not_recruited.map(func(id): return GameData.get_companion_name(id)))
		if objective_hint != "":
			if b.tooltip_text != "":
				b.tooltip_text += "\n"
			b.tooltip_text += objective_hint
		b.text = label
		b.pressed.connect(func(loc_data = loc): _try_enter_location(loc_data))
		$Panel/Root/Body/Locations/LocationsList.add_child(b)

	for child in $Panel/Root/Body/Quests/QuestsList.get_children():
		child.queue_free()
	for q in WorldRules.available_quests(region, game_state):
		var quest_id := String(q.get("id", ""))
		if quest_id == "":
			continue
		var stage := game_state.get_quest_stage(quest_id)
		var is_complete := stage >= WorldRules.QUEST_COMPLETE_STAGE

		var row := HBoxContainer.new()

		var label := Label.new()
		var stage_text := is_complete ? "complete" : (stage <= 0 ? "available" : "stage %d" % stage)
		var text := "%s (%s)" % [GameData.get_quest_name(quest_id), stage_text]
		if not is_complete and stage > 0:
			var objective := GameData.get_quest_objective(quest_id, stage)
			if objective != "":
				text += " — %s" % _shorten(objective, 64)
		var required := WorldRules.required_companions(q)
		if required.size() > 0:
			text += " (requires %s)" % ", ".join(required.map(func(id): return GameData.get_companion_name(id)))
		var not_recruited := _missing_not_recruited(required)
		if not_recruited.size() > 0:
			text += " [recruit %s]" % ", ".join(not_recruited.map(func(id): return GameData.get_companion_name(id)))
		label.text = text
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)

		var btn := Button.new()
		btn.text = is_complete ? "Done" : (stage <= 0 ? "Start" : "Continue")
		btn.disabled = is_complete or not_recruited.size() > 0
		if not_recruited.size() > 0:
			btn.tooltip_text = "Recruit: %s" % ", ".join(not_recruited.map(func(id): return GameData.get_companion_name(id)))
		if not btn.disabled:
			btn.pressed.connect(func(id = quest_id, q_data = q): _try_start_quest(id, q_data))
		row.add_child(btn)

		$Panel/Root/Body/Quests/QuestsList.add_child(row)

	_refresh_party()

func _refresh_party() -> void:
	for child in $Panel/Root/Body/Party/PartyList.get_children():
		child.queue_free()

	var region := GameData.get_region(game_state.current_region_id)
	var required_now := WorldRules.required_companions_for_context(region, game_state)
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
		if game_state.is_in_active_party(companion_id) and required_now.has(companion_id):
			btn.disabled = true
			btn.tooltip_text = "Required right now"
		row.add_child(btn)

		$Panel/Root/Body/Party/PartyList.add_child(row)

func _toggle_active(companion_id: String) -> void:
	if game_state.is_in_active_party(companion_id):
		game_state.remove_from_active_party(companion_id)
	else:
		game_state.add_to_active_party(companion_id)
	_refresh_party()



func _on_combat_pressed() -> void:
	var region := GameData.get_region(game_state.current_region_id)
	var required := WorldRules.required_companions_for_context(region, game_state)
	var not_recruited := _missing_not_recruited(required)
	if not_recruited.size() > 0:
		$RequireBlockedDialog.dialog_text = "Requires: %s\nRecruit them before combat." % ", ".join(not_recruited.map(func(id): return GameData.get_companion_name(id)))
		$RequireBlockedDialog.popup_centered()
		return

	var not_active := _missing_not_active(required)
	if not_active.size() > 0:
		_pending_action_type = "combat"
		_pending_action_id = ""
		_pending_required_to_add = not_active
		$RequireBringDialog.dialog_text = "Requires: %s\nBring them before combat?" % ", ".join(not_active.map(func(id): return GameData.get_companion_name(id)))
		$RequireBringDialog.popup_centered()
		return

	start_combat.emit()



func _missing_not_recruited(required: Array[String]) -> Array[String]:
	var missing: Array[String] = []
	for id in required:
		if not game_state.is_recruited(id):
			missing.append(id)
	return missing

func _missing_not_active(required: Array[String]) -> Array[String]:
	var missing: Array[String] = []
	for id in required:
		if not game_state.is_in_active_party(id):
			missing.append(id)
	return missing

func _try_enter_location(loc: Dictionary) -> void:
	var location_id := String(loc.get("id", ""))
	if location_id == "":
		return

	var required := WorldRules.required_companions(loc)
	var not_recruited := _missing_not_recruited(required)
	if not_recruited.size() > 0:
		$RequireBlockedDialog.dialog_text = "Requires: %s\nRecruit them before entering." % ", ".join(not_recruited.map(func(id): return GameData.get_companion_name(id)))
		$RequireBlockedDialog.popup_centered()
		return

	var not_active := _missing_not_active(required)
	if not_active.size() > 0:
		_pending_action_type = "location"
		_pending_action_id = location_id
		_pending_required_to_add = not_active
		$RequireBringDialog.dialog_text = "Requires: %s\nBring them on this outing?" % ", ".join(not_active.map(func(id): return GameData.get_companion_name(id)))
		$RequireBringDialog.popup_centered()
		return

	enter_location.emit(location_id)

func _on_require_confirmed() -> void:
	for id in _pending_required_to_add:
		game_state.add_to_active_party(id)

	var action_type := _pending_action_type
	var action_id := _pending_action_id
	_pending_action_type = ""
	_pending_action_id = ""
	_pending_required_to_add = []
	_refresh_party()

	match action_type:
		"location":
			enter_location.emit(action_id)
		"quest":
			start_quest.emit(action_id)
		"combat":
			start_combat.emit()

func _on_require_canceled() -> void:
	_pending_action_type = ""
	_pending_action_id = ""
	_pending_required_to_add = []

func _try_start_quest(quest_id: String, q: Dictionary) -> void:
	var dlg_path := "res://data/dialogue/%s.dlg" % quest_id
	if not FileAccess.file_exists(dlg_path):
		$RequireBlockedDialog.dialog_text = "Missing quest dialogue: %s" % dlg_path
		$RequireBlockedDialog.popup_centered()
		return

	var required := WorldRules.required_companions(q)
	var not_recruited := _missing_not_recruited(required)
	if not_recruited.size() > 0:
		$RequireBlockedDialog.dialog_text = "Requires: %s\nRecruit them before starting this quest." % ", ".join(not_recruited.map(func(id): return GameData.get_companion_name(id)))
		$RequireBlockedDialog.popup_centered()
		return

	var not_active := _missing_not_active(required)
	if not_active.size() > 0:
		_pending_action_type = "quest"
		_pending_action_id = quest_id
		_pending_required_to_add = not_active
		$RequireBringDialog.dialog_text = "Requires: %s\nBring them on this quest?" % ", ".join(not_active.map(func(id): return GameData.get_companion_name(id)))
		$RequireBringDialog.popup_centered()
		return

	start_quest.emit(quest_id)


func _shorten(text: String, max_len: int) -> String:
	if text.length() <= max_len:
		return text
	return text.substr(0, max_len - 1) + "…"

func _tracked_objective_text() -> String:
	var quest_id := String(game_state.tracked_quest_id)
	if quest_id == "":
		return ""
	var stage := game_state.get_quest_stage(quest_id)
	if stage <= 0:
		return ""
	var is_complete := stage >= WorldRules.QUEST_COMPLETE_STAGE
	if is_complete:
		return "Tracked: %s (Complete)" % GameData.get_quest_name(quest_id)
	var objective := GameData.get_quest_objective(quest_id, stage)
	if objective == "":
		return "Tracked: %s" % GameData.get_quest_name(quest_id)
	return "Objective: %s" % _shorten(objective, 72)

func _objective_hint_for_location(location_id: String) -> String:
	var quest_id := String(game_state.tracked_quest_id)
	if quest_id == "":
		return ""
	var stage := game_state.get_quest_stage(quest_id)
	if stage <= 0 or stage >= WorldRules.QUEST_COMPLETE_STAGE:
		return ""
	if GameData.get_quest_target_location(quest_id, stage) != location_id:
		return ""
	return "Objective: %s" % GameData.get_quest_name(quest_id)


