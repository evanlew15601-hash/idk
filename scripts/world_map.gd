extends Control

signal region_selected(region_id: String)

var GameData := preload("res://scripts/game_data.gd")

func _ready() -> void:
	$Panel/VBox/NewGame.pressed.connect(_on_new_game)
	_refresh_regions()

func _refresh_regions() -> void:
	for child in $Panel/VBox/RegionsList.get_children():
		child.queue_free()

	for r in GameData.list_regions():
		var b := Button.new()
		b.text = "Go to %s" % String(r.get("name", r.get("id", "Region")))
		b.pressed.connect(func(): region_selected.emit(String(r.get("id", ""))))
		$Panel/VBox/RegionsList.add_child(b)

func _on_new_game() -> void:
	game_state.reset_game()
	_refresh_regions()
