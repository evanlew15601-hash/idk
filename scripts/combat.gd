extends Control

signal finished

var CombatEngine := preload("res://scripts/combat_engine.gd")

var _engine: CombatEngine

func _ready() -> void:
	randomize()
	$Panel/VBox/Buttons/Attack.pressed.connect(_on_attack)
	$Panel/VBox/Buttons/EndTurn.pressed.connect(_on_end_turn)
	$Panel/VBox/Buttons/Flee.pressed.connect(func(): finished.emit())

	_engine = CombatEngine.new()
	_engine.setup_demo()
	_log("Initiative order: %s" % ", ".join(_engine.get_combatants().map(func(c): return "%s(%d)" % [c.get("name", ""), c.get("init", 0)])))
	_render()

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
