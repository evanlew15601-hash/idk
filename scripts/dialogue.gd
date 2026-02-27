extends Control

signal finished

var DialogueTextDB := preload("res://scripts/dialogue_text_db.gd")
var DialogueRunner := preload("res://scripts/dialogue_runner.gd")

var _runner: DialogueRunner
var _errors: Array[String] = []

func _ready() -> void:
	randomize()
	$Panel/VBox/Continue.pressed.connect(_on_continue)

func start(dialogue_id: String) -> void:
	var path := "res://data/dialogue/%s.dlg" % dialogue_id
	if not FileAccess.file_exists(path):
		finished.emit()
		return

	_errors = []
	var dialogue := DialogueTextDB.load(dialogue_id)
	var maybe_errors = dialogue.get("__errors", [])
	if typeof(maybe_errors) == TYPE_ARRAY and maybe_errors.size() > 0:
		_errors = []
		for e in maybe_errors:
			_errors.append(String(e))
		_runner = null
		_render_error()
		return

	_runner = DialogueRunner.new()
	_runner.start(dialogue, game_state)
	_render()

func _render_error() -> void:
	$Panel/VBox/Speaker.text = "Dialogue Validation"
	$Panel/VBox/CheckResult.text = ""
	$Panel/VBox/Line.text = "\n".join(_errors)

	for child in $Panel/VBox/Choices.get_children():
		child.queue_free()
	$Panel/VBox/Continue.visible = true

func _render() -> void:
	if _runner == null or _runner.is_finished():
		finished.emit()
		return

	$Panel/VBox/Speaker.text = _runner.get_speaker()
	$Panel/VBox/Line.text = _runner.get_line()

	var roll_info := _runner.get_last_roll_info()
	if roll_info.size() > 0:
		var skill := String(roll_info.get("skill", ""))
		var dc := int(roll_info.get("dc", 0))
		var roll := int(roll_info.get("roll", 0))
		var bonus := int(roll_info.get("bonus", 0))
		var total := int(roll_info.get("total", 0))
		var success := bool(roll_info.get("success", false))
		$Panel/VBox/CheckResult.text = "%s check: %d + %d = %d vs DC %d (%s)" % [skill.capitalize(), roll, bonus, total, dc, success ? "Success" : "Fail"]
	else:
		$Panel/VBox/CheckResult.text = ""

	for child in $Panel/VBox/Choices.get_children():
		child.queue_free()

	var choices := _runner.get_choices()
	$Panel/VBox/Continue.visible = choices.size() == 0

	for i in range(choices.size()):
		var c: Dictionary = choices[i]
		var btn := Button.new()
		var text := String(c.get("text", "Choice"))
		var check = c.get("check", null)
		if check != null:
			text += " (%s DC %d)" % [String(check.get("skill", "")).capitalize(), int(check.get("dc", 0))]
		btn.text = text
		btn.pressed.connect(func(): _on_choice(i))
		$Panel/VBox/Choices.add_child(btn)

func _on_choice(choice_index: int) -> void:
	_runner.choose(choice_index)
	_render()

func _on_continue() -> void:
	if _runner == null:
		finished.emit()
		return
	_runner.continue_dialogue()
	_render()
