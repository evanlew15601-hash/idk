extends Control

signal back_to_world_map
signal enter_location(location_id: String)
signal start_combat
signal start_quest(quest_id: String)

var GameData := preload("res://scripts/game_data.gd")
var WorldRules := preload("res://scripts/world_rules.gd")

var _pending_action_type := ""
var _pending_action_id := ""
var _pending_required_to_add: Array[String] = []

func _ready() -> void:
	$Panel/Root/Header/Back.pressed.connect(func(): back_to_world_map.emit())
	$Panel/Root/Footer/Combat.pressed.connect(_on_combat_pressed)
	$Panel/Root/Body/Party/PartyActions/RecruitBrann.pressed.connect(_on_recruit_brann)
	$RequireBringDialog.confirmed.connect(_on_require_confirmed)
	$RequireBringDialog.canceled.connect(_on_require_canceled)
	_refresh()

func _refresh() -> void:
	var region := GameData.get_region(game_state.current_region_id)
	$Panel/Root/Header/RegionName.text = String(region.get("name", "Unknown Region"))

	for child in $Panel/Root/Body/Locations/LocationsList.get_children():
		child.queue_free()
	for loc in WorldRules.available_locations(region, game_state):
		var b := Button.new()
		var loc_id := String(loc.get("id", ""))
		var label := String(loc.get("name", loc_id != "" ? loc_id : "Location"))

		var required := _required_companions(loc)
		if required.size() > 0:
			label += " (requires %s)" % ", ".join(required.map(func(id): return GameData.get_companion_name(id)))

		var not_recruited := _missing_not_recruited(required)
		if not_recruited.size() > 0:
			label += " [recruit %s]" % ", ".join(not_recruited.map(func(id): return GameData.get_companion_name(id)))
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

		var row := HBoxContainer.new()

		var label := Label.new()
		var text := "%s (stage %d)" % [GameData.get_quest_name(quest_id), stage]
		var required := _required_companions(q)
		if required.size() > 0:
			text += " (requires %s)" % ", ".join(required.map(func(id): return GameData.get_companion_name(id)))
		var not_recruited := _missing_not_recruited(required)
		if not_recruited.size() > 0:
			text += " [recruit %s]" % ", ".join(not_recruited.map(func(id): return GameData.get_companion_name(id)))
		label.text = text
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)

		var btn := Button.new()
		btn.text = stage <= 0 ? "Start" : "Continue"
		if not_recruited.size() > 0:
			btn.tooltip_text = "Recruit: %s" % ", ".join(not_recruited.map(func(id): return GameData.get_companion_name(id)))
		btn.pressed.connect(func(id = quest_id, q_data = q): _try_start_quest(id, q_data))
		row.add_child(btn)

		$Panel/Root/Body/Quests/QuestsList.add_child(row)

	_refresh_party()

func _refresh_party() -> void:
	for child in $Panel/Root/Body/Party/PartyList.get_children():
		child.queue_free()

	var required_now := _current_context_required_companions()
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

	$Panel/Root/Body/Party/PartyActions/RecruitBrann.disabled = game_state.is_recruited("brann")

func _toggle_active(companion_id: String) -> void:
	if game_state.is_in_active_party(companion_id):
		game_state.remove_from_active_party(companion_id)
	else:
		game_state.add_to_active_party(companion_id)
	_refresh_party()

func _current_context_required_companions() -> Array[String]:
	var region := GameData.get_region(game_state.current_region_id)
	if game_state.current_quest_id != "":
		for q in region.get("quests", []):
			if typeof(q) != TYPE_DICTIONARY:
				continue
			var qd: Dictionary = q
			if String(qd.get("id", "")) == game_state.current_quest_id:
				return _required_companions(qd)
		return []

	if game_state.current_location_id != "":
		for loc in region.get("locations", []):
			if typeof(loc) != TYPE_DICTIONARY:
				continue
			var ld: Dictionary = loc
			if String(ld.get("id", "")) == game_state.current_location_id:
				return _required_companions(ld)
		return []

	return []

func _on_combat_pressed() -> void:
	var required := _current_context_required_companions()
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

func _required_companions(entry: Dictionary) -> Array[String]:
	var raw = entry.get("required_companions", [])
	if typeof(raw) != TYPE_ARRAY:
		return []
	var result: Array[String] = []
	for v in raw:
		var id := String(v)
		if id != "":
			result.append(id)
	return result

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

	var required := _required_companions(loc)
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
	var required := _required_companions(q)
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

func _on_recruit_brann() -> void:
	game_state.recruit("brann")
	game_state.add_to_active_party("brann")
	_refresh_party()
