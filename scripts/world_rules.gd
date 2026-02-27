extends Node

static func available_locations(region: Dictionary, state: Node) -> Array:
	return region.get("locations", [])

static func available_quests(region: Dictionary, state: Node) -> Array:
	var result := []
	for q in region.get("quests", []):
		if typeof(q) != TYPE_DICTIONARY:
			continue
		var quest_id := String(q.get("id", ""))
		var min_stage := int(q.get("min_stage", 0))
		var stage := state.get_quest_stage(quest_id)
		if stage < min_stage:
			continue
		result.append(q)
	return result
