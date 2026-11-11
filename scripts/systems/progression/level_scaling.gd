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


static func monster_stats(def: MonsterDefinition, level: int, cfg: CombatConfig, is_boss: bool) -> Dictionary:
	var hp := scaled(def.base_hp, cfg.hp_multiplier, level)
	var damage := scaled(def.base_damage, cfg.damage_multiplier, level)
	if is_boss:
		hp *= cfg.boss_hp_factor
		damage *= cfg.boss_damage_factor
	return {
		"max_hp": hp,
		"damage": damage,
		"attack_speed": def.base_attack_speed,
	}


## id materiału -> ilość (int, minimum 1 za każdy materiał z definicji).
static func loot_for(def: MonsterDefinition, level: int, cfg: CombatConfig, is_boss: bool) -> Dictionary:
	var result := {}
	var factor := cfg.boss_loot_factor if is_boss else 1.0
	for id in def.base_loot:
		var amount := scaled(float(def.base_loot[id]), cfg.loot_multiplier, level) * factor
		result[str(id)] = maxi(1, roundi(amount))
	return result
