extends Control
## Zakładka Enchanting: zaznaczony (zdjęty) przedmiot dostaje affixy jednym przyciskiem.
## Bez własnej logiki – korzysta z EnchantingSystem i AffixSystem. Zaznaczenie pochodzi
## z paska ekwipunku (EventBus.item_selected), tak samo jak w Kuźni.

const CHIP_SCENE: PackedScene = preload("res://scenes/components/resource_chip.tscn")
const COLOR_NO_FUNDS := Color(1.0, 0.55, 0.55)

@onready var _selected_label: Label = %SelectedLabel
@onready var _slots_label: Label = %SlotsLabel
@onready var _current_label: Label = %CurrentLabel
@onready var _possible_title: Label = %PossibleTitle
@onready var _possible_label: Label = %PossibleLabel
@onready var _locked_label: Label = %LockedLabel
@onready var _body: Control = %Body
@onready var _description_label: Label = %DescriptionLabel
@onready var _cost_row: Control = %CostRow
@onready var _cost_chips: HBoxContainer = %CostChips
@onready var _footer: Control = %Footer
@onready var _result_label: Label = %ResultLabel
@onready var _hint_label: Label = %HintLabel
@onready var _button: Button = %EnchantButton

var _selected_uid: int = 0


func _ready() -> void:
	_button.pressed.connect(_on_button_pressed)
	EventBus.materials_changed.connect(func(_id: String, _amount: int) -> void: _refresh())
	EventBus.feature_unlocked.connect(func(_id: String) -> void: _refresh())
	EventBus.inventory_changed.connect(_refresh)
	EventBus.item_changed.connect(func(_uid: int) -> void: _refresh())
	EventBus.item_selected.connect(_on_item_selected)
	EventBus.item_enchanted.connect(_on_item_enchanted)
	_refresh()


func _on_item_selected(uid: int) -> void:
	_selected_uid = uid
	_result_label.text = ""
	_refresh()


func _refresh() -> void:
	var unlocked := EnchantingSystem.is_unlocked()
	_locked_label.visible = not unlocked
	_body.visible = unlocked
	_footer.visible = unlocked
	if not unlocked:
		_locked_label.text = tr("Enchanting unlocks after defeating a monster on level %d.") % EnchantingSystem.unlock_level()
		_show_no_item(tr("Select an item from your backpack to enchant it."))
		return

	var inst := GameState.get_item(_selected_uid) if _selected_uid != 0 else null
	if inst == null:
		_show_no_item(tr("Select an item from your backpack to enchant it."))
		_button.disabled = true
		_hint_label.text = ""
		_cost_row.visible = false
		_description_label.text = ""
		return

	var def := inst.get_definition()
	var limit := AffixSystem.limits(def)
	_selected_label.text = ItemStats.display_name(inst)
	_slots_label.text = tr("Prefixes: %d/%d · Suffixes: %d/%d · Max tier: %d") % [
		_count(inst, AffixDefinition.Kind.PREFIX), limit["prefixes"],
		_count(inst, AffixDefinition.Kind.SUFFIX), limit["suffixes"], limit["max_tier"]]
	_current_label.text = "\n".join(_affix_lines(inst.affixes)) if not inst.affixes.is_empty() else tr("No affixes yet.")
	_possible_title.visible = true
	_possible_label.text = _possible_text(def, limit)

	var full := EnchantingSystem.is_full(inst)
	_button.text = tr("Reroll affixes") if full else tr("Enchant")
	_description_label.text = tr("Rerolls all affixes at once. The old ones are lost.") if full \
		else tr("Adds random affixes up to the item's limit.")
	_cost_row.visible = true
	_rebuild_cost(inst)
	var status := EnchantingSystem.check(_selected_uid)
	_button.disabled = status != &"ok"
	_hint_label.text = _reason_text(status)


func _show_no_item(message: String) -> void:
	_selected_label.text = message
	_slots_label.text = ""
	_current_label.text = ""
	_possible_title.visible = false
	_possible_label.text = ""


func _rebuild_cost(inst: ItemInstance) -> void:
	for child in _cost_chips.get_children():
		child.queue_free()
	var cost := EnchantingSystem.cost(inst)
	for material_id in cost:
		var def := GameConfig.combat.get_material(str(material_id))
		var chip := CHIP_SCENE.instantiate() as Control
		_cost_chips.add_child(chip)
		chip.call("setup",
			def.get_icon() if def else null,
			def.placeholder_color if def else Color.GRAY,
			tr(def.display_name) if def else str(material_id),
			NumberFormat.short(float(cost[material_id])))
		chip.modulate = Color.WHITE if GameState.get_material(str(material_id)) >= int(cost[material_id]) else COLOR_NO_FUNDS


func _on_button_pressed() -> void:
	EnchantingSystem.enchant(_selected_uid)


func _on_item_enchanted(uid: int, rerolled: bool) -> void:
	var inst := GameState.get_item(uid)
	if inst == null or uid != _selected_uid:
		return
	var head := tr("Rerolled:") if rerolled else tr("Enchanted:")
	_result_label.text = head + "\n" + "\n".join(_affix_lines(inst.affixes))


# ---------- Pomocnicze ----------

func _count(inst: ItemInstance, kind: int) -> int:
	var count := 0
	for data in inst.affixes:
		var affix := GameConfig.items.get_affix(str(data["id"]))
		if affix != null and affix.kind == kind:
			count += 1
	return count


func _affix_lines(affixes: Array) -> PackedStringArray:
	var lines := PackedStringArray()
	for data in affixes:
		var affix := GameConfig.items.get_affix(str(data["id"]))
		if affix != null:
			lines.append("%s  (T%d)" % [affix.text(float(data["value"])), int(data["tier"])])
	return lines


## Lista affixów, które mogą wypaść na tym przedmiocie, z widełkami tierów.
func _possible_text(def: ItemDefinition, limit: Dictionary) -> String:
	var blocks := PackedStringArray()
	for kind in [AffixDefinition.Kind.PREFIX, AffixDefinition.Kind.SUFFIX]:
		var lines := PackedStringArray()
		for affix in AffixSystem.candidates(def, kind, int(limit["max_tier"]), []):
			lines.append("%s   %s" % [affix.template_text(), " · ".join(affix.range_text(int(limit["max_tier"])))])
		if not lines.is_empty():
			var title := tr("Prefixes") if kind == AffixDefinition.Kind.PREFIX else tr("Suffixes")
			blocks.append(title + ":\n" + "\n".join(lines))
	return "\n\n".join(blocks)


func _reason_text(status: StringName) -> String:
	match status:
		&"not_enough": return tr("Not enough materials.")
		&"equipped": return tr("Take the item off to enchant it.")
		&"no_affixes": return tr("This item cannot have affixes.")
	return ""
