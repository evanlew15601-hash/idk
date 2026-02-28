extends Control

signal finished

var CombatEngine := preload("res://scripts/combat_engine.gd")
var GameData := preload("res://scripts/game_data.gd")

var _engine: CombatEngine

func _ready() -> void:
	randomize()
	$Panel/VBox/Buttons/Attack.pressed.connect(_on_attack)
	$Panel/VBox/Buttons/EndTurn.pressed.connect(_on_end_turn)
	$Panel/VBox/Buttons/Flee.pressed.connect(func(): finished.emit())

	_engine = CombatEngine.new()
	_engine.setup(_build_demo_encounter())
	_log("Initiative order: %s" % ", ".join(_engine.get_combatants().map(func(c): return "%s(%d)" % [c.get("name", ""), c.get("init", 0)])))
	_render()

func _build_demo_encounter() -> Array[Dictionary]:
	var combatants: Array[Dictionary] = []

	combatants.append(_build_party_combatant("player"))
	for companion_id in game_state.active_party:
		combatants.append(_build_party_combatant(companion_id))

	combatants.append({
		"id": "bandit",
		"name": "Bandit",
		"team": "enemy",
		"hp": 12,
		"ac": 12,
		"init": randi_range(1, 20) + 1,
	})

	return combatants

func _build_party_combatant(member_id: String) -> Dictionary:
	if member_id == "player":
		var pname := String(game_state.player_name).strip_edges()
		if pname == "":
			pname = "You"
		return {
			"id": "player",
			"name": pname,
			"team": "party",
			"hp": 18,
			"ac": 14,
			"init": randi_range(1, 20) + 2,
		}

	var c := GameData.get_companion(member_id)
	var combat := c.get("combat", {})
	return {
		"id": member_id,
		"name": GameData.get_companion_name(member_id),
		"team": "party",
		"hp": int(combat.get("hp", 12)),
		"ac": int(combat.get("ac", 12)),
		"init": randi_range(1, 20) + int(combat.get("init_bonus", 0)),
	}

func _render() -> void:
	if _engine == null:
		finished.emit()
		return
	if _engine.is_finished():
		if _engine.get_result() == "victory":
			_log("\n[b]Victory[/b].")
		else:
			_log("\n[b]Defeat[/b].")
		finished.emit()
		return

	var c := _engine.current()
	_log("\n[b]%s's turn[/b] (HP %d)" % [c.get("name", ""), c.get("hp", 0)])
	_update_buttons()

func _update_buttons() -> void:
	var is_enemy := _engine.is_enemy_turn()
	$Panel/VBox/Buttons/Attack.disabled = is_enemy
	$Panel/VBox/Buttons/EndTurn.disabled = is_enemy
	if is_enemy:
		_for_enemy_turn()

func _for_enemy_turn() -> void:
	for msg in _engine.enemy_take_turn():
		_log(msg)
	_engine.end_turn()
	_render()

func _on_attack() -> void:
	for msg in _engine.player_attack_first_enemy():
		_log(msg)
	_render()

func _on_end_turn() -> void:
	_engine.end_turn()
	_render()

func _log(msg: String) -> void:
	$Panel/VBox/Log.append_text(msg + "\n")
