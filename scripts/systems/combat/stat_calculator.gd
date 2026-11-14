class_name StatCalculator
extends RefCounted
## Jedno miejsce, w którym liczone są statystyki gracza.
## Baza gracza + założone przedmioty (z poziomami ulepszeń). Enchanty dojdą tutaj później.
## Miecz ZASTĘPUJE obrażenia i szybkość ataku bazy (bez miecza: "pięści" z konfiguracji),
## wszystko inne (pancerz, blok, max HP, regeneracja) się sumuje.


static func player_stats(cfg: CombatConfig) -> Dictionary:
	var stats := {
		"max_hp": cfg.player_base_hp,
		"damage_min": cfg.player_base_damage,
		"damage_max": cfg.player_base_damage,
		"attack_speed": cfg.player_base_attack_speed,
		"armor": 0.0,
		"block_chance": 0.0,
		"hp_regen": 0.0,
	}
	for uid in GameState.equipment.values():
		var inst := GameState.get_item(int(uid))
		if inst == null:
			continue
		var item_stats := ItemStats.stats_of(inst)
		for key in item_stats:
			if ItemTypes.WEAPON_STATS.has(key):
				stats[key] = item_stats[key]
			else:
				stats[key] = float(stats.get(key, 0.0)) + float(item_stats[key])
	return stats
