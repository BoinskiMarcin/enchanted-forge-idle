extends Control
## Główna scena: pasek zakładek po lewej + obszar treści.
## Przyciski budowane są z TabRegistry, więc dodanie zakładki nie wymaga zmian w tym skrypcie.

@export var registry: TabRegistry

@onready var _top_buttons: VBoxContainer = %TopButtons
@onready var _bottom_buttons: VBoxContainer = %BottomButtons
@onready var _content: Control = %TabContent
## Pasek materiałów i ekwipunku; zakładki z show_inventory = false (np. Premium) go chowają.
@onready var _bottom_panel: Control = %BottomPanel

var _button_group := ButtonGroup.new()
var _tab_instances: Dictionary = {}  # id -> Control
var _current_id: StringName = &""
var _tab_background: TextureRect
var _settings: Control
const SETTINGS_SCRIPT := preload("res://scenes/components/settings_panel.gd")


func _ready() -> void:
	if registry == null:
		push_error("Main: no TabRegistry assigned.")
		return
	_tab_background = TextureRect.new()
	_tab_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tab_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tab_background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_tab_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_tab_background)
	_build_buttons()
	_build_settings()
	EventBus.premium_changed.connect(_update_premium_badge)
	EventBus.active_tab_changed.connect(func(_id: StringName) -> void: _update_premium_badge())
	UiTheme.tab_theme_changed.connect(_apply_tab_theme)
	UiTheme.changed.connect(_apply_button_themes)
	_apply_tab_theme()
	_update_premium_badge()
	var first := _first_tab_id()
	if first != &"":
		_open_tab(first)


## Kody testowe: M = +1000 każdego materiału, K = zabij aktualnego potwora.
## Wyłącz przed wydaniem gry (CHEATS_ENABLED = false).
const CHEATS_ENABLED := true


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not CHEATS_ENABLED or key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_M:
			for entry in GameConfig.combat.materials:
				var material := entry as MaterialDefinition
				if material != null:
					GameState.add_material(material.id, 1000)
		KEY_K:
			CombatManager.cheat_kill_monster()


func _build_buttons() -> void:
	for def in registry.tabs:
		var tab := def as TabDefinition
		if tab == null:
			continue
		var button := Button.new()
		button.text = tab.title
		button.icon = tab.icon
		button.toggle_mode = true
		button.button_group = _button_group
		button.custom_minimum_size = Vector2(0, 60)
		button.theme_type_variation = tab.button_style
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(_open_tab.bind(tab.id))
		var target := _bottom_buttons if tab.at_bottom else _top_buttons
		target.add_child(button)
		button.set_meta("tab_id", tab.id)
	_apply_button_themes()


## Kropka przy przycisku Premium, gdy stać gracza na jakieś ulepszenie (a nie jest w tej zakładce).
func _update_premium_badge() -> void:
	var button := _find_tab_button(&"premium")
	var definition := _find_definition(&"premium")
	if button == null or definition == null:
		return
	var affordable := false
	for entry in PremiumSystem.all():
		var upgrade := entry as PremiumUpgrade
		if upgrade != null and PremiumSystem.can_buy(upgrade):
			affordable = true
			break
	button.text = definition.title + ("  ●" if affordable and _current_id != &"premium" else "")


func _find_tab_button(id: StringName) -> Button:
	for container in [_top_buttons, _bottom_buttons]:
		for child in container.get_children():
			if child is Button and child.has_meta("tab_id") and child.get_meta("tab_id") == id:
				return child
	return null


## Przycisk ustawień na dole paska i okno ustawień (nakładka na całą grę).
func _build_settings() -> void:
	_settings = Control.new()
	_settings.set_script(SETTINGS_SCRIPT)
	add_child(_settings)
	_settings.visible = false
	var button := Button.new()
	button.text = tr("Settings")
	button.custom_minimum_size = Vector2(0, 44)
	button.theme_type_variation = &"TabButton"
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.pressed.connect(func() -> void: _settings.visible = true)
	_bottom_buttons.add_child(button)


func _first_tab_id() -> StringName:
	for def in registry.tabs:
		var tab := def as TabDefinition
		if tab != null and not tab.at_bottom:
			return tab.id
	return &""


func _find_definition(id: StringName) -> TabDefinition:
	for def in registry.tabs:
		var tab := def as TabDefinition
		if tab != null and tab.id == id:
			return tab
	return null


## W trybie "per tab" przycisk zakładki ma kolor tej zakładki (reszta paska – kolor motywu).
func _apply_button_themes() -> void:
	for container in [_top_buttons, _bottom_buttons]:
		for child in container.get_children():
			var button := child as Button
			if button != null and button.has_meta("tab_id") and button.theme_type_variation == &"TabButton":
				button.theme = UiTheme.tab_button_theme(button.get_meta("tab_id"))


## Akcent zakładki obejmuje tylko jej zawartość (reszta gry ma kolor motywu).
func _apply_tab_theme() -> void:
	_content.theme = UiTheme.tab_theme


func _open_tab(id: StringName) -> void:
	if id == _current_id:
		return
	var definition := _find_definition(id)
	if definition == null or definition.scene == null:
		push_error("Main: tab '%s' has no scene." % id)
		return

	# Zakładki tworzymy raz i tylko ukrywamy/pokazujemy.
	# Dzięki temu np. walka może działać dalej w tle po przełączeniu na kuźnię.
	if not _tab_instances.has(id):
		var instance := definition.scene.instantiate() as Control
		_content.add_child(instance)
		instance.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_tab_instances[id] = instance

	for key in _tab_instances:
		(_tab_instances[key] as Control).visible = (key == id)

	_current_id = id
	_tab_background.texture = definition.background
	_tab_background.visible = definition.background != null
	_bottom_panel.visible = definition.show_inventory
	_sync_button_state(id)
	UiTheme.set_active_tab(id) ## akcent zależny od zakładki
	EventBus.active_tab_changed.emit(id)


func _sync_button_state(id: StringName) -> void:
	for container in [_top_buttons, _bottom_buttons]:
		for child in container.get_children():
			var button := child as Button
			if button != null and button.has_meta("tab_id"):
				button.set_pressed_no_signal(button.get_meta("tab_id") == id)
