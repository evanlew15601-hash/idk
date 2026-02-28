extends Node

const DialogueValidator = preload("res://scripts/dialogue_validator.gd")

static func load(dialogue_id: String) -> Dictionary:
	var path := "res://data/dialogue/%s.dlg" % dialogue_id
	var text := FileAccess.get_file_as_string(path)
	var dialogue := parse(text)
	var errors := DialogueValidator.validate(dialogue)
	if errors.size() > 0:
		dialogue["__errors"] = errors
		for e in errors:
			push_error("%s: %s" % [path, e])
	return dialogue

static func parse(text: String) -> Dictionary:
	var nodes := {}
	var start := ""

	var current_id := ""
	var current := {}

	var lines := text.split("\n")
	for raw in lines:
		var line := raw.strip_edges()
		if line == "" or line.begins_with("#"):
			continue

		if line.begins_with("::"):
			if current_id != "":
				nodes[current_id] = current
			current_id = line.substr(2).strip_edges()
			if start == "":
				start = current_id
			current = {
				"speaker": "",
				"line": "",
				"choices": [],
				"effects": [],
			}
			continue

		if current_id == "":
			continue

		if line == "end":
			current["end"] = true
			continue

		if line.begins_with("speaker:"):
			current["speaker"] = line.substr(8).strip_edges()
			continue

		if line.begins_with("line:"):
			current["line"] = line.substr(5).strip_edges()
			continue

		if line.begins_with("goto:"):
			current["goto"] = line.substr(5).strip_edges()
			continue

		if line.begins_with("when:"):
			current["when"] = _parse_condition(line.substr(5).strip_edges())
			continue

		if line.begins_with("*"):
			var rest := line.substr(1).strip_edges()
			var parts := rest.split("->", false, 2)
			if parts.size() < 2:
				continue
			var choice_text := parts[0].strip_edges()
			var rhs := parts[1].strip_edges()

			var target := rhs
			var check := null
			var condition := null

			var bstart := rhs.find("[")
			if bstart != -1:
				var bend := rhs.find("]", bstart)
				if bend != -1:
					target = rhs.substr(0, bstart).strip_edges()
					var inside := rhs.substr(bstart + 1, bend - bstart - 1).strip_edges()
					var tokens := inside.split(" ", false)
					if tokens.size() >= 3 and tokens[0] == "check":
						check = {
							"skill": tokens[1],
							"dc": int(tokens[2]),
						}
					elif tokens.size() >= 2 and tokens[0] == "if":
						condition = _parse_condition(tokens.slice(1, tokens.size()).join(" "))
					elif tokens.size() >= 2 and tokens[0] == "if_not":
						var c := _parse_condition(tokens.slice(1, tokens.size()).join(" "))
						if c != null:
							c["not"] = true
						condition = c

			var choice := {
				"text": choice_text,
				"goto": target,
			}
			if check != null:
				choice["check"] = check
			if condition != null:
				choice["when"] = condition

			current["choices"].append(choice)
			continue

		if line.begins_with("+"):
			var rest := line.substr(1).strip_edges()
			var tokens := rest.split(" ", false)
			if tokens.size() == 0:
				continue
			match tokens[0]:
				"quest_stage":
					if tokens.size() >= 3:
						current["effects"].append({
							"type": "quest_stage",
							"quest": tokens[1],
							"stage": int(tokens[2]),
						})
				"approval":
					if tokens.size() >= 3:
						current["effects"].append({
							"type": "approval",
							"companion": tokens[1],
							"delta": int(tokens[2]),
						})
				"party_add":
					if tokens.size() >= 2:
						current["effects"].append({
							"type": "party_add",
							"member": tokens[1],
						})
				"party_remove":
					if tokens.size() >= 2:
						current["effects"].append({
							"type": "party_remove",
							"member": tokens[1],
						})
				"flag":
					if tokens.size() >= 3:
						var value_str := tokens[2]
						var value
						match value_str:
							"true":
								value = true
							"false":
								value = false
							_:
								value = value_str
						current["effects"].append({
							"type": "flag",
							"flag": tokens[1],
							"value": value,
						})
			continue

	if current_id != "":
		nodes[current_id] = current

	return {
		"nodes": nodes,
		"start": start,
	}

static func _parse_condition(expr: String):
	var e := expr.strip_edges()
	if e == "":
		return null

	var negate := false
	if e.begins_with("not "):
		negate = true
		e = e.substr(4).strip_edges()

	var tokens := e.split(" ", false)
	if tokens.size() < 2:
		return null

	var t := String(tokens[0])
	match t:
		"active_has":
			return {"type": "active_has", "member": String(tokens[1]), "not": negate}
		"recruited_has":
			return {"type": "recruited_has", "member": String(tokens[1]), "not": negate}
		"quest_stage_is":
			if tokens.size() < 3:
				return null
			return {"type": "quest_stage_is", "quest": String(tokens[1]), "stage": int(tokens[2]), "not": negate}
		"quest_stage_at_least":
			if tokens.size() < 3:
				return null
			return {"type": "quest_stage_at_least", "quest": String(tokens[1]), "stage": int(tokens[2]), "not": negate}
		"flag_set":
			return {"type": "flag_set", "flag": String(tokens[1]), "not": negate}
		"flag_is":
			if tokens.size() < 3:
				return null
			var raw_val := tokens.slice(2, tokens.size()).join(" ")
			var value
			match raw_val:
				"true":
					value = true
				"false":
					value = false
				_:
					value = raw_val.is_valid_int() ? int(raw_val) : raw_val
			return {"type": "flag_is", "flag": String(tokens[1]), "value": value, "not": negate}

	return null
