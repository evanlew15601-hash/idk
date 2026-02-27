extends Node

const REGIONS := {
	"north": {
		"name": "The North Marches",
		"locations": [
			{"id": "grayford", "name": "Grayford"},
			{"id": "old_ruins", "name": "Old Ruins"},
		],
		"quests": [
			{"id": "missing_cart", "name": "The Missing Cart", "min_stage": 0},
		],
	},
	"coast": {
		"name": "Salt Coast",
		"locations": [
			{"id": "breakwater", "name": "Breakwater"},
		],
		"quests": [
			{"id": "sea_glass", "name": "Sea Glass", "min_stage": 0},
		],
	},
}

static func get_region(region_id: String) -> Dictionary:
	return REGIONS.get(region_id, {})
