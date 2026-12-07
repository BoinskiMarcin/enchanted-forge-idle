extends Control
## Zakładka Enchanting: zaznaczony (zdjęty) przedmiot dostaje affixy jednym przyciskiem.
## Bez własnej logiki – korzysta z EnchantingSystem i AffixSystem. Zaznaczenie pochodzi
## z paska ekwipunku (EventBus.item_selected), tak samo jak w Kuźni.

const CHIP_SCENE: PackedScene = preload("res://scenes/components/resource_chip.tscn")

@onready var _selected_label: Label = %SelectedLabel
@onready var _slots_label: Label = %SlotsLabel
@onready var _current_separator: Control = %CurrentSeparator
@onready var _current_suffix_label: Label = %CurrentSuffixLabel
var _ids_before: Array[String] = []
@onready var _current_label: Label = %CurrentLabel
@onready var _possible_title: Label = %PossibleTitle
@onready var _possible_list: VBoxContainer = %PossibleList
@onready var _locked_label: Label = %LockedLabel
@onready var _body: Control = %Body
@onready var _description_label: Label = %DescriptionLabel
@onready var _cost_row: Control = %CostRow
@onready var _cost_chips: HBoxContainer = %CostChips
@onready var _footer: Control = %Footer
@onready var _result_label: Label = %ResultLabel
@onready var _hint_label: Label = %HintLabel
@onready var _button: Button = %EnchantButton
@onready var _options_box: Control = %OptionsBox
@onready var _skip_tier_button: Button = %SkipTierButton
@onready var _options_hint: Label = %OptionsHint
var _mode_seg: SegmentedControl

var _selected_uid: int = GameState.selected_item_uid


func _ready() -> void:
	_button.pressed.connect(_on_button_pressed)
	# Tryb losowania: Any / Prefix only / Suffix only (segment tuż pod tytułem opcji).
	_mode_seg = SegmentedControl.new().setup([tr("Any"), tr("Prefix only"), tr("Suffix only")])
	_mode_seg.selected.connect(func(index: int) -> void: GameState.set_option(&"enchant_mode", index))
	_options_box.add_child(_mode_seg)
	_options_box.move_child(_mode_seg, 0)
	_skip_tier_button.toggled.connect(func(on: bool) -> void: GameState.set_option(&"enchant_skip_tier", on))
	EventBus.craft_options_changed.connect(_refresh)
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
	_options_box.visible = false
	if not unlocked:
		_locked_label.text = tr("Enchanting unlocks after defeating a monster on level %d.") % EnchantingSystem.unlock_level()
		_show_no_item(tr("Select an item to enchant it."))
		return

	var inst := GameState.get_item(_selected_uid) if _selected_uid != 0 else null
	if inst == null:
		_show_no_item(tr("Select an item to enchant it."))
		_button.disabled = true
		_hint_label.text = ""
		_cost_row.visible = false
		_description_label.text = ""
		return

	var def := inst.get_definition()
	var limit := AffixSystem.limits(def)
	_selected_label.text = ItemStats.display_name(inst)
	_slots_label.text = tr("Prefixes: %d/%d · Suffixes: %d/%d · Max tier: %d") % [
		AffixSystem.count_of(inst, AffixDefinition.Kind.PREFIX), limit["prefixes"],
		AffixSystem.count_of(inst, AffixDefinition.Kind.SUFFIX), limit["suffixes"], limit["max_tier"]]
	_show_current_affixes(inst)
	_possible_title.visible = true
	_build_possible(def, limit)

	var adding := EnchantingSystem.can_add(inst)
	_button.text = tr("Enchant") if adding else tr("Reroll affixes")
	_description_label.text = tr("Adds one random affix, up to the item's limit.") if adding \
		else tr("Rerolls all affixes at once. The old ones are lost. Costs the base price for every affix.")
	_refresh_options(inst)
	_cost_row.visible = true
	_rebuild_cost(inst)
	var status := EnchantingSystem.check(_selected_uid)
	_button.disabled = status != &"ok"
	_hint_label.text = _reason_text(status)


## Opcje przelosowania: widoczne po odblokowaniu, działają tylko przy losowaniu kompletu.
## Wybór zostaje, gdy opcja nie działa – wtedy jest wygaszona, a podpowiedź mówi dlaczego.
func _refresh_options(inst: ItemInstance) -> void:
	_options_box.visible = EnchantingSystem.options_unlocked()
	if not _options_box.visible:
		return
	var cfg := GameConfig.items
	_mode_seg.select(GameState.opt_enchant_mode)
	_mode_seg.set_dimmed(1, not EnchantingSystem.side_mode_usable(inst, 1))
	_mode_seg.set_dimmed(2, not EnchantingSystem.side_mode_usable(inst, 2))
	_skip_tier_button.text = tr("Skip lowest tier  ·  ×%s cost") % _num(cfg.enchant_skip_tier_cost_mult)
	_skip_tier_button.set_pressed_no_signal(GameState.opt_enchant_skip_tier)
	var skip_usable := EnchantingSystem.skip_tier_usable(inst)
	_skip_tier_button.modulate = Color.WHITE if skip_usable else Color(1, 1, 1, 0.5)

	# Podpowiedź tylko wtedy, gdy opcje chwilowo nie działają (dodawanie affixów).
	var adding := EnchantingSystem.can_add(inst)
	_options_hint.visible = adding
	_options_hint.text = tr("Only when rerolling a full item.")
	_mode_seg.tooltip_text = tr("Prefix only / Suffix only costs ×%s.") % _num(cfg.enchant_side_cost_mult)
	_skip_tier_button.tooltip_text = tr("Excludes the lowest tier (T1) from the roll.")


