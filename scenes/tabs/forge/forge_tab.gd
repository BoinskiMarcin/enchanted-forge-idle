extends Control
## Zakładka Forge: dwie zakładki – Crafting (w środku podział na materiały) i Upgrade
## (ulepszanie zaznaczonego przedmiotu, także założonego – statystyki odświeżają się na żywo).
## Bez własnej logiki – korzysta z CraftingSystem i UpgradeSystem. Zaznaczenie pochodzi
## z paska ekwipunku. Wybrane zakładki zapamiętuje GameState (ui_forge_*).

const CHIP_SCENE: PackedScene = preload("res://scenes/components/resource_chip.tscn")

@onready var _craft_hint: Label = %CraftHint
@onready var _main_tabs: TabContainer = %Layout
@onready var _material_tabs: TabContainer = %MaterialTabs

@onready var _locked_label: Label = %LockedLabel
@onready var _upgrade_body: Control = %UpgradeBody
@onready var _upgrade_footer: Control = %UpgradeFooter
@onready var _selected_label: Label = %SelectedLabel
@onready var _picture_frame: Control = %PictureFrame
@onready var _picture_icon: TextureRect = %PictureIcon
@onready var _picture_swatch: ColorRect = %PictureSwatch
@onready var _picture_level: Label = %PictureLevel
@onready var _details: Control = %Details
@onready var _details_scroll: Control = %DetailsScroll
@onready var _stats_grid: GridContainer = %StatsGrid
@onready var _cost_chips: HBoxContainer = %CostChips
@onready var _chance_label: Label = %ChanceLabel
@onready var _upgrade_button: Button = %UpgradeButton
@onready var _hint_label: Label = %HintLabel
@onready var _boost_column: Control = %BoostColumn
@onready var _boost_chance_button: Button = %BoostChanceButton
@onready var _boost_downgrade_button: Button = %BoostDowngradeButton
@onready var _result_label: Label = %ResultLabel

@onready var _salvage_frame: Control = %SalvageFrame
@onready var _salvage_icon: TextureRect = %SalvageIcon
@onready var _salvage_swatch: ColorRect = %SalvageSwatch
@onready var _salvage_level: Label = %SalvageLevel
@onready var _salvage_name: Label = %SalvageName
@onready var _salvage_gain_row: Control = %SalvageGainRow
@onready var _salvage_chips: HBoxContainer = %SalvageChips
@onready var _salvage_hint: Label = %SalvageHint
@onready var _salvage_button: Button = %SalvageButton
## Przedmiot z ulepszeniami/affixami wymaga drugiego kliknięcia (potwierdzenie).
var _salvage_armed_uid: int = 0

var _selected_uid: int = GameState.selected_item_uid
## id definicji -> {"def", "button": Button, "costs": Array[[chip, material_id, amount]]}
var _craft_rows: Dictionary = {}
var _craftable_signature: String = "?"
var _material_ids: Array[String] = [] ## kolejność zakładek materiałów
var _rebuilding: bool = false


func _ready() -> void:
	_main_tabs.set_tab_title(0, tr("Crafting"))
	_main_tabs.set_tab_title(1, tr("Upgrade"))
	_main_tabs.set_tab_title(2, tr("Salvage"))
	_main_tabs.current_tab = clampi(GameState.ui_forge_tab, 0, 2)
	_salvage_button.pressed.connect(_on_salvage_pressed)
	_main_tabs.tab_changed.connect(func(index: int) -> void: GameState.ui_forge_tab = index)
	_material_tabs.tab_changed.connect(_on_material_tab_changed)
	_upgrade_button.pressed.connect(_on_upgrade_pressed)
	_boost_chance_button.toggled.connect(func(on: bool) -> void: GameState.set_option(&"upgrade_chance", on))
	_boost_downgrade_button.toggled.connect(func(on: bool) -> void: GameState.set_option(&"upgrade_downgrade", on))
	EventBus.craft_options_changed.connect(_refresh_upgrade)
	EventBus.materials_changed.connect(func(_id: String, _amount: int) -> void: _on_state_changed())
	EventBus.schematic_unlocked.connect(func(_id: String) -> void: _on_state_changed())
	EventBus.feature_unlocked.connect(func(_id: String) -> void: _on_state_changed())
	EventBus.inventory_changed.connect(_on_state_changed)
	EventBus.item_changed.connect(func(_uid: int) -> void: _on_state_changed())
	EventBus.item_selected.connect(_on_item_selected)
	EventBus.item_upgraded.connect(_on_item_upgraded)
	_on_state_changed()


