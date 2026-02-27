extends Control

signal region_selected(region_id: String)

func _ready() -> void:
	$Panel/VBox/NorthButton.pressed.connect(func(): region_selected.emit("north"))
	$Panel/VBox/CoastButton.pressed.connect(func(): region_selected.emit("coast"))
