class_name ItemStats
extends RefCounted
## Statystyki i nazwy przedmiotów. Wszystko jest liczone z definicji i poziomu ulepszenia,
## więc nic pochodnego nie trzeba zapisywać.


## Statystyki definicji na danym poziomie ulepszenia:
## baza * (1 + bonus_na_poziom * poziom), poza statystykami z unscaled_stats.
static func stats_for(def: ItemDefinition, level: int) -> Dictionary:
	var factor := 1.0 + GameConfig.items.upgrade_bonus_per_level * level
	var result := {}
	for key in def.stats:
		var base := float(def.stats[key])
		result[key] = base if def.unscaled_stats.has(str(key)) else base * factor
	return result


static func stats_of(inst: ItemInstance) -> Dictionary:
	var def := inst.get_definition()
	if def == null:
		return {}
	return stats_for(def, inst.upgrade_level)


## "Copper Sword" na +0, "Copper Sword +7" od +1.
static func display_name(inst: ItemInstance) -> String:
	var def := inst.get_definition()
	if def == null:
		return inst.definition_id
	var text := TranslationServer.translate(def.display_name)
	return text if inst.upgrade_level <= 0 else "%s +%d" % [text, inst.upgrade_level]


## Czytelne linie do tooltipów i panelu ulepszania.
static func format_lines(stats: Dictionary) -> PackedStringArray:
	var lines := PackedStringArray()
	if stats.has("damage_min") and stats.has("damage_max"):
		lines.append("%s: %s–%s" % [tr_key("Damage"), _n(stats["damage_min"]), _n(stats["damage_max"])])
	if stats.has("attack_speed"):
		lines.append("%s: %s/s" % [tr_key("Attack speed"), _n(stats["attack_speed"], 2)])
	if stats.has("armor"):
		lines.append("%s: %s" % [tr_key("Armor"), _n(stats["armor"])])
	if stats.has("block_chance"):
		lines.append("%s: %s%%" % [tr_key("Block chance"), _n(float(stats["block_chance"]) * 100.0)])
	if stats.has("max_hp"):
		lines.append("%s: +%s" % [tr_key("Max HP"), _n(stats["max_hp"])])
	if stats.has("hp_regen"):
		lines.append("%s: %s/s" % [tr_key("HP regen"), _n(stats["hp_regen"])])
	return lines


static func tr_key(text: String) -> String:
	return TranslationServer.translate(text)


## Liczba bez zbędnych miejsc po przecinku (7 zamiast 7.0, 7.7 zamiast 7.70).
static func _n(value: float, decimals: int = 1) -> String:
	var text := ("%." + str(decimals) + "f") % value
	if text.contains("."):
		text = text.rstrip("0").rstrip(".")
	return text
