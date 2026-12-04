extends Control
## Okno ustawień wyglądu: skórka (paleta), styl ramek i kolor akcentu per zakładka.
## Budowane w kodzie, zmiany stosuje od razu przez UiTheme (autoload).

var _palette_seg: SegmentedControl
var _frame_seg: SegmentedControl
var _accent_seg: SegmentedControl
var _game_box: Control
var _save_info: Label
var _timer: Timer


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
	panel.custom_minimum_size = Vector2(560, 0)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	var title := Label.new()
	title.text = tr("Settings")
	title.theme_type_variation = &"TitleLabel"
	box.add_child(title)
	box.add_child(HSeparator.new())

	var swatches: Array = []
	var names: Array = []
	for palette in UiTheme.config.palettes:
		names.append(tr(palette.display_name))
		swatches.append([palette.panel_raised, palette.accent, palette.magic])
	_palette_seg = SegmentedControl.new().setup(names, swatches)
	_palette_seg.selected.connect(func(index: int) -> void:
		UiTheme.set_palette(UiTheme.config.palettes[index].id))
	box.add_child(_section(tr("Color theme"), _palette_seg))

	var frame_names: Array = []
	for frame_name in UiThemeBuilder.FRAME_NAMES:
		frame_names.append(tr(frame_name))
	_frame_seg = SegmentedControl.new().setup(frame_names)
	_frame_seg.selected.connect(UiTheme.set_frame_style)
	box.add_child(_section(tr("Frame style"), _frame_seg))

	_accent_seg = SegmentedControl.new().setup([tr("Per tab"), tr("One color")])
	_accent_seg.selected.connect(func(index: int) -> void: UiTheme.set_per_tab_accent(index == 0))
	box.add_child(_section(tr("Accent color"), _accent_seg))

	_game_box = VBoxContainer.new()
	_game_box.add_theme_constant_override("separation", 8)
	box.add_child(_game_box)
	_game_box.add_child(HSeparator.new())
	_save_info = Label.new()
	_save_info.theme_type_variation = &"DimLabel"
	_game_box.add_child(_save_info)
	var game_row := HBoxContainer.new()
	game_row.add_theme_constant_override("separation", 8)
	_game_box.add_child(game_row)
	var save_button := Button.new()
	save_button.text = tr("Save")
	save_button.theme_type_variation = &"ActionButton"
	save_button.custom_minimum_size = Vector2(0, 40)
	save_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_button.pressed.connect(func() -> void:
		SaveManager.open_save_dialog(self, _sync))
	game_row.add_child(save_button)
	var load_button := Button.new()
	load_button.text = tr("Load")
	load_button.theme_type_variation = &"SecondaryButton"
	load_button.custom_minimum_size = Vector2(0, 40)
	load_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	load_button.pressed.connect(func() -> void: SaveManager.open_load_dialog(self))
	game_row.add_child(load_button)
	var menu_button := Button.new()
	menu_button.text = tr("Main menu")
	menu_button.theme_type_variation = &"SecondaryButton"
	menu_button.custom_minimum_size = Vector2(0, 40)
	menu_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_button.pressed.connect(func() -> void:
		SaveManager.ask_leave(tr("Return to the main menu?"), tr("Save and exit"),
			tr("Exit without saving"), SaveManager.end_session))
	game_row.add_child(menu_button)

	box.add_child(HSeparator.new())
	var close := Button.new()
	close.text = tr("Close")
	close.theme_type_variation = &"ActionButton"
	close.custom_minimum_size = Vector2(0, 40)
	close.pressed.connect(func() -> void: visible = false)
	box.add_child(close)

	visibility_changed.connect(_sync)
	UiTheme.changed.connect(_sync)
	# Czas od ostatniego zapisu odświeżamy co sekundę, gdy okno jest otwarte.
	_timer = Timer.new()
	_timer.wait_time = 1.0
	_timer.timeout.connect(_sync)
	add_child(_timer)
	_sync()


## Podpis nad kontrolką.
func _section(label_text: String, control: Control) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	var label := Label.new()
	label.text = label_text
	label.theme_type_variation = &"DimLabel"
	column.add_child(label)
	column.add_child(control)
	return column


## Ustawia kontrolki według aktualnego stanu UiTheme (np. po zmianie z zewnątrz).
func _sync() -> void:
	if _palette_seg == null:
		return
	for i in UiTheme.config.palettes.size():
		if UiTheme.config.palettes[i] == UiTheme.palette:
			_palette_seg.select(i)
	_frame_seg.select(UiTheme.frame_style)
	_accent_seg.select(0 if UiTheme.per_tab_accent else 1)
	_game_box.visible = SaveManager.session_active
	if SaveManager.session_active:
		_save_info.text = tr("Slot %d  ·  last saved %s ago") % [
			SaveManager.active_slot, SaveFormat.duration_text(SaveManager.seconds_since_save())]
	if visible:
		_timer.start()
	else:
		_timer.stop()


func _on_dim_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse != null and mouse.pressed:
		visible = false


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		visible = false
		get_viewport().set_input_as_handled()
