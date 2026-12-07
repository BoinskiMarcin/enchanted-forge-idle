class_name AffixSystem
extends RefCounted
## Losowanie affixów i dostęp do nich. Enchanting losuje wszystkie affixy naraz:
## każdy slot prefixów i suffixów dozwolony przez materiał przedmiotu (limit z MaterialDefinition).
## Samo losowanie nie kosztuje – koszty i interfejs dojdą z zakładką Enchanting.

static var rng := RandomNumberGenerator.new()


## Limity z materiału przedmiotu: {"prefixes", "suffixes", "max_tier"}.
static func limits(def: ItemDefinition) -> Dictionary:
	var material := GameConfig.combat.get_material(def.material_id)
	if material == null:
		return {"prefixes": 0, "suffixes": 0, "max_tier": 0}
	return {"prefixes": material.max_prefixes, "suffixes": material.max_suffixes, "max_tier": material.max_tier}


## Affixy, które mogą wypaść na przedmiocie danego typu (z pominięciem już użytych id).
static func candidates(def: ItemDefinition, kind: int, max_tier: int, taken: Array) -> Array[AffixDefinition]:
	var result: Array[AffixDefinition] = []
	for entry in GameConfig.items.affixes:
		var affix := entry as AffixDefinition
		if affix == null or affix.kind != kind or taken.has(affix.id):
			continue
		if not affix.allowed_types.has(def.type) or affix.start_tier > max_tier:
			continue
		result.append(affix)
	return result


## Losowa wartość z widełek tieru (co "krok" affixa).
static func roll_value(affix: AffixDefinition, tier: int) -> float:
	var range_ := affix.tier_range(tier)
	var steps := roundi((range_.y - range_.x) / affix.step)
	return snappedf(range_.x + rng.randi_range(0, steps) * affix.step, affix.step)


## Zwraca nową, pełną listę affixów dla przedmiotu: [{"id", "tier", "value"}].
## only_kind >= 0: losuje tylko ten rodzaj, a affixy drugiego rodzaju bierze z `kept` bez zmian.
## min_tier: najniższy dopuszczalny tier (nie niżej niż start_tier danego affixu).
static func roll_affixes(def: ItemDefinition, only_kind: int = -1, min_tier: int = 1, kept: Array = []) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var limit := limits(def)
	var max_tier := int(limit["max_tier"])
	var taken: Array = []
	for kind in [AffixDefinition.Kind.PREFIX, AffixDefinition.Kind.SUFFIX]:
		if only_kind >= 0 and kind != only_kind:
			for data in kept:
				if kind_of(data) == kind:
					result.append(data)
					taken.append(str(data["id"]))
			continue
		var slots: int = limit["prefixes"] if kind == AffixDefinition.Kind.PREFIX else limit["suffixes"]
		for i in slots:
			var affix := _pick(candidates(def, kind, max_tier, taken))
			if affix == null:
				break
			var tier := rng.randi_range(mini(maxi(affix.start_tier, min_tier), max_tier), max_tier)
			taken.append(affix.id)
			result.append({"id": affix.id, "tier": tier, "value": roll_value(affix, tier)})
	return result


## Rodzaj affixu z wpisu {"id", ...}; nieznany id liczy się jak suffix.
static func kind_of(data: Dictionary) -> int:
	var affix := GameConfig.items.get_affix(str(data["id"]))
	return affix.kind if affix != null else AffixDefinition.Kind.SUFFIX


## Kolejność affixów jak po losowaniu: najpierw prefixy, potem suffixy. Stabilne – w obrębie
## rodzaju zostaje kolejność dodawania.
static func sort_affixes(affixes: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for kind in [AffixDefinition.Kind.PREFIX, AffixDefinition.Kind.SUFFIX]:
		for data in affixes:
			if kind_of(data) == kind:
				result.append(data)
	return result


## Liczba affixów danego rodzaju na przedmiocie.
static func count_of(inst: ItemInstance, kind: int) -> int:
	var count := 0
	for data in inst.affixes:
		var affix := GameConfig.items.get_affix(str(data["id"]))
		if affix != null and affix.kind == kind:
			count += 1
	return count


## Affixy, które można jeszcze dodać: wolny slot danego rodzaju i nieużyty id.
static func addable(inst: ItemInstance) -> Array[AffixDefinition]:
	var def := inst.get_definition()
	var limit := limits(def)
	var taken: Array = []
	for data in inst.affixes:
		taken.append(str(data["id"]))
	var result: Array[AffixDefinition] = []
	for kind in [AffixDefinition.Kind.PREFIX, AffixDefinition.Kind.SUFFIX]:
		var slots: int = limit["prefixes"] if kind == AffixDefinition.Kind.PREFIX else limit["suffixes"]
		if count_of(inst, kind) < slots:
			result.append_array(candidates(def, kind, int(limit["max_tier"]), taken))
	return result


## Dodaje jeden losowy affix (rodzaj wynika z wolnych slotów). Zwraca go albo {} gdy się nie da.
static func add_one(uid: int) -> Dictionary:
	var inst := GameState.get_item(uid)
	if inst == null or inst.get_definition() == null:
		return {}
	var affix := _pick(addable(inst))
	if affix == null:
		return {}
	var tier := rng.randi_range(affix.start_tier, int(limits(inst.get_definition())["max_tier"]))
	var entry := {"id": affix.id, "tier": tier, "value": roll_value(affix, tier)}
	inst.affixes.append(entry)
	inst.affixes = sort_affixes(inst.affixes)
	EventBus.item_changed.emit(uid)
	return entry


## Losuje od nowa affixy przedmiotu (stare znikają). Opcje jak w roll_affixes.
static func reroll(uid: int, only_kind: int = -1, min_tier: int = 1) -> bool:
	var inst := GameState.get_item(uid)
	if inst == null or inst.get_definition() == null:
		return false
	inst.affixes = roll_affixes(inst.get_definition(), only_kind, min_tier, inst.affixes)
	EventBus.item_changed.emit(uid)
	return true


## Affixy o danym zasięgu jako [{"def", "value"}], wartość już w jednostce obliczeń.
static func entries(affixes: Array, scope: int) -> Array:
	var result := []
	for data in affixes:
		var affix := GameConfig.items.get_affix(str(data["id"]))
		if affix != null and affix.scope == scope:
			result.append({"def": affix, "value": affix.scaled(float(data["value"]))})
	return result


static func _pick(options: Array[AffixDefinition]) -> AffixDefinition:
	var total := 0.0
	for affix in options:
		total += affix.weight
	if total <= 0.0:
		return null
	var roll := rng.randf() * total
	for affix in options:
		roll -= affix.weight
		if roll <= 0.0:
			return affix
	return options.back()
