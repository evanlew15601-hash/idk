extends RefCounted

class_name CombatEngine

var _combatants: Array[Dictionary] = []
var _turn_index := 0
var _finished := false
var _result := ""

func setup(combatants: Array[Dictionary]) -> void:
	_combatants = combatants
	_combatants.sort_custom(func(a, b): return int(a.get("init", 0)) > int(b.get("init", 0)))
	_turn_index = 0
	_finished = false
	_result = ""
	_advance_to_next_alive()

func setup_demo(player_display_name: String = "You") -> void:
	setup([
		{"id": "player", "name": player_display_name, "team": "party", "hp": 18, "ac": 14, "init": randi_range(1, 20) + 2},
		{"id": "sera", "name": "Sera", "team": "party", "hp": 14, "ac": 13, "init": randi_range(1, 20) + 3},
		{"id": "bandit", "name": "Bandit", "team": "enemy", "hp": 12, "ac": 12, "init": randi_range(1, 20) + 1},
	])

func is_finished() -> bool:
	return _finished

func get_result() -> String:
	return _result

func get_combatants() -> Array[Dictionary]:
	return _combatants

func current() -> Dictionary:
	return _combatants[_turn_index]

func is_enemy_turn() -> bool:
	return String(current().get("team", "")) == "enemy"

func end_turn() -> void:
	if _finished:
		return
	_turn_index = (_turn_index + 1) % _combatants.size()
	_advance_to_next_alive()

func _advance_to_next_alive() -> void:
	if _combatants.size() == 0:
		_finished = true
		_result = "defeat"
		return
	var guard := _combatants.size()
	while guard > 0 and int(_combatants[_turn_index].get("hp", 0)) <= 0:
		_turn_index = (_turn_index + 1) % _combatants.size()
		guard -= 1

func player_attack_first_enemy() -> Array[String]:
	if _finished:
		return []
	var attacker := current()
	var target_idx := _find_first_alive("enemy")
	if target_idx == -1:
		_check_end()
		return []
	return _resolve_attack(_turn_index, target_idx, 5, 1, 8, 3)

func enemy_take_turn() -> Array[String]:
	if _finished:
		return []
	var enemy := current()
	var target_idx := _find_first_alive("party")
	if target_idx == -1:
		_check_end()
		return []
	return _resolve_attack(_turn_index, target_idx, 3, 1, 8, 1)

func _resolve_attack(attacker_idx: int, target_idx: int, attack_bonus: int, dmg_min: int, dmg_max: int, dmg_bonus: int) -> Array[String]:
	var lines: Array[String] = []
	var attacker := _combatants[attacker_idx]
	var target := _combatants[target_idx]

	var roll := randi_range(1, 20) + attack_bonus
	if roll >= int(target.get("ac", 10)):
		var dmg := randi_range(dmg_min, dmg_max) + dmg_bonus
		target["hp"] = max(0, int(target.get("hp", 0)) - dmg)
		_combatants[target_idx] = target
		lines.append("%s hits %s for %d." % [attacker.get("name", ""), target.get("name", ""), dmg])
	else:
		lines.append("%s misses %s." % [attacker.get("name", ""), target.get("name", "")])

	_check_end()
	return lines

func _find_first_alive(team: String) -> int:
	for i in range(_combatants.size()):
		if String(_combatants[i].get("team", "")) != team:
			continue
		if int(_combatants[i].get("hp", 0)) > 0:
			return i
	return -1

func _count_alive(team: String) -> int:
	var n := 0
	for c in _combatants:
		if String(c.get("team", "")) == team and int(c.get("hp", 0)) > 0:
			n += 1
	return n

func _check_end() -> void:
	if _count_alive("enemy") == 0:
		_finished = true
		_result = "victory"
		return
	if _count_alive("party") == 0:
		_finished = true
		_result = "defeat"
