class_name EnchantingSystem
extends RefCounted
## Enchanting: jeden przycisk. Przedmiot bez kompletu affixów dostaje je wszystkie naraz
## (do limitu materiału), przedmiot z kompletem ma je przelosowane od nowa. Kosztuje
## materiał z ItemConfig.enchant_material_id (inne ceny dodawania i przelosowania).
## Działa tylko na zdjętych przedmiotach, jak ulepszanie.

const FEATURE_ID := "enchanting"


static func is_unlocked() -> bool:
	return GameState.has_feature(FEATURE_ID)


## Poziom potworów, za którego zabicie funkcja się odblokowuje (-1, jeśli nie skonfigurowano).
static func unlock_level() -> int:
	var unlocks := GameConfig.combat.feature_unlocks
	for level in unlocks:
		if (unlocks[level] as PackedStringArray).has(FEATURE_ID):
			return int(level)
	return -1


## Ile affixów maksymalnie może mieć przedmiot (limity materiału).
static func max_affixes(def: ItemDefinition) -> int:
	var limit := AffixSystem.limits(def)
	return int(limit["prefixes"]) + int(limit["suffixes"])


static func is_full(inst: ItemInstance) -> bool:
	return inst.affixes.size() >= max_affixes(inst.get_definition())


## Koszt następnej próby: dodanie (brak kompletu) albo przelosowanie (komplet).
static func cost(inst: ItemInstance) -> Dictionary:
	var cfg := GameConfig.items
	var amount := cfg.enchant_reroll_cost if is_full(inst) else cfg.enchant_add_cost
	return {cfg.enchant_material_id: amount}


## &"ok", &"unknown", &"locked", &"no_affixes", &"equipped" albo &"not_enough".
static func check(uid: int) -> StringName:
	var inst := GameState.get_item(uid)
	if inst == null:
		return &"unknown"
	if not is_unlocked():
		return &"locked"
	if max_affixes(inst.get_definition()) <= 0:
		return &"no_affixes"
	if InventorySystem.is_equipped(uid):
		return &"equipped"
	if not GameState.can_afford(cost(inst)):
		return &"not_enough"
	return &"ok"


## Zwraca {"result": &"added" | &"rerolled" | kod błędu z check(), "affixes": Array}.
static func enchant(uid: int) -> Dictionary:
	var status := check(uid)
	var inst := GameState.get_item(uid)
	if status != &"ok":
		return {"result": status, "affixes": inst.affixes if inst != null else []}
	var rerolled := is_full(inst)
	GameState.spend(cost(inst))
	AffixSystem.reroll(uid)
	EventBus.item_enchanted.emit(uid, rerolled)
	return {"result": &"rerolled" if rerolled else &"added", "affixes": inst.affixes}
