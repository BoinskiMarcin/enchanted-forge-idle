class_name UpgradeSystem
extends RefCounted
## Ulepszanie przedmiotów (+0 do +10): koszt rośnie wykładniczo, sukces nie jest pewny,
## a od +7 nieudana próba może obniżyć poziom. Działa tylko na zdjętych przedmiotach.
## Szansa sukcesu i downgrade'u idą przez get_*_chance(), więc przyszłe ulepszenia
## (premie do szansy za inne materiały) podepniemy w jednym miejscu.

const FEATURE_ID := "upgrading"

## Do testów: można ustawić seed.
static var rng := RandomNumberGenerator.new()


static func is_unlocked() -> bool:
	return GameState.has_feature(FEATURE_ID)


## Poziom potworów, za którego zabicie funkcja się odblokowuje (-1, jeśli nie skonfigurowano).
static func unlock_level() -> int:
	var unlocks := GameConfig.combat.feature_unlocks
	for level in unlocks:
		if (unlocks[level] as PackedStringArray).has(FEATURE_ID):
			return int(level)
	return -1


static func max_level() -> int:
	return GameConfig.items.max_upgrade_level


## Koszt ulepszenia z aktualnego poziomu: koszt craftingu * factor * multiplier^poziom.
static func upgrade_cost(inst: ItemInstance) -> Dictionary:
	return upgrade_cost_at(inst.get_definition(), inst.upgrade_level)


## Koszt ulepszenia przedmiotu danego typu z poziomu `level` na level + 1.
static func upgrade_cost_at(def: ItemDefinition, level: int) -> Dictionary:
	var cfg := GameConfig.items
	var result := {}
	var base_cost := CraftingSystem.craft_cost(def)
	for id in base_cost:
		var amount := float(base_cost[id]) * cfg.upgrade_cost_factor * pow(cfg.upgrade_cost_multiplier, level)
		result[id] = maxi(1, ceili(amount))
	return result


static func success_chance(level: int) -> float:
	var chances := GameConfig.items.upgrade_success_chances
	return chances[level] if level >= 0 and level < chances.size() else 0.0


## Szansa na obniżenie poziomu, o ile próba się nie uda.
static func downgrade_chance(level: int) -> float:
	var cfg := GameConfig.items
	return cfg.downgrade_chance if level >= cfg.downgrade_from_level else 0.0


## &"ok", &"unknown", &"locked", &"max_level" albo &"not_enough".
static func check(uid: int) -> StringName:
	var inst := GameState.get_item(uid)
	if inst == null:
		return &"unknown"
	if not is_unlocked():
		return &"locked"
	if inst.upgrade_level >= max_level():
		return &"max_level"
	if not GameState.can_afford(upgrade_cost(inst)):
		return &"not_enough"
	return &"ok"


## Zwraca {"result": &"success" | &"failed" | &"downgraded" | kod błędu z check(), "level": int}.
## Koszt jest pobierany zawsze, także przy porażce.
static func upgrade(uid: int) -> Dictionary:
	var status := check(uid)
	var inst := GameState.get_item(uid)
	if status != &"ok":
		return {"result": status, "level": inst.upgrade_level if inst != null else 0}
	GameState.spend(upgrade_cost(inst))
	var level := inst.upgrade_level
	var result := &"failed"
	if rng.randf() < success_chance(level):
		inst.upgrade_level += 1
		result = &"success"
	elif rng.randf() < downgrade_chance(level):
		inst.upgrade_level -= 1
		result = &"downgraded"
	EventBus.item_changed.emit(uid)
	EventBus.item_upgraded.emit(uid, result, inst.upgrade_level)
	return {"result": result, "level": inst.upgrade_level}