func _on_state_changed() -> void:
	var craftable := CraftingSystem.craftable_items()
	var signature := ",".join(craftable.map(func(d: ItemDefinition) -> String: return d.id))
	if signature != _craftable_signature:
		_craftable_signature = signature
		_rebuild_craft_list(craftable)
	_refresh_craft_rows()
	_refresh_upgrade()
	_refresh_salvage()


# ---------- Crafting ----------

func _on_material_tab_changed(index: int) -> void:
	if not _rebuilding and index >= 0 and index < _material_ids.size():
		GameState.ui_forge_material = _material_ids[index]


## Zakładki materiałów: tylko te, dla których odblokowano już jakiś schemat.
func _rebuild_craft_list(craftable: Array[ItemDefinition]) -> void:
	_rebuilding = true
	_craft_rows.clear()
	_material_ids.clear()
	for child in _material_tabs.get_children():
		_material_tabs.remove_child(child)
		child.queue_free()
	_craft_hint.text = "" if not craftable.is_empty() \
		else tr("Defeat monsters to find schematics and materials.")
	_material_tabs.visible = not craftable.is_empty()

	var by_material := {}
	for def in craftable:
		if not by_material.has(def.material_id):
			by_material[def.material_id] = []
		by_material[def.material_id].append(def)

	for entry in GameConfig.combat.materials:
		var material := entry as MaterialDefinition
		if material == null or not by_material.has(material.id):
			continue
		var list := VBoxContainer.new()
		list.add_theme_constant_override("separation", 6)
		var scroll := PaddedScroll.wrap(list)
		scroll.name = material.id
		_material_tabs.add_child(scroll)
		_material_tabs.set_tab_title(_material_tabs.get_tab_count() - 1, tr(material.display_name))
		_material_ids.append(material.id)
		for def in by_material[material.id]:
			_add_craft_row(list, def)

	var wanted := _material_ids.find(GameState.ui_forge_material)
	if wanted >= 0:
		_material_tabs.current_tab = wanted
	_rebuilding = false


func _add_craft_row(_craft_list: VBoxContainer, def: ItemDefinition) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_craft_list.add_child(row)

	var icon := def.get_icon()
	if icon != null:
		var picture := TextureRect.new()
		picture.texture = icon
		picture.custom_minimum_size = Vector2(28, 28)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(picture)
	else:
		var swatch := ColorRect.new()
		swatch.custom_minimum_size = Vector2(28, 28)
		swatch.color = def.placeholder_color
		row.add_child(swatch)

	# Nazwa i statystyki w jednej kolumnie (statystyki zawijają się), żeby lista była wąska.
	var info := VBoxContainer.new()
	info.custom_minimum_size = Vector2(190, 0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)

	var name_label := Label.new()
	name_label.text = tr(def.display_name)
	info.add_child(name_label)

	var stats_label := Label.new()
	stats_label.text = " · ".join(ItemStats.format_lines(ItemStats.stats_for(def, 0)))
	stats_label.add_theme_font_size_override("font_size", 13)
	stats_label.modulate = Color(1, 1, 1, 0.65)
	stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(stats_label)

	var costs: Array = []
	var cost_box := HBoxContainer.new()
	row.add_child(cost_box)
	var cost := CraftingSystem.craft_cost(def)
	for material_id in cost:
		costs.append([_add_cost_chip(cost_box, str(material_id), int(cost[material_id])), str(material_id), int(cost[material_id])])

	var button := Button.new()
	button.text = tr("Craft")
	button.custom_minimum_size = Vector2(110, 40)
	button.theme_type_variation = &"ActionButton"
	button.pressed.connect(_on_craft_pressed.bind(def.id))
	row.add_child(button)

	_craft_rows[def.id] = {"def": def, "button": button, "costs": costs}


