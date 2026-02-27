extends Node

static func validate(dialogue: Dictionary) -> Array[String]:
	var errors: Array[String] = []

	var nodes = dialogue.get("nodes", null)
	if typeof(nodes) != TYPE_DICTIONARY:
		errors.append("Dialogue missing 'nodes' dictionary.")
		return errors
	var nodes_dict: Dictionary = nodes

	var start := String(dialogue.get("start", ""))
	if start == "":
		errors.append("Dialogue missing start node id.")
	elif not nodes_dict.has(start):
		errors.append("Start node '%s' does not exist." % start)

	for node_id in nodes_dict.keys():
		var node = nodes_dict[node_id]
		if typeof(node) != TYPE_DICTIONARY:
			errors.append("Node '%s' is not a dictionary." % String(node_id))
			continue
		var node_dict: Dictionary = node

		var goto := String(node_dict.get("goto", ""))
		if goto != "" and not nodes_dict.has(goto):
			errors.append("Node '%s' goto target '%s' does not exist." % [String(node_id), goto])

		var choices = node_dict.get("choices", [])
		if typeof(choices) != TYPE_ARRAY:
			errors.append("Node '%s' choices is not an array." % String(node_id))
			continue

		for i in range(choices.size()):
			var c = choices[i]
			if typeof(c) != TYPE_DICTIONARY:
				errors.append("Node '%s' choice %d is not a dictionary." % [String(node_id), i])
				continue
			var cd: Dictionary = c
			var target := String(cd.get("goto", ""))
			if target == "":
				errors.append("Node '%s' choice %d missing goto target." % [String(node_id), i])
				continue
			if not nodes_dict.has(target):
				errors.append("Node '%s' choice %d target '%s' does not exist." % [String(node_id), i, target])

	return errors
