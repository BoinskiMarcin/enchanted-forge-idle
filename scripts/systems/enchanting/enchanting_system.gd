class_name EnchantingSystem
extends RefCounted
## Enchanting: jeden przycisk. Dopóki przedmiot nie ma kompletu affixów (limit materiału),
## każde użycie dodaje jeden losowy affix; z kompletem przelosowuje wszystkie naraz.
## Kosztuje materiał z ItemConfig.enchant_material_id.
## Działa też na przedmiotach założonych (statystyki odświeżają się na żywo).

const FEATURE_ID := "enchanting"
const OPTIONS_FEATURE_ID := "enchant_options"


static func is_unlocked() -> bool:
	return GameState.has_feature(FEATURE_ID)


## Poziom potworów, za którego zabicie funkcja się odblokowuje (-1, jeśli nie skonfigurowano).
static func unlock_level() -> int:
	var unlocks := GameConfig.combat.feature_unlocks
	for level in unlocks:
		if (unlocks[level] as PackedStringArray).has(FEATURE_ID):
			return int(level)
	return -1


static func options_unlocked() -> bool:
	return GameState.has_feature(OPTIONS_FEATURE_ID)


static func options_unlock_level() -> int:
	var unlocks := GameConfig.combat.feature_unlocks
	for level in unlocks:
		if (unlocks[level] as PackedStringArray).has(OPTIONS_FEATURE_ID):
			return int(level)
	return -1


# ---------- Opcje przelosowania (tylko przy losowaniu kompletu, nie przy dodawaniu) ----------

## Rodzaj z trybu "tylko prefixy/suffixy" (-1 = dowolny).
static func chosen_kind() -> int:
	match GameState.opt_enchant_mode:
		1: return AffixDefinition.Kind.PREFIX
		2: return AffixDefinition.Kind.SUFFIX
	return -1


## Czy wybrany tryb prefix/suffix działa na tym przedmiocie (jest reroll i slot tego rodzaju).
static func side_mode_usable(inst: ItemInstance, mode: int) -> bool:
	if inst == null or can_add(inst) or max_affixes(inst.get_definition()) <= 0:
		return false
	var limit := AffixSystem.limits(inst.get_definition())
	return int(limit["prefixes"] if mode == 1 else limit["suffixes"]) > 0


static func skip_tier_usable(inst: ItemInstance) -> bool:
	if inst == null or can_add(inst) or max_affixes(inst.get_definition()) <= 0:
		return false
	return int(AffixSystem.limits(inst.get_definition())["max_tier"]) > GameConfig.items.enchant_skip_tier_min - 1


## Rodzaj faktycznie losowany teraz (-1 = wszystkie): tryb musi być wybrany i działać.
static func active_kind(inst: ItemInstance) -> int:
	if not options_unlocked() or GameState.opt_enchant_mode == 0 or not side_mode_usable(inst, GameState.opt_enchant_mode):
		return -1
	return chosen_kind()


## Najniższy tier faktycznie losowany teraz (1 = bez ograniczenia).
static func active_min_tier(inst: ItemInstance) -> int:
	if options_unlocked() and GameState.opt_enchant_skip_tier and skip_tier_usable(inst):
		return GameConfig.items.enchant_skip_tier_min
	return 1


## Mnożnik kosztu aktywnych opcji (mnożą się).
static func cost_multiplier(inst: ItemInstance) -> float:
	var result := 1.0
	if active_kind(inst) >= 0:
		result *= GameConfig.items.enchant_side_cost_mult
	if active_min_tier(inst) > 1:
		result *= GameConfig.items.enchant_skip_tier_cost_mult
	return result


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
	if can_add(inst):
		return {cfg.enchant_material_id: cfg.enchant_add_cost}
	var amount := float(cfg.enchant_add_cost * maxi(1, inst.affixes.size())) * cost_multiplier(inst)
	return {cfg.enchant_material_id: maxi(1, ceili(snappedf(amount, 0.0001)))}


## &"ok", &"unknown", &"locked", &"no_affixes" albo &"not_enough".
static func check(uid: int) -> StringName:
	var inst := GameState.get_item(uid)
	if inst == null:
		return &"unknown"
	if not is_unlocked():
		return &"locked"
	if max_affixes(inst.get_definition()) <= 0:
		return &"no_affixes"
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
	var kind := active_kind(inst)
	var min_tier := active_min_tier(inst)
	GameState.spend(price)
	var added := {}
	if adding:
		added = AffixSystem.add_one(uid)
	else:
		AffixSystem.reroll(uid, kind, min_tier)
	EventBus.item_enchanted.emit(uid, not adding)
	return {"result": &"added" if adding else &"rerolled", "affixes": inst.affixes, "new": added}
