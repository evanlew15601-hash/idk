extends RefCounted

class_name DialogueRunner

var _state: Node
var _nodes: Dictionary = {}
var _current_node_id: String = ""
var _finished := false
var _last_roll_info: Dictionary = {}

func start(dialogue: Dictionary, state: Node) -> void:
	_state = state
	_nodes = dialogue.get("nodes", {})
	_current_node_id = String(dialogue.get("start", ""))
	_finished = _current_node_id == ""
	_last_roll_info = {}
	_normalize()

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
	return _available_choices()

func get_last_roll_info() -> Dictionary:
	return _last_roll_info

func can_continue() -> bool:
	return get_choices().size() == 0 and not _finished

func choose(choice_index: int) -> void:
	if _finished:
		return
	var choices := _available_choices()
	if choice_index < 0 or choice_index >= choices.size():
		return

	var choice: Dictionary = choices[choice_index]
	_last_roll_info = {}

	var goto_id := String(choice.get("goto", ""))
	var check = choice.get("check", null)
	if check != null:
		var skill := String(check.get("skill", ""))
		var dc := int(check.get("dc", 0))
		var roll := randi_range(1, 20)
		var bonus := int(_state.get_skill_bonus(skill))
		var total := roll + bonus
		var success := total >= dc
		_last_roll_info = {
			"skill": skill,
			"dc": dc,
			"roll": roll,
			"bonus": bonus,
			"total": total,
			"success": success,
		}
		if not success:
			if _nodes.has("failed_check"):
				goto_id = "failed_check"
			else:
				_finished = true
				return

	_current_node_id = goto_id
	if _current_node_id == "":
		_finished = true
		return
	_normalize()

func continue_dialogue() -> void:
	if _finished:
		return
	_last_roll_info = {}
	var node := get_current_node()
	_apply_effects(node.get("effects", []))
	if bool(node.get("end", false)):
		_finished = true
		return

	var goto := String(node.get("goto", ""))
	if goto != "":
		_current_node_id = goto
		_normalize()
		return

	_finished = true

func _normalize() -> void:
	var guard := 64
	while guard > 0 and not _finished:
		guard -= 1
		var node := get_current_node()

		var cond = node.get("when", null)
		if cond != null and not _eval_condition(cond):
			var goto := String(node.get("goto", ""))
			if goto == "":
				_finished = true
				return
			_current_node_id = goto
			continue

		if _is_router_node(node):
			_current_node_id = String(node.get("goto", ""))
			continue

		return

func _is_router_node(node: Dictionary) -> bool:
	if String(node.get("speaker", "")) != "":
		return false
	if String(node.get("line", "")) != "":
		return false
	if bool(node.get("end", false)):
		return false
	var choices = node.get("choices", [])
	if typeof(choices) == TYPE_ARRAY and choices.size() > 0:
		return false
	var effects = node.get("effects", [])
	if typeof(effects) == TYPE_ARRAY and effects.size() > 0:
		return false
	return String(node.get("goto", "")) != ""

func _available_choices() -> Array:
	var choices := get_current_node().get("choices", [])
	var result: Array = []
	for c in choices:
		if typeof(c) != TYPE_DICTIONARY:
			continue
		var cd: Dictionary = c
		var cond = cd.get("when", null)
		if cond != null and not _eval_condition(cond):
			continue
		result.append(cd)
	return result

func _eval_condition(cond) -> bool:
	if typeof(cond) == TYPE_ARRAY:
		for c in cond:
			if not _eval_condition(c):
				return false
		return true

	if typeof(cond) != TYPE_DICTIONARY:
		return true
	var cd: Dictionary = cond
	var negate := bool(cd.get("not", false))
	var t := String(cd.get("type", ""))
	var member := String(cd.get("member", ""))
	var ok := true
	match t:
		"active_has":
			ok = _state.is_in_active_party(member)
		"recruited_has":
			ok = _state.is_recruited(member)
		"quest_stage_is":
			ok = _state.get_quest_stage(String(cd.get("quest", ""))) == int(cd.get("stage", 0))
		"quest_stage_at_least":
			ok = _state.get_quest_stage(String(cd.get("quest", ""))) >= int(cd.get("stage", 0))
		"flag_set":
			ok = bool(_state.get_flag(String(cd.get("flag", "")), false))
		"flag_is":
			ok = _state.get_flag(String(cd.get("flag", "")), null) == cd.get("value", null)
		_:
			ok = true
	return negate ? (not ok) : ok

func _apply_effects(effects: Array) -> void:
	for e in effects:
		var t := String(e.get("type", ""))
		match t:
			"quest_stage":
				_state.set_quest_stage(String(e.get("quest", "")), int(e.get("stage", 0)))
			"approval":
				_state.add_approval(String(e.get("companion", "")), int(e.get("delta", 0)))
			"party_add":
				var member_id := String(e.get("member", ""))
				_state.recruit(member_id)
				_state.add_to_active_party(member_id)
			"party_remove":
				_state.dismiss(String(e.get("member", "")))
			"flag":
				_state.set_flag(String(e.get("flag", "")), e.get("value", true))
