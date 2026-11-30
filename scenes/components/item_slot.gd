extends PanelContainer
## Jeden slot ekwipunku (założony albo plecaka). Pokazuje przedmiot z GameState,
## sam niczego nie przechowuje. Interakcje:
##   klik – zaznaczenie, prawy przycisk / dwuklik – załóż lub zdejmij, przeciągnięcie – przenieś.

signal clicked(slot: Control)

@onready var _swatch: ColorRect = %Swatch
@onready var _icon: TextureRect = %Icon
@onready var _type_label: Label = %TypeLabel
@onready var _level_label: Label = %LevelLabel
@onready var _frame: ReferenceRect = %SelectionFrame

## Miejsce, które ten slot reprezentuje (patrz InventorySystem.ref_*).
var ref: Dictionary = {}
## Dla pustego slotu założonego: do jakiego typu pasuje (podpowiedź w tle).
var hint_type: String = ""


func _ready() -> void:
	HoverTooltip.attach(self, _build_tooltip)
	_frame.border_color = UiTheme.accent
	UiTheme.changed.connect(func() -> void: _frame.border_color = UiTheme.accent)


func setup(slot_ref: Dictionary) -> void:
	ref = slot_ref
	hint_type = ItemTypes.type_for_slot(ref["slot"]) if InventorySystem.is_equip(ref) else ""
	refresh()


func get_uid() -> int:
	return InventorySystem.get_uid(ref)


func set_selected(selected: bool) -> void:
	_frame.visible = selected


func refresh() -> void:
	var uid := get_uid()
	var inst := GameState.get_item(uid) if uid != 0 else null
	var def := inst.get_definition() if inst != null else null
	if def == null:
		_swatch.visible = false
		_icon.visible = false
		_level_label.visible = false
		var hint_icon := GameConfig.items.empty_slot_icons.get(hint_type) as Texture2D if hint_type != "" else null
		if hint_icon != null:
			_icon.texture = hint_icon
			_icon.visible = true
			_icon.modulate = Color(1, 1, 1, 0.4)
		_type_label.text = tr(hint_type.capitalize()).left(3).to_upper() if hint_type != "" and hint_icon == null else ""
		_type_label.modulate = Color(1, 1, 1, 0.25)
		_refresh_open_tooltip()
		return
	var icon := def.get_icon()
	_swatch.visible = icon == null
	_swatch.color = def.placeholder_color
	_icon.visible = icon != null
	_icon.modulate = Color.WHITE
	_icon.texture = icon
	_type_label.text = def.type.left(2).to_upper() if icon == null else ""
	_type_label.modulate = Color(0, 0, 0, 0.6)
	_level_label.visible = inst.upgrade_level > 0
	_level_label.text = "+%d" % inst.upgrade_level
	_refresh_open_tooltip()


## Przedmiot: pełny dymek. Pusty slot założony podpowiada, co do niego pasuje;
## pusty slot plecaka nie ma dymka.
func _build_tooltip() -> Control:
	var uid := get_uid()
	if uid != 0:
		return ItemTooltip.create(uid)
	if hint_type != "":
		return HoverTooltip.make_label(tr(hint_type.capitalize()))
	return null


## Zmiana zawartości slotu pod kursorem (ulepszenie, przeniesienie) odświeża otwarty dymek.
func _refresh_open_tooltip() -> void:
	if HoverTooltip.current_source() != self:
		return
	var content := _build_tooltip()
	if content != null:
		HoverTooltip.show_for(self, content)
	else:
		HoverTooltip.hide_for(self)


# ---------- Myszka ----------

func _gui_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse == null or not mouse.pressed:
		return
	if mouse.button_index == MOUSE_BUTTON_RIGHT or (mouse.button_index == MOUSE_BUTTON_LEFT and mouse.double_click):
		_quick_action()
		accept_event()
	elif mouse.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(self)


func _quick_action() -> void:
	if get_uid() == 0:
		return
	var result := InventorySystem.quick_action(ref)
	if result != &"ok" and result != &"empty":
		EventBus.inventory_notice.emit(result)


# ---------- Przeciąganie ----------

func _get_drag_data(_at_position: Vector2) -> Variant:
	var uid := get_uid()
	if uid == 0:
		return null
	var inst := GameState.get_item(uid)
	var def := inst.get_definition()
	var preview: Control
	if def.get_icon() != null:
		var tex := TextureRect.new()
		tex.texture = def.get_icon()
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		preview = tex
	else:
		var rect := ColorRect.new()
		rect.color = def.placeholder_color
		preview = rect
	preview.custom_minimum_size = Vector2(36, 36)
	preview.size = Vector2(36, 36)
	preview.modulate = Color(1, 1, 1, 0.8)
	set_drag_preview(preview)
	return {"type": "inventory_item", "ref": ref}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.get("type", "") == "inventory_item" \
		and InventorySystem.can_move(data["ref"], ref)


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	var result := InventorySystem.move(data["ref"], ref)
	if result != &"ok":
		EventBus.inventory_notice.emit(result)
