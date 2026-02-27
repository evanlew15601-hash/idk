extends RefCounted

class_name DialogueRunner

var _state: Node
var _nodes: Dictionary = {}
var _current_node_id: String = ""
var _finished := false

func start(dialogue: Dictionary, state: Node) -> void:
	_state = state
	_nodes = dialogue.get("nodes", {})
	_current_node_id = String(dialogue.get("start", ""))
	_finished = _current_node_id == ""

func is_finished() -> bool:
	return _finished

func get_node_id() -> String:
	return _current_node_id

func get_current_node() -> Dictionary:
	return _nodes.get(_current_node_id, {})

func get_speaker() -> String:
	return String(get_current_node().get("speaker", ""))

func get_line() -> String:
	return String(get_current_node().get("line", ""))

func get_choices() -> Array:
	return get_current_node().get("choices", [])

func can_continue() -> bool:
	return get_choices().size() == 0 and not _finished

func choose(choice_index: int) -> void:
	if _finished:
		return
	var choices := get_choices()
	if choice_index < 0 or choice_index >= choices.size():
		return
	var choice: Dictionary = choices[choice_index]

	var check := choice.get("check", null)
	if check != null:
		var dc := int(check.get("dc", 0))
		var skill_id := String(check.get("skill", ""))
		var roll := randi_range(1, 20)
		var bonus := _state.get_skill_bonus(skill_id)
		var total := roll + bonus
		if total < dc:
			if _nodes.has("failed_check"):
				_current_node_id = "failed_check"
				return
			_finished = true
			return

	_current_node_id = String(choice.get("goto", ""))
	if _current_node_id == "":
		_finished = true

func continue_dialogue() -> void:
	if _finished:
		return
	var node := get_current_node()
	_apply_effects(node.get("effects", []))
	if bool(node.get("end", false)):
		_finished = true
		return

	var goto := String(node.get("goto", ""))
	if goto != "":
		_current_node_id = goto
		return

	_finished = true

func _apply_effects(effects: Array) -> void:
	for e in effects:
		var t := String(e.get("type", ""))
		match t:
			"quest_stage":
				_state.set_quest_stage(String(e.get("quest", "")), int(e.get("stage", 0)))
			"approval":
				_state.add_approval(String(e.get("companion", "")), int(e.get("delta", 0)))
			"party_add":
				_state.add_to_party(String(e.get("member", "")))
			"party_remove":
				_state.remove_from_party(String(e.get("member", "")))
			"flag":
				_state.set_flag(String(e.get("flag", "")), e.get("value", true))
