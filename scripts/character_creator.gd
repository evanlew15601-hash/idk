extends Control

signal finished

# Text-based SVG portraits (in-repo) so we don't need binary assets.
const PORTRAITS := [
	{"id": "portrait_00", "label": "Aster", "path": "res://assets/portraits/portrait_00.svg"},
	{"id": "portrait_01", "label": "Bram", "path": "res://assets/portraits/portrait_01.svg"},
	{"id": "portrait_02", "label": "Cora", "path": "res://assets/portraits/portrait_02.svg"},
	{"id": "portrait_03", "label": "Dain", "path": "res://assets/portraits/portrait_03.svg"},
	{"id": "portrait_04", "label": "Eve", "path": "res://assets/portraits/portrait_04.svg"},
	{"id": "portrait_05", "label": "Finn", "path": "res://assets/portraits/portrait_05.svg"},
]

const BACKGROUNDS := [
	{
		"id": "diplomat",
		"label": "Diplomat",
		"desc": "+2 Persuasion",
		"skill_delta": {"persuasion": 2},
	},
	{
		"id": "urchin",
		"label": "Street Urchin",
		"desc": "+1 Persuasion",
		"skill_delta": {"persuasion": 1},
	},
	{
		"id": "soldier",
		"label": "Soldier",
		"desc": "-1 Persuasion",
		"skill_delta": {"persuasion": -1},
	},
]

var _portrait_idx := 0
var _background_idx := 0

@onready var _name_edit: LineEdit = $Panel/Center/VBox/NameRow/NameEdit
@onready var _portrait_list: ItemList = $Panel/Center/VBox/PortraitSection/PortraitContent/PortraitList
@onready var _portrait_preview: TextureRect = $Panel/Center/VBox/PortraitSection/PortraitContent/PortraitPreview
@onready var _background_option: OptionButton = $Panel/Center/VBox/BackgroundRow/BackgroundOption
@onready var _skills_label: Label = $Panel/Center/VBox/SkillsLabel
@onready var _error_label: Label = $Panel/Center/VBox/ErrorLabel
@onready var _confirm_button: Button = $Panel/Center/VBox/Buttons/Confirm

func _ready() -> void:
	_portrait_list.select_mode = ItemList.SELECT_SINGLE
	_portrait_list.fixed_icon_size = Vector2i(96, 96)
	_portrait_list.max_columns = 3
	_portrait_list.item_selected.connect(_on_portrait_selected)

	_background_option.item_selected.connect(_on_background_selected)
	_confirm_button.pressed.connect(_on_confirm)
	_name_edit.text_changed.connect(func(_t): _refresh())
	_name_edit.text_submitted.connect(func(_t): _on_confirm())

	_populate_portraits()
	_populate_backgrounds()

	# Sensible defaults for first boot.
	_name_edit.text = "Player"
	_portrait_idx = 0
	_background_idx = 0
	_portrait_list.select(_portrait_idx)
	_background_option.select(_background_idx)

	_refresh()

func _populate_portraits() -> void:
	_portrait_list.clear()
	for p in PORTRAITS:
		var tex = load(String(p.get("path", "")))
		_portrait_list.add_item(String(p.get("label", "Portrait")), tex)

func _populate_backgrounds() -> void:
	_background_option.clear()
	for b in BACKGROUNDS:
		_background_option.add_item("%s — %s" % [String(b.get("label", "Background")), String(b.get("desc", ""))])

func _compute_skills() -> Dictionary:
	var skills := game_state.get_default_skills()
	var bg := BACKGROUNDS[_background_idx]
	var delta: Dictionary = bg.get("skill_delta", {})
	for k in delta.keys():
		skills[String(k)] = int(skills.get(String(k), 0)) + int(delta[k])
		if int(skills[String(k)]) < 0:
			skills[String(k)] = 0
	return skills

func _refresh() -> void:
	_error_label.text = ""

	# Preview portrait
	if _portrait_idx >= 0 and _portrait_idx < PORTRAITS.size():
		var p := PORTRAITS[_portrait_idx]
		var tex = load(String(p.get("path", "")))
		_portrait_preview.texture = tex

	var skills := _compute_skills()
	_skills_label.text = "Skills: Persuasion %d" % int(skills.get("persuasion", 0))

	_confirm_button.disabled = _name_edit.text.strip_edges() == ""

func _on_portrait_selected(idx: int) -> void:
	_portrait_idx = idx
	_refresh()

func _on_background_selected(idx: int) -> void:
	_background_idx = idx
	_refresh()

func _on_confirm() -> void:
	var pname := _name_edit.text.strip_edges()
	if pname == "":
		_error_label.text = "Name cannot be empty."
		_confirm_button.disabled = true
		return

	var p := PORTRAITS[_portrait_idx]
	var bg := BACKGROUNDS[_background_idx]
	var skills := _compute_skills()

	game_state.create_character(
		pname,
		String(p.get("id", "")),
		String(p.get("path", "")),
		String(bg.get("id", "")),
		skills
	)
	finished.emit()
