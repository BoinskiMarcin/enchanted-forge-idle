extends Control
## Okno ustawień wyglądu: skórka (paleta), styl ramek i kolor akcentu per zakładka.
## Budowane w kodzie, zmiany stosuje od razu przez UiTheme (autoload).

var _palette_option: OptionButton
var _frame_option: OptionButton
var _accent_check: CheckButton


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.theme_type_variation = &"CardPanel"
	panel.custom_minimum_size = Vector2(440, 0)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	var title := Label.new()
	title.text = tr("Settings")
	title.theme_type_variation = &"TitleLabel"
	box.add_child(title)
	box.add_child(HSeparator.new())

	_palette_option = OptionButton.new()
	for palette in UiTheme.config.palettes:
		_palette_option.add_item(tr(palette.display_name))
	_palette_option.item_selected.connect(func(index: int) -> void:
		UiTheme.set_palette(UiTheme.config.palettes[index].id))
	box.add_child(_row(tr("Color theme"), _palette_option))

	_frame_option = OptionButton.new()
	for frame_name in UiThemeBuilder.FRAME_NAMES:
		_frame_option.add_item(tr(frame_name))
	_frame_option.item_selected.connect(UiTheme.set_frame_style)
	box.add_child(_row(tr("Frame style"), _frame_option))

	_accent_check = CheckButton.new()
	_accent_check.text = tr("Accent color per tab")
	_accent_check.toggled.connect(UiTheme.set_per_tab_accent)
	box.add_child(_accent_check)

	box.add_child(HSeparator.new())
	var close := Button.new()
	close.text = tr("Close")
	close.theme_type_variation = &"ActionButton"
	close.custom_minimum_size = Vector2(0, 40)
	close.pressed.connect(func() -> void: visible = false)
	box.add_child(close)

	visibility_changed.connect(_sync)
	UiTheme.changed.connect(_sync)
	_sync()


func _row(label_text: String, control: Control) -> Control:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	control.custom_minimum_size = Vector2(180, 0)
	row.add_child(control)
	return row


## Ustawia kontrolki według aktualnego stanu UiTheme (np. po zmianie z zewnątrz).
func _sync() -> void:
	if _palette_option == null:
		return
	for i in UiTheme.config.palettes.size():
		if UiTheme.config.palettes[i] == UiTheme.palette:
			_palette_option.select(i)
	_frame_option.select(UiTheme.frame_style)
	_accent_check.set_pressed_no_signal(UiTheme.per_tab_accent)


func _on_dim_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse != null and mouse.pressed:
		visible = false


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		visible = false
		get_viewport().set_input_as_handled()