## 1.5 -> "1.5", 2.25 -> "2.25", 2.0 -> "2".
func _num(value: float) -> String:
	return ("%.2f" % value).rstrip("0").rstrip(".")


## Aktualne affixy: prefixy, kreska i suffixy (kreska tylko gdy są oba rodzaje).
func _show_current_affixes(inst: ItemInstance) -> void:
	var groups := ItemStats.affix_groups(inst.affixes)
	var prefixes: PackedStringArray = groups["prefix"]
	var suffixes: PackedStringArray = groups["suffix"]
	if prefixes.is_empty() and suffixes.is_empty():
		_current_label.text = tr("No affixes yet.")
		_current_separator.visible = false
		_current_suffix_label.visible = false
		return
	# Gdy są tylko suffixy, pierwszy label pokazuje je (bez pustego miejsca u góry).
	_current_label.visible = true
	_current_label.text = "\n".join(prefixes if not prefixes.is_empty() else suffixes)
	var both := not prefixes.is_empty() and not suffixes.is_empty()
	_current_separator.visible = both
	_current_suffix_label.visible = both
	_current_suffix_label.text = "\n".join(suffixes) if both else ""


func _show_no_item(message: String) -> void:
	_current_separator.visible = false
	_current_suffix_label.visible = false
	_selected_label.text = message
	_slots_label.text = ""
	_current_label.text = ""
	_possible_title.visible = false
	_clear_possible()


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
		chip.modulate = Color.WHITE if GameState.get_material(str(material_id)) >= int(cost[material_id]) else UiTheme.palette.negative.lightened(0.2)
	var multiplier := EnchantingSystem.cost_multiplier(inst)
	if not is_equal_approx(multiplier, 1.0):
		var mult_label := Label.new()
		mult_label.theme_type_variation = &"DimLabel"
		mult_label.text = "×" + _num(multiplier)
		_cost_chips.add_child(mult_label)


func _on_button_pressed() -> void:
	_ids_before.clear()
	var inst := GameState.get_item(_selected_uid)
	if inst != null:
		for data in inst.affixes:
			_ids_before.append(str(data["id"]))
	EnchantingSystem.enchant(_selected_uid)


## Dodanie pokazuje nowy affix, reroll – całą nową listę.
func _on_item_enchanted(uid: int, rerolled: bool) -> void:
	var inst := GameState.get_item(uid)
	if inst == null or uid != _selected_uid:
		return
	if rerolled:
		var groups := ItemStats.affix_groups(inst.affixes)
		var parts := PackedStringArray()
		parts.append_array(groups["prefix"])
		if not (groups["prefix"] as PackedStringArray).is_empty() and not (groups["suffix"] as PackedStringArray).is_empty():
			parts.append("────────")
		parts.append_array(groups["suffix"])
		_result_label.text = tr("Rerolled:") + "\n" + "\n".join(parts)
	else:
		# Nowy affix to ten, którego id nie było przed dodaniem (po sortowaniu nie musi być ostatni).
		var added: Array = []
		for data in inst.affixes:
			if not _ids_before.has(str(data["id"])):
				added.append(data)
		_result_label.text = tr("Added:") + "\n" + "\n".join(_affix_lines(added))


# ---------- Pomocnicze ----------

func _affix_lines(affixes: Array) -> PackedStringArray:
	var lines := PackedStringArray()
	for data in affixes:
		var affix := GameConfig.items.get_affix(str(data["id"]))
		if affix != null:
			lines.append("(T%d) %s" % [int(data["tier"]), affix.text(float(data["value"]))])
	return lines


func _clear_possible() -> void:
	for child in _possible_list.get_children():
		child.queue_free()


## Lista affixów, które mogą wypaść na tym przedmiocie. Widełki tierów (od najlepszego)
## pokazuje dymek po najechaniu na affix, żeby lista nie była szeroka.
func _build_possible(def: ItemDefinition, limit: Dictionary) -> void:
	_clear_possible()
	for kind in [AffixDefinition.Kind.PREFIX, AffixDefinition.Kind.SUFFIX]:
		var options := AffixSystem.candidates(def, kind, int(limit["max_tier"]), [])
		if options.is_empty():
			continue
		var heading := Label.new()
		heading.text = tr("Prefixes") if kind == AffixDefinition.Kind.PREFIX else tr("Suffixes")
		heading.modulate = Color(1, 1, 1, 0.6)
		_possible_list.add_child(heading)
		for affix in options:
			var row := Label.new()
			row.text = affix.template_text()
			row.mouse_filter = Control.MOUSE_FILTER_STOP
			HoverTooltip.attach_text(row, "\n".join(affix.range_text(int(limit["max_tier"]))))
			_possible_list.add_child(row)


func _reason_text(status: StringName) -> String:
	match status:
		&"not_enough": return tr("Not enough materials.")
		&"no_affixes": return tr("This item cannot have affixes.")
	return ""
