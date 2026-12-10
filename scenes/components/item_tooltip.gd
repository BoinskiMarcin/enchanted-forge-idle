class_name ItemTooltip
extends PanelContainer
## Tooltip przedmiotu: nazwa, statystyki i (dla przedmiotów spoza ekwipunku)
## porównanie z założonym przedmiotem tego samego typu.

const COLOR_BETTER := "#7fd67f"
const COLOR_WORSE := "#e07070"


static func create(uid: int) -> Control:
	var inst := GameState.get_item(uid)
	if inst == null:
		return null
	var tooltip := ItemTooltip.new()
	tooltip._build(inst)
	return tooltip


func _build(inst: ItemInstance) -> void:
	add_theme_stylebox_override("panel", StyleBoxEmpty.new()) ## tło daje HoverTooltip
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	add_child(margin)

	var box := VBoxContainer.new()
	margin.add_child(box)

	var title := Label.new()
	title.text = ItemStats.display_name(inst)
	box.add_child(title)

	var stats := ItemStats.stats_of(inst)
	var compare := _compare_target(inst)
	var compare_stats := ItemStats.stats_of(compare) if compare != null else {}

	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.scroll_active = false
	text.custom_minimum_size = Vector2(230, 0)
	text.text = "\n".join(_lines(stats, compare_stats, compare != null))
	box.add_child(text)

	# Prefixy i suffixy, między nimi kreska (gdy są oba rodzaje).
	var groups := ItemStats.affix_groups(inst.affixes)
	for key in ["prefix", "suffix"]:
		var lines: PackedStringArray = groups[key]
		if lines.is_empty():
			continue
		if key == "suffix" and not (groups["prefix"] as PackedStringArray).is_empty():
			box.add_child(HSeparator.new())
		var affixes := Label.new()
		affixes.text = "\n".join(lines)
		affixes.modulate = UiTheme.palette.magic.lightened(0.35)
		box.add_child(affixes)

	if compare != null:
		var vs := Label.new()
		vs.text = tr("vs equipped: %s") % ItemStats.display_name(compare)
		vs.modulate = Color(1, 1, 1, 0.6)
		box.add_child(vs)


## Przedmiot założony w slocie pasującym do tego typu (dla pierścieni: pierwszy zajęty).
## Dla przedmiotu, który sam jest założony, porównania nie ma.
func _compare_target(inst: ItemInstance) -> ItemInstance:
	if InventorySystem.is_equipped(inst.uid):
		return null
	var def := inst.get_definition()
	for slot in ItemTypes.slots_for_type(def.type):
		if GameState.equipment.has(slot):
			return GameState.get_item(int(GameState.equipment[slot]))
	return null


func _lines(stats: Dictionary, other: Dictionary, with_diff: bool) -> PackedStringArray:
	var lines := ItemStats.format_lines(stats)
	if not with_diff:
		return lines
	var diffs := PackedStringArray()
	for key in ["damage_max", "attack_speed", "crit_chance", "armor", "block_rating", "dodge_rating", "max_hp", "max_hp_pct", "bonus_damage", "hp_regen"]:
		if not stats.has(key) and not other.has(key):
			continue
		var delta := float(stats.get(key, 0.0)) - float(other.get(key, 0.0))
		if absf(delta) < 0.005:
			continue
		var shown := delta * 100.0 if key in ["crit_chance", "max_hp_pct"] else delta
		var color := COLOR_BETTER if delta > 0.0 else COLOR_WORSE
		var label := tr("Max damage") if key == "damage_max" else _label_for(key)
		diffs.append("[color=%s]%s%s %s[/color]" % [color, "+" if delta > 0.0 else "", ItemStats._n(shown, 2), label])
	if not diffs.is_empty():
		lines.append("")
		lines.append_array(diffs)
	return lines


func _label_for(key: String) -> String:
	match key:
		"attack_speed": return tr("Attack speed")
		"armor": return tr("Armor")
		"block_rating": return tr("Block")
		"dodge_rating": return tr("Dodge")
		"crit_chance": return tr("Crit chance") + " (%)"
		"max_hp": return tr("Max HP")
		"max_hp_pct": return tr("Max HP") + " (%)"
		"bonus_damage": return tr("Damage")
		"hp_regen": return tr("HP regen")
	return key