func _refresh_craft_rows() -> void:
	for id in _craft_rows:
		var entry: Dictionary = _craft_rows[id]
		var status := CraftingSystem.check(entry["def"])
		var button: Button = entry["button"]
		button.disabled = status != &"ok"
		button.tooltip_text = _reason_text(status)
		for cost in entry["costs"]:
			(cost[0] as Control).modulate = Color.WHITE if GameState.get_material(cost[1]) >= cost[2] else UiTheme.palette.negative.lightened(0.2)


func _on_craft_pressed(definition_id: String) -> void:
	var result := CraftingSystem.craft(definition_id)
	if result == &"backpack_full":
		EventBus.inventory_notice.emit(result)


# ---------- Ulepszanie ----------

func _on_item_selected(uid: int) -> void:
	_selected_uid = uid
	_result_label.text = ""
	_salvage_armed_uid = 0
	_refresh_upgrade()
	_refresh_salvage()


func _refresh_upgrade() -> void:
	var unlocked := UpgradeSystem.is_unlocked()
	_locked_label.visible = not unlocked
	_upgrade_body.visible = unlocked
	_upgrade_footer.visible = unlocked
	if not unlocked:
		_locked_label.text = tr("Upgrading unlocks after defeating a monster on level %d.") % UpgradeSystem.unlock_level()
		return

	var inst := GameState.get_item(_selected_uid) if _selected_uid != 0 else null
	if inst == null:
		_selected_label.text = tr("Select an item to upgrade it.")
		_picture_frame.visible = false
		_details.visible = false
		_upgrade_button.disabled = true
		_hint_label.text = ""
		_hint_label.visible = false
		_boost_column.visible = false
		return

	_selected_label.text = ItemStats.display_name(inst)
	_set_picture(inst)
	_details.visible = true
	var level := inst.upgrade_level
	var at_max := level >= UpgradeSystem.max_level()
	var now_lines := ItemStats.format_lines(ItemStats.stats_of(inst))
	var next_lines := PackedStringArray() if at_max \
		else ItemStats.format_lines(ItemStats.stats_for(inst.get_definition(), level + 1, inst.affixes))
	_fill_stats_grid(now_lines, next_lines)

	for child in _cost_chips.get_children():
		child.queue_free()
	if not at_max:
		var cost := UpgradeSystem.upgrade_cost(inst)
		for material_id in cost:
			var chip := _add_cost_chip(_cost_chips, str(material_id), int(cost[material_id]))
			chip.modulate = Color.WHITE if GameState.get_material(str(material_id)) >= int(cost[material_id]) else UiTheme.palette.negative.lightened(0.2)
		var multiplier := UpgradeSystem.cost_multiplier(level)
		if not is_equal_approx(multiplier, 1.0):
			var mult_label := Label.new()
			mult_label.theme_type_variation = &"DimLabel"
			mult_label.text = "×" + _num(multiplier)
			_cost_chips.add_child(mult_label)
	_refresh_boosts(level)

	if at_max:
		_chance_label.text = ""
	else:
		var text := tr("Success chance: %d%%") % roundi(UpgradeSystem.effective_success_chance(level) * 100.0)
		var downgrade := UpgradeSystem.effective_downgrade_chance(level)
		if downgrade > 0.0:
			text += " · " + tr("If it fails: %d%% chance to drop one level.") % roundi(downgrade * 100.0)
		_chance_label.text = text

	var status := UpgradeSystem.check(_selected_uid)
	_upgrade_button.disabled = status != &"ok"
	_hint_label.text = _reason_text(status)
	_hint_label.visible = _hint_label.text != ""


