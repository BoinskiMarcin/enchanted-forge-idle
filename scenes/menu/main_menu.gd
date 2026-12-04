extends Control
## Menu główne: New game / Load game / Settings / Quit. Budowane w kodzie, styl z motywu.

const SETTINGS_SCRIPT := preload("res://scenes/components/settings_panel.gd")

var _settings: Control


func _ready() -> void:
	CombatManager.set_active(false)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(340, 0)
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)

	var title := Label.new()
	title.text = "Enchanted Forge Idle"
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 24)
	box.add_child(spacer)

	_add_button(box, tr("New game"), &"ActionButton", func() -> void: _open_slots(SlotScreen.Mode.NEW))
	_add_button(box, tr("Load game"), &"ActionButton", func() -> void: _open_slots(SlotScreen.Mode.LOAD))
	_add_button(box, tr("Settings"), &"SecondaryButton", func() -> void: _settings.visible = true)
	_add_button(box, tr("Quit"), &"SecondaryButton", func() -> void: get_tree().quit())

	_settings = Control.new()
	_settings.set_script(SETTINGS_SCRIPT)
	add_child(_settings)
	_settings.visible = false


func _add_button(parent: Control, text: String, style: StringName, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = style
	button.custom_minimum_size = Vector2(0, 54)
	button.pressed.connect(action)
	parent.add_child(button)


func _open_slots(mode: int) -> void:
	add_child(SlotScreen.new().setup(mode))
