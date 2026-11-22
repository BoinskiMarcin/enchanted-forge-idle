class_name LevelScaling
extends RefCounted
## Czyste funkcje: wszystko o poziomach wynika z jego numeru i konfiguracji.
## Nic tu nie jest przechowywane, więc nic nie trzeba zapisywać.


static func is_boss_level(level: int, cfg: CombatConfig) -> bool:
	return level % cfg.levels_per_zone == 0


## Indeks strefy od 0 (poziomy 1-10 = strefa 0, 11-20 = strefa 1 ...).
static func zone_index(level: int, cfg: CombatConfig) -> int:
	@warning_ignore("integer_division")
	return (level - 1) / cfg.levels_per_zone


## Pozycja w strefie od 1 do levels_per_zone.
static func position_in_zone(level: int, cfg: CombatConfig) -> int:
	return (level - 1) % cfg.levels_per_zone + 1


## Najbliższy poziom bossa, nie niższy niż `level`.
static func next_boss_level(level: int, cfg: CombatConfig) -> int:
	return (zone_index(level, cfg) + 1) * cfg.levels_per_zone


static func scaled(base: float, multiplier: float, level: int) -> float:
	return base * pow(multiplier, level - 1)


## Statystyki potwora zależą tylko od poziomu i konfiguracji (nie od tego, który to potwór).
static func monster_stats(level: int, cfg: CombatConfig, is_boss: bool) -> Dictionary:
	var hp := scaled(cfg.monster_base_hp, cfg.hp_multiplier, level)
	var damage := scaled(cfg.monster_base_damage, cfg.damage_multiplier, level)
	if is_boss:
		hp *= cfg.boss_hp_factor
		damage *= cfg.boss_damage_factor
	return {
		"max_hp": hp,
		"damage_min": damage,
		"damage_max": damage,
		"attack_speed": cfg.monster_base_attack_speed,
	}


## id materiału -> ilość (int, minimum 1 za każdy materiał strefy).
static func loot_for(zone: ZoneDefinition, level: int, cfg: CombatConfig, is_boss: bool) -> Dictionary:
	var result := {}
	if zone == null:
		return result
	var factor := cfg.boss_loot_factor if is_boss else 1.0
	for id in zone.base_loot:
		var amount := scaled(float(zone.base_loot[id]), cfg.loot_multiplier, level) * factor
		result[str(id)] = maxi(1, roundi(amount))
	# Materiały wypadające od zadanego poziomu niezależnie od strefy (np. do enchantingu).
	for entry in cfg.materials:
		var material := entry as MaterialDefinition
		if material == null or material.bonus_drop_from_level <= 0 or level < material.bonus_drop_from_level:
			continue
		var amount := scaled(material.bonus_drop_amount, cfg.loot_multiplier, level - material.bonus_drop_from_level + 1) * factor
		result[material.id] = result.get(material.id, 0) + maxi(1, roundi(amount))
	return result
