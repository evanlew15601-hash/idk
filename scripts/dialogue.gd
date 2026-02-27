extends Control

signal finished

var DialogueTextDB := preload("res://scripts/dialogue_text_db.gd")
var DialogueRunner := preload("res://scripts/dialogue_runner.gd")

var _runner: DialogueRunner

func _ready() -> void:
	randomize()
	$Panel/VBox/Continue.pressed.connect(_on_continue)

func start(dialogue_id: String) -> void:
	var path := "res://data/dialogue/%s.dlg" % dialogue_id
	if not FileAccess.file_exists(path):
		finished.emit()
		return

	_runner = DialogueRunner.new()
	_runner.start(DialogueTextDB.load(dialogue_id), game_state)
	_render()

func _render() -> void:
	if _runner == null or _runner.is_finished():
		finished.emit()
		return

	$Panel/VBox/Speaker.text = _runner.get_speaker()
	$Panel/VBox/Line.text = _runner.get_line()

	for child in $Panel/VBox/Choices.get_children():
		child.queue_free()

	var choices := _runner.get_choices()
	$Panel/VBox/Continue.visible = choices.size() == 0

	for i in range(choices.size()):
		var c: Dictionary = choices[i]
		var btn := Button.new()
		btn.text = String(c.get("text", "Choice"))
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
