class_name ItemStats
extends RefCounted
## Statystyki i nazwy przedmiotów. Wszystko jest liczone z definicji i poziomu ulepszenia,
## więc nic pochodnego nie trzeba zapisywać.


## Statystyki przedmiotu: (baza + flat z affixów lokalnych) * (1 + suma % lokalnych) * (1 + bonus ulepszenia * poziom).
## Ulepszenie skaluje wszystko (łącznie z affixami lokalnymi), poza statystykami z unscaled_stats.
static func stats_for(def: ItemDefinition, level: int, affixes: Array = []) -> Dictionary:
	var factor := 1.0 + GameConfig.items.upgrade_bonus_per_level * level
	var added := {}
	var increased := {}
	for entry in AffixSystem.entries(affixes, AffixDefinition.Scope.LOCAL):
		var affix: AffixDefinition = entry["def"]
		var bucket := added if affix.mode == AffixDefinition.Mode.ADDED else increased
		for key in AffixDefinition.stat_keys(affix.stat):
			bucket[key] = float(bucket.get(key, 0.0)) + float(entry["value"])
	var keys: Array = def.stats.keys()
	for key in added:
		if not keys.has(key):
			keys.append(key)
	var result := {}
	for key in keys:
		var value := (float(def.stats.get(key, 0.0)) + float(added.get(key, 0.0))) * (1.0 + float(increased.get(key, 0.0)))
		if not def.unscaled_stats.has(str(key)):
			value *= factor
		result[key] = value
	return result


static func stats_of(inst: ItemInstance) -> Dictionary:
	var def := inst.get_definition()
	if def == null:
		return {}
	return stats_for(def, inst.upgrade_level, inst.affixes)


## Jedna linia affixu: "(T3) +12% damage".
static func affix_line(data: Dictionary) -> String:
	var affix := GameConfig.items.get_affix(str(data["id"]))
	if affix == null:
		return ""
	return "(T%d) %s" % [int(data["tier"]), affix.text(float(data["value"]))]


## Linie affixów podzielone na prefixy i suffixy: {"prefix": PackedStringArray, "suffix": PackedStringArray}.
static func affix_groups(affixes: Array) -> Dictionary:
	var groups := {"prefix": PackedStringArray(), "suffix": PackedStringArray()}
	for data in affixes:
		var line := affix_line(data)
		if line == "":
			continue
		var key := "prefix" if AffixSystem.kind_of(data) == AffixDefinition.Kind.PREFIX else "suffix"
		groups[key].append(line)
	return groups


## Linie tekstowe affixów przedmiotu (prefixy, potem suffixy).
static func affix_lines(inst: ItemInstance) -> PackedStringArray:
	var groups := affix_groups(inst.affixes)
	var lines := PackedStringArray()
	lines.append_array(groups["prefix"])
	lines.append_array(groups["suffix"])
	return lines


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
	if stats.has("crit_chance"):
		lines.append("%s: %s%%" % [tr_key("Crit chance"), _n(float(stats["crit_chance"]) * 100.0)])
	if stats.has("armor"):
		lines.append("%s: %s" % [tr_key("Armor"), _n(stats["armor"])])
	if stats.has("block_rating"):
		lines.append("%s: %s" % [tr_key("Block"), _n(stats["block_rating"])])
	if stats.has("dodge_rating"):
		lines.append("%s: %s" % [tr_key("Dodge"), _n(stats["dodge_rating"])])
	if stats.has("max_hp"):
		lines.append("%s: +%s" % [tr_key("Max HP"), _n(stats["max_hp"])])
	if stats.has("max_hp_pct"):
		lines.append("%s: +%s%%" % [tr_key("Max HP"), _n(float(stats["max_hp_pct"]) * 100.0)])
	if stats.has("bonus_damage"):
		lines.append("%s: +%s" % [tr_key("Damage"), _n(stats["bonus_damage"])])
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
