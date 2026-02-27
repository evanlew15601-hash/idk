extends Control

signal finished

class_name Combatant

var _combatants: Array[Dictionary] = []
var _turn_index := 0

func _ready() -> void:
	randomize()
	$Panel/VBox/Buttons/Attack.pressed.connect(_on_attack)
	$Panel/VBox/Buttons/EndTurn.pressed.connect(_on_end_turn)
	$Panel/VBox/Buttons/Flee.pressed.connect(func(): finished.emit())
	_setup_demo_encounter()
	_render()

func _setup_demo_encounter() -> void:
	_combatants = [
		{"id": "player", "name": "You", "hp": 18, "ac": 14, "init": randi_range(1, 20) + 2},
		{"id": "sera", "name": "Sera", "hp": 14, "ac": 13, "init": randi_range(1, 20) + 3},
		{"id": "bandit", "name": "Bandit", "hp": 12, "ac": 12, "init": randi_range(1, 20) + 1},
	]
	_combatants.sort_custom(func(a, b): return int(a["init"]) > int(b["init"]))
	_turn_index = 0
	_log("Initiative order: %s" % ", ".join(_combatants.map(func(c): return "%s(%d)" % [c["name"], c["init"]])))

func _current() -> Dictionary:
	return _combatants[_turn_index]

func _render() -> void:
	var c := _current()
	_log("\n[b]%s's turn[/b] (HP %d)" % [c["name"], c["hp"]])
	_update_buttons()

func _update_buttons() -> void:
	var c := _current()
	var is_enemy := String(c["id"]) == "bandit"
	$Panel/VBox/Buttons/Attack.disabled = is_enemy
	$Panel/VBox/Buttons/EndTurn.disabled = is_enemy
	if is_enemy:
		_enemy_turn()

func _enemy_turn() -> void:
	var enemy := _current()
	var target_idx := 0
	if String(_combatants[target_idx]["id"]) == "bandit":
		target_idx = 1
	var target := _combatants[target_idx]
	var roll := randi_range(1, 20) + 3
	if roll >= int(target["ac"]):
		var dmg := randi_range(1, 8) + 1
		target["hp"] = max(0, int(target["hp"]) - dmg)
		_combatants[target_idx] = target
		_log("%s hits %s for %d." % [enemy["name"], target["name"], dmg])
	else:
		_log("%s misses %s." % [enemy["name"], target["name"]])
	_end_turn_internal()

func _on_attack() -> void:
	var actor := _current()
	var target_idx := -1
	for i in range(_combatants.size()):
		if String(_combatants[i]["id"]) == "bandit":
			target_idx = i
			break
	if target_idx == -1:
		_check_end()
		return
	var target := _combatants[target_idx]
	var roll := randi_range(1, 20) + 5
	if roll >= int(target["ac"]):
		var dmg := randi_range(1, 8) + 3
		target["hp"] = max(0, int(target["hp"]) - dmg)
		_combatants[target_idx] = target
		_log("%s hits %s for %d." % [actor["name"], target["name"], dmg])
	else:
		_log("%s misses %s." % [actor["name"], target["name"]])

	_check_end()

func _on_end_turn() -> void:
	_end_turn_internal()

func _end_turn_internal() -> void:
	_turn_index = (_turn_index + 1) % _combatants.size()
	_check_end()
	if is_instance_valid(self):
		_render()

func _check_end() -> void:
	var bandit := _combatants.filter(func(c): return String(c["id"]) == "bandit")[0]
	if int(bandit["hp"]) <= 0:
		_log("\n[b]Victory[/b].")
		finished.emit()

func _log(msg: String) -> void:
	$Panel/VBox/Log.append_text(msg + "\n")
