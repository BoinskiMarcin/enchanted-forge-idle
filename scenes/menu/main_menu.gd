extends Control
## Menu główne: tło, logo (albo tytuł tekstem) nad kolumną przycisków. Budowane w kodzie;
## grafiki i parametry (przyciemnienie, winieta, panel, odstępy) w data/ui/ui_config.tres.

const SETTINGS_SCRIPT := preload("res://scenes/components/settings_panel.gd")
const LOGO_MAX_HEIGHT: float = 220.0
const PANEL_VARIATIONS := [&"", &"TranslucentPanel", &"CardPanel"]

var _settings: Control


func _ready() -> void:
	CombatManager.set_active(false)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var config: UiConfig = UiTheme.config
	_build_background(config)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	center.add_child(column)

	column.add_child(_build_logo(config))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 24 + config.menu_buttons_offset)
	column.add_child(gap)
	column.add_child(_build_buttons(config))

	_settings = Control.new()
	_settings.set_script(SETTINGS_SCRIPT)
	add_child(_settings)
	_settings.visible = false


## Tło "cover" + przyciemnienie + winieta. Bez tekstury zostaje kolor tła z motywu.
func _build_background(config: UiConfig) -> void:
	if config.menu_background == null:
		return
	var picture := TextureRect.new()
	picture.texture = config.menu_background
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(picture)
	if config.menu_dim > 0.0:
		var dim := ColorRect.new()
		dim.color = Color(0, 0, 0, config.menu_dim)
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(dim)
	if config.menu_vignette > 0.0:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.35, 1.0])
		gradient.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.85 * config.menu_vignette)])
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(1.0, 0.5)
		texture.width = 256
		texture.height = 256
		var vignette := TextureRect.new()
		vignette.texture = texture
		vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		vignette.stretch_mode = TextureRect.STRETCH_SCALE
		vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(vignette)


## Logo z pliku albo tytuł tekstem (z obrysem, żeby odcinał się od tła).
func _build_logo(config: UiConfig) -> Control:
	if config.menu_logo != null:
		var texture := config.menu_logo
		var aspect := float(texture.get_height()) / float(maxi(texture.get_width(), 1))
		var width := float(config.menu_logo_width)
		var height := minf(width * aspect, LOGO_MAX_HEIGHT)
		width = height / maxf(aspect, 0.001)
		var logo := TextureRect.new()
		logo.texture = texture
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.custom_minimum_size = Vector2(width, height)
		logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return logo
	var title := Label.new()
	title.text = "Enchanted Forge Idle"
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	title.add_theme_constant_override("outline_size", 10)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return title


func _build_buttons(config: UiConfig) -> Control:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(config.menu_button_width, 0)
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_theme_constant_override("separation", 12)
	_add_button(box, tr("New game"), &"ActionButton", func() -> void: _open_slots(SlotScreen.Mode.NEW))
	_add_button(box, tr("Load game"), &"ActionButton", func() -> void: _open_slots(SlotScreen.Mode.LOAD))
	_add_button(box, tr("Settings"), &"SecondaryButton", func() -> void: _settings.visible = true)
	_add_button(box, tr("Quit"), &"SecondaryButton", func() -> void: get_tree().quit())
	var variation: StringName = PANEL_VARIATIONS[clampi(config.menu_panel_mode, 0, PANEL_VARIATIONS.size() - 1)]
	if variation == &"":
		return box
	var panel := PanelContainer.new()
	panel.theme_type_variation = variation
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.add_child(box)
	return panel


func _add_button(parent: Control, text: String, style: StringName, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = style
	button.custom_minimum_size = Vector2(0, 54)
	button.pressed.connect(action)
	parent.add_child(button)


func _open_slots(mode: int) -> void:
	add_child(SlotScreen.new().setup(mode))