## Karty wzmocnień: widoczne dopiero po odblokowaniu. Wybór gracza nie znika, gdy wzmocnienie
## chwilowo nie działa – karta jest wtedy wygaszona i podaje powód.
func _refresh_boosts(level: int) -> void:
	_boost_column.visible = UpgradeSystem.boosts_unlocked()
	if not _boost_column.visible:
		return
	var cfg := GameConfig.items
	var at_max := level >= UpgradeSystem.max_level()
	var base_success := UpgradeSystem.success_chance(level)
	var chance_usable := UpgradeSystem.chance_boost_usable(level)
	var chance_detail := tr("Success %d%% → %d%%") % [roundi(base_success * 100.0),
		roundi(minf(1.0, base_success + cfg.boost_chance_bonus) * 100.0)]
	if not chance_usable:
		chance_detail = tr("Maximum level reached.") if at_max else tr("Not needed: success is already 100%.")
	_set_boost_card(_boost_chance_button, tr("Better odds  ·  ×%s cost") % _num(cfg.boost_chance_cost_mult),
		chance_detail, GameState.opt_upgrade_chance, chance_usable)

	var base_downgrade := UpgradeSystem.downgrade_chance(level)
	var downgrade_usable := UpgradeSystem.downgrade_boost_usable(level)
	var downgrade_detail := tr("Downgrade %d%% → %d%%") % [roundi(base_downgrade * 100.0),
		roundi(base_downgrade * cfg.boost_downgrade_factor * 100.0)]
	if not downgrade_usable:
		downgrade_detail = tr("Maximum level reached.") if at_max \
			else tr("Only from +%d, where downgrade can happen.") % cfg.downgrade_from_level
	_set_boost_card(_boost_downgrade_button, tr("Downgrade protection  ·  ×%s cost") % _num(cfg.boost_downgrade_cost_mult),
		downgrade_detail, GameState.opt_upgrade_downgrade, downgrade_usable)


func _set_boost_card(button: Button, title: String, detail: String, selected: bool, usable: bool) -> void:
	button.text = title + "\n" + detail
	button.set_pressed_no_signal(selected)
	# Zablokowana opcja zostaje zaznaczona (jeśli była), tylko jest wygaszona i nie liczy się do kosztu.
	button.modulate = Color.WHITE if usable else Color(1, 1, 1, 0.5)


## 1.5 -> "1.5", 2.25 -> "2.25", 2.0 -> "2".
func _num(value: float) -> String:
	return ("%.2f" % value).rstrip("0").rstrip(".")


## Tabela Stat | Teraz | Po ulepszeniu. Linie "Nazwa: wartość" z obu list leżą w tej samej kolejności.
func _fill_stats_grid(now_lines: PackedStringArray, next_lines: PackedStringArray) -> void:
	for child in _stats_grid.get_children():
		_stats_grid.remove_child(child)
		child.queue_free()
	_grid_cell(tr("Stat"), true)
	_grid_cell(tr("Current"), true)
	_grid_cell(tr("After upgrade"), true)
	for i in now_lines.size():
		var now_parts := now_lines[i].split(": ", true, 1)
		_grid_cell(now_parts[0], false)
		_grid_cell(now_parts[1] if now_parts.size() > 1 else "", false)
		if next_lines.is_empty():
			_grid_cell(tr("Maximum level") if i == 0 else "", false)
		else:
			var next_parts := next_lines[i].split(": ", true, 1) if i < next_lines.size() else PackedStringArray()
			_grid_cell(next_parts[1] if next_parts.size() > 1 else "", false)


func _grid_cell(text: String, header: bool) -> void:
	var label := Label.new()
	label.text = text
	if header:
		label.theme_type_variation = &"DimLabel"
	_stats_grid.add_child(label)


