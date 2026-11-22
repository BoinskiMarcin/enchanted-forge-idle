extends Control
## Zakładka Forge: crafting (po lewej) i ulepszanie zaznaczonego przedmiotu (po prawej).
## Bez własnej logiki – korzysta z CraftingSystem i UpgradeSystem. Ulepszać można tylko
## przedmioty zdjęte (w plecaku); zaznaczenie pochodzi z paska ekwipunku (EventBus.item_selected).

const CHIP_SCENE: PackedScene = preload("res://scenes/components/resource_chip.tscn")
const COLOR_NO_FUNDS := Color(1.0, 0.55, 0.55)

@onready var _craft_hint: Label = %CraftHint
@onready var _craft_list: VBoxContainer = %CraftList
@onready var _craft_result: Label = %CraftResultLabel

@onready var _locked_label: Label = %LockedLabel
@onready var _upgrade_body: Control = %UpgradeBody
@onready var _upgrade_footer: Control = %UpgradeFooter
@onready var _selected_label: Label = %SelectedLabel
@onready var _details: Control = %Details
@onready var _now_label: Label = %NowLabel
@onready var _next_label: Label = %NextLabel
@onready var _cost_chips: HBoxContainer = %CostChips
@onready var _chance_label: Label = %ChanceLabel
@onready var _upgrade_button: Button = %UpgradeButton
@onready var _hint_label: Label = %HintLabel
@onready var _result_label: Label = %ResultLabel

var _selected_uid: int = 0
## id definicji -> {"button": Button, "costs": Array[[chip, material_id, amount]]}
var _craft_rows: Dictionary = {}
var _craftable_count: int = -1


func _ready() -> void:
	_upgrade_button.pressed.connect(_on_upgrade_pressed)
	EventBus.materials_changed.connect(func(_id: String, _amount: int) -> void: _on_state_changed())
	EventBus.schematic_unlocked.connect(func(_id: String) -> void: _on_state_changed())
	EventBus.feature_unlocked.connect(func(_id: String) -> void: _on_state_changed())
	EventBus.inventory_changed.connect(_on_state_changed)
	EventBus.item_changed.connect(func(_uid: int) -> void: _on_state_changed())
	EventBus.item_selected.connect(_on_item_selected)
	EventBus.item_crafted.connect(_on_item_crafted)
	EventBus.item_upgraded.connect(_on_item_upgraded)
	_on_state_changed()


func _on_state_changed() -> void:
	var craftable := CraftingSystem.craftable_items()
	if craftable.size() != _craftable_count:
		_rebuild_craft_list(craftable)
	_refresh_craft_rows()
	_refresh_upgrade()


# ---------- Crafting ----------

func _rebuild_craft_list(craftable: Array[ItemDefinition]) -> void:
	_craftable_count = craftable.size()
	_craft_rows.clear()
	for child in _craft_list.get_children():
		child.queue_free()
	_craft_hint.text = "" if not craftable.is_empty() \
		else tr("Defeat monsters to find schematics and materials.")

	for def in craftable:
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
			(cost[0] as Control).modulate = Color.WHITE if GameState.get_material(cost[1]) >= cost[2] else COLOR_NO_FUNDS


func _on_craft_pressed(definition_id: String) -> void:
	var result := CraftingSystem.craft(definition_id)
	if result == &"backpack_full":
		EventBus.inventory_notice.emit(result)


func _on_item_crafted(uid: int) -> void:
	_craft_result.text = tr("Crafted: %s") % ItemStats.display_name(GameState.get_item(uid))


# ---------- Ulepszanie ----------

func _on_item_selected(uid: int) -> void:
	_selected_uid = uid
	_result_label.text = ""
	_refresh_upgrade()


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
		_selected_label.text = tr("Select an item from your backpack to upgrade it.")
		_details.visible = false
		_upgrade_button.disabled = true
		_hint_label.text = ""
		return

	_selected_label.text = ItemStats.display_name(inst)
	_details.visible = true
	var level := inst.upgrade_level
	var at_max := level >= UpgradeSystem.max_level()
	_now_label.text = "\n".join(ItemStats.format_lines(ItemStats.stats_of(inst)))
	_next_label.text = tr("Maximum level") if at_max \
		else "\n".join(ItemStats.format_lines(ItemStats.stats_for(inst.get_definition(), level + 1, inst.affixes)))

	for child in _cost_chips.get_children():
		child.queue_free()
	if not at_max:
		var cost := UpgradeSystem.upgrade_cost(inst)
		for material_id in cost:
			var chip := _add_cost_chip(_cost_chips, str(material_id), int(cost[material_id]))
			chip.modulate = Color.WHITE if GameState.get_material(str(material_id)) >= int(cost[material_id]) else COLOR_NO_FUNDS

	if at_max:
		_chance_label.text = ""
	else:
		var text := tr("Success chance: %d%%") % roundi(UpgradeSystem.success_chance(level) * 100.0)
		var downgrade := UpgradeSystem.downgrade_chance(level)
		if downgrade > 0.0:
			text += "\n" + tr("If it fails: %d%% chance to drop one level.") % roundi(downgrade * 100.0)
		_chance_label.text = text

	var status := UpgradeSystem.check(_selected_uid)
	_upgrade_button.disabled = status != &"ok"
	_hint_label.text = _reason_text(status)


func _on_upgrade_pressed() -> void:
	UpgradeSystem.upgrade(_selected_uid)


func _on_item_upgraded(_uid: int, result: StringName, new_level: int) -> void:
	match result:
		&"success":
			_result_label.text = tr("Success! The item is now +%d.") % new_level
			_result_label.modulate = Color(0.5, 0.9, 0.5)
		&"downgraded":
			_result_label.text = tr("The upgrade failed and the item dropped to +%d.") % new_level
			_result_label.modulate = Color(0.95, 0.5, 0.45)
		_:
			_result_label.text = tr("The upgrade failed.")
			_result_label.modulate = Color(0.95, 0.75, 0.4)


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
		&"equipped": return tr("Take the item off to upgrade it.")
		&"max_level": return tr("Maximum level reached.")
	return ""
