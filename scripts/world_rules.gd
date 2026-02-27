extends Node

const QUEST_COMPLETE_STAGE := 999

static func available_locations(region: Dictionary, state: Node) -> Array:
	var result := []
	for loc in region.get("locations", []):
		if typeof(loc) != TYPE_DICTIONARY:
			continue
		var ld: Dictionary = loc
		var quest_id := String(ld.get("quest_id", ""))
		if quest_id != "":
			var min_stage := int(ld.get("min_stage", 0))
			if state.get_quest_stage(quest_id) < min_stage:
				continue
		result.append(ld)
	return result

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
		if stage >= QUEST_COMPLETE_STAGE:
			continue
		result.append(q)
	return result

static func required_companions(entry: Dictionary) -> Array[String]:
	var raw = entry.get("required_companions", [])
	if typeof(raw) != TYPE_ARRAY:
		return []
	var result: Array[String] = []
	for v in raw:
		var id := String(v)
		if id != "":
			result.append(id)
	return result

static func required_companions_for_context(region: Dictionary, state: Node) -> Array[String]:
	var quest_id := String(state.current_quest_id)
	if quest_id != "":
		for q in region.get("quests", []):
			if typeof(q) != TYPE_DICTIONARY:
				continue
			var qd: Dictionary = q
			if String(qd.get("id", "")) == quest_id:
				return required_companions(qd)
		return []

	var location_id := String(state.current_location_id)
	if location_id != "":
		for loc in region.get("locations", []):
			if typeof(loc) != TYPE_DICTIONARY:
				continue
			var ld: Dictionary = loc
			if String(ld.get("id", "")) == location_id:
				return required_companions(ld)
		return []

	return []