## Grafika wybranego przedmiotu z małym +# w rogu.
func _set_picture(inst: ItemInstance) -> void:
	var def := inst.get_definition()
	var icon := def.get_icon()
	_picture_frame.visible = true
	_picture_icon.visible = icon != null
	_picture_icon.texture = icon
	_picture_swatch.visible = icon == null
	_picture_swatch.color = def.placeholder_color
	_picture_level.visible = inst.upgrade_level > 0
	_picture_level.text = "+%d" % inst.upgrade_level


# ---------- Salvage ----------

func _refresh_salvage() -> void:
	for child in _salvage_chips.get_children():
		child.queue_free()
	var inst := GameState.get_item(_selected_uid) if _selected_uid != 0 else null
	if inst == null:
		_salvage_frame.visible = false
		_salvage_gain_row.visible = false
		_salvage_name.text = tr("Select an item to salvage it.")
		_salvage_hint.text = ""
		_salvage_button.disabled = true
		_salvage_button.text = tr("Salvage")
		return
	var def := inst.get_definition()
	var icon := def.get_icon()
	_salvage_frame.visible = true
	_salvage_icon.visible = icon != null
	_salvage_icon.texture = icon
	_salvage_swatch.visible = icon == null
	_salvage_swatch.color = def.placeholder_color
	_salvage_level.visible = inst.upgrade_level > 0
	_salvage_level.text = "+%d" % inst.upgrade_level
	_salvage_name.text = ItemStats.display_name(inst)

	var refund := SalvageSystem.refund(inst)
	_salvage_gain_row.visible = true
	for material_id in refund:
		_add_cost_chip(_salvage_chips, str(material_id), int(refund[material_id]))

	var status := SalvageSystem.check(_selected_uid)
	_salvage_button.disabled = status != &"ok"
	_salvage_hint.text = tr("Unequip the item first.") if status == &"equipped" else ""
	var armed := _salvage_armed_uid == _selected_uid
	_salvage_button.text = tr("Click again to confirm") if armed else tr("Salvage")


func _on_salvage_pressed() -> void:
	var inst := GameState.get_item(_selected_uid) if _selected_uid != 0 else null
	if inst == null:
		return
	if SalvageSystem.is_invested(inst) and _salvage_armed_uid != _selected_uid:
		_salvage_armed_uid = _selected_uid
		_refresh_salvage()
		return
	_salvage_armed_uid = 0
	SalvageSystem.salvage(_selected_uid)


func _on_upgrade_pressed() -> void:
	UpgradeSystem.upgrade(_selected_uid)


func _on_item_upgraded(_uid: int, result: StringName, new_level: int) -> void:
	match result:
		&"success":
			_result_label.text = tr("Success! The item is now +%d.") % new_level
			_result_label.modulate = UiTheme.palette.positive.lightened(0.2)
		&"downgraded":
			_result_label.text = tr("The upgrade failed and the item dropped to +%d.") % new_level
			_result_label.modulate = UiTheme.palette.negative.lightened(0.1)
		_:
			_result_label.text = tr("The upgrade failed.")
			_result_label.modulate = UiTheme.palette.warning


# ---------- Pomocnicze ----------

func _add_cost_chip(parent: Control, material_id: String, amount: int) -> Control:
	var chip := CHIP_SCENE.instantiate() as Control
	parent.add_child(chip)
	var def := GameConfig.combat.get_material(material_id)
	chip.call("setup",
		def.get_icon() if def else null,
		def.placeholder_color if def else Color.GRAY,
		tr(def.display_name) if def else material_id,
		NumberFormat.short(float(amount)))
	return chip


func _reason_text(status: StringName) -> String:
	match status:
		&"backpack_full": return tr("Your backpack is full.")
		&"not_enough": return tr("Not enough materials.")
		&"max_level": return tr("Maximum level reached.")
	return ""
