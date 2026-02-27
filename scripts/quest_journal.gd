extends Control

signal closed

var GameData := preload("res://scripts/game_data.gd")
var WorldRules := preload("res://scripts/world_rules.gd")

var _available_ids: Array[String] = []
var _active_ids: Array[String] = []
var _completed_ids: Array[String] = []

var _selected_quest_id := ""

func _ready() -> void:
	$Panel/Root/Header/Back.pressed.connect(func(): closed.emit())
	$Panel/Root/Body/Left/AvailableList.item_selected.connect(func(index: int): _select_from("available", index))
	$Panel/Root/Body/Left/ActiveList.item_selected.connect(func(index: int): _select_from("active", index))
	$Panel/Root/Body/Left/CompletedList.item_selected.connect(func(index: int): _select_from("completed", index))
	$Panel/Root/Body/Right/Actions/Track.pressed.connect(_on_track_pressed)
	$Panel/Root/Body/Right/Actions/ClearTrack.pressed.connect(_on_clear_track_pressed)

	game_state.quest_stage_changed.connect(func(_quest_id: String, _old: int, _new: int): _refresh())

	_refresh()

func _refresh() -> void:
	_available_ids = []
	_active_ids = []
	_completed_ids = []

	$Panel/Root/Body/Left/AvailableList.clear()
	$Panel/Root/Body/Left/ActiveList.clear()
	$Panel/Root/Body/Left/CompletedList.clear()

	for q in GameData.list_quests():
		var quest_id := String(q.get("id", ""))
		if quest_id == "":
			continue
		var stage := game_state.get_quest_stage(quest_id)
		if stage >= WorldRules.QUEST_COMPLETE_STAGE:
			_completed_ids.append(quest_id)
			$Panel/Root/Body/Left/CompletedList.add_item(GameData.get_quest_name(quest_id))
		elif stage >= 1:
			_active_ids.append(quest_id)
			$Panel/Root/Body/Left/ActiveList.add_item(GameData.get_quest_name(quest_id))
		else:
			_available_ids.append(quest_id)
			$Panel/Root/Body/Left/AvailableList.add_item(GameData.get_quest_name(quest_id))

	if _selected_quest_id != "" and (_available_ids.has(_selected_quest_id) or _active_ids.has(_selected_quest_id) or _completed_ids.has(_selected_quest_id)):
		_select_quest(_selected_quest_id)
		_sync_selection_ui()
		return

	_select_initial()

func _select_initial() -> void:
	var tracked := String(game_state.tracked_quest_id)
	if tracked != "" and game_state.get_quest_stage(tracked) > 0:
		_select_quest(tracked)
		_sync_selection_ui()
		return

	if _active_ids.size() > 0:
		_select_quest(_active_ids[0])
		$Panel/Root/Body/Left/ActiveList.select(0)
		return
	if _available_ids.size() > 0:
		_select_quest(_available_ids[0])
		$Panel/Root/Body/Left/AvailableList.select(0)
		return
	if _completed_ids.size() > 0:
		_select_quest(_completed_ids[0])
		$Panel/Root/Body/Left/CompletedList.select(0)
		return

	_select_quest("")

func _sync_selection_ui() -> void:
	$Panel/Root/Body/Left/AvailableList.deselect_all()
	$Panel/Root/Body/Left/ActiveList.deselect_all()
	$Panel/Root/Body/Left/CompletedList.deselect_all()

	var idx := _available_ids.find(_selected_quest_id)
	if idx != -1:
		$Panel/Root/Body/Left/AvailableList.select(idx)
		return
	idx = _active_ids.find(_selected_quest_id)
	if idx != -1:
		$Panel/Root/Body/Left/ActiveList.select(idx)
		return
	idx = _completed_ids.find(_selected_quest_id)
	if idx != -1:
		$Panel/Root/Body/Left/CompletedList.select(idx)

func _select_from(kind: String, index: int) -> void:
	$Panel/Root/Body/Left/AvailableList.deselect_all()
	$Panel/Root/Body/Left/ActiveList.deselect_all()
	$Panel/Root/Body/Left/CompletedList.deselect_all()

	var quest_id := ""
	match kind:
		"available":
			$Panel/Root/Body/Left/AvailableList.select(index)
			if index >= 0 and index < _available_ids.size():
				quest_id = _available_ids[index]
		"active":
			$Panel/Root/Body/Left/ActiveList.select(index)
			if index >= 0 and index < _active_ids.size():
				quest_id = _active_ids[index]
		"completed":
			$Panel/Root/Body/Left/CompletedList.select(index)
			if index >= 0 and index < _completed_ids.size():
				quest_id = _completed_ids[index]

	_select_quest(quest_id)

func _select_quest(quest_id: String) -> void:
	_selected_quest_id = quest_id
	if quest_id == "":
		$Panel/Root/Body/Right/QuestTitle.text = ""
		$Panel/Root/Body/Right/StageTitle.text = ""
		$Panel/Root/Body/Right/Summary.text = ""
		$Panel/Root/Body/Right/Objective.text = ""
		_update_actions()
		return

	var stage := game_state.get_quest_stage(quest_id)
	$Panel/Root/Body/Right/QuestTitle.text = GameData.get_quest_name(quest_id)

	var stage_label := ""
	if stage <= 0:
		stage_label = "Available"
	elif stage >= WorldRules.QUEST_COMPLETE_STAGE:
		stage_label = "Complete"
	else:
		stage_label = "In progress"

	var stage_title := GameData.get_quest_stage_title(quest_id, stage)
	$Panel/Root/Body/Right/StageTitle.text = stage_title == "" ? stage_label : (stage_label + " — " + stage_title)

	var summary := GameData.get_quest_summary(quest_id)
	$Panel/Root/Body/Right/Summary.text = summary

	var objective := GameData.get_quest_objective(quest_id, stage)
	if stage <= 0:
		objective = "Start this quest from the Region Hub."
	elif objective == "":
		objective = ""
	$Panel/Root/Body/Right/Objective.text = objective

	_update_actions()

func _update_actions() -> void:
	var quest_id := _selected_quest_id
	if quest_id == "":
		$Panel/Root/Body/Right/Actions/Track.disabled = true
		$Panel/Root/Body/Right/Actions/ClearTrack.disabled = true
		return

	var stage := game_state.get_quest_stage(quest_id)
	$Panel/Root/Body/Right/Actions/Track.disabled = stage <= 0
	$Panel/Root/Body/Right/Actions/ClearTrack.disabled = game_state.tracked_quest_id == ""

	var is_tracked := String(game_state.tracked_quest_id) == quest_id
	$Panel/Root/Body/Right/Actions/Track.text = is_tracked ? "Tracked" : "Track"
	$Panel/Root/Body/Right/Actions/Track.disabled = is_tracked or stage <= 0

func _on_track_pressed() -> void:
	if _selected_quest_id == "":
		return
	if game_state.get_quest_stage(_selected_quest_id) <= 0:
		return
	game_state.tracked_quest_id = _selected_quest_id
	_update_actions()

func _on_clear_track_pressed() -> void:
	game_state.tracked_quest_id = ""
	_update_actions()
