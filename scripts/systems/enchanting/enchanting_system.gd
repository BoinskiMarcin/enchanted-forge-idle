class_name EnchantingSystem
extends RefCounted
## Enchanting: jeden przycisk. Dopóki przedmiot nie ma kompletu affixów (limit materiału),
## każde użycie dodaje jeden losowy affix; z kompletem przelosowuje wszystkie naraz.
## Kosztuje materiał z ItemConfig.enchant_material_id.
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


## Czy da się jeszcze dodać affix (wolny slot i dostępny affix). Jeśli nie, kolejna próba to reroll.
static func can_add(inst: ItemInstance) -> bool:
	return not AffixSystem.addable(inst).is_empty()


## Koszt następnej próby: dodanie jednego affixa (koszt bazowy) albo przelosowanie kompletu
## (koszt bazowy * liczba affixów).
static func cost(inst: ItemInstance) -> Dictionary:
	var cfg := GameConfig.items
	var amount := cfg.enchant_add_cost if can_add(inst) else cfg.enchant_add_cost * maxi(1, inst.affixes.size())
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


## Zwraca {"result": &"added" | &"rerolled" | kod błędu z check(), "affixes": Array, "new": Dictionary}.
## "new" to dodany affix (przy reroll pusty).
static func enchant(uid: int) -> Dictionary:
	var status := check(uid)
	var inst := GameState.get_item(uid)
	if status != &"ok":
		return {"result": status, "affixes": inst.affixes if inst != null else [], "new": {}}
	var adding := can_add(inst)
	var price := cost(inst)
	GameState.spend(price)
	var added := {}
	if adding:
		added = AffixSystem.add_one(uid)
	else:
		AffixSystem.reroll(uid)
	EventBus.item_enchanted.emit(uid, not adding)
	return {"result": &"added" if adding else &"rerolled", "affixes": inst.affixes, "new": added}
