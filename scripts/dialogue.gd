extends Control

signal finished

var _dialogue_db: Dictionary
var _current_dialogue: Dictionary
var _nodes: Dictionary
var _current_node_id: String

func _ready() -> void:
	randomize()
	$Panel/VBox/Continue.pressed.connect(_on_continue)

func start(dialogue_id: String) -> void:
	_dialogue_db = _load_dialogue_db()
	_current_dialogue = _dialogue_db.get(dialogue_id, {})
	_nodes = _current_dialogue.get("nodes", {})
	_current_node_id = String(_current_dialogue.get("start", ""))
	_render_node()

func _load_dialogue_db() -> Dictionary:
	var text := FileAccess.get_file_as_string("res://data/dialogue/demo_dialogue.json")
	return JSON.parse_string(text)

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
		var roll := randi_range(1, 20)
		var bonus := 3
		var total := roll + bonus
		if total < dc:
			_current_node_id = "failed_check"
			_render_node()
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
