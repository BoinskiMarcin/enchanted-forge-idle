extends PanelContainer
## Pasek ekwipunku na dole ekranu (jeden dla wszystkich zakładek, mieszka w głównej scenie).
## Lewa strona: sloty założone (4 wiersze x 3 kolumny), prawa: plecak (rozmiar z ItemConfig).
## Pasek tylko wyświetla stan z GameState i zleca operacje InventorySystem.

const SLOT_SCENE: PackedScene = preload("res://scenes/components/item_slot.tscn")

## Układ slotów założonych, wiersz po wierszu (pusty tekst = odstęp):
##          .      hełm    amulet
##        miecz   zbroja   tarcza
##      pierścień spodnie pierścień
##          .      buty      .
const EQUIPMENT_LAYOUT: Array[String] = [
	"", "helmet", "amulet",
	"sword", "armor", "shield",
	"ring_1", "pants", "ring_2",
	"", "boots", "",
]

@onready var _equipment_grid: GridContainer = %EquipmentGrid
@onready var _backpack_grid: GridContainer = %BackpackGrid
@onready var _notice_label: Label = %NoticeLabel

var _equip_slots: Array[Control] = []
var _backpack_slots: Array[Control] = []
var _notice_token: int = 0


func _ready() -> void:
	_build_equipment()
	_build_backpack()
	EventBus.inventory_changed.connect(_refresh_all)
	EventBus.item_changed.connect(func(_uid: int) -> void: _refresh_all())
	EventBus.inventory_notice.connect(_show_notice)
	EventBus.backpack_resized.connect(_rebuild_backpack)
	_notice_label.text = ""
	_refresh_all()


func _slot_size() -> Vector2:
	return Vector2.ONE * GameConfig.items.slot_size


func _build_equipment() -> void:
	for grid in [_equipment_grid, _backpack_grid]:
		grid.add_theme_constant_override("h_separation", GameConfig.items.slot_spacing)
		grid.add_theme_constant_override("v_separation", GameConfig.items.slot_spacing)
	for slot_id in EQUIPMENT_LAYOUT:
		if slot_id == "":
			var spacer := Control.new()
			spacer.custom_minimum_size = _slot_size()
			_equipment_grid.add_child(spacer)
			continue
		var slot := _make_slot(InventorySystem.ref_equip(slot_id))
		_equipment_grid.add_child(slot)
		_equip_slots.append(slot)


func _build_backpack() -> void:
	_backpack_grid.columns = GameState.backpack_columns()
	for i in GameState.backpack.size():
		var slot := _make_slot(InventorySystem.ref_backpack(i))
		_backpack_grid.add_child(slot)
		_backpack_slots.append(slot)


## Plecak urósł (kolumny z Premium): siatka budowana od nowa, przedmioty zostają na miejscu.
func _rebuild_backpack() -> void:
	for slot in _backpack_slots:
		_backpack_grid.remove_child(slot)
		slot.queue_free()
	_backpack_slots.clear()
	_build_backpack()
	_refresh_all()


func _make_slot(slot_ref: Dictionary) -> Control:
	var slot := SLOT_SCENE.instantiate() as Control
	slot.custom_minimum_size = _slot_size()
	slot.clicked.connect(_on_slot_clicked)
	# setup() wymaga węzłów dziecka, więc woła się je po dodaniu do drzewa.
	slot.ready.connect(slot.setup.bind(slot_ref), CONNECT_ONE_SHOT)
	return slot


# ---------- Odświeżanie i zaznaczenie ----------

func _refresh_all() -> void:
	for slot in _equip_slots:
		slot.refresh()
	for slot in _backpack_slots:
		slot.refresh()
	_update_selection_frames()


## Zaznacza przedmiot (0 = brak). Tabs reagują na EventBus.item_selected.
func select(uid: int) -> void:
	GameState.selected_item_uid = uid
	_update_selection_frames()
	EventBus.item_selected.emit(uid)


func _update_selection_frames() -> void:
	for slot in _equip_slots + _backpack_slots:
		slot.set_selected(GameState.selected_item_uid != 0 and slot.get_uid() == GameState.selected_item_uid)


func _on_slot_clicked(slot: Control) -> void:
	select(slot.get_uid())


# ---------- Komunikaty ----------

func _show_notice(code: StringName) -> void:
	match code:
		&"backpack_full": _notice_label.text = tr("Your backpack is full.")
		&"wrong_slot": _notice_label.text = tr("That item doesn't fit in this slot.")
		_: return
	_notice_token += 1
	var token := _notice_token
	await get_tree().create_timer(2.5).timeout
	if token == _notice_token:
		_notice_label.text = ""
