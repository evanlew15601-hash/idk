extends Control

signal finished

var _current_dialogue: Dictionary
var _nodes: Dictionary
var _current_node_id: String

var DialogueTextDB := preload("res://scripts/dialogue_text_db.gd")

func _ready() -> void:
	randomize()
	$Panel/VBox/Continue.pressed.connect(_on_continue)

func start(dialogue_id: String) -> void:
	var path := "res://data/dialogue/%s.dlg" % dialogue_id
	if not FileAccess.file_exists(path):
		finished.emit()
		return

	_current_dialogue = DialogueTextDB.load(dialogue_id)
	_nodes = _current_dialogue.get("nodes", {})
	_current_node_id = String(_current_dialogue.get("start", ""))
	_render_node()

func _render_node() -> void:
	var node := _nodes.get(_current_node_id, {})
	$Panel/VBox/Speaker.text = String(node.get("speaker", ""))
	$Panel/VBox/Line.text = String(node.get("line", ""))

	for child in $Panel/VBox/Choices.get_children():
		child.queue_free()

	var choices := node.get("choices", [])
	$Panel/VBox/Continue.visible = choices.size() == 0

	for c in choices:
		var btn := Button.new()
		btn.text = String(c.get("text", "Choice"))
		btn.pressed.connect(func(): _choose(c))
		$Panel/VBox/Choices.add_child(btn)

func _choose(choice: Dictionary) -> void:
	var check := choice.get("check", null)
	if check != null:
		var dc := int(check.get("dc", 0))
		var skill_id := String(check.get("skill", ""))
		var roll := randi_range(1, 20)
		var bonus := game_state.get_skill_bonus(skill_id)
		var total := roll + bonus
		if total < dc:
			if _nodes.has("failed_check"):
				_current_node_id = "failed_check"
				_render_node()
				return
			finished.emit()
			return

	_current_node_id = String(choice.get("goto", ""))
	_render_node()

func _on_continue() -> void:
	var node := _nodes.get(_current_node_id, {})
	_apply_effects(node.get("effects", []))
	if bool(node.get("end", false)):
		finished.emit()
		return

	var goto := node.get("goto", "")
	if goto != "":
		_current_node_id = String(goto)
		_render_node()
		return

	finished.emit()

func _apply_effects(effects: Array) -> void:
	for e in effects:
		var t := String(e.get("type", ""))
		match t:
			"quest_stage":
				game_state.set_quest_stage(String(e.get("quest", "")), int(e.get("stage", 0)))
			"approval":
				game_state.add_approval(String(e.get("companion", "")), int(e.get("delta", 0)))
			"flag":
				game_state.set_flag(String(e.get("flag", "")), e.get("value", true))
