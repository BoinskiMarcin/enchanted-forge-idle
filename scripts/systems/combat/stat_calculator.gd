class_name StatCalculator
extends RefCounted
## Jedno miejsce, w którym liczone są statystyki gracza.
## Baza gracza + założone przedmioty (z ulepszeniami i affixami lokalnymi) + affixy globalne:
## (suma z przedmiotów + flat globalny) * (1 + suma % globalnych).
## Miecz ZASTĘPUJE obrażenia i szybkość ataku bazy (bez miecza: "pięści" z konfiguracji),
## wszystko inne (pancerz, blok, max HP, regeneracja) się sumuje.


static func player_stats(cfg: CombatConfig) -> Dictionary:
	var stats := {
		"max_hp": cfg.player_base_hp,
		"damage_min": cfg.player_base_damage,
		"damage_max": cfg.player_base_damage,
		"attack_speed": cfg.player_base_attack_speed,
		"armor": 0.0,
		"block_rating": 0.0,
		"hp_regen": 0.0,
		"crit_chance": 0.0, ## ułamek; bazę daje miecz (statystyka przedmiotu)
		"crit_multiplier": cfg.player_base_crit_multiplier,
		"dodge_rating": 0.0, ## rating; szansa zależy od strefy (DamageCalc)
		"life_leech": 0.0, ## ułamek zadanych obrażeń
		"boss_damage": 0.0, ## ułamek: dodatkowe obrażenia przeciw bossom
		"move_speed": 0.0, ## ułamek: skraca pauzę po zabiciu potwora
		"loot_bonus": 0.0, ## ułamek: więcej materiałów z potworów
	}
	var added := {}
	var increased := {}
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
		# Affixy globalne: najpierw suma wartości (flat), potem zwiększenia % (sumowane addytywnie).
		for entry in AffixSystem.entries(inst.affixes, AffixDefinition.Scope.GLOBAL):
			var affix: AffixDefinition = entry["def"]
			var bucket := added if affix.mode == AffixDefinition.Mode.ADDED else increased
			for key in AffixDefinition.stat_keys(affix.stat):
				bucket[key] = float(bucket.get(key, 0.0)) + float(entry["value"])
	# Stałe obrażenia z przedmiotów (np. pierścień) dochodzą do obrażeń już po wyborze miecza.
	var bonus_damage := float(stats.get("bonus_damage", 0.0))
	stats["damage_min"] = float(stats["damage_min"]) + bonus_damage
	stats["damage_max"] = float(stats["damage_max"]) + bonus_damage
	for key in added:
		stats[key] = float(stats.get(key, 0.0)) + float(added[key])
	for key in increased:
		stats[key] = float(stats.get(key, 0.0)) * (1.0 + float(increased[key]))
	# % życia z przedmiotów (amulet) mnoży całe życie po dodaniu flatów i affixów.
	stats["max_hp"] = float(stats["max_hp"]) * (1.0 + float(stats.get("max_hp_pct", 0.0)))
	stats.erase("bonus_damage")
	stats.erase("max_hp_pct")
	# Na samym końcu: trwałe bonusy Premium (zawsze realnie tyle %, ile pokazuje kafelek).
	PremiumSystem.apply_final(stats)
	return stats
