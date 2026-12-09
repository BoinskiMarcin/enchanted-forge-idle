class_name PremiumSystem
extends RefCounted
## Ulepszenia za złote monety. Stan (monety, poziomy) trzyma GameState; tu jest logika:
## zakup, bonusy statystyk (warstwa końcowa) i funkcje QoL.
## Definicje ulepszeń: data/premium/ (PremiumConfig + PremiumUpgrade).

const AUTO_BOSS := &"auto_boss"
const AUTO_RETRY := &"auto_retry"


static func all() -> Array:
	return GameConfig.premium.upgrades


static func get_upgrade(id: StringName) -> PremiumUpgrade:
	for entry in GameConfig.premium.upgrades:
		var def := entry as PremiumUpgrade
		if def != null and def.id == id:
			return def
	return null


static func level_of(def: PremiumUpgrade) -> int:
	return GameState.premium_level(def.id)


static func is_maxed(def: PremiumUpgrade) -> bool:
	return level_of(def) >= def.max_level()


## Cena następnego poziomu (-1 = poziom maksymalny).
static func next_cost(def: PremiumUpgrade) -> int:
	var level := level_of(def)
	return -1 if level >= def.max_level() else def.costs[level]


static func can_buy(def: PremiumUpgrade) -> bool:
	var cost := next_cost(def)
	return cost >= 0 and GameState.premium_coins >= cost


## Kupuje kolejny poziom. Zwraca false, gdy brak monet albo poziom jest maksymalny.
static func buy(id: StringName) -> bool:
	var def := get_upgrade(id)
	if def == null or not can_buy(def):
		return false
	GameState.premium_coins -= next_cost(def)
	GameState.premium_levels[str(id)] = level_of(def) + 1
	if def.kind == PremiumUpgrade.Kind.BACKPACK_COLUMNS:
		GameState.refit_backpack()
	EventBus.premium_changed.emit()
	return true


## Funkcja QoL kupiona (poziom > 0).
static func has(id: StringName) -> bool:
	return GameState.premium_level(id) > 0


## Łączny bonus (ułamek) do statystyki z kupionych poziomów, np. 0.06 = +6%.
static func stat_bonus(stat: StringName) -> float:
	var total := 0.0
	for entry in GameConfig.premium.upgrades:
		var def := entry as PremiumUpgrade
		if def != null and def.kind == PremiumUpgrade.Kind.STAT and def.stat == stat:
			total += float(level_of(def)) * def.per_level
	return total


## Warstwa KOŃCOWA statystyk gracza: wszystko, co policzył StatCalculator, mnożone przez
## (1 + bonus premium), więc +10% to zawsze realnie +10% całości.
static func apply_final(stats: Dictionary) -> void:
	for key in ["max_hp", "armor", "attack_speed", "hp_regen", "block_rating", "dodge_rating"]:
		if stats.has(key):
			stats[key] = float(stats[key]) * (1.0 + stat_bonus(StringName(key)))
	var damage := stat_bonus(&"damage")
	for key in ["damage_min", "damage_max"]:
		if stats.has(key):
			stats[key] = float(stats[key]) * (1.0 + damage)
	# loot_bonus to ułamek (0.2 = +20%): mnożymy mnożnik (1 + loot_bonus), nie sam ułamek.
	stats["loot_bonus"] = (1.0 + float(stats.get("loot_bonus", 0.0))) * (1.0 + stat_bonus(&"loot")) - 1.0


## Tekst efektu na kafelku, np. "+6% / +10%" albo "+8 / +20 slots".
static func effect_text(def: PremiumUpgrade) -> String:
	var level := level_of(def)
	match def.kind:
		PremiumUpgrade.Kind.STAT:
			return "+%s%% / +%s%%" % [_num(level * def.per_level * 100.0), _num(def.max_level() * def.per_level * 100.0)]
		PremiumUpgrade.Kind.BACKPACK_COLUMNS:
			var rows := GameConfig.items.backpack_rows
			return "+%d / +%d slots" % [int(round(level * def.per_level)) * rows, int(round(def.max_level() * def.per_level)) * rows]
	return ""


static func _num(value: float) -> String:
	return ("%.2f" % value).rstrip("0").rstrip(".")
